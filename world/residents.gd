extends RefCounted

var profiles: Dictionary
var doors := {}
var states := {}
var routes := {}
var overrides := {}

func _init(config: Dictionary, portals: Dictionary, minute: int) -> void:
	profiles = config
	for door in portals.values():
		doors[door.scene] = door
	for id in profiles:
		var stop := destination(id,minute)
		states[id] = {"map":stop.map,"at":stop.at.duplicate(),"face":[0,1]}

func destination(id: String, minute: int) -> Dictionary:
	if overrides.has(id):
		return overrides[id]
	var stops: Array = profiles[id].schedule
	var stop: Dictionary = stops.back()
	for entry in stops:
		if entry.minute <= minute:
			stop = entry
	return stop

func point(raw: Array) -> Vector2:
	return Vector2(raw[0],raw[1])

func tick(delta: float, minute: int, visible_map: String, geometry) -> void:
	for id in states:
		var state: Dictionary = states[id]
		var stop := destination(id,minute)
		var target: Array = stop.at
		var next_map := ""
		var arrival: Array = []
		if state.map != stop.map:
			var leaving: bool = state.map != "city"
			var door: Dictionary = doors[state.map if leaving else stop.map]
			target = door.inside if leaving else door.outside
			next_map = "city" if leaving else stop.map
			arrival = door.outside if leaving else door.inside
		if state.get("leg","") != str(state.map) + str(point(target)) or state.map == visible_map:
			state.erase("remaining")
		state.leg = str(state.map) + str(point(target))
		var pos := point(state.at)
		var goal := point(target)
		if not pos.is_equal_approx(goal):
			var budget: float = profiles[id].speed * delta
			if state.map == visible_map:
				var key := str([visible_map,goal])
				if routes.get(id,{}).get("key","") != key:
					routes[id] = {"key":key,"path":geometry.route(pos,goal)}
				var path: PackedVector2Array = routes[id].path
				while budget > 0 and not path.is_empty():
					var desired := pos.move_toward(path[0],budget)
					var step: Vector2 = geometry.resolve_move(pos,desired,false)
					var moved := pos.distance_to(step)
					budget = 0 if moved == 0 else budget - moved
					pos = step
					if pos.is_equal_approx(path[0]):
						path.remove_at(0)
				routes[id].path = path
			else:
				# Unloaded maps simulate travel time without constructing their scenes.
				# Materialize at a known walkable anchor when the player enters.
				routes.erase(id)
				var remaining: float = state.get("remaining",pos.distance_to(goal))
				remaining -= budget
				if remaining > 0:
					state.remaining = remaining
					continue
				state.erase("remaining")
				pos = goal
			var face := point(state.at).direction_to(pos)
			if face != Vector2.ZERO:
				state.face = [face.x,face.y]
			state.at = [pos.x,pos.y]
		if pos.is_equal_approx(goal) and next_map != "":
			state.map = next_map
			state.at = arrival.duplicate()
			routes.erase(id)
