extends Node2D

const Session = preload("res://systems/session.gd")
const Stage = preload("res://scripts/phase2/stage.gd")
var session: RefCounted
var stage := Stage.new()
var camera := Camera2D.new()
var layer := CanvasLayer.new()
var title := Label.new()
var status := Label.new()
var speech := Button.new()
var menu := PopupMenu.new()
var notice := Label.new()
var keybar := Label.new()
var notice_time := 0.0
var entries: Array = []

func _ready() -> void:
	DisplayServer.window_set_title("GM · 奈莉茜的王宫日常 | 第二阶段测试")
	session = Session.new(DialogueManager)
	add_child(stage)
	stage.connect_session(session)
	camera.position = session.camera
	add_child(camera)
	add_child(layer)
	setup_hud()
	session.runner.finished.connect(_finished)
	refresh()

func setup_hud() -> void:
	var header := ColorRect.new()
	header.color = Color("#151e29")
	header.size = Vector2(1280,91)
	layer.add_child(header)
	add_label(title,Vector2(36,12),24,Color("#f0d5a7"))
	add_label(status,Vector2(36,51),16,Color("#b7c9cf"))
	var button := Button.new()
	button.text = "测试菜单   F1"
	button.position = Vector2(1090,22)
	button.size = Vector2(155,45)
	button.focus_mode = Control.FOCUS_NONE
	layer.add_child(button)
	button.pressed.connect(open_menu)
	layer.add_child(menu)
	entries = session.read_catalog("menu").events
	for id in session.maps:
		entries.append({"name":id + " · " + session.maps[id].name,"map":id})
	entries.append_array(session.read_catalog("menu").legacy)
	entries.append({"name":"回到正式世界 · 宫前广场","world":true})
	for i in entries.size():
		menu.add_item(entries[i].name,i)
	menu.id_pressed.connect(choose)
	add_label(keybar,Vector2(36,635),17,Color("#e5d5bc"))
	add_label(notice,Vector2(36,676),15,Color("#a8bbc4"))
	speech.position = Vector2(220,505)
	speech.size = Vector2(840,100)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size",20)
	speech.focus_mode = Control.FOCUS_NONE
	layer.add_child(speech)
	speech.pressed.connect(advance_dialogue)

func add_label(label: Label, pos: Vector2, size_px: int, color: Color) -> void:
	label.position = pos
	label.add_theme_font_size_override("font_size",size_px)
	label.modulate = color
	layer.add_child(label)

func open_menu() -> void:
	menu.popup_centered(Vector2i(380,0))

func choose(index: int) -> void:
	if session.runner.active != "":
		session.runner.cancel()
	var entry: Dictionary = entries[index]
	if entry.has("world"):
		get_tree().change_scene_to_file("res://world/world.tscn")
	elif entry.has("event"):
		session.runner.start(entry.event)
	elif entry.has("map"):
		session.change_map(entry.map)
	else:
		var tree := get_tree()
		tree.set_meta("test_map",entry.legacy)
		tree.change_scene_to_file("res://scenes/main.tscn")

func _finished(_id: String, outcome: String) -> void:
	if outcome == "error":
		toast("事件错误 · " + session.runner.error)
	elif outcome == "cancelled":
		toast("事件已取消，已恢复开始前的状态")
	else:
		toast("事件完成")

func toast(message: String) -> void:
	notice.text = message
	notice_time = 4

func advance_dialogue() -> void:
	if not session.runner.paused:
		DialogueManager.advance()

func _physics_process(delta: float) -> void:
	if menu.visible:
		return
	if session.party.input_enabled and not session.runner.paused and not DialogueManager.is_active():
		var dx := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var dy := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		var dir := Vector2(dx,dy).normalized()
		if dir != Vector2.ZERO:
			var running := Input.is_key_pressed(KEY_SHIFT)
			session.party.move(session.party.controlled,dir*delta*(235 if running else 155),"run" if running else "default")
	session.tick(delta)
	camera.position = session.camera
	stage.advance(0 if session.runner.paused else delta)
	notice_time -= delta
	refresh()

func refresh() -> void:
	var party = session.party
	var a = party.actors[party.controlled]
	var map: Dictionary = session.maps[session.map_id]
	title.text = "%s   /   %s" % [map.name,session.map_id]
	status.text = "剧情视角  %s      操作  %s      镜头  %s      HP %d     MP %s     SP %s" % [party.actors[party.viewpoint].profile.name,a.profile.name,party.actors[party.camera_target].profile.name if party.camera_target != "" else "定点",a.pools.hp,pool_text(a,"mp"),pool_text(a,"sp")]
	speech.visible = DialogueManager.is_active()
	if speech.visible:
		var line := DialogueManager.get_current_line()
		speech.text = "%s　·　%s\n\n%s" % [line.speaker,"E 继续",line.text]
	if session.combat.active:
		var slots := PackedStringArray()
		for i in a.skills.size():
			var id: String = a.skills[i]
			var cooldown: float = a.cooldowns.get(id,0)
			slots.append("%d  %s%s" % [i+1,session.combat.skills.definitions[id].name,(" (%.1fs)" % cooldown) if cooldown>0 else ""])
		keybar.text = "鼠标瞄准      " + "      ".join(slots)
	else:
		keybar.text = "WASD / 方向键  移动      Shift  跑步      E  互动      F1  选择测试场景或事件"
	if notice_time <= 0:
		notice.text = "演出已暂停 · P 继续" if session.runner.paused else "P  暂停演出      Esc  取消演出      F5 / F9  保存 / 恢复测试进度"

func pool_text(a, pool: String) -> String:
	return "∞" if is_inf(a.available(pool)) else str(int(a.pools[pool]))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F1: open_menu()
		KEY_P:
			if session.runner.active != "":
				session.runner.interrupt(not session.runner.paused)
		KEY_ESCAPE:
			if session.runner.active != "":
				session.runner.cancel()
			else:
				open_menu()
		KEY_E, KEY_SPACE, KEY_ENTER:
			if DialogueManager.is_active():
				advance_dialogue()
			elif session.runner.active == "" and session.party.passenger != "":
				session.runner.start("dismount")
			elif session.runner.active == "" and session.party.controlled == "livia" and session.party.assistance("nerisya","livia"):
				toast("丽薇雅开始推动轮椅")
			elif session.runner.active == "":
				session.runner.start(session.maps[session.map_id].get("interact","encounter"))
		KEY_1, KEY_2, KEY_3, KEY_4:
			var actor = session.party.actors[session.party.controlled]
			var slot: int = event.keycode - KEY_1
			if not session.runner.paused and slot < actor.skills.size():
				session.combat.cast(actor.skills[slot],stage.get_local_mouse_position())
		KEY_F5:
			if SaveManager.save_stage(session.save_progress()):
				toast("测试进度已保存")
		KEY_F9:
			if session.load_progress(SaveManager.load_stage()):
				toast("已恢复测试进度")
		_: return
	get_viewport().set_input_as_handled()
