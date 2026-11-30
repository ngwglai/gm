extends Node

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
	if _failed:
		push_error("P0 core tests failed.")
		get_tree().quit(1)
	else:
		print("P0 core tests passed.")
		get_tree().quit(0)
