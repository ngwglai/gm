extends Node2D

const Session = preload("res://systems/session.gd")
const ActorView = preload("res://world/components/actor_view.gd")
const CITY := "city"
var session: RefCounted
var doors: Dictionary
var scenes := {CITY:"res://world/outdoor/city.tscn"}
var active_map
var camera := Camera2D.new()
var views := {}
var hud := CanvasLayer.new()
var location := Label.new()
var prompt := Label.new()
var speech := Label.new()
var veil := ColorRect.new()
var guide := TextureRect.new()
var pin := ColorRect.new()
var changing := false
var message := ""
var message_time := 0.0

func _ready() -> void:
	y_sort_enabled = true
	session = Session.new(DialogueManager)
	doors = JSON.parse_string(FileAccess.get_file_as_string("res://world/world_data.json")).doors
	session.maps[CITY] = {"name":"王都","zones":[{"at":[4448,2580],"radius":75,"once":"visited_square","event":"world_square"}]}
	session.runner.catalog.world_square = [{"op":"SetFlag","flag":"visited_square","value":true}]
	for door in doors.values():
		var path := "res://world/buildings/%s/interior.tscn" % door.building
		if ResourceLoader.exists(path):
			scenes[door.scene] = path
			session.maps[door.scene] = {"name":door.name}
	for speaker in session.party.actors:
		for listener in session.party.actors:
			if listener == speaker:
				continue
			session.runner.catalog["world_talk_%s_%s" % [speaker,listener]] = [
				{"op":"CharacterSwitch","channel":"view","actor":speaker},
				{"op":"Dialogue","actor":speaker,"id":"world_"+speaker},
				{"op":"CharacterSwitch","channel":"view","actor":listener},
				{"op":"Camera","actor":listener}]
	for id in session.party.actors:
		var view := ActorView.new()
		view.actor = session.party.actors[id]
		view.z_index = 0
		add_child(view)
		views[id] = view
	add_child(camera)
	add_child(hud)
	setup_hud()
	session.prepare_map = install_map
	session.change_map(CITY)
	place_party(session.point(doors["palace.south"].outside),Vector2.DOWN)
	snap_camera()

func setup_hud() -> void:
	for item in [location,prompt,speech]:
		hud.add_child(item)
		item.add_theme_font_size_override("font_size",19)
		item.add_theme_constant_override("outline_size",6)
		item.add_theme_color_override("font_outline_color",Color("#283631"))
	location.position = Vector2(24,17)
	prompt.position = Vector2(24,663)
	speech.position = Vector2(160,550)
	speech.size = Vector2(960,95)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(guide)
	guide.texture = preload("res://world/art/city_guide.png")
	guide.position = Vector2(187,49)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.hide()
	guide.add_child(pin)
	pin.size = Vector2(9,9)
	pin.color = Color("#ac2944")
	hud.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color("#25332e")
	veil.modulate.a = 0
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE

func install_map(id: String) -> bool:
	if not scenes.has(id):
		return false
	var resource := load(str(scenes[id])) as PackedScene
	if resource == null:
		return false
	var next = resource.instantiate()
	add_child(next)
	var entry := Vector2.ZERO
	var face := Vector2.DOWN
	for door in doors.values():
		if id == door.scene or (id == CITY and session.map_id == door.scene):
			var entering: bool = id != CITY
			entry = session.point(door.inside if entering else door.outside)
			face = session.point(door.enter_facing if entering else door.exit_facing)
			for position_at_door in formation(entry).values():
				if not next.can_stand(position_at_door):
					next.free()
					return false
			break
	if active_map:
		remove_child(active_map)
		active_map.queue_free()
	active_map = next
	session.party.movement_bounds = Rect2(Vector2.ZERO,next.extent)
	session.party.resolve_movement = next.resolve_move
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(next.extent.x)
	camera.limit_bottom = int(next.extent.y)
	if entry != Vector2.ZERO:
		place_party(entry,face)
		snap_camera()
	return true

func formation(point: Vector2) -> Dictionary:
	var party = session.party
	var spots := {}
	spots[party.controlled] = point
	if party.pusher != "":
		var helper := point
		if party.controlled == party.passenger:
			helper.y -= 22
		elif party.controlled != party.pusher:
			helper.x -= 34
		spots[party.pusher] = helper
		spots[party.passenger] = helper + Vector2(0,22)
	for id in party.actors:
		if not spots.has(id):
			spots[id] = point + Vector2(-34 if spots.size() == 1 else 34,0)
	return spots

func place_party(point: Vector2, face: Vector2) -> void:
	var spots := formation(point)
	for id in spots:
		var actor = session.party.actors[id]
		actor.position = spots[id]
		actor.facing = face
	update_views()

func snap_camera() -> void:
	var focus: String = session.party.camera_target
	if session.party.visible_actor(focus):
		session.camera = session.party.actors[focus].position
	update_camera()
	camera.reset_smoothing()
	camera.force_update_scroll()

func update_camera() -> void:
	var half := get_viewport_rect().size / (2 * camera.zoom)
	var center: Vector2 = active_map.extent / 2
	camera.position = session.camera.clamp(half.min(center),(active_map.extent-half).max(center))

func traverse(key: String) -> bool:
	if changing or not doors.has(key):
		return false
	var door: Dictionary = doors[key]
	var entering: bool = session.map_id == CITY
	if not entering and session.map_id != door.scene:
		return false
	var target: String = door.scene if entering else CITY
	if not scenes.has(target):
		notify("此处暂未开放")
		return false
	changing = true
	await create_tween().tween_property(veil,"modulate:a",1.0,0.13).finished
	var ok: bool = session.change_map(target)
	await create_tween().tween_property(veil,"modulate:a",0.0,0.16).finished
	changing = false
	return ok

func update_views() -> void:
	for id in views:
		var view = views[id]
		view.visible = session.party.actors[id].present
		view.position = session.party.actors[id].position
		view.selected = id == session.party.controlled
		view.queue_redraw()

func companion_near() -> String:
	var party = session.party
	var nearest := ""
	var distance := 64.01
	for id in party.actors:
		if id == party.controlled or not party.visible_actor(id):
			continue
		var d: float = party.actors[id].position.distance_to(party.actors[party.controlled].position)
		if d < distance:
			nearest = id
			distance = d
	return nearest

func notify(value: String) -> void:
	message = value
	message_time = 3.5

func _physics_process(delta: float) -> void:
	if changing or guide.visible:
		return
	var party = session.party
	var actor = party.actors[party.controlled]
	if party.input_enabled and not DialogueManager.is_active() and session.runner.active == "":
		var direction := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		var wasd := Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
		direction = (direction + wasd).limit_length()
		if direction != Vector2.ZERO:
			var run := Input.is_key_pressed(KEY_SHIFT)
			party.move(party.controlled,direction*delta*(235 if run else 155),"run" if run else "default")
	session.tick(delta)
	update_views()
	update_camera()
	var fixture = active_map.nearest(actor.position)
	var npc := companion_near()
	var hint := ""
	if fixture:
		hint = "E  " + fixture.caption
	elif npc != "":
		hint = "E  与%s交谈" % party.actors[npc].profile.name
	message_time -= delta
	location.text = "%s   %s" % [session.maps[session.map_id].name,active_map.room_at(actor.position)]
	prompt.text = (message if message_time > 0 else hint) + "     方向键 移动    Tab 换人    R 轮椅    F5/F9 存读    M 城图    F1 测试"
	speech.visible = DialogueManager.is_active()
	if speech.visible:
		var current := DialogueManager.get_current_line()
		speech.text = "%s　%s　 [E]" % [current.speaker,current.text]
		for i in DialogueManager.get_current_choices().size():
			speech.text += "　%d %s" % [i+1,DialogueManager.get_current_choices()[i].text]

func interact() -> void:
	var target = active_map.nearest(session.party.actors[session.party.controlled].position)
	if target:
		if target.action == "door":
			traverse(target.detail)
		else:
			notify(target.detail)
		return
	var id := companion_near()
	if id != "":
		session.runner.start("world_talk_%s_%s" % [id,session.party.controlled])

func save_world() -> bool:
	var payload: Dictionary = session.save_progress()
	payload.dialogue_flags = GameState.flags.duplicate(true)
	return SaveManager.save_exploration(payload)

func load_world() -> bool:
	var data := SaveManager.load_exploration()
	if not session.valid_world(data.get("world")) or not scenes.has(data.world.map):
		return false
	if not data.get("dialogue_flags",{}) is Dictionary or (data.get("event","") != "" and not session.runner.catalog.has(data.event)):
		return false
	if not session.load_progress(data):
		return false
	GameState.restore_flags(data.get("dialogue_flags",{}))
	update_views()
	update_camera()
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	if changing or not event is InputEventKey or not event.pressed or event.echo:
		return
	var party = session.party
	if not DialogueManager.is_active() and event.keycode == KEY_M:
		toggle_guide()
		return
	if guide.visible:
		if event.keycode == KEY_ESCAPE: guide.hide()
		return
	if session.runner.active != "" and event.keycode == KEY_ESCAPE:
		session.runner.cancel()
		return
	if DialogueManager.is_active():
		if event.keycode in [KEY_SPACE,KEY_ENTER,KEY_E]:
			DialogueManager.advance()
		elif event.keycode in [KEY_1,KEY_2,KEY_3]:
			DialogueManager.choose_choice(event.keycode-KEY_1)
		return
	match event.keycode:
		KEY_F1: get_tree().change_scene_to_file("res://scenes/phase2.tscn")
		KEY_F5: notify("已保存" if save_world() else "保存失败")
		KEY_F9: notify("已读档" if load_world() else "没有可恢复的世界存档")
		KEY_E, KEY_ENTER, KEY_SPACE:
			if session.runner.active == "": interact()
		KEY_TAB:
			var ids: Array = party.actors.keys()
			for i in range(1,ids.size()+1):
				var next: String = ids[(ids.find(party.controlled)+i)%ids.size()]
				if party.select("control",next):
					party.select("camera",next)
					party.select("view",next)
					break
		KEY_R:
			if party.pusher != "":
				party.release()
				party.actors.nerisya.seated = false
			else:
				var was_seated: bool = party.actors.nerisya.seated
				party.actors.nerisya.seated = true
				if active_map.can_stand(party.actors.livia.position,true) and party.assistance("nerisya","livia"):
					party.select("control","livia")
					party.select("camera","livia")
				else:
					party.actors.nerisya.seated = was_seated
					notify("请让丽薇雅靠近奈莉茜，在开阔处协助上椅。")

func toggle_guide() -> void:
	guide.visible = not guide.visible
	if not guide.visible:
		return
	var point: Vector2 = session.party.actors[session.party.controlled].position
	for door in doors.values():
		if session.map_id == door.scene:
			point = session.point(door.outside)
			break
	# Map artwork crops the approved survey at (36,60) with a 1358 x 910 viewBox.
	var on_plan := Vector2(4,5) + point * (5.0/32.0)
	pin.position = on_plan * guide.size / Vector2(1358,910) - pin.size/2
