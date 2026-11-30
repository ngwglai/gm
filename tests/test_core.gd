extends Node

var _failed: bool = false


func _ready() -> void:
	call_deferred("_run_tests")


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		push_error("FAIL: " + message)
		_failed = true


func _run_tests() -> void:
	var original_flags: Dictionary = GameState.flags.duplicate(true)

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
	GameState.restore_flags(original_flags)

	if _failed:
		push_error("P0 core tests failed.")
		get_tree().quit(1)
	else:
		print("P0 core tests passed.")
		get_tree().quit(0)
