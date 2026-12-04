extends Node2D
const Art = preload("res://scripts/characters/character_art.gd")
var actor: RefCounted
var resting := false
var selected := false

func _draw() -> void:
	draw_set_transform(Vector2(0,12),0,Vector2(1,0.35))
	draw_circle(Vector2.ZERO,22,Color(0.15,0.19,0.16,0.3))
	if selected:
		draw_arc(Vector2.ZERO,24,0,TAU,40,Color("#e8ca89"),2,true)
	draw_set_transform(Vector2.ZERO)
	if actor.seated:
		for dx in [-17,17]:
			draw_circle(Vector2(dx,9),9,Color("#394542"))
			draw_arc(Vector2(dx,9),8,0,TAU,16,Color("#b2ad99"),2)
	if resting: draw_set_transform(Vector2(0,7),0,Vector2(1,0.82))
	Art.draw_character(self,actor.id,Vector2.ZERO,actor.facing,1 + int(Time.get_ticks_msec()/150)%2 if actor.animation == "walk" else 0)
