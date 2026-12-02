extends RefCounted

const NOA: Texture2D = preload("res://assets/characters/noa.webp")
const LIVIA: Texture2D = preload("res://assets/characters/livia.webp")
const NERISYA: Texture2D = preload("res://assets/characters/nerisya.webp")
const PORTRAIT_ATLAS: Texture2D = preload("res://assets/portraits/characters.webp")

const CELL_SIZE := Vector2(32, 36)
const PORTRAIT_SIZE := Vector2(96, 96)


static func texture_for(character_id: String) -> Texture2D:
	match character_id:
		"livia":
			return LIVIA
		"nerisya":
			return NERISYA
		_:
			return NOA


static func portrait_texture(character_id: String) -> Texture2D:
	var column := -1
	match character_id:
		"noa":
			column = 0
		"livia":
			column = 1
		"nerisya":
			column = 2
	if column < 0:
		return null
	var portrait := AtlasTexture.new()
	portrait.atlas = PORTRAIT_ATLAS
	portrait.region = Rect2(Vector2(column * PORTRAIT_SIZE.x, 0), PORTRAIT_SIZE)
	return portrait


static func frame_region(direction: Vector2, _frame: int = 0) -> Rect2:
	var facing := direction.normalized()
	if facing.is_zero_approx():
		facing = Vector2.DOWN
	# Image2.6 2x2 atlas: front, left profile, right profile, back.
	if absf(facing.x) > absf(facing.y):
		if facing.x < 0.0:
			return Rect2(Vector2(CELL_SIZE.x, 0), CELL_SIZE)
		return Rect2(Vector2(0, CELL_SIZE.y), CELL_SIZE)
	if facing.y < 0.0:
		return Rect2(CELL_SIZE, CELL_SIZE)
	return Rect2(Vector2.ZERO, CELL_SIZE)


# The optional atlas argument preserves the Phase 2 Stage renderer contract.
static func draw_character(canvas: CanvasItem, character_id: String, center: Vector2, direction: Vector2, frame: int = 0, atlas: Texture2D = null) -> void:
	var texture := atlas if atlas != null else texture_for(character_id)
	var bob := -1.5 if frame == 1 else (1.0 if frame == 2 else 0.0)
	var destination := Rect2(center + Vector2(-31, -48 + bob), Vector2(62, 72))
	canvas.draw_texture_rect_region(texture, destination, frame_region(direction, frame))


static func draw_bed_head(canvas: CanvasItem, character_id: String, center: Vector2) -> void:
	var texture := texture_for(character_id)
	var source := Rect2(Vector2.ZERO, Vector2(32, 25))
	var destination := Rect2(center + Vector2(-25, -30), Vector2(50, 39))
	canvas.draw_texture_rect_region(texture, destination, source)
