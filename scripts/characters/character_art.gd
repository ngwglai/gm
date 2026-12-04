extends RefCounted

const CELL_SIZE := Vector2(192, 224)
const WALK := {
	"nerisya": preload("res://assets/characters/nerisya.webp"),
	"livia": preload("res://assets/characters/livia.webp"),
	"noa": preload("res://assets/characters/noa.webp"),
	"queen": preload("res://assets/characters/queen.webp"),
}
const NPC := {
	"roland": preload("res://assets/illustrated/roland.webp"),
	"marco": preload("res://assets/illustrated/marco.webp"),
	"gareth": preload("res://assets/illustrated/gareth.webp"),
	"ailin": preload("res://assets/illustrated/ailin.webp"),
	"guard": preload("res://assets/illustrated/guard.webp"),
	"marshal": preload("res://assets/illustrated/marshal.webp"),
	"water": preload("res://assets/illustrated/water.webp"),
	"linen": preload("res://assets/illustrated/linen.webp"),
	"cook": preload("res://assets/illustrated/cook.webp"),
	"guest": preload("res://assets/illustrated/guest.webp"),
	"visitor": preload("res://assets/illustrated/visitor.webp"),
	"clerk": preload("res://assets/illustrated/clerk.webp"),
	"caretaker": preload("res://assets/illustrated/caretaker.webp"),
	"courier": preload("res://assets/illustrated/courier.webp"),
	"merchant": preload("res://assets/illustrated/merchant.webp"),
	"stranger": preload("res://assets/illustrated/stranger.webp"),
	"orphan": preload("res://assets/illustrated/orphan.webp"),
	"dog": preload("res://assets/illustrated/dog.webp"),
}
const STANDING := {
	"nerisya_shy": preload("res://assets/illustrated/nerisya_shy_stand.webp"),
	"noa_confused": preload("res://assets/illustrated/noa_confused_stand.webp"),
	"ailin_relief": preload("res://assets/illustrated/ailin_relief_stand.webp"),
	"marco_stern": preload("res://assets/illustrated/marco_stern_stand.webp"),
	"gareth_respect": preload("res://assets/illustrated/gareth_respect_stand.webp"),
	"roland_worried": preload("res://assets/illustrated/roland_worried_stand.webp"),

	"nerisya": preload("res://assets/illustrated/nerisya_stand.webp"),
	"livia": preload("res://assets/illustrated/livia_stand.webp"),
	"noa": preload("res://assets/illustrated/noa_stand.webp"),
	"queen": preload("res://assets/illustrated/queen_stand.webp"),
	"roland": preload("res://assets/illustrated/roland_stand.webp"),
	"marco": preload("res://assets/illustrated/marco_stand.webp"),
	"gareth": preload("res://assets/illustrated/gareth_stand.webp"),
	"ailin": preload("res://assets/illustrated/ailin_stand.webp"),
	"nerisya_sad": preload("res://assets/illustrated/nerisya_sad_stand.webp"),
	"livia_smile": preload("res://assets/illustrated/livia_smile_stand.webp"),
	"noa_smile": preload("res://assets/illustrated/noa_smile_stand.webp"),
}
const FACES := {
	"nerisya": preload("res://assets/illustrated/nerisya_face.webp"),
	"livia": preload("res://assets/illustrated/livia_face.webp"),
	"noa": preload("res://assets/illustrated/noa_face.webp"),
	"queen": preload("res://assets/illustrated/queen_face.webp"),
	"roland": preload("res://assets/illustrated/roland_face.webp"),
	"marco": preload("res://assets/illustrated/marco_face.webp"),
	"gareth": preload("res://assets/illustrated/gareth_face.webp"),
	"ailin": preload("res://assets/illustrated/ailin_face.webp"),
	"guard": preload("res://assets/illustrated/guard_face.webp"),
	"marshal": preload("res://assets/illustrated/marshal_face.webp"),
	"water": preload("res://assets/illustrated/water_face.webp"),
	"linen": preload("res://assets/illustrated/linen_face.webp"),
	"cook": preload("res://assets/illustrated/cook_face.webp"),
	"guest": preload("res://assets/illustrated/guest_face.webp"),
	"visitor": preload("res://assets/illustrated/visitor_face.webp"),
	"clerk": preload("res://assets/illustrated/clerk_face.webp"),
	"merchant": preload("res://assets/illustrated/merchant_face.webp"),
	"stranger": preload("res://assets/illustrated/stranger_face.webp"),
}

static func texture_for(id: String) -> Texture2D:
	return WALK.get(id, NPC.get(id))

static func portrait_texture(id: String) -> Texture2D:
	return FACES.get("linen" if id == "maid" else id)

static func frame_region(direction: Vector2, frame := 0) -> Rect2:
	var row := 0
	if absf(direction.x) > absf(direction.y):
		row = 1 if direction.x < 0 else 2
	elif direction.y < 0:
		row = 3
	return Rect2(Vector2(clampi(frame, 0, 2), row) * CELL_SIZE, CELL_SIZE)

static func draw_character(canvas: CanvasItem, id: String, center: Vector2, direction: Vector2, frame := 0, atlas: Texture2D = null) -> void:
	var texture := atlas if atlas != null else texture_for(id)
	if texture == null: return
	var foot := center + Vector2(0,17)
	if NPC.has(id):
		var size := Vector2(texture.get_size()) * (69.0 / texture.get_height())
		canvas.draw_texture_rect(texture, Rect2(foot - Vector2(size.x/2,size.y),size),false)
		return
	canvas.draw_texture_rect_region(texture, Rect2(foot - Vector2(33,76), Vector2(66,77)), frame_region(direction, frame))

static func draw_bed_head(canvas: CanvasItem, id: String, center: Vector2) -> void:
	canvas.draw_texture_rect_region(texture_for(id),Rect2(center-Vector2(25,30),Vector2(50,39)),Rect2(0,0,192,150))

static func draw_bolt(canvas: CanvasItem, at: Vector2, direction: Vector2) -> void:
	canvas.draw_set_transform(at, direction.angle())
	canvas.draw_texture_rect(preload("res://assets/illustrated/spark.webp"), Rect2(-48,-10,54,20),false)
	canvas.draw_set_transform(Vector2.ZERO)
