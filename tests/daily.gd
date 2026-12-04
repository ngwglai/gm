extends Node

var world
var s
var checks := 0
var failures := 0
var captures := ""

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL: ",title)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	get_viewport().push_input(event)
	event.pressed = false
	get_viewport().push_input(event)

func _ready() -> void:
	call_deferred("run")

func settle() -> void:
	for i in 120:
		s.tick(0.025)
		if DialogueManager.is_active(): key(KEY_E)
		if s.runner.active == "" or s.combat.active: break
	check(s.runner.error == "", "event transaction settled")

func walk(goal: Vector2) -> bool:
	var actor = s.party.actors[s.party.controlled]
	var path: PackedVector2Array = world.active_map.route(actor.position,goal)
	if path.is_empty():
		print("No path ",actor.position," -> ",goal)
		return false
	for waypoint in path:
		var offset: Vector2 = waypoint-actor.position
		if not s.party.move(s.party.controlled,offset,"default") or actor.position.distance_to(waypoint)>0.1:
			print("Blocked ",actor.position," -> ",waypoint)
			return false
	world.update_views()
	world.snap_camera()
	return true

func fixture(caption: String):
	for item in world.active_map.interactions:
		if item.caption == caption: return item
	return null

func use_fixture(caption: String) -> void:
	var target = fixture(caption)
	check(target != null and walk(target.interaction_point),"walk to "+caption)
	key(KEY_E)
	settle()

func travel(key_id: String) -> void:
	var door: Dictionary = world.doors[key_id]
	var leaving: bool = s.map_id == door.scene
	var at: Vector2 = s.point(door.inside if leaving else door.outside)
	check(walk(at),"walk to door "+key_id)
	key(KEY_E)
	await get_tree().create_timer(0.4).timeout
	check(s.map_id == ("city" if leaving else door.scene),"use door "+key_id)

func photo(id: String) -> void:
	if captures == "": return
	world.snap_camera()
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(captures.path_join(id+".png")) == OK,"capture "+id)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="): captures = arg.trim_prefix("--captures=")
	SaveManager.set_storage_directory_override("user://daily_tests")
	world = load("res://world/world.tscn").instantiate()
	add_child(world)
	s = world.session
	var pristine: Dictionary = s.snapshot()
	check(s.map_id == "courtyard_interior" and s.day()==1,"wake in courtyard")
	check(not s.update_quest("delivery","accept"),"quest prerequisite")
	s.runner.catalog.clock_test = [{"op":"Clock","minutes":60,"rate":2.0,"paused":true},{"op":"Wait","seconds":8}]
	s.runner.start("clock_test")
	s.tick(0)
	var frozen: float = s.minutes
	s.tick(2)
	check(s.minutes == frozen and s.rate == 2 and frozen == 480,"script clock jump, rate, pause")
	s.runner.cancel()
	s.tick(2)
	check(is_equal_approx(s.minutes,420+2*s.rules.clock.rate),"cancel restores clock configuration")
	var old: Dictionary = pristine.duplicate(true)
	old.erase("daily")
	check(s.load_progress({"world":old}) and s.minutes == 420,"legacy world migration")
	# A compound passive trigger passes only with the configured hour, room,
	# actor, objective and story flag. Cancelling its event restores the quest.
	s.flags.breakfast = true
	s.update_quest("delivery","accept")
	s.runner.catalog.trigger_test = [{"op":"Quest","id":"delivery","mode":"advance"},{"op":"Wait","seconds":8}]
	s.rules.triggers.push_front({"on":"observe","when":{"map":"courtyard_interior","area":"奈莉茜卧室","actor":"nerisya","hours":[421,425],"quest":"delivery","stage":0,"flags":{"breakfast":true}},"event":"trigger_test"})
	s.tick(0)
	check(s.runner.active=="","passive trigger rejects wrong time")
	s.minutes = 422
	s.tick(0)
	s.tick(0)
	check(s.runner.active=="trigger_test" and s.quests.delivery.stage==1,"compound trigger dispatches through runner")
	var replay: Dictionary = s.save_progress()
	check(s.load_progress(replay) and s.quests.delivery.stage==0 and s.runner.active=="trigger_test","active save replays from checkpoint")
	s.runner.cancel()
	s.rules.triggers.pop_front()
	s.restore(pristine)
	# Run a courier trip through the same door graph as the player.
	s.change_map("palace_interior")
	var state: Dictionary = s.residents.states.courier
	s.minutes = 480
	var old_at: Array = state.at.duplicate()
	s.tick(0.2)
	check(state.at != old_at and world.active_map.can_stand(s.point(state.at)),"resident moves on navigable floor")
	for i in 500:
		s.tick(0.5)
		if state.map == "orphanage_interior": break
	check(state.map == "orphanage_interior","scheduled palace-city-orphanage journey")
	s.runner.catalog.override_test = [{"op":"Schedule","id":"courier","map":"palace_interior","to":[1200,1450]}]
	s.runner.start("override_test")
	settle()
	check(s.residents.destination("courier",500).map=="palace_interior","story schedule override")
	check(world.save_world(),"save traveling resident")
	s.residents.overrides.clear()
	check(world.load_world() and s.residents.overrides.has("courier") and s.residents.states.courier.map=="orphanage_interior","restore resident and override")
	s.restore(pristine)
	world.update_views()
	await photo("01-waking")
	if captures != "":
		world.toggle_guide()
		await photo("map-guide")
		world.toggle_guide()
		world.show_journal()
		await photo("journal")
		world.journal.hide()

	key(KEY_E)
	settle()
	check(s.flag("greeted"),"speak to Livia")
	use_fixture("圆桌")
	check(s.flag("breakfast") and s.minutes >= 445,"breakfast advances time")
	use_fixture("坐凳")
	check(s.posture=="sitting","sit")
	key(KEY_E)
	check(s.posture=="","stand")
	use_fixture("书架")
	check(s.minutes >= 467,"reading advances time")
	await travel("courtyard.south")
	await travel("palace.south")
	check(walk(s.point(s.residents.states.clerk.at)),"find palace clerk")
	key(KEY_E)
	settle()
	await get_tree().physics_frame
	key(KEY_J)
	check(world.journal.visible and world.journal.text.contains("一册训练记录"),"accepted quest in journal")
	await photo("02-commission")
	key(KEY_C)
	check(s.quests.get("delivery",{}).get("status") == "cancelled","journal cancellation")
	key(KEY_J)
	key(KEY_E)
	settle()
	check(s.quests.get("delivery",{}).get("status") == "active","accept again")
	await travel("palace.south")
	await travel("knights.south")
	use_fixture("训练靶")
	check(s.combat.active,"training starts existing combat")
	key(KEY_TAB)
	check(s.combat.participant == "noa" and s.flag("training_switch"),"switch combatant")
	await photo("03-training")
	for i in 20:
		if not s.combat.active: break
		key(KEY_1)
		s.tick(0.4)
	settle()
	check(s.flag("battle_result") == "victory" and s.quests.get("delivery",{}).get("stage") == 1,"skill victory advances objective")
	check(world.save_world(),"persist mid-quest")
	var saved: Dictionary = s.snapshot()
	s.minutes += 300
	s.quests.clear()
	var restored: bool = world.load_world()
	check(restored and s.quests == saved.daily.quests and is_equal_approx(s.minutes,saved.daily.minutes) and s.party.snapshot() == saved.party,"restore clock, quest, party and position")
	var damaged: Dictionary = saved.duplicate(true)
	damaged.daily.quests.delivery.stage = -1
	var before_invalid: Dictionary = s.snapshot()
	check(not s.load_progress({"world":damaged}) and s.snapshot()==before_invalid,"reject invalid state without mutation")
	await travel("knights.south")
	await travel("orphanage.south")
	check(walk(s.point(s.residents.states.keeper.at)),"reach orphanage contact")
	key(KEY_E)
	s.tick(0)
	await photo("04-delivery")
	settle()
	check(s.quests.get("delivery",{}).get("status")=="completed","deliver records")
	await travel("orphanage.south")
	await travel("courtyard.south")
	use_fixture("床铺")
	check(s.flag("day_done") and s.day()==2 and s.minute_of_day()==420,"return home and wake next morning")
	await photo("05-next-day")
	print("Daily: %d checks, %d failed" % [checks,failures])
	get_tree().quit(int(failures>0))
