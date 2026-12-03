extends RefCounted

const NOA: Texture2D = preload("res://assets/characters/noa.webp")
const LIVIA: Texture2D = preload("res://assets/characters/livia.webp")
const NERISYA: Texture2D = preload("res://assets/characters/nerisya.webp")
const PORTRAIT_ATLAS: Texture2D = preload("res://assets/portraits/characters.webp") # legacy archive
const PORTRAITS := {
	"nerisya": preload("res://assets/portraits/nerisya_portrait.webp"),
	"livia": preload("res://assets/portraits/livia_portrait.webp"),
	"noa": preload("res://assets/portraits/noa_portrait.webp"),
}

const NPC_TEXTURES := {
	"npc_guard": preload("res://assets/characters/npc_guard.webp"),
	"npc_noble": preload("res://assets/characters/npc_noble.webp"),
	"npc_cleric": preload("res://assets/characters/npc_cleric.webp"),
	"npc_villager": preload("res://assets/characters/npc_villager.webp"),
}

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


static func npc_texture(character_id: String) -> Texture2D:
	return NPC_TEXTURES.get(character_id, null)


static func portrait_texture(character_id: String) -> Texture2D:
	return PORTRAITS.get(character_id, null)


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
	var npc := npc_texture(character_id)
	if atlas == null and npc != null:
		canvas.draw_texture_rect(npc, destination, false)
		return
	canvas.draw_texture_rect_region(texture, destination, frame_region(direction, frame))


static func draw_bed_head(canvas: CanvasItem, character_id: String, center: Vector2) -> void:
	var texture := texture_for(character_id)
	var source := Rect2(Vector2.ZERO, Vector2(32, 25))
	var destination := Rect2(center + Vector2(-25, -30), Vector2(50, 39))
	canvas.draw_texture_rect_region(texture, destination, source)
