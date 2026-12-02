extends RefCounted

# Validate at the dispatch boundary so malformed authored data unwinds the event.
const REQUIRED := {
	"Clock":[],"Quest":["id","mode"],"Activity":["id"],"Schedule":["id"],
	"Dialogue":["id"],"Move":["actor","to"],"Face":["actor","direction"],
	"PlayAnimation":["actor","name"],"Wait":[],"Camera":[],"Spawn":["to"],"Despawn":[],
	"SetFlag":["flag"],"Condition":["flag"],"SceneChange":["id"],"Call":["id"],
	"Parallel":["branches"],"CharacterSwitch":["actor","channel"],"PlayerControl":["enabled"],
	"Unlock":["actor","id"],"Recover":["actor"],"Seat":["actor","enabled"],"Assist":["enabled"],
	"BattleStart":["actor","enemy","start","spawns"],"BattleEnd":[]
}

static func pair(value: Variant) -> bool:
	return value is Array and value.size() == 2 and number(value[0]) and number(value[1])

static func number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)

static func valid(c: Variant) -> bool:
	if not c is Dictionary or not REQUIRED.has(c.get("op","")):
		return false
	for key in REQUIRED[c.op]:
		if not c.has(key):
			return false
	for key in ["to","direction","start"]:
		if c.has(key) and not pair(c[key]):
			return false
	for key in ["actor","id","name","channel","rider","helper","object","enemy","flag","mode"]:
		if c.has(key) and (not c[key] is String or c[key].is_empty()):
			return false
	for key in ["enabled","focus","allow_switch"]:
		if c.has(key) and not c[key] is bool:
			return false
	for key in ["seconds","speed","rate","minutes","next_day"]:
		if c.has(key) and (not number(c[key]) or c[key] < 0):
			return false
	match c.op:
		"Clock": return c.get("paused",false) is bool and c.get("next_day",0) < 1440
		"Schedule": return c.has("map") == c.has("to") and c.get("map","") is String
		"Camera": return c.has("actor") or c.has("to")
		"Spawn","Despawn": return c.has("actor") != c.has("object")
		"Wait": return c.has("seconds") or c.has("flag")
		"Assist": return not c.enabled or c.has_all(["rider","helper"])
		"Condition": return c.get("then",[]) is Array and c.get("else",[]) is Array
		"BattleEnd": return c.get("then","") is String
		"BattleStart":
			if not c.spawns is Array:
				return false
			for spawn in c.spawns:
				if not pair(spawn):
					return false
		"Parallel":
			if not c.branches is Array:
				return false
			for branch in c.branches:
				if not branch is Array:
					return false
	return true
