extends RefCounted

const Party = preload("res://systems/party.gd")
const Runner = preload("res://systems/event_runner.gd")
var party := Party.new()
var runner: RefCounted
var combat: RefCounted
var dialogue_generation := 0
var dialogue: Node
var maps: Dictionary
var prepare_map: Callable
var map_id := "Test_EventRoom"
var camera := Vector2(640,360)
var flags := {}
var objects := {}
var entered_zones := {}

func _init(dialogue_service: Node) -> void:
	dialogue = dialogue_service
	dialogue.dialogue_finished.connect(_dialogue_closed)
	maps = read_catalog("maps")
	combat = preload("res://systems/combat.gd").new(party,read_catalog("skills"),read_catalog("enemies"))
	runner = Runner.new(self, read_catalog("events"))

func _dialogue_closed() -> void:
	dialogue_generation += 1

func read_catalog(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/phase2/%s.json" % id))

func flag(key: String) -> Variant:
	return flags.get(key,false)

func set_control(value: bool) -> void:
	party.input_enabled = value

func point(raw: Array) -> Vector2:
	return Vector2(raw[0],raw[1])

func change_map(id: String) -> bool:
	if not maps.has(id):
		return false
	if prepare_map.is_valid() and id != map_id and not prepare_map.call(id):
		return false
	map_id = id
	entered_zones.clear()
	objects.clear()
	return true

func snapshot() -> Dictionary:
	return {"party":party.snapshot(),"flags":flags.duplicate(true),"map":map_id,
		"camera":[camera.x,camera.y],"objects":objects.duplicate(true),"zones":entered_zones.duplicate()}

func restore(data: Dictionary) -> void:
	combat.reset()
	dialogue.cancel()
	change_map(data.map)
	party.restore(data.party)
	flags = data.flags.duplicate(true)
	objects = data.objects.duplicate(true)
	entered_zones = data.get("zones",{}).duplicate()
	camera = point(data.camera)

func tick(delta: float) -> void:
	if runner.paused:
		return
	party.tick(delta)
	var fighting: bool = combat.active
	combat.tick(delta)
	if fighting and not combat.active:
		flags.battle_finished = true
		flags.battle_result = combat.result
		set_control(false)
	runner.tick(delta)
	if runner.active == "" and party.input_enabled:
		for zone in maps[map_id].get("zones",[]):
			var inside: bool = party.actors[party.controlled].position.distance_to(point(zone.at)) <= zone.radius
			if not inside:
				entered_zones.erase(zone.once)
			elif not flag(zone.once) and not entered_zones.has(zone.once):
				entered_zones[zone.once] = true
				runner.start(zone.event)
				break
	if party.visible_actor(party.camera_target):
		camera = camera.lerp(party.actors[party.camera_target].position, 1.0-exp(-6*delta))

func command(c: Dictionary, s: Dictionary, delta: float) -> int:
	var id: String = c.get("actor","")
	var a = party.actors.get(id)
	if id != "" and a == null:
		return Runner.FAILED
	match c.op:
		"Dialogue":
			if s.is_empty():
				if dialogue.is_active():
					return Runner.PENDING
				if not dialogue.start_dialogue(c.id):
					return Runner.FAILED
				s.generation = dialogue_generation
				if c.get("focus",true):
					party.select("camera", id)
			return Runner.PENDING if s.generation == dialogue_generation and dialogue.is_active() else Runner.DONE
		"Move":
			var target := point(c.to)
			if not party.movement_bounds.has_point(target) or not party.visible_actor(id):
				return Runner.FAILED
			var speed: float = c.get("speed",180)
			var before: Vector2 = a.position
			if speed <= 0 or not party.move(id, a.position.move_toward(target,speed*delta)-a.position,c.get("mode","story")):
				return Runner.FAILED
			if a.position.distance_to(target)<0.1:
				return Runner.DONE
			return Runner.FAILED if before.is_equal_approx(a.position) and delta > 0 else Runner.PENDING
		"Face": a.facing = point(c.direction).normalized()
		"PlayAnimation":
			if s.is_empty():
				a.play(c.name,c.get("seconds",0.4))
				s.started = true
			return Runner.PENDING if a.animation == c.name and a.animation_left > 0 else Runner.DONE
		"Wait":
			if c.has("flag"):
				return Runner.DONE if flag(c.flag) == c.get("equals",true) else Runner.PENDING
			s.elapsed = s.get("elapsed",0.0) + delta
			return Runner.DONE if s.elapsed >= c.seconds else Runner.PENDING
		"Camera":
			if c.has("to"):
				if s.is_empty():
					s.origin = camera
					s.elapsed = 0.0
				party.camera_target = ""
				s.elapsed += delta
				var progress := minf(1,s.elapsed/maxf(0.001,c.get("seconds",0)))
				camera = s.origin.lerp(point(c.to),progress)
				return Runner.DONE if progress >= 1 else Runner.PENDING
			return Runner.DONE if party.select("camera",id) else Runner.FAILED
		"Spawn", "Despawn":
			if c.has("object"):
				if c.op == "Spawn":
					objects[c.object] = c.to.duplicate()
				else:
					objects.erase(c.object)
			elif a != null:
				a.present = c.op == "Spawn"
				if a.present:
					a.position = point(c.to)
				elif id in [party.passenger,party.pusher]:
					party.release()
			else:
				return Runner.FAILED
		"SetFlag": flags[c.flag] = c.get("value",true)
		"SceneChange": return Runner.DONE if change_map(c.id) else Runner.FAILED
		"CharacterSwitch":
			if combat.active and c.channel == "control":
				return Runner.DONE if combat.switch_to(id) else Runner.FAILED
			return Runner.DONE if party.select(c.channel,id) else Runner.FAILED
		"PlayerControl": set_control(c.enabled)
		"Unlock": return Runner.DONE if combat.skills.unlock(a,c.id) else Runner.FAILED
		"Recover": a.recover("hp",a.profile.max.hp)
		"BattleStart":
			if not combat.start(c):
				return Runner.FAILED
			flags.battle_finished = false
			flags.battle_result = ""
			set_control(true)
		"BattleEnd":
			if combat.active:
				combat.finish(c.get("result","withdrawn"))
			flags.battle_result = combat.result
			flags.battle_finished = true
			set_control(false)
		"Seat":
			a.seated = c.enabled
			if not a.seated and party.passenger == id:
				party.release()
		"Assist":
			if c.enabled:
				return Runner.DONE if party.assistance(c.rider,c.helper) else Runner.FAILED
			party.release()
		_: return Runner.FAILED
	return Runner.DONE

# Active events restart from their transaction boundary, including combat.
func save_progress() -> Dictionary:
	if runner.active != "":
		return {"world":runner.checkpoint.duplicate(true),"event":runner.active}
	return {"world":snapshot(),"event":""}

func load_progress(data: Dictionary) -> bool:
	if not valid_world(data.get("world")):
		return false
	var event: String = data.get("event","")
	if event != "" and not runner.catalog.has(event):
		return false
	runner.cancel()
	restore(data.world)
	return event == "" or runner.start(event)

func valid_world(world: Variant) -> bool:
	const Schema = preload("res://systems/command_schema.gd")
	if not world is Dictionary or not maps.has(world.get("map","")):
		return false
	if not Schema.pair(world.get("camera")) or not world.get("flags") is Dictionary:
		return false
	if not world.get("objects") is Dictionary or not world.get("zones",{}) is Dictionary:
		return false
	for marker in world.objects.values():
		if not Schema.pair(marker):
			return false
	var saved: Variant = world.get("party")
	if not saved is Dictionary or not saved.has_all(["view","control","camera","pusher","passenger","input","actors"]):
		return false
	if not saved.actors is Dictionary or not saved.input is bool:
		return false
	for id in [saved.control,saved.view]:
		if not party.actors.has(id):
			return false
	for id in [saved.camera,saved.pusher,saved.passenger]:
		if id != "" and not party.actors.has(id):
			return false
	if (saved.pusher == "") != (saved.passenger == ""):
		return false
	for id in saved.actors:
		var a: Variant = saved.actors[id]
		if not party.actors.has(id) or not a is Dictionary:
			return false
		if not Schema.pair(a.get("pos")) or not Schema.pair(a.get("face")):
			return false
		if not a.get("present") is bool or not a.get("seated") is bool:
			return false
		if not a.get("skills") is Array or not a.get("cooldowns") is Dictionary or not a.get("pools") is Dictionary:
			return false
		for skill in a.skills:
			if not combat.skills.definitions.has(skill) or combat.skills.definitions[skill].owner != id:
				return false
		for value in a.cooldowns.values() + a.pools.values():
			if not Schema.number(value):
				return false
	return saved.actors.has_all([saved.control,saved.view])
