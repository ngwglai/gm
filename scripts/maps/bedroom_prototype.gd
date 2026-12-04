extends Node2D

const ROOM_BOUNDS := Rect2(0, 0, 1280, 720)


func _ready() -> void:
	_create_collision()
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(preload("res://assets/illustrated/sickroom.webp"), Rect2(0,0,1280,720), false)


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
