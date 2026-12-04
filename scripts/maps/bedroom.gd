extends Node2D

const CharacterArt = preload("res://scripts/characters/character_art.gd")
const INTERACTABLE_SCRIPT = preload("res://scripts/interactable.gd")


func _ready() -> void:
	_create_spawns()
	_create_collision()
	_create_interactables()
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(preload("res://assets/illustrated/sickroom.webp"), Rect2(0,0,1280,720), false)
	CharacterArt.draw_bed_head(self,"nerisya",Vector2(185,304))
	CharacterArt.draw_character(self,"livia",Vector2(555,365),Vector2.DOWN)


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
