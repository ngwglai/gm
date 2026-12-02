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

# Rasterize static footprints once per loaded map. Cardinal edges leave room
# for feet on both sides, including walls narrower than a grid cell.
const CELL := 16
var navigation := AStarGrid2D.new()

func prepare_navigation() -> void:
	navigation.region = Rect2i(Vector2i.ZERO,Vector2i(extent / CELL))
	navigation.cell_size = Vector2(CELL,CELL)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	navigation.update()
	for wall in solids:
		var lower := (wall.position - Vector2(9,23)) / CELL
		var upper := (wall.end + Vector2(9,7)) / CELL
		var first := Vector2i(lower.floor()) + Vector2i.ONE
		var last := Vector2i(upper.ceil())
		var area := Rect2i(first,last-first).intersection(navigation.region)
		if area.has_area(): navigation.fill_solid_region(area,true)
	navigation.fill_solid_region(Rect2i(0,0,1,navigation.region.size.y),true)
	navigation.fill_solid_region(Rect2i(0,0,navigation.region.size.x,1),true)
	navigation.fill_solid_region(Rect2i(0,navigation.region.end.y-1,navigation.region.size.x,1),true)

func anchor(pos: Vector2) -> Vector2i:
	var cell := Vector2i((pos/CELL).round())
	var best := Vector2i(-1,-1)
	var distance := INF
	for x in range(cell.x-2,cell.x+3):
		for y in range(cell.y-2,cell.y+3):
			var id := Vector2i(x,y)
			var p := Vector2(id*CELL)
			if pos.distance_squared_to(p) >= distance or not navigation.is_in_boundsv(id) or navigation.is_point_solid(id): continue
			if resolve_move(pos,p,false).distance_to(p)<0.001 and resolve_move(p,pos,false).distance_to(pos)<0.001:
				distance = pos.distance_squared_to(p)
				best = id
	return best

func route(origin: Vector2, goal: Vector2) -> PackedVector2Array:
	if navigation.region.size == Vector2i.ZERO: prepare_navigation()
	var start := anchor(origin)
	var end := anchor(goal)
	if start.x < 0 or end.x < 0: return PackedVector2Array()
	var path := navigation.get_point_path(start,end)
	if not path.is_empty(): path.append(goal)
	return path
