extends Node2D

const INTERACTABLE_SCRIPT = preload("res://scripts/interactable.gd")


func _ready() -> void:
	_create_spawns()
	_create_collision()
	_create_interactables()
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(preload("res://assets/illustrated/gallery.webp"), Rect2(0,0,1280,720), false)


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
