extends CharacterBody2D

const CharacterArt = preload("res://scripts/characters/character_art.gd")
@export var character_id: String = "noa"

@export_range(60.0, 420.0, 1.0) var move_speed: float = 220.0

var facing_direction: Vector2 = Vector2.DOWN
var _walk_phase: float = 0.0
var _is_moving: bool = false

@onready var _interaction_area: Area2D = $InteractionArea


func _ready() -> void:
	_register_input_actions()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if DialogueManager.is_active() or GameState.is_paused:
		velocity = Vector2.ZERO
		_is_moving = false
		move_and_slide()
		queue_redraw()
		return

	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	_is_moving = not direction.is_zero_approx()
	if _is_moving:
		velocity = direction * move_speed
		facing_direction = direction.normalized()
		_walk_phase += delta * 12.0
	else:
		velocity = Vector2.ZERO
		_walk_phase = 0.0

	move_and_slide()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_paused or event.is_echo():
		return

	if DialogueManager.is_active():
		var choices: Array = DialogueManager.get_current_choices()
		if not choices.is_empty():
			for index in range(mini(choices.size(), 3)):
				if event.is_action_pressed("dialogue_choice_%d" % (index + 1)):
					DialogueManager.choose_choice(index)
					get_viewport().set_input_as_handled()
					return
			if event.is_action_pressed("interact"):
				get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("interact"):
			DialogueManager.advance()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact"):
		var target := get_nearby_interactable()
		if target != null:
			target.call("interact")
		get_viewport().set_input_as_handled()


func get_nearby_interactable() -> Area2D:
	var nearest: Area2D = null
	var nearest_distance := INF
	for area in _interaction_area.get_overlapping_areas():
		if not area.has_method("interact"):
			continue
		var distance := global_position.distance_to(area.global_position)
		if distance < nearest_distance:
			nearest = area
			nearest_distance = distance
	return nearest


func _register_input_actions() -> void:
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("interact", [KEY_E, KEY_ENTER, KEY_SPACE])
	_add_key_action("pause", [KEY_ESCAPE])
	_add_key_action("quick_save", [KEY_F5])
	_add_key_action("quick_load", [KEY_F9])
	_add_key_action("dialogue_choice_1", [KEY_1])
	_add_key_action("dialogue_choice_2", [KEY_2])
	_add_key_action("dialogue_choice_3", [KEY_3])


func _add_key_action(action_name: String, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)

	for keycode in keycodes:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = keycode
		if not InputMap.action_has_event(action_name, key_event):
			InputMap.action_add_event(action_name, key_event)


func _draw() -> void:
	var frame := 0
	if _is_moving:
		frame = [0, 1, 0, 2][int(_walk_phase / 2.0) % 4]
	CharacterArt.draw_character(self, character_id, Vector2.ZERO, facing_direction, frame)
