extends "res://systems/session.gd"

const Residents = preload("res://world/residents.gd")
const Schema = preload("res://systems/command_schema.gd")
var rules: Dictionary
var residents: RefCounted
var minutes: float
var rate: float
var clock_paused := false
var quests := {}
var posture := ""
var geometry
var initial_daily: Dictionary

func _init(service: Node, portals: Dictionary) -> void:
	super(service)
	rules = JSON.parse_string(FileAccess.get_file_as_string("res://world/daily.json"))
	minutes = rules.clock.start
	rate = rules.clock.rate
	residents = Residents.new(rules.npcs,portals,minute_of_day())
	runner.catalog.merge(rules.events)
	initial_daily = daily_snapshot()

func minute_of_day() -> int:
	return int(minutes) % 1440

func day() -> int:
	return floori(minutes / 1440) + 1

func stamp() -> String:
	var minute := minute_of_day()
	return "第 %d 天　%02d:%02d" % [day(),floori(minute / 60.0),minute % 60]

func matches(condition: Dictionary) -> bool:
	if condition.get("map",map_id) != map_id or condition.get("actor",party.controlled) != party.controlled:
		return false
	for key in condition.get("flags",{}):
		if flag(key) != condition.flags[key]:
			return false
	if condition.has("day") and day() != condition.day:
		return false
	if condition.has("hours"):
		var span: Array = condition.hours
		var t := minute_of_day()
		if not ((t >= span[0] and t < span[1]) if span[0] < span[1] else (t >= span[0] or t < span[1])):
			return false
	if condition.has("circle") and party.actors[party.controlled].position.distance_to(point(condition.circle.at)) > condition.circle.radius:
		return false
	if condition.has("area") and (not geometry or geometry.room_at(party.actors[party.controlled].position) != condition.area):
		return false
	if condition.has("near"):
		var npc: Dictionary = residents.states[condition.near]
		if npc.map != map_id or point(npc.at).distance_to(party.actors[party.controlled].position) > 64:
			return false
	if condition.has("quest"):
		var entry: Dictionary = quests.get(condition.quest,{"status":"available","stage":0})
		if entry.status != condition.get("status","active") or entry.stage != condition.get("stage",entry.stage):
			return false
	return true

func dispatch(kind: String, id := "") -> bool:
	if runner.active != "":
		return false
	for trigger in rules.triggers:
		if trigger.on == kind and trigger.get("id","") == id and matches(trigger.get("when",{})):
			return runner.start(trigger.event)
	return false

func update_quest(id: String, mode: String, stage := -1) -> bool:
	if not rules.quests.has(id):
		return false
	var spec: Dictionary = rules.quests[id]
	var entry: Dictionary = quests.get(id,{"status":"available","stage":0})
	if mode == "accept":
		if entry.status not in ["available","cancelled"] or not matches(spec.get("requires",{})):
			return false
		quests[id] = {"status":"active","stage":0}
		return true
	if mode == "advance_if" and (entry.status != "active" or stage != entry.stage):
		return true
	if entry.status != "active":
		return false
	match mode:
		"cancel": entry.status = "cancelled"
		"advance","advance_if":
			entry.stage += 1
			if entry.stage == spec.stages.size():
				entry.status = "completed"
		_: return false
	return true

func objective() -> String:
	for id in quests:
		if quests[id].status == "active":
			return rules.quests[id].stages[int(quests[id].stage)]
	for hint in rules.hints:
		if matches(hint.when):
			return hint.text
	return ""

func tick(delta: float) -> void:
	if not runner.paused:
		if not clock_paused:
			minutes += delta * rate
		if geometry and not dialogue.is_active():
			residents.tick(delta,minute_of_day(),map_id,geometry)
	super(delta)
	if runner.active == "" and party.input_enabled:
		dispatch("observe")

func switch_combatant(id: String) -> bool:
	if id == combat.participant or not combat.switch_to(id): return false
	if combat.switch_flag != "": flags[combat.switch_flag] = true
	return true

func command(c: Dictionary, state: Dictionary, delta: float) -> int:
	match c.op:
		"Clock":
			if c.has("minutes"): minutes += c.minutes
			if c.has("next_day"): minutes = day()*1440+c.next_day
			if c.has("rate"): rate = c.rate
			if c.has("paused"): clock_paused = c.paused
		"Activity":
			if not rules.activities.has(c.id): return Runner.FAILED
			var action: Dictionary = rules.activities[c.id]
			minutes += action.get("minutes",0)
			if action.has("next_day"): minutes = day()*1440 + action.next_day
			posture = action.get("posture","")
			var actor = party.actors[party.controlled]
			for pool in action.get("recover",{}):
				actor.recover(pool,action.recover[pool])
		"Schedule":
			if not residents.states.has(c.id): return Runner.FAILED
			if c.has("map"):
				if not residents.doors.has(c.map) and c.map != "city": return Runner.FAILED
				residents.overrides[c.id] = {"map":c.map,"at":c.to.duplicate()}
			else:
				residents.overrides.erase(c.id)
		"Quest":
			return Runner.DONE if update_quest(c.id,c.mode,c.get("stage",-1)) else Runner.FAILED
		_: return super(c,state,delta)
	return Runner.DONE

func daily_snapshot() -> Dictionary:
	return {"version":1,"minutes":minutes,"rate":rate,"paused":clock_paused,"quests":quests.duplicate(true),
		"posture":posture,"residents":residents.states.duplicate(true),"overrides":residents.overrides.duplicate(true)}

func snapshot() -> Dictionary:
	var data := super()
	data.daily = daily_snapshot()
	data.dialogue_flags = GameState.flags.duplicate(true)
	return data

func restore(data: Dictionary) -> void:
	super(data)
	if data.has("dialogue_flags"): GameState.restore_flags(data.dialogue_flags)
	var daily: Dictionary = data.get("daily",initial_daily)
	minutes = daily.minutes
	rate = daily.rate
	clock_paused = daily.paused
	posture = daily.posture
	quests = daily.quests.duplicate(true)
	for entry in quests.values(): entry.stage = int(entry.stage)
	residents.states = initial_daily.residents.duplicate(true)
	residents.states.merge(daily.residents.duplicate(true),true)
	residents.overrides = daily.overrides.duplicate(true)
	residents.routes.clear()

func valid_world(data: Variant) -> bool:
	if not super(data): return false
	if not data.get("dialogue_flags",{}) is Dictionary: return false
	if not data.has("daily"): return true
	var d: Variant = data.daily
	if not d is Dictionary or d.get("version") != 1: return false
	for key in ["minutes","rate"]:
		if not Schema.number(d.get(key)) or d[key] < 0: return false
	if not d.get("paused") is bool or d.get("posture") not in ["","sitting"]: return false
	for key in ["residents","overrides","quests"]:
		if not d.get(key) is Dictionary: return false
	for group in ["residents","overrides"]:
		for id in d[group]:
			var npc: Variant = d[group][id]
			if not rules.npcs.has(id) or not npc is Dictionary: return false
			if not residents.doors.has(npc.get("map")) and npc.get("map") != "city": return false
			if not Schema.pair(npc.get("at")): return false
			if group == "residents" and (not Schema.pair(npc.get("face")) or not Schema.number(npc.get("remaining",0))): return false
	for id in d.quests:
		var q: Variant = d.quests[id]
		if not rules.quests.has(id) or not q is Dictionary or not Schema.number(q.get("stage")): return false
		var count: int = rules.quests[id].stages.size()
		if q.stage != floor(q.stage) or q.stage < 0 or q.stage > count: return false
		if q.get("status") not in ["active","cancelled","completed"] or (q.status == "completed") != (q.stage == count): return false
	return true
