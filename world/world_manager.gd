extends Node2D

const Session = preload("res://world/daily_session.gd")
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
var resident_views := {}
var battle_view := preload("res://world/components/battle_view.gd").new()
var journal := Label.new()
var journal_ids: Array = []
var journal_index := 0
var objective := Label.new()
var status := Label.new()
var changing := false
var message := ""
var message_time := 0.0

func _ready() -> void:
	y_sort_enabled = true
	doors = JSON.parse_string(FileAccess.get_file_as_string("res://world/world_data.json")).doors
	session = Session.new(DialogueManager,doors)
	session.maps[CITY] = {"name":"王都"}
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
	for id in session.rules.npcs:
		var profile: Dictionary = session.rules.npcs[id]
		var view := ActorView.new()
		view.actor = preload("res://systems/character.gd").new(profile.skin,{"max":{"hp":1}})
		var nameplate := Label.new()
		nameplate.text = profile.name
		nameplate.position = Vector2(-45,-67)
		nameplate.add_theme_constant_override("outline_size",5)
		view.add_child(nameplate)
		resident_views[id] = view
		add_child(view)
	battle_view.combat = session.combat
	battle_view.z_index = 4
	add_child(battle_view)
	add_child(camera)
	add_child(hud)
	setup_hud()
	session.prepare_map = install_map
	var spawn: Dictionary = session.rules.spawn
	session.change_map(spawn.map)
	for id in spawn.party:
		session.party.actors[id].position = session.point(spawn.party[id])
		session.party.actors[id].facing = Vector2.DOWN
	update_views()
	snap_camera()

func setup_hud() -> void:
	for item in [location,prompt,objective,status,speech,journal]:
		hud.add_child(item)
		item.add_theme_font_override("font",preload("res://volume1/art/chapter-ui.otf"))
		item.add_theme_font_size_override("font_size",19)
		item.add_theme_constant_override("outline_size",2)
		item.add_theme_color_override("font_outline_color",Color("#283631"))
	location.position = Vector2(24,16)
	objective.position = Vector2(24,50)
	status.position = Vector2(24,84)
	journal.position = Vector2(180,130)
	journal.custom_minimum_size = Vector2(920,390)
	journal.hide()
	for label in [location,objective,status,speech,journal,prompt]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#20283cee")
		box.set_corner_radius_all(5)
		box.set_border_width_all(1)
		box.border_color = Color("#baa17c")
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		label.add_theme_stylebox_override("normal",box)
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
	session.geometry = next
	session.residents.routes.clear()
	session.combat.skills.dash_resolver = next.resolve_move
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
	message_time = 0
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
		view.resting = view.selected and session.posture == "sitting"
		view.queue_redraw()

	for id in resident_views:
		var state: Dictionary = session.residents.states[id]
		var view = resident_views[id]
		view.visible = state.map == session.map_id
		view.position = session.point(state.at)
		view.actor.facing = session.point(state.face)
		view.queue_redraw()
	battle_view.queue_redraw()

func resident_near() -> String:
	var best := ""
	var distance := 64.01
	var pos: Vector2 = session.party.actors[session.party.controlled].position
	for id in resident_views:
		var view = resident_views[id]
		if view.visible and pos.distance_to(view.position) < distance and active_map.resolve_move(pos,view.position,false).is_equal_approx(view.position):
			best = id
			distance = pos.distance_to(view.position)
	return best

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
	if changing or guide.visible or journal.visible:
		return
	var party = session.party
	var actor = party.actors[party.controlled]
	if party.input_enabled and not DialogueManager.is_active() and (session.runner.active == "" or session.combat.active) and session.posture == "":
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
	var resident := resident_near()
	var hint := ""
	if session.combat.active:
		hint = "1 攻击　左键 瞄准　Tab 换手　Esc 撤回"
	elif session.posture != "":
		hint = "E  起身"
	elif fixture:
		var kind: String = session.rules.fixtures.get(fixture.caption,"")
		hint = "E  " + fixture.caption
		if kind != "": hint += " · " + session.rules.activities[kind].label
	elif resident != "":
		hint = "E  与%s交谈" % session.rules.npcs[resident].name
	elif npc != "":
		hint = "E  与%s交谈" % party.actors[npc].profile.name
	message_time -= delta
	location.text = "%s　%s   %s" % [session.stamp() + (" · 暂停" if session.clock_paused else ""),session.maps[session.map_id].name,active_map.room_at(actor.position)]
	objective.text = session.objective()
	status.text = "%s　HP %d　MP %s　SP %s" % [actor.profile.name,actor.pools.hp,pool_text(actor,"mp"),pool_text(actor,"sp")]
	prompt.text = (message if message_time > 0 and not session.combat.active else hint) + "　　J 手帐　M 城图　Tab 换人　P 时钟　F5/F9 存读　F1 测试"
	speech.visible = DialogueManager.is_active()
	if speech.visible:
		var current := DialogueManager.get_current_line()
		speech.text = "%s　%s　 [E]" % [current.speaker,current.text]
		for i in DialogueManager.get_current_choices().size():
			speech.text += "　%d %s" % [i+1,DialogueManager.get_current_choices()[i].text]

func pool_text(actor, pool: String) -> String:
	return "∞" if is_inf(actor.available(pool)) else str(int(actor.pools[pool]))

func show_journal() -> void:
	journal_ids = session.quests.keys()
	journal_index = clampi(journal_index,0,maxi(0,journal_ids.size()-1))
	var lines := PackedStringArray(["日常手帐　　　" + session.stamp(),"",session.objective(),""])
	if journal_ids.is_empty(): lines.append("尚未接受委托")
	for i in journal_ids.size():
		var id: String = journal_ids[i]
		var q: Dictionary = session.quests[id]
		var spec: Dictionary = session.rules.quests[id]
		var word: String = {"active":"进行中","completed":"已完成","cancelled":"已取消"}[q.status]
		lines.append(("› " if i == journal_index else "  ") + spec.name + "　" + word)
		if q.status == "active": lines.append("    " + spec.stages[int(q.stage)])
	lines.append("\n↑↓ 选择　C 取消所选委托　J / Esc 返回")
	lines.append("WASD / 方向键 移动　Shift 加速　E 交互　R 轮椅协助")
	journal.text = "\n".join(lines)
	journal.show()

func interact() -> void:
	if session.posture != "":
		session.posture = ""
		return
	var target = active_map.nearest(session.party.actors[session.party.controlled].position)
	if target:
		if target.action == "door":
			traverse(target.detail)
		else:
			var kind: String = session.rules.fixtures.get(target.caption,"")
			if kind != "":
				if not session.dispatch("use",kind): session.runner.start("use_"+kind)
				notify(session.rules.activities[kind].label)
			else:
				notify(target.detail)
		return
	var resident := resident_near()
	if resident != "":
		if not session.dispatch("talk",resident): session.runner.start(session.rules.npcs[resident].event)
		return
	var id := companion_near()
	if id != "" and not session.dispatch("talk",id):
		session.runner.start("world_talk_%s_%s" % [id,session.party.controlled])

func save_world() -> bool:
	var payload: Dictionary = session.save_progress()
	payload.dialogue_flags = payload.world.dialogue_flags.duplicate(true)
	return SaveManager.save_exploration(payload)

func load_world() -> bool:
	var data := SaveManager.load_exploration()
	if not session.valid_world(data.get("world")) or not scenes.has(data.world.map):
		return false
	if not data.get("dialogue_flags",{}) is Dictionary or (data.get("event","") != "" and not session.runner.catalog.has(data.event)):
		return false
	if not session.load_progress(data):
		return false
	if not data.world.has("dialogue_flags"):
		GameState.restore_flags(data.get("dialogue_flags",{}))
	update_views()
	update_camera()
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	if changing or not event is InputEventKey or not event.pressed or event.echo:
		return
	var party = session.party
	if journal.visible:
		match event.keycode:
			KEY_ESCAPE,KEY_J: journal.hide()
			KEY_UP,KEY_DOWN:
				journal_index += 1 if event.keycode == KEY_DOWN else -1
				show_journal()
			KEY_C:
				if not journal_ids.is_empty(): session.update_quest(journal_ids[journal_index],"cancel")
				show_journal()
		return
	if session.runner.active == "" and not guide.visible and event.keycode == KEY_J:
		show_journal()
		return
	if session.runner.active == "" and event.keycode == KEY_M:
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
	if session.combat.active and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var actor = party.actors[session.combat.participant]
		for enemy in session.combat.enemies:
			var slot: int = event.keycode-KEY_1
			if enemy.alive() and slot < actor.skills.size():
				session.combat.cast(actor.skills[slot],enemy.position)
				break
		return
	if session.runner.active != "" and not session.combat.active and event.keycode not in [KEY_F5,KEY_F9]: return
	match event.keycode:
		KEY_P: session.clock_paused = not session.clock_paused
		KEY_F1: get_tree().change_scene_to_file("res://scenes/phase2.tscn")
		KEY_F5: notify("已保存" if save_world() else "保存失败")
		KEY_F9: notify("已读档" if load_world() else "没有可恢复的世界存档")
		KEY_E, KEY_ENTER, KEY_SPACE:
			if session.runner.active == "": interact()
		KEY_TAB:
			var ids: Array = party.actors.keys()
			for i in range(1,ids.size()+1):
				var next: String = ids[(ids.find(party.controlled)+i)%ids.size()]
				if session.combat.active and not session.switch_combatant(next): continue
				if party.select("control",next):
					session.posture = ""
					party.select("camera",next)
					party.select("view",next)
					break
		KEY_R:
			if session.combat.active: return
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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and session.combat.active:
		var actor = session.party.actors[session.combat.participant]
		if not actor.skills.is_empty(): session.combat.cast(actor.skills[0],get_global_mouse_position())
