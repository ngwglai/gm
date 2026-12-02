extends RefCounted

signal finished(event_id: String, outcome: String)
const FAILED := -1
const PENDING := 0
const DONE := 1

var catalog: Dictionary
var host: WeakRef
var active := ""
var paused := false
var error := ""
var _lane := {}
var checkpoint := {}

func _init(service: Object, events: Dictionary) -> void:
	host = weakref(service)
	catalog = events

func lane(commands: Array) -> Dictionary:
	return {"commands":commands,"index":0,"state":{}}

func start(id: String) -> bool:
	if active != "" or not catalog.get(id) is Array:
		return false
	checkpoint = host.get_ref().snapshot()
	active = id
	paused = false
	error = ""
	_lane = lane(catalog[id])
	host.get_ref().set_control(false)
	return true

func interrupt(value: bool) -> void:
	paused = value

func cancel(reason := "cancelled") -> void:
	if active.is_empty():
		return
	host.get_ref().restore(checkpoint)
	end(reason)

func end(outcome: String) -> void:
	var id := active
	active = ""
	paused = false
	_lane.clear()
	checkpoint.clear()
	finished.emit(id, outcome)

func tick(delta: float) -> void:
	if active.is_empty() or paused:
		return
	var result := step(_lane, delta, 0)
	if result == FAILED:
		cancel("error")
	elif result == DONE:
		host.get_ref().set_control(true)
		end("complete")

func step(track: Dictionary, delta: float, depth: int) -> int:
	if depth > 24:
		error = "Event nesting exceeds 24"
		return FAILED
	if track.index >= track.commands.size():
		return DONE
	var raw: Variant = track.commands[track.index]
	if not preload("res://systems/command_schema.gd").valid(raw):
		error = "%s[%d] invalid command %s" % [active,track.index,str(raw)]
		return FAILED
	var command: Dictionary = raw
	var state: Dictionary = track.state
	var result := PENDING
	match command.get("op",""):
		"Parallel", "Call", "Condition":
			if not state.has("children"):
				var branches: Array = []
				match command.op:
					"Parallel": branches = command.branches
					"Call":
						if not catalog.get(command.id) is Array:
							error = "Unknown event " + str(command.id)
							return FAILED
						branches = [catalog[command.id]]
					"Condition":
						var matches: bool = host.get_ref().flag(command.flag) == command.get("equals", true)
						branches = [command.get("then" if matches else "else", [])]
				state.children = []
				for branch in branches:
					state.children.append(lane(branch))
			result = DONE
			for child in state.children:
				var status := step(child, delta, depth + 1)
				if status == FAILED:
					return FAILED
				if status == PENDING:
					result = PENDING
		"BattleEnd":
			if not state.has("child"):
				result = host.get_ref().command(command,state,delta)
				if result != DONE or not command.has("then"):
					return result if result != DONE else advance(track)
				if not catalog.get(command.then) is Array:
					error = "Unknown battle continuation"
					return FAILED
				state.child = lane(catalog[command.then])
			result = step(state.child,delta,depth+1)
		_:
			result = host.get_ref().command(command, state, delta)
	if result == FAILED:
		error = "%s[%d] %s" % [active, track.index, command]
	if result == DONE:
		return advance(track)
	return result

func advance(track: Dictionary) -> int:
	track.index += 1
	track.state = {}
	return DONE if track.index >= track.commands.size() else PENDING
