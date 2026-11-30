extends SceneTree


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var original_flags: Dictionary = GameState.flags.duplicate(true)

	var test_payload := {
		"map_id": "bedroom",
		"player_position": [123.0, 456.0],
		"flags": {"test_flag": true}
	}
	assert(SaveManager.save_slot(3, test_payload), "Save slot 3 should succeed.")
	var loaded: Dictionary = SaveManager.load_slot(3)
	assert(loaded.get("map_id", "") == "bedroom", "Loaded save should preserve map id.")
	assert(loaded.get("player_position", [])[0] == 123.0, "Loaded save should preserve player position.")
	assert(SaveManager.delete_slot(3), "Test save should be removable.")

	assert(DialogueManager.start_dialogue("livia_intro"), "Intro dialogue should exist.")
	assert(DialogueManager.is_active(), "Dialogue should become active.")
	assert(DialogueManager.get_current_line().get("speaker", "") == "丽薇雅", "First line speaker should be Livia.")

	DialogueManager.advance()
	DialogueManager.advance()
	var choices: Array = DialogueManager.get_current_choices()
	assert(choices.size() == 3, "Intro dialogue should expose three choices.")
	DialogueManager.choose_choice(0)
	assert(GameState.get_flag("promised_water", false), "Choosing the first option should set its story flag.")
	assert(DialogueManager.get_current_line().get("text", "").contains("杯子"), "Choice should branch to the thank-you dialogue.")

	DialogueManager.cancel()
	GameState.restore_flags(original_flags)

	print("P0 core tests passed.")
	quit(0)
