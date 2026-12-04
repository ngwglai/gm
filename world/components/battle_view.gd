extends Node2D

const Art = preload("res://scripts/characters/character_art.gd")
var combat: RefCounted

func _draw() -> void:
	if not combat.active: return
	for enemy in combat.enemies:
		if not enemy.alive(): continue
		var p: Vector2 = enemy.position
		Art.draw_character(self,"guard" if enemy.id == "sentinel" else "stranger",p-Vector2(0,17),Vector2.DOWN)
		draw_rect(Rect2(p-Vector2(24,79),Vector2(48,5)),Color("#382727"))
		draw_rect(Rect2(p-Vector2(24,79),Vector2(48*enemy.pools.hp/enemy.profile.max.hp,5)),Color("#f4ad78"))
	for bolt in combat.skills.bolts:
		Art.draw_bolt(self,bolt.p,bolt.dir)
