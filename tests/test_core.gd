extends Node

const CharacterArt = preload("res://scripts/characters/character_art.gd")

var _failed: bool = false
var _map_change_requests: Array = []


func _ready() -> void:
	call_deferred("_run_tests")


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		push_error("FAIL: " + message)
		_failed = true


func _capture_map_change(map_id: String, spawn_id: String) -> void:
	_map_change_requests.append([map_id, spawn_id])


func _run_tests() -> void:
	var original_flags: Dictionary = GameState.flags.duplicate(true)
	SaveManager.set_storage_directory_override("user://p0_test_saves")

	# Exercise real map nodes and the player's Area2D interaction detector.
	var bedroom: Node2D = load("res://scenes/maps/bedroom.tscn").instantiate() as Node2D
	add_child(bedroom)
	var player: CharacterBody2D = load("res://scenes/characters/player.tscn").instantiate() as CharacterBody2D
	player.position = Vector2(555, 420)
	add_child(player)
	await get_tree().physics_frame
	await get_tree().physics_frame

	_check(bedroom.get_node_or_null("Spawns/player_start") != null, "bedroom spawn point")
	_check(bedroom.get_node_or_null("丽薇雅") != null, "bedroom caretaker interactable")
	_check(bedroom.get_node_or_null("奈莉茜") != null, "bedroom patient interactable")
	var nearby: Area2D = player.call("get_nearby_interactable") as Area2D
	_check(nearby != null and nearby.name == "丽薇雅", "player detects nearest NPC")

	var corridor: Node2D = load("res://scenes/maps/palace_corridor.tscn").instantiate() as Node2D
	add_child(corridor)
	_check(corridor.get_node_or_null("Spawns/from_bedroom") != null, "corridor bedroom entrance spawn")
	_check(corridor.get_node_or_null("Spawns/from_gallery") != null, "corridor gallery entrance spawn")

	var gallery: Node2D = load("res://scenes/maps/collection_gallery.tscn").instantiate() as Node2D
	add_child(gallery)
	_check(gallery.get_node_or_null("Spawns/from_corridor") != null, "gallery corridor entrance spawn")

	GameState.map_change_requested.connect(_capture_map_change)
	var bedroom_door: Area2D = bedroom.get_node("卧室门") as Area2D
	bedroom_door.call("interact")
	_check(_map_change_requests.size() == 1, "door emits map transition request")
	_check(_map_change_requests[0][0] == "corridor", "door targets connected corridor")
	GameState.map_change_requested.disconnect(_capture_map_change)

	# Exercise the real main-scene map controller and save restoration.
	bedroom.queue_free()
	player.queue_free()
	corridor.queue_free()
	gallery.queue_free()
	await get_tree().process_frame

	var main_game: Node2D = load("res://scenes/main.tscn").instantiate() as Node2D
	add_child(main_game)
	await get_tree().physics_frame
	var main_ui = main_game.get_node("GameUI")
	_check(not main_game.get("_game_started"), "game opens at title screen instead of entering gameplay")
	_check(main_ui.call("is_title_menu_open"), "title menu is visible on startup")
	main_game.call("_on_new_game_requested")
	await get_tree().process_frame
	_check(main_game.get("_game_started"), "new game enters gameplay")
	_check(GameState.current_map_id == "bedroom", "new game starts in the bedroom")
	var main_player: CharacterBody2D = main_game.get_node("Player") as CharacterBody2D
	var map_container: Node2D = main_game.get_node("MapContainer") as Node2D
	var active_map: Node2D = map_container.get_child(0) as Node2D
	(active_map.get_node("卧室门") as Area2D).call("interact")
	await get_tree().process_frame
	_check(GameState.current_map_id == "corridor", "main scene changes from bedroom to corridor")
	_check(main_player.position.is_equal_approx(Vector2(640, 580)), "corridor transition uses correct spawn")
	active_map = map_container.get_child(0) as Node2D
	(active_map.get_node("内庭方向") as Area2D).call("interact")
	await get_tree().process_frame
	_check(GameState.current_map_id == "gallery", "corridor connects to gallery")
	_check(main_player.position.is_equal_approx(Vector2(640, 600)), "gallery transition uses correct spawn")
	active_map = map_container.get_child(0) as Node2D
	(active_map.get_node("回廊门") as Area2D).call("interact")
	await get_tree().process_frame
	_check(GameState.current_map_id == "corridor", "gallery returns to corridor")

	main_player.global_position = Vector2(333, 444)
	GameState.set_flag("main_test_flag", true)
	main_game.call("_on_save_slot_requested", 2)
	main_player.global_position = Vector2(100, 100)
	GameState.set_flag("main_test_flag", false)
	main_game.call("_on_load_slot_requested", 2)
	_check(main_player.global_position.is_equal_approx(Vector2(333, 444)), "main scene restores saved player position")
	_check(GameState.get_flag("main_test_flag", false), "main scene restores story flags")
	main_game.call("_on_return_to_title_requested")
	await get_tree().process_frame
	_check(not main_game.get("_game_started"), "return-to-title suspends gameplay")
	_check(main_ui.call("is_title_menu_open"), "return-to-title shows title menu")
	main_game.call("_on_title_load_slot_requested", 2)
	await get_tree().process_frame
	_check(main_game.get("_game_started"), "title menu can load a manual save")
	_check(main_player.global_position.is_equal_approx(Vector2(333, 444)), "title menu load restores saved position")
	SaveManager.delete_slot(2)
	main_game.queue_free()
	await get_tree().process_frame

	_check(ResourceLoader.exists("res://assets/portraits/characters.webp"), "Image2.6 portrait atlas imported")
	for character_id in ["noa", "livia", "nerisya"]:
		var sprite: Texture2D = CharacterArt.texture_for(character_id)
		_check(sprite.get_width() == 64 and sprite.get_height() == 72, "%s Image2.6 sprite atlas imported" % character_id)
		var portrait: Texture2D = CharacterArt.portrait_texture(character_id)
		_check(portrait != null and portrait.get_width() == 96 and portrait.get_height() == 96, "%s Image2.6 portrait crop imported" % character_id)
	_check(CharacterArt.portrait_texture("narrator") == null, "narrator keeps portrait-free dialogue")
	_check(CharacterArt.frame_region(Vector2.DOWN) == Rect2(0, 0, 32, 36), "front sprite region")
	_check(CharacterArt.frame_region(Vector2.LEFT) == Rect2(32, 0, 32, 36), "left profile sprite region")
	_check(CharacterArt.frame_region(Vector2.RIGHT) == Rect2(0, 36, 32, 36), "right profile sprite region")
	_check(CharacterArt.frame_region(Vector2.UP) == Rect2(32, 36, 32, 36), "back sprite region")

	# Manual and automatic save serialization.
	var test_payload := {
		"map_id": "bedroom",
		"player_position": [123.0, 456.0],
		"flags": {"test_flag": true}
	}
	_check(SaveManager.save_slot(3, test_payload), "save slot 3")
	var loaded: Dictionary = SaveManager.load_slot(3)
	_check(loaded.get("map_id", "") == "bedroom", "load map id")
	var saved_position: Array = loaded.get("player_position", [])
	_check(saved_position.size() >= 2 and is_equal_approx(float(saved_position[0]), 123.0), "load player position")
	_check(SaveManager.delete_slot(3), "remove test save")
	_check(SaveManager.save_autosave(test_payload), "write autosave")
	_check(SaveManager.load_autosave().get("flags", {}).get("test_flag", false), "read autosave story flags")

	# Dialogue progression, branching and event flags.
	_check(DialogueManager.start_dialogue("livia_intro"), "start data-driven dialogue")
	_check(DialogueManager.is_active(), "dialogue active state")
	_check(DialogueManager.get_current_line().get("speaker", "") == "丽薇雅", "dialogue speaker")
	DialogueManager.advance()
	DialogueManager.advance()
	_check(DialogueManager.get_current_choices().size() == 3, "dialogue choices")
	DialogueManager.choose_choice(0)
	_check(GameState.get_flag("promised_water", false), "choice sets story flag")
	_check(DialogueManager.get_current_line().get("text", "").contains("杯子"), "choice branches to next dialogue")
	DialogueManager.cancel()

	# Recreate the bedroom after the main-scene integration test freed its map.
	bedroom = load("res://scenes/maps/bedroom.tscn").instantiate() as Node2D
	add_child(bedroom)
	await get_tree().process_frame
	var water_cup: Area2D = bedroom.get_node("温水杯") as Area2D
	water_cup.call("interact")
	_check(GameState.get_flag("water_brought", false), "care interaction sets water flag")
	DialogueManager.cancel()
	var livia: Area2D = bedroom.get_node("丽薇雅") as Area2D
	livia.call("interact")
	_check(DialogueManager.get_current_line().get("text", "").contains("已经把水递给她"), "NPC dialogue changes after story flag")
	DialogueManager.cancel()

	_check(DialogueManager.start_dialogue("livia_after_water"), "start conditional dialogue")
	DialogueManager.advance()
	_check(DialogueManager.get_current_choices().size() == 3, "flag-gated choice is available after water delivery")
	GameState.set_flag("story_complete", true)
	DialogueManager.start_dialogue("livia_after_water")
	DialogueManager.advance()
	_check(DialogueManager.get_current_choices().size() == 2, "completed story hides the conditional corridor choice")
	DialogueManager.cancel()

	GameState.restore_flags(original_flags)
	SaveManager.delete_slot(2)
	SaveManager.delete_slot(3)
	SaveManager.delete_autosave()
	SaveManager.reset_storage_directory_override()
	if _failed:
		push_error("P0 core tests failed.")
		get_tree().quit(1)
	else:
		print("P0 core tests passed.")
		get_tree().quit(0)
