extends Node

const SAVE_DIRECTORY := "user://saves"
const SAVE_VERSION := 1
const FIRST_SLOT := 1
const LAST_SLOT := 3

var _storage_directory_override: String = ""


func set_storage_directory_override(path: String) -> void:
	_storage_directory_override = path


func reset_storage_directory_override() -> void:
	_storage_directory_override = ""


func save_slot(slot: int, payload: Dictionary) -> bool:
	if slot < FIRST_SLOT or slot > LAST_SLOT:
		return false
	return _write_save(_slot_path(slot), payload)


func load_slot(slot: int) -> Dictionary:
	if slot < FIRST_SLOT or slot > LAST_SLOT:
		return {}
	return _read_save(_slot_path(slot))


func save_autosave(payload: Dictionary) -> bool:
	return _write_save(_autosave_path(), payload)


func load_autosave() -> Dictionary:
	return _read_save(_autosave_path())


func has_slot(slot: int) -> bool:
	return not load_slot(slot).is_empty()


func delete_slot(slot: int) -> bool:
	if slot < FIRST_SLOT or slot > LAST_SLOT:
		return false
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


func get_slot_summary(slot: int) -> Dictionary:
	return _summarize(load_slot(slot))


func get_autosave_summary() -> Dictionary:
	return _summarize(load_autosave())


func delete_autosave() -> bool:
	var path := _autosave_path()
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


func _write_save(path: String, payload: Dictionary) -> bool:
	var absolute_directory := ProjectSettings.globalize_path(_storage_directory())
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		push_error("Could not create save directory. Error: %s" % directory_error)
		return false

	var data := payload.duplicate(true)
	data["save_version"] = SAVE_VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write save file. Error: %s" % FileAccess.get_open_error())
		return false

	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Could not read save file: " + path)
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		push_warning("Save file is invalid: " + path)
		return {}
	if int(parsed.get("save_version", 0)) > SAVE_VERSION:
		push_warning("Save file was created by a newer game version.")
		return {}
	return parsed


func _summarize(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {
			"has_save": false,
			"saved_at": "",
			"map_id": ""
		}
	return {
		"has_save": true,
		"saved_at": str(data.get("saved_at", "未知时间")),
		"map_id": str(data.get("map_id", "未知地点"))
	}


func _slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [_storage_directory(), slot]


func _autosave_path() -> String:
	return _storage_directory() + "/autosave.json"


func _storage_directory() -> String:
	return _storage_directory_override if not _storage_directory_override.is_empty() else SAVE_DIRECTORY


func save_stage(payload: Dictionary) -> bool:
	return _write_save(_storage_directory() + "/phase2.json",payload)


func load_stage() -> Dictionary:
	return _read_save(_storage_directory() + "/phase2.json")

func save_exploration(payload: Dictionary) -> bool:
	return _write_save(_storage_directory() + "/exploration.json",payload)

func load_exploration() -> Dictionary:
	return _read_save(_storage_directory() + "/exploration.json")

# Replace the chapter checkpoint only after writing and flushing the new one.
func save_volume1(payload: Dictionary) -> bool:
	var path := _storage_directory() + "/volume1_e2.json"
	if not _write_save(path + ".tmp",payload):
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"),ProjectSettings.globalize_path(path)) == OK

func load_volume1() -> Dictionary:
	return _read_save(_storage_directory() + "/volume1_e2.json")
