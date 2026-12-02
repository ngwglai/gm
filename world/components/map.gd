extends Node2D

@export var extent := Vector2.ZERO
var solids: Array[Rect2] = []
var interactions: Array = []
var rooms: Array = []

func _ready() -> void:
	for item in get_children():
		if item.has_meta("room"):
			rooms.append(item)
		if item.get_script() != preload("res://world/components/fixture.gd"):
			continue
		if item.footprint.has_area():
			solids.append(item.footprint)
		if item.action != "":
			interactions.append(item)

func room_at(point: Vector2) -> String:
	for room in rooms:
		if room.get_meta("area").has_point(point):
			return room.get_meta("room")
	return ""

# Sweep each axis against the Minkowski-expanded static footprints. A long
# scripted step gets the same collision result as a series of short steps.
func resolve_move(origin: Vector2, target: Vector2, paired: bool) -> Vector2:
	var top := -7.0
	var bottom := 23.0 + (22.0 if paired else 0.0)
	target = target.clamp(Vector2(9,-top),extent - Vector2(9,bottom))
	var result := origin
	for axis in 2:
		var other := 1 - axis
		for wall in solids:
			var lower := wall.position - Vector2(9,bottom)
			var upper := wall.end + Vector2(9,-top)
			if result[other] <= lower[other] or result[other] >= upper[other]:
				continue
			if result[axis] <= lower[axis] and target[axis] > lower[axis]:
				target[axis] = lower[axis]
			elif result[axis] >= upper[axis] and target[axis] < upper[axis]:
				target[axis] = upper[axis]
		result[axis] = target[axis]
	return result

func can_stand(point: Vector2, paired: bool = false) -> bool:
	var feet := Rect2(point + Vector2(-9,-7),Vector2(18,52 if paired else 30))
	if not Rect2(Vector2.ZERO,extent).encloses(feet):
		return false
	for wall in solids:
		if wall.intersects(feet):
			return false
	return true

func nearest(point: Vector2):
	var best = null
	var distance := 64.01
	for item in interactions:
		var d: float = point.distance_to(item.interaction_point)
		if d < distance and resolve_move(point,item.interaction_point,false).distance_to(item.interaction_point) < 1:
			best = item
			distance = d
	return best
