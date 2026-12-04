extends Node2D

const Art = preload("res://scripts/characters/character_art.gd")
const ROOMS := {
	"Test_EventRoom": preload("res://assets/illustrated/hall.webp"),
	"Test_CombatArena": preload("res://assets/illustrated/yard.webp"),
	"Test_Bedroom": preload("res://assets/illustrated/suite.webp"),
	"Test_Corridor": preload("res://assets/illustrated/corridor.webp"),
	"Test_Gallery": preload("res://assets/illustrated/gallery.webp"),
}
var session: RefCounted
var atlases := {}
var fx: Array = []
var elapsed := 0.0
var worn := Color("#d4b988")

func connect_session(value: RefCounted) -> void:
	session = value
	for actor in session.party.actors.values():
		atlases[actor.id] = load(actor.profile.atlas)
	session.combat.skills.performed.connect(_effect)

func _effect(_actor: String, _id: String, effect: Dictionary) -> void:
	effect.left = 0.24
	fx.append(effect)

func advance(delta: float) -> void:
	elapsed += delta
	for effect in fx.duplicate():
		effect.left -= delta
		if effect.left <= 0:
			fx.erase(effect)
	queue_redraw()

func _draw() -> void:
	if not session:
		return
	var room: Dictionary = session.maps[session.map_id]
	var accent := Color(room.accent)
	draw_rect(Rect2(-400,-300,2100,1400),Color("#141c26"))
	draw_texture_rect(ROOMS[session.map_id],Rect2(0,0,1280,720),false)
	for zone in room.get("zones",[]):
		if not session.flag(zone.once):
			var center: Vector2 = session.point(zone.at)
			draw_arc(center,zone.radius,0,TAU,48,accent,2,true)
			draw_string(ThemeDB.fallback_font,center+Vector2(-75,5),zone.label,HORIZONTAL_ALIGNMENT_CENTER,150,14,accent)
	for obj in session.objects:
		draw_circle(session.point(session.objects[obj]),10,worn)
	var actors: Array = session.party.actors.values()
	actors.sort_custom(func(a,b): return a.position.y < b.position.y)
	for actor in actors:
		if actor.present:
			draw_actor(actor)
	for enemy in session.combat.enemies:
		if session.combat.active and enemy.alive():
			var p: Vector2 = enemy.position
			Art.draw_character(self,"guard" if enemy.id == "sentinel" else "stranger",p-Vector2(0,17),Vector2.DOWN)
			draw_rect(Rect2(p+Vector2(-22,-77),Vector2(44,4)),Color("#131a21"))
			draw_rect(Rect2(p+Vector2(-22,-77),Vector2(44*enemy.pools.hp/enemy.profile.max.hp,4)),Color("#f1ad85"))
	for bolt in session.combat.skills.bolts:
		Art.draw_bolt(self,bolt.p,bolt.dir)
	for effect in fx:
		draw_effect(effect)

func draw_actor(actor) -> void:
	var p: Vector2 = actor.position
	var selected: bool = session.party.controlled == actor.id
	if selected:
		draw_arc(p+Vector2(0,12),24,0,TAU,40,Color("#eac994"),2,true)
	if actor.seated:
		for dx in [-17,17]:
			draw_circle(p+Vector2(dx,9),9,Color("#182128"))
			draw_arc(p+Vector2(dx,9),8,0,TAU,16,worn,2)
	var pose := 0
	if actor.animation != "":
		pose = 1 + int(elapsed*10)%2
		p.y -= sin(minf(actor.animation_left,0.4)*PI/0.4)*4
	Art.draw_character(self,actor.id,p,actor.facing,pose,atlases[actor.id])
	draw_string(ThemeDB.fallback_font,p+Vector2(-43,38),actor.profile.name,HORIZONTAL_ALIGNMENT_CENTER,86,14,Color("#fff2da"))

func draw_effect(e: Dictionary) -> void:
	var d: Dictionary = e.definition
	var ink := Color("#b0f7ed") if d.fx == "starlight" else Color("#ffbf87")
	ink.a = clampf(e.left/0.24,0,1)
	match d.kind:
		"Area": draw_arc(e.center,d.radius,0,TAU,64,ink,4,true)
		"Cone": draw_arc(e.from,d.reach,e.dir.angle()-deg_to_rad(d.radius),e.dir.angle()+deg_to_rad(d.radius),50,ink,4,true)
		"Projectile": draw_circle(e.from,11,ink)
		_: draw_line(e.from,e.to,ink,6,true)
