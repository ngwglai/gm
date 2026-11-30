extends Node2D

const INTERACTABLE_SCRIPT = preload("res://scripts/interactable.gd")


func _ready() -> void:
	_create_spawns()
	_create_collision()
	_create_interactables()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#d9d0c7"))
	draw_rect(Rect2(0, 0, 1280, 90), Color("#766b79"))
	draw_rect(Rect2(0, 630, 1280, 90), Color("#766b79"))
	draw_rect(Rect2(0, 90, 40, 540), Color("#766b79"))
	draw_rect(Rect2(1240, 90, 40, 540), Color("#766b79"))
	draw_rect(Rect2(40, 90, 1200, 540), Color("#e8dfd4"))

	# Long runner carpet and floor seams.
	draw_rect(Rect2(470, 90, 340, 540), Color("#a77f91"))
	draw_rect(Rect2(486, 106, 308, 508), Color("#c9a7b3"))
	for y in range(125, 610, 48):
		draw_line(Vector2(486, y), Vector2(794, y), Color(0.54, 0.39, 0.5, 0.22), 2.0)

	# Wall panels and framed portraits.
	for x in [120, 360, 920, 1160]:
		draw_rect(Rect2(x - 48, 130, 96, 170), Color("#594d5b"))
		draw_rect(Rect2(x - 42, 136, 84, 158), Color("#d9c8ae"))
		draw_rect(Rect2(x - 32, 146, 64, 138), Color("#8c8091"))
		draw_circle(Vector2(x, 190), 19, Color("#e2c7b2"))
		draw_rect(Rect2(x - 20, 214, 40, 48), Color("#596d7b"))

	# Wall lamps.
	for x in [250, 640, 1030]:
		draw_rect(Rect2(x - 8, 90, 16, 18), Color("#6a566b"))
		draw_circle(Vector2(x, 119), 13, Color("#f5dca0"))
		draw_circle(Vector2(x, 119), 6, Color("#fff3cb"))

	# Columns and doorway frames.
	for x in [80, 1200]:
		draw_rect(Rect2(x - 18, 300, 36, 240), Color("#b7a99d"))
		draw_rect(Rect2(x - 26, 292, 52, 14), Color("#8f7d83"))
		draw_rect(Rect2(x - 26, 534, 52, 14), Color("#8f7d83"))

	_draw_door_frame(Vector2(640, 72), false)
	_draw_door_frame(Vector2(640, 648), true)


func _draw_door_frame(center: Vector2, bottom: bool) -> void:
	var y := center.y
	if bottom:
		draw_rect(Rect2(565, y - 16, 150, 34), Color("#5d4756"))
		draw_rect(Rect2(578, y - 10, 124, 25), Color("#9a7767"))
	else:
		draw_rect(Rect2(565, y - 6, 150, 34), Color("#5d4756"))
		draw_rect(Rect2(578, y, 124, 25), Color("#9a7767"))


func _create_spawns() -> void:
	var spawns := Node2D.new()
	spawns.name = "Spawns"
	add_child(spawns)
	_add_spawn(spawns, "from_bedroom", Vector2(640, 580))
	_add_spawn(spawns, "from_gallery", Vector2(640, 140))


func _add_spawn(parent: Node2D, spawn_name: String, spawn_position: Vector2) -> void:
	var marker := Marker2D.new()
	marker.name = spawn_name
	marker.position = spawn_position
	parent.add_child(marker)


func _create_collision() -> void:
	_add_blocker(Rect2(0, 0, 565, 90), "NorthWallLeft")
	_add_blocker(Rect2(715, 0, 565, 90), "NorthWallRight")
	_add_blocker(Rect2(0, 630, 565, 90), "SouthWallLeft")
	_add_blocker(Rect2(715, 630, 565, 90), "SouthWallRight")
	_add_blocker(Rect2(0, 90, 40, 540), "WestWall")
	_add_blocker(Rect2(1240, 90, 40, 540), "EastWall")
	_add_blocker(Rect2(54, 290, 52, 255), "WestColumn")
	_add_blocker(Rect2(1174, 290, 52, 255), "EastColumn")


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
	_add_interactable("卧室方向", "返回卧室", Vector2(640, 625), 70.0, "bedroom", "from_corridor")
	_add_interactable("内庭方向", "前往收藏廊", Vector2(640, 95), 70.0, "gallery", "from_corridor")
	_add_interactable("墙上的肖像", "查看", Vector2(360, 340), 48.0, "look_corridor")
	_add_interactable("走廊壁灯", "查看", Vector2(250, 150), 42.0, "look_corridor")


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
