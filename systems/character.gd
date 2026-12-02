extends RefCounted

signal hit(amount: float)
signal died

var id: String
var profile: Dictionary
var pools: Dictionary
var position := Vector2.ZERO
var facing := Vector2.DOWN
var present := true
var seated := false
var skills: Array = []
var cooldowns := {}
var animation := ""
var animation_left := 0.0

func _init(key: String, definition: Dictionary) -> void:
	id = key
	profile = definition
	pools = profile.max.duplicate()

func alive() -> bool:
	return pools.hp > 0

func available(pool: String) -> float:
	if pool in profile.get("infinite", []):
		return INF
	return pools.get(pool, 0)

func spend(pool: String, amount: float) -> bool:
	if not pools.has(pool) or amount < 0 or available(pool) < amount:
		return false
	if not pool in profile.get("infinite", []):
		pools[pool] -= amount
	return true

func recover(pool: String, amount: float) -> void:
	pools[pool] = minf(profile.max[pool], pools[pool] + maxf(0, amount))

func damage(amount: float, impulse := Vector2.ZERO) -> float:
	if not alive() or amount <= 0:
		return 0
	var shield: Dictionary = profile.get("shield", {})
	var absorbed := 0.0
	if not shield.is_empty():
		absorbed = minf(amount * clampf(shield.ratio, 0, 1), available("mp") / shield.mp_per_point)
		spend("mp", absorbed * shield.mp_per_point)
	var loss := minf(pools.hp, amount - absorbed)
	pools.hp -= loss
	position += impulse
	play("hit", 0.18)
	hit.emit(loss)
	if not alive():
		died.emit()
	return loss

func play(action: String, seconds: float) -> void:
	animation = action
	animation_left = seconds

func tick(delta: float) -> void:
	animation_left = maxf(0, animation_left - delta)
	if animation_left <= 0:
		animation = ""
	for skill in cooldowns.keys():
		cooldowns[skill] = maxf(0, cooldowns[skill] - delta)

func snapshot() -> Dictionary:
	return {"pools":pools.duplicate(),"pos":[position.x,position.y],"face":[facing.x,facing.y],
		"present":present,"seated":seated,"skills":skills.duplicate(),"cooldowns":cooldowns.duplicate()}

func restore(data: Dictionary) -> void:
	for pool in pools:
		pools[pool] = clampf(data.pools.get(pool, profile.max[pool]), 0, profile.max[pool])
	position = Vector2(data.pos[0], data.pos[1])
	facing = Vector2(data.face[0], data.face[1])
	present = data.present
	seated = data.seated
	skills = data.skills.duplicate()
	cooldowns = data.cooldowns.duplicate()
	play("", 0)
