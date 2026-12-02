extends Node2D

var combat: RefCounted

func _draw() -> void:
	if not combat.active: return
	for enemy in combat.enemies:
		if not enemy.alive(): continue
		var p: Vector2 = enemy.position
		draw_circle(p,22,Color("#513e39"))
		draw_circle(p,16,Color("#b86a49"))
		draw_arc(p,10,0,TAU,32,Color("#f3d78d"),2)
		draw_rect(Rect2(p-Vector2(24,34),Vector2(48,5)),Color("#382727"))
		draw_rect(Rect2(p-Vector2(24,34),Vector2(48*enemy.pools.hp/enemy.profile.max.hp,5)),Color("#f4ad78"))
	for bolt in combat.skills.bolts:
		draw_line(bolt.p-bolt.dir*15,bolt.p,Color("#fef4ac"),4)
