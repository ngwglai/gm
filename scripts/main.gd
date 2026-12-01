extends Node2D

const MAP_SCENES: Dictionary = {
	"bedroom": preload("res://scenes/maps/bedroom.tscn"),
	"corridor": preload("res://scenes/maps/palace_corridor.tscn"),
	"gallery": preload("res://scenes/maps/collection_gallery.tscn")
}

const MAP_NAMES: Dictionary = {
	"bedroom": "奈莉茜的卧室",
	"corridor": "王宫走廊",
	"gallery": "王宫收藏廊"
}

@onready var map_container: Node2D = $MapContainer
@onready var player: CharacterBody2D = $Player
@onready var game_ui = $GameUI

var _current_map: Node2D
var _autosave_elapsed: float = 0.0
var _game_started: bool = false


func _ready() -> void:
	DisplayServer.window_set_title("GM - 王宫日常")
	GameState.is_paused = false
	GameState.map_change_requested.connect(_on_map_change_requested)
	GameState.flag_changed.connect(_on_flag_changed)
	game_ui.save_slot_requested.connect(_on_save_slot_requested)
	game_ui.load_slot_requested.connect(_on_load_slot_requested)
	game_ui.load_autosave_requested.connect(_on_load_autosave_requested)
	game_ui.resume_requested.connect(_resume_game)
	game_ui.new_game_requested.connect(_on_new_game_requested)
	game_ui.continue_game_requested.connect(_on_continue_game_requested)
	game_ui.title_load_slot_requested.connect(_on_title_load_slot_requested)
	game_ui.return_to_title_requested.connect(_on_return_to_title_requested)

	map_container.visible = false
	player.visible = false
	game_ui.show_title_menu(_has_continue_save())


func _process(delta: float) -> void:
	if not _game_started:
		return
	_autosave_elapsed += delta
	if _autosave_elapsed >= 30.0:
		_autosave_elapsed = 0.0
		_save_autosave()

	if DialogueManager.is_active() or GameState.is_paused:
		game_ui.set_interaction_prompt("")
		return

	var target: Area2D = player.call("get_nearby_interactable") as Area2D
	if target != null and target.has_method("get_prompt_text"):
		game_ui.set_interaction_prompt(target.call("get_prompt_text"))
	else:
		game_ui.set_interaction_prompt("")


func _unhandled_input(event: InputEvent) -> void:
	if not _game_started:
		return
	if event.is_action_pressed("pause"):
		if DialogueManager.is_active():
			DialogueManager.cancel()
		elif GameState.is_paused:
			_resume_game()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_save"):
		if not DialogueManager.is_active() and not GameState.is_paused:
			_on_save_slot_requested(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_load"):
		if not DialogueManager.is_active() and not GameState.is_paused:
			_on_load_slot_requested(1)
		get_viewport().set_input_as_handled()


func _has_continue_save() -> bool:
	if not SaveManager.load_autosave().is_empty():
		return true
	for slot in range(1, 4):
		if SaveManager.has_slot(slot):
			return true
	return false


func _on_new_game_requested() -> void:
	DialogueManager.cancel()
	GameState.restore_flags({})
	GameState.is_paused = false
	_game_started = true
	map_container.visible = true
	player.visible = true
	_change_map("bedroom", "player_start", false)
	game_ui.hide_title_menu()
	game_ui.hide_pause_menu()
	game_ui.show_toast("《今天也要乖乖躺着》")
	_save_autosave()


func _on_continue_game_requested() -> void:
	var data := SaveManager.load_autosave()
	if data.is_empty():
		for slot in range(1, 4):
			data = SaveManager.load_slot(slot)
			if not data.is_empty():
				break
	if data.is_empty():
		game_ui.show_toast("没有可继续的存档")
		game_ui.show_title_menu(false)
		return
	_restore_save_data(data)
	game_ui.hide_title_menu()
	game_ui.show_toast("已继续上次的游戏")


func _on_title_load_slot_requested(slot: int) -> void:
	var data := SaveManager.load_autosave() if slot == 0 else SaveManager.load_slot(slot)
	if data.is_empty():
		game_ui.show_toast("这个存档为空")
		game_ui.show_title_menu(_has_continue_save())
		return
	_restore_save_data(data)
	game_ui.hide_title_menu()
	game_ui.show_toast("已读取游戏进度")


func _on_return_to_title_requested() -> void:
	_save_autosave()
	DialogueManager.cancel()
	GameState.is_paused = false
	_game_started = false
	map_container.visible = false
	player.visible = false
	game_ui.hide_pause_menu()
	game_ui.show_title_menu(_has_continue_save())


func _on_map_change_requested(map_id: String, spawn_id: String) -> void:
	_change_map(map_id, spawn_id, true)


func _change_map(map_id: String, spawn_id: String, write_autosave: bool = true) -> void:
	if not MAP_SCENES.has(map_id):
		push_warning("Unknown map id: " + map_id)
		game_ui.show_toast("地图暂不可用")
		return

	if _current_map != null:
		map_container.remove_child(_current_map)
		_current_map.queue_free()

	_current_map = MAP_SCENES[map_id].instantiate() as Node2D
	map_container.add_child(_current_map)
	GameState.current_map_id = map_id

	var spawn_node = _current_map.get_node_or_null("Spawns/" + spawn_id)
	if spawn_node == null:
		var spawn_container = _current_map.get_node_or_null("Spawns")
		if spawn_container != null and spawn_container.get_child_count() > 0:
			spawn_node = spawn_container.get_child(0)

	if spawn_node is Node2D:
		player.global_position = spawn_node.global_position
	else:
		player.global_position = Vector2(640, 555)

	player.velocity = Vector2.ZERO
	game_ui.show_toast("地点：%s" % MAP_NAMES.get(map_id, map_id))
	if write_autosave:
		_save_autosave()


func _capture_save_data() -> Dictionary:
	return {
		"map_id": GameState.current_map_id,
		"character_id": "noa",
		"player_position": [player.global_position.x, player.global_position.y],
		"flags": GameState.flags.duplicate(true)
	}


func _save_autosave() -> void:
	if player == null or _current_map == null:
		return
	SaveManager.save_autosave(_capture_save_data())


func _on_save_slot_requested(slot: int) -> void:
	if SaveManager.save_slot(slot, _capture_save_data()):
		game_ui.show_toast("已保存到存档 %d" % slot)
	else:
		game_ui.show_toast("存档失败，请检查存储空间")
	game_ui.refresh_save_slots()


func _on_load_slot_requested(slot: int) -> void:
	var data := SaveManager.load_slot(slot)
	if data.is_empty():
		game_ui.show_toast("存档 %d 为空" % slot)
		return
	_restore_save_data(data)
	game_ui.show_toast("已读取存档 %d" % slot)


func _on_load_autosave_requested() -> void:
	var data := SaveManager.load_autosave()
	if data.is_empty():
		game_ui.show_toast("没有可读取的自动存档")
		return
	_restore_save_data(data)
	game_ui.show_toast("已读取自动存档")


func _restore_save_data(data: Dictionary) -> void:
	_game_started = true
	map_container.visible = true
	player.visible = true
	GameState.restore_flags(data.get("flags", {}))
	game_ui.refresh_objective()
	var map_id: String = str(data.get("map_id", "bedroom"))
	if not MAP_SCENES.has(map_id):
		map_id = "bedroom"

	_change_map(map_id, "player_start", false)
	var saved_position: Variant = data.get("player_position", [])
	if saved_position is Array and saved_position.size() >= 2:
		var restored := Vector2(float(saved_position[0]), float(saved_position[1]))
		if restored.is_finite() and Rect2(50, 100, 1180, 540).has_point(restored):
			player.global_position = restored

	player.velocity = Vector2.ZERO
	GameState.is_paused = false
	game_ui.hide_pause_menu()
	game_ui.refresh_save_slots()


func _open_pause_menu() -> void:
	GameState.is_paused = true
	game_ui.show_pause_menu()


func _resume_game() -> void:
	GameState.is_paused = false
	game_ui.hide_pause_menu()


func _on_flag_changed(flag_name: String, _value: Variant) -> void:
	if flag_name == "water_brought" or flag_name == "story_complete":
		_save_autosave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_autosave()
