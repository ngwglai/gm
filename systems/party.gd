extends RefCounted

const Character = preload("res://systems/character.gd")
const BOUNDS := Rect2(80, 145, 1120, 440)
var movement_bounds := BOUNDS
var resolve_movement: Callable
var actors := {}
var viewpoint := "nerisya"
var controlled := "nerisya"
var camera_target := "nerisya"
var passenger := ""
var pusher := ""
var input_enabled := true

func _init() -> void:
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/phase2/characters.json"))
	var index := 0
	for id in profiles:
		var actor = Character.new(id, profiles[id])
		actor.position = Vector2(550 + 85 * index, 365 + 25 * index)
		actors[id] = actor
		index += 1

func visible_actor(id: String) -> bool:
	return actors.has(id) and actors[id].present and actors[id].alive()

func select(channel: String, id: String) -> bool:
	if not visible_actor(id):
		return false
	match channel:
		"control": controlled = id
		"view": viewpoint = id
		"camera": camera_target = id
		_: return false
	return true

func assistance(rider: String, helper: String) -> bool:
	if not visible_actor(rider) or not visible_actor(helper):
		return false
	if actors[rider].profile.get("chair") != "passenger" or actors[helper].profile.get("chair") != "pusher":
		return false
	if not actors[rider].seated or actors[rider].position.distance_to(actors[helper].position) > 100:
		return false
	passenger = rider
	pusher = helper
	actors[rider].position = actors[helper].position + Vector2(0, 22)
	return true

func release() -> void:
	passenger = ""
	pusher = ""

func aura(id: String, effect: String) -> float:
	var strongest := 0.0
	for source in actors.values():
		var config: Dictionary = source.profile.get("aura", {})
		if source.id != id and visible_actor(source.id) and not config.is_empty():
			if source.position.distance_to(actors[id].position) <= config.radius:
				strongest = maxf(strongest, config.get(effect, 0))
	return strongest

func move(id: String, offset: Vector2, mode: String) -> bool:
	if not visible_actor(id):
		return false
	if id == passenger:
		id = pusher
	var actor = actors[id]
	if actor.seated:
		return false
	if id == pusher:
		mode = "assist"
	if mode == "default":
		mode = actor.profile.default_move
	if mode != "story" and not actor.profile.movement.has(mode):
		return false
	var end := movement_bounds.end - Vector2(0, 22 if id == pusher else 0)
	var target: Vector2 = (actor.position + offset).clamp(movement_bounds.position, end)
	if resolve_movement.is_valid():
		target = resolve_movement.call(actor.position,target,id == pusher)
	var distance: float = actor.position.distance_to(target)
	var cost: float = actor.profile.movement.get(mode, 0.0) * distance * (1.0 - aura(id, "discount"))
	if not actor.spend("sp", cost):
		return false
	if distance > 0.001:
		if actor.animation == "" or actor.animation == "walk":
			actor.play("walk",0.12)
		actor.facing = actor.position.direction_to(target)
		actor.position = target
	if id == pusher:
		actors[passenger].position = target + Vector2(0, 22)
		actors[passenger].facing = actor.facing
	return true

func tick(delta: float) -> void:
	for actor in actors.values():
		actor.tick(delta)
		if visible_actor(actor.id):
			actor.recover("sp", aura(actor.id, "regen") * delta)

func snapshot() -> Dictionary:
	var saved := {}
	for id in actors:
		saved[id] = actors[id].snapshot()
	return {"actors":saved,"view":viewpoint,"control":controlled,"camera":camera_target,
		"passenger":passenger,"pusher":pusher,"input":input_enabled}

func restore(data: Dictionary) -> void:
	for id in data.actors:
		if actors.has(id):
			actors[id].restore(data.actors[id])
	viewpoint = data.view
	controlled = data.control
	camera_target = data.camera
	passenger = data.passenger
	pusher = data.pusher
	input_enabled = data.input
