extends Node

var world
var failed := 0
var checked := 0
var region_visits := 0
var captures := ""

func check(ok: bool, title: String) -> void:
	checked += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL: ",title)

func _ready() -> void:
	call_deferred("run")

func camera_inside() -> bool:
	world.camera.force_update_scroll()
	var center: Vector2 = world.camera.get_screen_center_position()
	var half := get_viewport().get_visible_rect().size/2
	return Rect2(Vector2.ZERO,world.active_map.extent).grow(1).encloses(Rect2(center-half,half*2))

func capture(id: String, at: Vector2) -> void:
	if captures == "":
		return
	world.place_party(at,Vector2.DOWN)
	world.snap_camera()
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(captures.path_join(id+".png")) == OK,"runtime capture "+id)

func walk_route(points: Array) -> bool:
	var party = world.session.party
	for point in points:
		var goal := Vector2(point[0],point[1])
		var actor = party.actors[party.controlled]
		while actor.position.distance_to(goal) > 0.01:
			var last: Vector2 = actor.position
			party.move(party.controlled,(goal-last).limit_length(32),"default")
			if last.distance_to(actor.position) < 0.001:
				return false
	return true

# Search connected floor cells using the same foot clearance and swept
# collision resolver used by Party. Record usable space inside every room.
func reachable_rooms(start: Vector2) -> bool:
	var map = world.active_map
	var seed := start.snapped(Vector2(16,16))
	var open: Array[Vector2] = [seed]
	var seen := {seed:true}
	var found := {}
	var cursor := 0
	while cursor < open.size() and found.size() < map.rooms.size():
		var point := open[cursor]
		cursor += 1
		for room in map.rooms:
			if room.get_meta("area").grow(-24).has_point(point):
				found[room] = true
		for delta in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var next: Vector2 = point + delta*32
			if not seen.has(next) and map.resolve_move(point,next,false).distance_to(next)<0.01:
				seen[next] = true
				open.append(next)
	for room in map.rooms:
		if not found.has(room):
			print("Unreachable: ",room.get_meta("room"))
	region_visits += found.size()
	return not map.rooms.is_empty() and found.size() == map.rooms.size()

func press(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	get_viewport().push_input(key)
	key.pressed = false
	get_viewport().push_input(key)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="):
			captures = arg.trim_prefix("--captures=")
	SaveManager.set_storage_directory_override("user://world_map_tests")
	world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	add_child(world)
	var party = world.session.party
	var actor = party.actors.nerisya
	check(world.session.map_id == "courtyard_interior","new daily starts at home")
	world.session.change_map("city")
	world.place_party(Vector2(4448,2352),Vector2.DOWN)
	check(world.session.map_id == "city" and world.active_map.extent == Vector2(8640,5760),"launch continuous city")
	check(world.doors.size()==4 and world.active_map.interactions.filter(func(i): return i.action=="door").size()==4,"four city doors")
	await capture("city",Vector2(4448,2382))
	var routes := {
		"palace.south":[[4448,2352]],
		"courtyard.south":[[4448,2880],[1824,2880],[1824,2640]],
		"knights.south":[[4448,2880],[5760,2880],[5760,4416],[7104,4416],[7104,4336]],
		"orphanage.south":[[4448,3584],[2464,3584],[2464,5536],[1344,5536],[1344,5456]]
	}
	var photos := {"palace":Vector2(1216,1350),"courtyard":Vector2(860,630),"knights":Vector2(1050,610),"orphanage":Vector2(780,680)}
	for key in routes:
		world.place_party(Vector2(4448,2352),Vector2.DOWN)
		check(walk_route(routes[key]),"continuous route to "+key)
		var door: Dictionary = world.doors[key]
		var target = world.active_map.nearest(actor.position)
		check(target != null and target.detail==key,"interact outside "+key)
		actor.pools.hp = 29
		world.session.flags.travelled = true
		var before: Dictionary = actor.pools.duplicate()
		check(await world.traverse(key),"enter "+key)
		check(world.session.map_id==door.scene and actor.position==world.session.point(door.inside) and actor.facing==Vector2.UP,"inside spawn and facing "+key)
		check(before==actor.pools and world.session.flag("travelled"),"character resources and flag "+key)
		check(reachable_rooms(actor.position),"all rooms reachable "+key)
		var inside: Vector2 = actor.position
		# Sweep past the south-wall jamb, away from the three-tile doorway.
		var jamb: Vector2 = inside + Vector2(51,0)
		var stopped: Vector2 = world.active_map.resolve_move(jamb,jamb+Vector2(0,100),false)
		check(stopped.y < world.active_map.extent.y-23 and world.active_map.can_stand(stopped),"indoor wall blocks the foot collider "+key)
		check(world.save_world(),"save interior "+key)
		await capture(door.building,photos[door.building])
		if door.building == "courtyard": await capture("bedroom",Vector2(640,175))
		if door.building == "orphanage": await capture("classroom",Vector2(170,495))
		world.place_party(inside,Vector2.UP)
		target = world.active_map.nearest(actor.position)
		check(target != null and target.detail==key,"interact inside "+key)
		world.session.camera = Vector2(-9999,99999)
		world.update_camera()
		check(camera_inside(),"interior camera bounds "+key)
		check(await world.traverse(key) and actor.position==world.session.point(door.outside) and actor.facing==Vector2.DOWN,"return spawn and facing "+key)
		check(world.load_world() and world.session.map_id==door.scene and actor.position==inside and actor.facing==Vector2.UP,"restore saved interior "+key)
		await world.traverse(key)
		check(world.save_world(),"save exterior "+key)
		actor.position = Vector2(99,99)
		check(world.load_world() and actor.position==world.session.point(door.outside),"restore exterior "+key)
		var old: Vector2 = actor.position
		party.move("nerisya",Vector2(0,-4000),"default")
		check(actor.position.y>=old.y-48 and actor.position.y<old.y,"building stops long movement "+key)
	world.place_party(Vector2(4448,2580),Vector2.UP)
	world.session.tick(0.1)
	for frame in 8: world.session.tick(0.1)
	check(world.session.flag("visited_square"),"area event through Event Runner")
	world.session.camera = Vector2(99999,-99999)
	world.update_camera()
	check(camera_inside(),"city camera bounds")
	world.place_party(Vector2(4448,2352),Vector2.DOWN)
	party.actors.nerisya.seated=true
	check(party.assistance("nerisya","livia"),"wheelchair attachment")
	party.select("control","livia")
	await world.traverse("palace.south")
	var helper = party.actors.livia
	party.move("livia",Vector2(0,5000),"assist")
	check(actor.position==helper.position+Vector2(0,22) and world.active_map.can_stand(helper.position,true),"wheelchair and helper stop together at boundary")
	party.release()
	actor.seated = false
	party.select("control","nerisya")
	party.select("camera","nerisya")
	await world.traverse("palace.south")
	press(KEY_E)
	await get_tree().create_timer(0.45).timeout
	check(world.session.map_id=="palace_interior","E uses the exterior door")
	press(KEY_E)
	await get_tree().create_timer(0.45).timeout
	check(world.session.map_id=="city","E uses the interior door")
	world.place_party(Vector2(4416,2650),Vector2.DOWN)
	press(KEY_E)
	for i in 7: world.session.tick(0.01)
	check(DialogueManager.is_active() and party.viewpoint!=party.controlled,"NPC dialogue and story viewpoint")
	press(KEY_E)
	for i in 9: world.session.tick(0.01)
	check(not DialogueManager.is_active() and party.viewpoint==party.controlled,"return control after dialogue")
	world.session.runner.catalog.world_scene_test = [{"op":"SceneChange","id":"courtyard_interior"},{"op":"Wait","seconds":5}]
	world.session.runner.start("world_scene_test")
	world.session.tick(0.01)
	check(world.session.map_id=="courtyard_interior" and world.active_map.name=="Courtyard","story SceneChange loads the same architecture")
	world.session.runner.cancel()
	check(world.session.map_id=="city" and world.active_map.name=="City","cancel restores scene and checkpoint")
	var bench = world.active_map.interactions.filter(func(i):return i.action=="inspect")[0]
	world.place_party(bench.interaction_point,Vector2.UP)
	press(KEY_E)
	check(world.message==bench.detail,"E inspects the nearest furnishing")
	press(KEY_M)
	check(world.guide.visible and world.guide.get_rect().has_area(),"city guide opens at runtime")
	press(KEY_M)
	var lab = load("res://scenes/phase2.tscn").instantiate()
	add_child(lab)
	var tested := 0
	for i in lab.entries.size():
		if lab.entries[i].has("map"):
			lab.choose(i)
			if lab.session.map_id==lab.entries[i].map: tested+=1
	check(tested==5 and lab.entries.any(func(entry):return entry.has("legacy")),"legacy selector retains five maps and P0")
	print("World map: %d checks, %d failed, %d indoor areas reached" % [checked,failed,region_visits])
	get_tree().quit(int(failed>0))
