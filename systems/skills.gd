extends RefCounted

signal performed(actor: String, skill: String, effect: Dictionary)
var definitions: Dictionary
var dash_resolver: Callable
var bolts: Array = []

func _init(data: Dictionary) -> void:
	definitions = data

func unlock(actor, id: String) -> bool:
	if not definitions.has(id) or definitions[id].owner != actor.id or actor.profile.role == "civilian":
		return false
	if not id in actor.skills:
		actor.skills.append(id)
	return true

func cast(actor, id: String, aim: Vector2, enemies: Array) -> bool:
	if not actor.alive() or actor.profile.role == "civilian" or not id in actor.skills or not definitions.has(id):
		return false
	var d: Dictionary = definitions[id]
	if d.owner != actor.id or actor.cooldowns.get(id,0) > 0 or not actor.spend(d.pool,d.cost):
		return false
	var origin: Vector2 = actor.position
	var dir := origin.direction_to(aim)
	if dir == Vector2.ZERO:
		dir = actor.facing
	var target := origin + dir * float(d.reach)
	var center := origin.move_toward(aim, d.reach)
	actor.cooldowns[id] = d.cooldown
	actor.facing = dir
	actor.play(d.animation,0.22)
	if d.kind == "Projectile":
		bolts.append({"p":origin,"dir":dir,"left":d.reach,"d":d})
	elif d.kind == "Dash":
		if dash_resolver.is_valid():
			target = dash_resolver.call(origin,target,false)
		else:
			target = target.clamp(Vector2(80,145),Vector2(1200,585))
		actor.position = target
	if d.kind != "Projectile" and d.damage > 0:
		for enemy in enemies:
			if enemy.alive() and intersects(d,origin,target,center,dir,enemy.position):
				enemy.damage(d.damage,dir * float(d.knockback))
	performed.emit(actor.id,id,{"from":origin,"to":target,"center":center,"dir":dir,"definition":d})
	return true

func intersects(d: Dictionary, origin: Vector2, end: Vector2, center: Vector2, dir: Vector2, p: Vector2) -> bool:
	match d.kind:
		"Area": return center.distance_to(p) <= d.radius
		"Cone": return origin.distance_to(p) <= d.reach and absf(dir.angle_to(p-origin)) <= deg_to_rad(d.radius)
		"Melee", "Line", "Dash": return segment_distance(origin,end,p) <= d.radius
	return false

func segment_distance(a: Vector2, b: Vector2, p: Vector2) -> float:
	if a.is_equal_approx(b):
		return a.distance_to(p)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

func tick(delta: float, enemies: Array) -> void:
	for bolt in bolts.duplicate():
		var distance := minf(bolt.left, 460*delta)
		var end: Vector2 = bolt.p + bolt.dir * distance
		var first = null
		var nearest := INF
		for enemy in enemies:
			if enemy.alive() and segment_distance(bolt.p,end,enemy.position) <= bolt.d.radius:
				var separation: float = enemy.position.distance_to(bolt.p)
				if separation < nearest:
					nearest = separation
					first = enemy
		bolt.p = end
		bolt.left -= distance
		if first != null:
			first.damage(bolt.d.damage, bolt.dir * float(bolt.d.knockback))
		if first != null or bolt.left <= 0:
			bolts.erase(bolt)
