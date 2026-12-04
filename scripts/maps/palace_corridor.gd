extends Node2D

const INTERACTABLE_SCRIPT = preload("res://scripts/interactable.gd")


func _ready() -> void:
	_create_spawns()
	_create_collision()
	_create_interactables()
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(preload("res://assets/illustrated/corridor.webp"), Rect2(0,0,1280,720), false)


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
	_add_blocker(Rect2(0, 0, 1280, 90), "NorthWall")
	_add_blocker(Rect2(0, 630, 1280, 90), "SouthWall")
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
