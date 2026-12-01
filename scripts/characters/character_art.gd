extends RefCounted

const NOA: Texture2D = preload("res://assets/characters/noa.webp")
const LIVIA: Texture2D = preload("res://assets/characters/livia.webp")
const NERISYA: Texture2D = preload("res://assets/characters/nerisya.webp")


static func texture_for(character_id: String) -> Texture2D:
	match character_id:
		"livia":
			return LIVIA
		"nerisya":
			return NERISYA
		_:
			return NOA


static func frame_region(direction: Vector2, _frame: int) -> Rect2:
	# ImageGen atlas: front view in the upper half, back view in the lower half.
	var row := 1 if direction.y < -0.35 else 0
	return Rect2(0, row * 72, 64, 72)


static func draw_character(canvas: CanvasItem, character_id: String, center: Vector2, direction: Vector2, frame: int = 0) -> void:
	var texture := texture_for(character_id)
	var region := frame_region(direction, frame)
	var bob := -1.0 if frame == 1 else 0.0
	var destination := Rect2(center + Vector2(-31, -48 + bob), Vector2(62, 72))

	# The generated sheet contains front/back poses. Mirror the front pose when walking left.
	if direction.x < -0.35 and absf(direction.x) > absf(direction.y):
		canvas.draw_set_transform(center, 0.0, Vector2(-1.0, 1.0))
		destination.position = Vector2(-31, -48 + bob)
		canvas.draw_texture_rect_region(texture, destination, region)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect_region(texture, destination, region)
