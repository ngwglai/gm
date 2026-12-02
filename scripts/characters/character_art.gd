extends RefCounted

const NOA = preload("res://assets/characters/noa.svg")
const LIVIA = preload("res://assets/characters/livia.svg")
const NERISYA = preload("res://assets/characters/nerisya.svg")

static func texture_for(character_id: String) -> Texture2D:
	match character_id:
		"livia": return LIVIA
		"nerisya": return NERISYA
		_: return NOA

static func frame_region(direction: Vector2, frame: int) -> Rect2:
	var row := 0
	if absf(direction.x) > absf(direction.y):
		row = 1 if direction.x < 0 else 2
	elif direction.y < 0:
		row = 3
	return Rect2(clampi(frame, 0, 2) * 96, row * 112, 96, 112)

static func draw_character(canvas: CanvasItem, character_id: String, center: Vector2, direction: Vector2, frame: int = 0, atlas: Texture2D = null) -> void:
	var texture := atlas if atlas != null else texture_for(character_id)
	canvas.draw_texture_rect_region(texture, Rect2(center + Vector2(-31, -48), Vector2(62, 72)), frame_region(direction, frame))
