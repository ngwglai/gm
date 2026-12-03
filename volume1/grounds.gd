extends RefCounted

const SIZE := Vector2(1536,720)
const COURT := preload("res://volume1/art/court.webp")
const STREET := preload("res://volume1/art/street.webp")
const TRUNK := Vector2(1150,516)
const BRANCH := Vector2(1145,330)
const WALL := Vector2(886,431)
const LANDING := Vector2(886,652)
const COURT_GATE := Vector2(770,655)
const STREET_GATE := Vector2(185,353)
const ALLEY := Vector2(218,651)
const STALL := Vector2(1350,350)
const DOG := Vector2(194,460)

static func can_walk(map_id: String, p: Vector2, stage: int) -> bool:
	if map_id == "court":
		if Rect2(707,585,129,97).has_point(p):
			return true
		return Rect2(150,323,1290,273).has_point(p) and not Rect2(1066,463,160,53).has_point(p) and not Rect2(1285,410,31,105).has_point(p)
	if stage == 8:
		return Rect2(165,632,826,48).has_point(p)
	if not Rect2(100,345,1360,100).has_point(p):
		return false
	return stage != 7 or p.x >= 813
