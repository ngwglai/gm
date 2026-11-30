extends CharacterBody2D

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
	if GameState.is_paused:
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
				DialogueManager.choose_choice(0)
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
	var bob := sin(_walk_phase) * 1.4 if _is_moving else 0.0
	var step := sin(_walk_phase) * 2.2 if _is_moving else 0.0
	var head_center := Vector2(0, -12 + bob)

	# Soft ground shadow.
	draw_circle(Vector2(0, 20), 10.0, Color(0.22, 0.19, 0.24, 0.2))

	# Feet and legs.
	draw_line(
		Vector2(-4, 11 + bob),
		Vector2(-4 + step, 19 + bob),
		Color("#6b5268"),
		5.0
	)
	draw_line(
		Vector2(4, 11 + bob),
		Vector2(4 - step, 19 + bob),
		Color("#6b5268"),
		5.0
	)
	draw_circle(Vector2(-4 + step, 19 + bob), 3.2, Color("#f0d8cf"))
	draw_circle(Vector2(4 - step, 19 + bob), 3.2, Color("#f0d8cf"))

	# Simple dress silhouette.
	var dress := PackedVector2Array([
		Vector2(-7, -2 + bob),
		Vector2(7, -2 + bob),
		Vector2(11, 13 + bob),
		Vector2(-11, 13 + bob)
	])
	draw_colored_polygon(dress, Color("#a98bc1"))
	draw_line(Vector2(-7, 1 + bob), Vector2(-11, 8 + bob), Color("#f0d8cf"), 4.0)
	draw_line(Vector2(7, 1 + bob), Vector2(11, 8 + bob), Color("#f0d8cf"), 4.0)
	draw_line(Vector2(-7, 12 + bob), Vector2(7, 12 + bob), Color("#e8cfe9"), 2.0)

	# Hair is drawn first so the face sits on top.
	draw_circle(head_center, 10.8, Color("#59445f"))

	if facing_direction.y < -0.45:
		var back_hair := PackedVector2Array([
			Vector2(-8, -15 + bob),
			Vector2(8, -15 + bob),
			Vector2(9, 1 + bob),
			Vector2(5, 5 + bob),
			Vector2(-5, 5 + bob),
			Vector2(-9, 1 + bob)
		])
		draw_colored_polygon(back_hair, Color("#59445f"))
		draw_circle(Vector2(0, -21 + bob), 3.0, Color("#e7c1d7"))
	else:
		var face_offset := Vector2.ZERO
		if absf(facing_direction.x) > 0.45:
			face_offset.x = signf(facing_direction.x) * 2.0

		draw_circle(head_center + face_offset, 8.2, Color("#f3d4c3"))

		if facing_direction.y > 0.45:
			var fringe := PackedVector2Array([
				Vector2(-9, -15 + bob),
				Vector2(-5, -21 + bob),
				Vector2(-1, -18 + bob),
				Vector2(3, -21 + bob),
				Vector2(9, -15 + bob),
				Vector2(6, -11 + bob),
				Vector2(2, -14 + bob),
				Vector2(-2, -11 + bob),
				Vector2(-6, -14 + bob)
			])
			draw_colored_polygon(fringe, Color("#59445f"))
			draw_circle(Vector2(-3, -10 + bob), 1.0, Color("#493c4b"))
			draw_circle(Vector2(3, -10 + bob), 1.0, Color("#493c4b"))
		else:
			var eye_x := 3.0 * signf(facing_direction.x)
			draw_circle(Vector2(eye_x, -11 + bob), 1.0, Color("#493c4b"))
			draw_circle(Vector2(-eye_x * 0.25, -20 + bob), 2.4, Color("#e7c1d7"))
