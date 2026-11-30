extends Node2D

const CharacterArt = preload("res://scripts/characters/character_art.gd")
const INTERACTABLE_SCRIPT = preload("res://scripts/interactable.gd")


func _ready() -> void:
	_create_spawns()
	_create_collision()
	_create_interactables()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#e8dfd4"))

	for row in range(9):
		for column in range(19):
			var tile_position := Vector2(40 + column * 63, 80 + row * 63)
			var tile_color := Color("#eee6dc") if (row + column) % 2 == 0 else Color("#e7ded3")
			draw_rect(Rect2(tile_position, Vector2(61, 61)), tile_color)

	# Walls, skirting and the open doorway at the bottom.
	draw_rect(Rect2(0, 0, 1280, 80), Color("#796a7a"))
	draw_rect(Rect2(0, 80, 40, 600), Color("#796a7a"))
	draw_rect(Rect2(1240, 80, 40, 600), Color("#796a7a"))
	draw_rect(Rect2(0, 680, 570, 40), Color("#796a7a"))
	draw_rect(Rect2(710, 680, 570, 40), Color("#796a7a"))
	draw_rect(Rect2(40, 80, 1200, 600), Color("#c9bbaa"), false, 4.0)
	draw_line(Vector2(40, 84), Vector2(1240, 84), Color("#b49eaa"), 5.0)

	# Window and framed picture.
	draw_rect(Rect2(515, 16, 250, 48), Color("#514957"))
	draw_rect(Rect2(523, 23, 234, 34), Color("#a9cbd6"))
	draw_line(Vector2(640, 23), Vector2(640, 57), Color("#f4eee7"), 4.0)
	draw_rect(Rect2(95, 20, 115, 44), Color("#a78c70"))
	draw_rect(Rect2(101, 25, 103, 34), Color("#d7c6a6"))
	draw_circle(Vector2(152, 41), 9.0, Color("#b58b77"))

	# Bed, pillows and a patient resting under the blanket.
	draw_rect(Rect2(100, 226, 292, 198), Color("#69505d"))
	draw_rect(Rect2(110, 236, 272, 178), Color("#f1ece8"))
	draw_rect(Rect2(120, 246, 88, 65), Color("#c4b1c5"))
	draw_rect(Rect2(215, 246, 157, 155), Color("#b7a0c2"))
	draw_rect(Rect2(215, 246, 157, 155), Color("#9e84ad"), false, 3.0)
	draw_line(Vector2(224, 330), Vector2(362, 330), Color("#d7c5dd"), 4.0)
	_draw_nerisya_on_bed()

	# Bedside table, medicine and warm water.
	draw_rect(Rect2(410, 260, 90, 70), Color("#9b765c"))
	draw_rect(Rect2(417, 267, 76, 56), Color("#bd9977"))
	draw_circle(Vector2(455, 280), 5.0, Color("#f5d68d"))
	draw_rect(Rect2(438, 272, 12, 16), Color("#e8e1d7"))
	draw_rect(Rect2(461, 270, 16, 12), Color("#8d9ba6"))

	# Desk and stationery.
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
		draw_rect(Rect2(1095 + index * 17, 434, 11, 26), book_colors[index % book_colors.size()])

	# Rug, plant and caretaker.
	draw_rect(Rect2(500, 350, 340, 210), Color("#b28eaa"))
	draw_rect(Rect2(514, 364, 312, 182), Color("#d5bed0"), false, 4.0)
	draw_circle(Vector2(670, 455), 46.0, Color("#b28eaa"))
	draw_rect(Rect2(930, 555, 45, 32), Color("#b57d64"))
	draw_line(Vector2(952, 555), Vector2(940, 526), Color("#6e8d72"), 5.0)
	draw_line(Vector2(952, 555), Vector2(962, 522), Color("#6e8d72"), 5.0)
	draw_line(Vector2(952, 545), Vector2(930, 535), Color("#6e8d72"), 5.0)
	_draw_livia(Vector2(555, 365))

	# Door frame.
	draw_rect(Rect2(570, 635, 140, 45), Color("#5d4756"))
	draw_rect(Rect2(578, 642, 124, 38), Color("#9a7767"))
	draw_circle(Vector2(688, 662), 4.0, Color("#f0d18a"))


func _draw_nerisya_on_bed() -> void:
	# A resting character, with her blue hair visible above the blanket.
	draw_ellipse_hair()
	draw_circle(Vector2(185, 304), 23, Color("#ffe2d5"))
	draw_arc(Vector2(179, 307), 5, 0.2, 2.9, 12, Color("#7891be"), 2, true)
	draw_arc(Vector2(193, 307), 5, 0.2, 2.9, 12, Color("#7891be"), 2, true)
	draw_line(Vector2(181, 316), Vector2(187, 316), Color("#b98089"), 1.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(158, 300), Vector2(163, 279), Vector2(182, 275), Vector2(207, 283), Vector2(209, 300), Vector2(192, 292), Vector2(186, 302), Vector2(176, 291)]), Color("#b6cef4"))
	draw_circle(Vector2(165, 284), 5, Color("#f9f6ff"))
	draw_rect(Rect2(207, 246, 165, 155), Color("#a9c3e8"))
	draw_rect(Rect2(215, 254, 149, 139), Color("#e1edff"), false, 3)
	draw_line(Vector2(220, 333), Vector2(359, 333), Color("#d7e5fa"), 4)


func draw_ellipse_hair() -> void:
	draw_circle(Vector2(183, 302), 31, Color("#8ca6d2"))
	draw_circle(Vector2(185, 298), 29, Color("#b6cef4"))
	draw_colored_polygon(PackedVector2Array([Vector2(157, 298), Vector2(145, 348), Vector2(170, 361), Vector2(205, 350), Vector2(212, 296)]), Color("#b6cef4"))
	draw_line(Vector2(157, 307), Vector2(154, 341), Color("#dbeaff"), 3, true)


func _draw_livia(center: Vector2) -> void:
	CharacterArt.draw_character(self, "livia", center, Vector2.DOWN)


func _create_spawns() -> void:
	var spawns := Node2D.new()
	spawns.name = "Spawns"
	add_child(spawns)
	_add_spawn(spawns, "player_start", Vector2(640, 555))
	_add_spawn(spawns, "from_corridor", Vector2(640, 600))


func _add_spawn(parent: Node2D, spawn_name: String, spawn_position: Vector2) -> void:
	var marker := Marker2D.new()
	marker.name = spawn_name
	marker.position = spawn_position
	parent.add_child(marker)


func _create_collision() -> void:
	_add_blocker(Rect2(0, 0, 1280, 80), "NorthWall")
	_add_blocker(Rect2(0, 80, 40, 600), "WestWall")
	_add_blocker(Rect2(1240, 80, 40, 600), "EastWall")
	_add_blocker(Rect2(0, 680, 1280, 40), "SouthWall")
	_add_blocker(Rect2(100, 226, 292, 198), "Bed")
	_add_blocker(Rect2(410, 260, 90, 70), "BedsideTable")
	_add_blocker(Rect2(542, 365, 26, 28), "LiviaBody")
	_add_blocker(Rect2(930, 555, 45, 32), "Plant")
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


func _create_interactables() -> void:
	_add_interactable("丽薇雅", "交谈", Vector2(555, 365), 48.0, "livia_intro", "livia_after_water", "water_brought")
	_add_interactable("奈莉茜", "探望", Vector2(350, 335), 72.0, "nerisya_before_water", "nerisya_after_water", "water_brought")
	_add_interactable("温水杯", "递给奈莉茜", Vector2(455, 280), 42.0, "water_delivered", "", "", "water_brought", "water_already")
	_add_interactable("窗户", "眺望", Vector2(640, 100), 52.0, "look_window")
	_add_interactable("床头柜", "调查", Vector2(455, 350), 42.0, "look_bedside")
	_add_interactable("书桌", "调查", Vector2(1015, 315), 58.0, "look_desk")
	_add_interactable("书架", "调查", Vector2(1135, 580), 58.0, "look_bookshelf")
	_add_interactable("卧室门", "前往走廊", Vector2(640, 650), 72.0, "", "", "", "", "", "corridor", "from_bedroom")


func _add_interactable(
	object_name: String,
	action_text: String,
	object_position: Vector2,
	radius: float,
	dialogue: String = "",
	alternate_dialogue: String = "",
	alternate_flag: String = "",
	set_flag: String = "",
	repeat_dialogue: String = "",
	target_map: String = "",
	target_spawn: String = "default"
) -> void:
	var area := Area2D.new()
	area.set_script(INTERACTABLE_SCRIPT)
	area.name = object_name
	area.position = object_position
	area.set("interaction_name", object_name)
	area.set("prompt_text", action_text)
	area.set("dialogue_id", dialogue)
	area.set("alternate_dialogue_id", alternate_dialogue)
	area.set("alternate_dialogue_flag", alternate_flag)
	area.set("set_flag_on_interact", set_flag)
	area.set("repeat_dialogue_id", repeat_dialogue)
	area.set("target_map_id", target_map)
	area.set("target_spawn_id", target_spawn)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	area.add_child(collision)
	add_child(area)
