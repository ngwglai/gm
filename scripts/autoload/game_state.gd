extends Node

signal map_change_requested(map_id: String, spawn_id: String)
signal flag_changed(flag_name: String, value: Variant)

var current_map_id: String = "bedroom"
var flags: Dictionary = {}
var is_paused: bool = false


func set_flag(flag_name: String, value: Variant = true) -> void:
	if flags.get(flag_name) == value:
		return
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)


func get_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return flags.get(flag_name, default_value)


func restore_flags(saved_flags: Dictionary) -> void:
	flags = saved_flags.duplicate(true)


func request_map_change(map_id: String, spawn_id: String = "default") -> void:
	map_change_requested.emit(map_id, spawn_id)
