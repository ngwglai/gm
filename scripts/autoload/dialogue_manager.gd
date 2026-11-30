extends Node

signal dialogue_started(dialogue_id: String)
signal line_changed(line: Dictionary)
signal choices_changed(choices: Array)
signal dialogue_finished

const DIALOGUE_FILE := "res://data/dialogues/dialogues.json"

var _dialogues: Dictionary = {}
var _current_dialogue_id: String = ""
var _lines: Array = []
var _line_index: int = 0
var _current_line: Dictionary = {}
var _current_choices: Array = []
var _active: bool = false
var _waiting_for_choice: bool = false


func _ready() -> void:
	_load_dialogues()


func _load_dialogues() -> void:
	if not FileAccess.file_exists(DIALOGUE_FILE):
		push_error("Dialogue data file is missing: " + DIALOGUE_FILE)
		return

	var file := FileAccess.open(DIALOGUE_FILE, FileAccess.READ)
	if file == null:
		push_error("Could not open dialogue data file.")
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_dialogues = parsed.get("dialogues", {})
	else:
		push_error("Dialogue data must be a JSON object.")


func start_dialogue(dialogue_id: String) -> bool:
	if not _dialogues.has(dialogue_id):
		push_warning("Unknown dialogue id: " + dialogue_id)
		return false

	var dialogue: Dictionary = _dialogues[dialogue_id]
	_lines = dialogue.get("lines", []).duplicate(true)
	if _lines.is_empty():
		push_warning("Dialogue has no lines: " + dialogue_id)
		return false

	_current_dialogue_id = dialogue_id
	_line_index = 0
	_active = true
	_waiting_for_choice = false
	dialogue_started.emit(dialogue_id)
	_show_current_line()
	return true


func is_active() -> bool:
	return _active


func get_current_line() -> Dictionary:
	return _current_line


func get_current_choices() -> Array:
	return _current_choices.duplicate(true)


func advance() -> void:
	if not _active or _waiting_for_choice:
		return
	_line_index += 1
	_show_current_line()


func choose_choice(choice_index: int) -> void:
	if not _active or not _waiting_for_choice:
		return
	if choice_index < 0 or choice_index >= _current_choices.size():
		return

	var choice: Dictionary = _current_choices[choice_index]
	var flag_to_set: String = choice.get("set_flag", "")
	if not flag_to_set.is_empty():
		GameState.set_flag(flag_to_set, choice.get("flag_value", true))

	var next_dialogue: String = choice.get("next_dialogue", "")
	if not next_dialogue.is_empty():
		start_dialogue(next_dialogue)
		return

	if choice.get("end_dialogue", false):
		_finish_dialogue()
		return

	_line_index = int(choice.get("next_line", _line_index + 1))
	_show_current_line()


func cancel() -> void:
	if _active:
		_finish_dialogue()


func _show_current_line() -> void:
	if _line_index >= _lines.size():
		_finish_dialogue()
		return

	_current_line = _lines[_line_index].duplicate(true)
	var flag_to_set: String = _current_line.get("set_flag", "")
	if not flag_to_set.is_empty():
		GameState.set_flag(flag_to_set, _current_line.get("flag_value", true))

	line_changed.emit(_current_line)

	_current_choices = _filter_choices(_current_line.get("choices", []))
	_waiting_for_choice = not _current_choices.is_empty()
	choices_changed.emit(_current_choices)


func _filter_choices(raw_choices: Array) -> Array:
	var available: Array = []
	for choice_variant in raw_choices:
		if not choice_variant is Dictionary:
			continue
		var choice: Dictionary = choice_variant
		var required_flag: String = choice.get("requires_flag", "")
		if not required_flag.is_empty():
			var required_value: Variant = choice.get("requires_value", true)
			if GameState.get_flag(required_flag, false) != required_value:
				continue
		var forbidden_flag: String = choice.get("forbids_flag", "")
		if not forbidden_flag.is_empty() and GameState.get_flag(forbidden_flag, false):
			continue
		available.append(choice)
	return available


func _finish_dialogue() -> void:
	_active = false
	_waiting_for_choice = false
	_current_dialogue_id = ""
	_lines.clear()
	_current_line.clear()
	_current_choices.clear()
	choices_changed.emit([])
	dialogue_finished.emit()
