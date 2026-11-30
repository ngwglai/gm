extends Node2D

const INTERACTABLE_SCRIPT = preload("res://scripts/interactable.gd")


func _ready() -> void:
	_create_spawns()
	_create_collision()
	_create_interactables()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#e5ddd2"))
	draw_rect(Rect2(0, 0, 1280, 80), Color("#786c7c"))
	draw_rect(Rect2(0, 80, 40, 600), Color("#786c7c"))
	draw_rect(Rect2(1240, 80, 40, 600), Color("#786c7c"))
	draw_rect(Rect2(0, 680, 570, 40), Color("#786c7c"))
	draw_rect(Rect2(710, 680, 570, 40), Color("#786c7c"))

	# Gallery floor and central carpet.
	for row in range(8):
		for column in range(18):
			var p := Vector2(45 + column * 66, 88 + row * 72)
			draw_rect(Rect2(p, Vector2(63, 69)), Color("#eee7dc") if (row + column) % 2 == 0 else Color("#e7ded3"))
	draw_rect(Rect2(360, 150, 560, 430), Color("#b28eaa"))
	draw_rect(Rect2(378, 168, 524, 394), Color("#d5bed0"), false, 4.0)

	# Display paintings.
	_draw_painting(Vector2(230, 220), Color("#8a9c9a"), Color("#e4c6a7"))
	_draw_painting(Vector2(640, 160), Color("#8290a7"), Color("#e7d1ad"))
	_draw_painting(Vector2(1050, 220), Color("#9d7b86"), Color("#dfc2a7"))

	# Pedestals and decorative vases.
	for x in [230, 640, 1050]:
		draw_rect(Rect2(x - 34, 470, 68, 72), Color("#a18b83"))
		draw_rect(Rect2(x - 42, 458, 84, 14), Color("#d5c1a7"))
		draw_circle(Vector2(x, 442), 20, Color("#9e7d91"))
		draw_rect(Rect2(x - 9, 416, 18, 27), Color("#9e7d91"))

	# Door frame back to the corridor.
	draw_rect(Rect2(570, 635, 140, 45), Color("#5d4756"))
	draw_rect(Rect2(578, 642, 124, 38), Color("#9a7767"))


func _draw_painting(center: Vector2, landscape: Color, portrait: Color) -> void:
	draw_rect(Rect2(center - Vector2(62, 78), Vector2(124, 156)), Color("#755c4c"))
	draw_rect(Rect2(center - Vector2(54, 70), Vector2(108, 140)), Color("#e3d2b6"))
	draw_rect(Rect2(center - Vector2(45, 61), Vector2(90, 122)), landscape)
	draw_circle(center + Vector2(0, -12), 20, portrait)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-32, 47),
		center + Vector2(-18, 8),
		center + Vector2(18, 8),
		center + Vector2(32, 47)
	]), Color("#6e6b7d"))


func _create_spawns() -> void:
	var spawns := Node2D.new()
	spawns.name = "Spawns"
	add_child(spawns)
	var marker := Marker2D.new()
	marker.name = "from_corridor"
	marker.position = Vector2(640, 600)
	spawns.add_child(marker)


func _create_collision() -> void:
	_add_blocker(Rect2(0, 0, 1280, 80), "NorthWall")
	_add_blocker(Rect2(0, 80, 40, 600), "WestWall")
	_add_blocker(Rect2(1240, 80, 40, 600), "EastWall")
	_add_blocker(Rect2(0, 680, 1280, 40), "SouthWall")
	for x in [230, 640, 1050]:
		_add_blocker(Rect2(x - 42, 416, 84, 126), "DisplayPedestal_%d" % x)


func _add_blocker(rect: Rect2, blocker_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = blocker_name
	body.position = rect.position + rect.size * 0.5
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _create_interactables() -> void:
	_add_interactable("回廊门", "返回走廊", Vector2(640, 650), 72.0, "corridor", "from_gallery")
	_add_interactable("中央肖像", "查看画作", Vector2(640, 260), 60.0, "", "", "look_gallery")
	_add_interactable("左侧展画", "查看画作", Vector2(230, 330), 58.0, "", "", "look_gallery")
	_add_interactable("右侧展画", "查看画作", Vector2(1050, 330), 58.0, "", "", "look_gallery")


func _add_interactable(object_name: String, action_text: String, object_position: Vector2, radius: float, target_map: String = "", target_spawn: String = "default", dialogue: String = "") -> void:
	var area := Area2D.new()
	area.set_script(INTERACTABLE_SCRIPT)
	area.name = object_name
	area.position = object_position
	area.set("interaction_name", object_name)
	area.set("prompt_text", action_text)
	area.set("target_map_id", target_map)
	area.set("target_spawn_id", target_spawn)
	area.set("dialogue_id", dialogue)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	area.add_child(collision)
	add_child(area)
