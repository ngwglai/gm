extends Node2D

const ROOM_BOUNDS := Rect2(0, 0, 1280, 720)


func _ready() -> void:
	_create_collision()
	queue_redraw()


func _draw() -> void:
	# Floor and a subtle tile pattern.
	draw_rect(ROOM_BOUNDS, Color("#e8dfd4"))
	for row in range(9):
		for column in range(19):
			var tile_position := Vector2(40 + column * 63, 80 + row * 63)
			var tile_color := Color("#eee6dc") if (row + column) % 2 == 0 else Color("#e7ded3")
			draw_rect(Rect2(tile_position, Vector2(61, 61)), tile_color)

	# Walls and baseboards.
	draw_rect(Rect2(0, 0, 1280, 80), Color("#796a7a"))
	draw_rect(Rect2(0, 80, 40, 600), Color("#796a7a"))
	draw_rect(Rect2(1240, 80, 40, 600), Color("#796a7a"))
	draw_rect(Rect2(0, 680, 1280, 40), Color("#796a7a"))
	draw_rect(Rect2(40, 80, 1200, 600), Color("#c9bbaa"), false, 4.0)
	draw_line(Vector2(40, 84), Vector2(1240, 84), Color("#b49eaa"), 5.0)

	# Window and framed picture.
	draw_rect(Rect2(515, 16, 250, 48), Color("#514957"))
	draw_rect(Rect2(523, 23, 234, 34), Color("#a9cbd6"))
	draw_line(Vector2(640, 23), Vector2(640, 57), Color("#f4eee7"), 4.0)
	draw_rect(Rect2(95, 20, 115, 44), Color("#a78c70"))
	draw_rect(Rect2(101, 25, 103, 34), Color("#d7c6a6"))
	draw_circle(Vector2(152, 41), 9.0, Color("#b58b77"))

	# Bed.
	draw_rect(Rect2(100, 226, 292, 198), Color("#69505d"))
	draw_rect(Rect2(110, 236, 272, 178), Color("#f1ece8"))
	draw_rect(Rect2(120, 246, 88, 65), Color("#c4b1c5"))
	draw_rect(Rect2(215, 246, 157, 155), Color("#b7a0c2"))
	draw_rect(Rect2(215, 246, 157, 155), Color("#9e84ad"), false, 3.0)
	draw_line(Vector2(224, 330), Vector2(362, 330), Color("#d7c5dd"), 4.0)

	# Bedside table and lamp.
	draw_rect(Rect2(410, 260, 90, 70), Color("#9b765c"))
	draw_rect(Rect2(417, 267, 76, 56), Color("#bd9977"))
	draw_circle(Vector2(455, 280), 5.0, Color("#f5d68d"))

	# Desk and a few placeholder objects.
	draw_rect(Rect2(900, 198, 230, 90), Color("#795a4b"))
	draw_rect(Rect2(908, 206, 214, 72), Color("#b98e6d"))
	draw_rect(Rect2(930, 178, 70, 20), Color("#d9d0be"))
	draw_rect(Rect2(1010, 174, 50, 24), Color("#8297a4"))
	draw_circle(Vector2(1080, 218), 12.0, Color("#d5b37a"))

	# Bookcase.
	draw_rect(Rect2(1080, 420, 112, 135), Color("#765846"))
	draw_rect(Rect2(1087, 427, 98, 121), Color("#c09a76"))
	for shelf_y in [465, 505]:
		draw_line(Vector2(1088, shelf_y), Vector2(1184, shelf_y), Color("#735747"), 5.0)
	var book_colors := [Color("#9b6b79"), Color("#637f91"), Color("#d1b16f"), Color("#8a9a75")]
	for index in range(5):
		draw_rect(
			Rect2(1095 + index * 17, 434, 11, 26),
			book_colors[index % book_colors.size()]
		)

	# Rug and a potted plant.
	draw_rect(Rect2(500, 350, 340, 210), Color("#b28eaa"))
	draw_rect(Rect2(514, 364, 312, 182), Color("#d5bed0"), false, 4.0)
	draw_circle(Vector2(670, 455), 46.0, Color("#b28eaa"))
	draw_rect(Rect2(930, 555, 45, 32), Color("#b57d64"))
	draw_line(Vector2(952, 555), Vector2(940, 526), Color("#6e8d72"), 5.0)
	draw_line(Vector2(952, 555), Vector2(962, 522), Color("#6e8d72"), 5.0)
	draw_line(Vector2(952, 545), Vector2(930, 535), Color("#6e8d72"), 5.0)

	# Door placeholder.
	draw_rect(Rect2(570, 635, 140, 45), Color("#5d4756"))
	draw_rect(Rect2(578, 642, 124, 38), Color("#9a7767"))
	draw_circle(Vector2(688, 662), 4.0, Color("#f0d18a"))


func _create_collision() -> void:
	_add_blocker(Rect2(0, 0, 1280, 80), "NorthWall")
	_add_blocker(Rect2(0, 80, 40, 600), "WestWall")
	_add_blocker(Rect2(1240, 80, 40, 600), "EastWall")
	_add_blocker(Rect2(0, 680, 1280, 40), "SouthWall")
	_add_blocker(Rect2(100, 226, 292, 198), "Bed")
	_add_blocker(Rect2(900, 198, 230, 90), "Desk")
	_add_blocker(Rect2(1080, 420, 112, 135), "Bookcase")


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
