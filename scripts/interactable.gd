extends Area2D

@export var interaction_name: String = "物品"
@export var prompt_text: String = "调查"
@export var dialogue_id: String = ""
@export var alternate_dialogue_flag: String = ""
@export var alternate_dialogue_id: String = ""
@export var repeat_dialogue_id: String = ""
@export var set_flag_on_interact: String = ""
@export var target_map_id: String = ""
@export var target_spawn_id: String = "default"


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("interactables")


func get_prompt_text() -> String:
	return "[E] %s：%s" % [prompt_text, interaction_name]


func interact() -> void:
	if not target_map_id.is_empty():
		GameState.request_map_change(target_map_id, target_spawn_id)
		return

	var selected_dialogue := dialogue_id
	if not alternate_dialogue_flag.is_empty() and GameState.get_flag(alternate_dialogue_flag, false):
		if not alternate_dialogue_id.is_empty():
			selected_dialogue = alternate_dialogue_id
	elif not set_flag_on_interact.is_empty() and GameState.get_flag(set_flag_on_interact, false):
		if not repeat_dialogue_id.is_empty():
			selected_dialogue = repeat_dialogue_id

	if not set_flag_on_interact.is_empty():
		GameState.set_flag(set_flag_on_interact, true)

	if not selected_dialogue.is_empty():
		DialogueManager.start_dialogue(selected_dialogue)
