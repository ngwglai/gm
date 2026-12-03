extends RefCounted

const Opening = preload("res://volume1/opening.gd")
const Room = preload("res://volume1/departure_room.gd")
const Grounds = preload("res://volume1/grounds.gd")
const Art = preload("res://scripts/characters/character_art.gd")
const GARETH = preload("res://volume1/art/gareth.svg")
const GUARD = preload("res://assets/characters/npc_guard.webp")
const NOBLE = preload("res://assets/characters/npc_noble.webp")
const THRONE = preload("res://world/art/throne.svg")
const FLAG = preload("res://world/art/banner.svg")
const DUMMY = preload("res://world/art/dummy.svg")
const RACK = preload("res://world/art/rack.svg")
const PLOTS = preload("res://world/art/seedbed.svg")
const DESK = preload("res://world/art/desk.svg")
const COLUMN = preload("res://world/art/column.svg")
const POINTS := {
	"garden":{"livia":Vector2(510,452),"ailin":Vector2(670,477),"cake":Vector2(800,443),"guard":Vector2(978,459)},
	"suite":{"model":Vector2(730,398),"receipt":Vector2(730,398),"noa":Vector2(578,475),"maid":Vector2(940,470),"ledger":Vector2(725,408),"basket":Vector2(540,416),"robe":Vector2(684,402),"ribbon":Vector2(870,470),"bed":Vector2(600,432),"skip":Vector2(975,459)},
	"hall":{"marco":Vector2(910,395),"roll":Vector2(760,446),"clock":Vector2(650,388),"seat":Vector2(755,365),"marshal":Vector2(530,465),"water":Vector2(910,473),"roland":Vector2(1030,429)},
	"office":{"seal":Vector2(671,462),"letter":Vector2(636,429),"roland":Vector2(880,426),"paper":Vector2(610,439),"book":Vector2(765,411),"order":Vector2(947,473)},
	"yard":{"list":Vector2(613,426),"gareth":Vector2(895,459)},
	"well":{"well":Vector2(573,436),"roland":Vector2(741,477),"canal":Vector2(907,422),"field":Vector2(648,489)},
	"house":{"marco":Vector2(817,428)}
}
const CROWD := {"B1":["livia","ailin","noa"],"C1":["marco","marshal","water"],"C2":["marshal","water","roland"],"D1":["roland","gareth"],"D2":["water","roland"],"E1":["roland"]}
const PROPS := {"seal":DESK,"model":DESK,"receipt":DESK,"ledger":DESK,"robe":Room.CLOTHES,"ribbon":FLAG,"seat":THRONE,"list":DESK,"basket":Room.TABLE,"bed":Room.BED,"well":RACK,"roll":DESK,"clock":Room.LAMP,"paper":DESK,"book":Room.SHELF,"order":DESK,"letter":DESK,"field":PLOTS,"canal":PLOTS,"skip":Room.LAMP}
const PEOPLE := {"gareth":GARETH,"guard":GUARD,"marshal":NOBLE,"water":Room.SPRITES.merchant,"maid":Room.SPRITES.linen}
static func marks(stage: int) -> Dictionary:
	var beat := Opening.row(stage)
	var spots: Dictionary = POINTS[beat[1]]
	var result := {}
	for id in CROWD.get(beat[0],[]):
		if spots.has(id): result[id] = spots[id]
	if beat[1] == "suite" and beat[0] != "C2": result.livia = Vector2(460,443)
	if beat[0] == "D3":
		result.noa = spots.noa
		result.skip = spots.skip
	if beat[0] == "B1": result.noa = Vector2(601,414)
	result[beat[2]] = spots[beat[2]]
	return result

static func birthday_table(c, at: Vector2) -> void:
	c.prop(Room.TABLE,at,70)
	c.draw_rect(Rect2(at+Vector2(-23,-61),Vector2(45,16)),Color("#f4d0af"))
	for i in 7:
		var candle := at+Vector2(-19+i*5,-63)
		c.draw_line(candle,candle-Vector2(0,6),Color.WHITE,2)
		c.draw_circle(candle-Vector2(0,8),2,Color("#ffb841"))

static func draw(c) -> void:
	var beat := Opening.row(c.stage)
	var map: String = beat[1]
	if c.mode == "cut_to_marco":
		Room.draw_room(c,false)
		c.prop(Room.SPRITES.marco,Vector2(781,431),90)
		return
	if map in ["garden","yard","well"]:
		c.draw_texture_rect(Grounds.COURT,Rect2(Vector2.ZERO,Grounds.SIZE),false)
		if map == "yard":
			for x in [494,697,1004]: c.prop(DUMMY,Vector2(x,374),100)
			c.prop(RACK,Vector2(822,385),90)
		if map == "well":
			for x in range(525,999,119): c.prop(PLOTS,Vector2(x,419),56)
			var wet: bool = c.mode == "rain" or beat[2] == "field"
			c.draw_rect(Rect2(Vector2.ZERO,Grounds.SIZE),Color("#59809a47") if wet else Color("#c193574a"))
			c.draw_line(Vector2(325,529),Vector2(1150,510),Color("#599baf") if wet else Color("#926d4b"),10,true)
			if wet:
				for i in 110:
					var drop := Vector2(fmod(i*177.0-c.clock*100+153600.0,1536),fmod(i*93+c.clock*440,720))
					c.draw_line(drop,drop+Vector2(-3,12),Color("#ceeaf49f"),1.7)
		if beat[0] == "B1":
			for pos in [Vector2(712,437),Vector2(878,442)]:
				c.prop(Room.SPRITES.ailin,pos,60)
			birthday_table(c,Vector2(800,454))
			if beat[2] == "guard": c.draw_rect(Rect2(Vector2.ZERO,Grounds.SIZE),Color("#1d294b80"))
	else:
		Room.draw_room(c,map == "suite")
		if map == "hall":
			for x in [425,587,924,1087]:
				c.prop(COLUMN,Vector2(x,343),170)
				c.prop(FLAG,Vector2(x+44,317),105)
			if beat[0] == "C2":
				c.prop(THRONE,Vector2(755,365),110)
				for x in [620,850]:
					for y in [399,467,535]:
						c.prop(Room.SPRITES.linen,Vector2(x,y),70)
	if map == "suite" and c.flag("solar_ac_purchased"):
		c.draw_rect(Rect2(817,253,99,29),Color("#cfdcd9"))
		for y in [272,276]: c.draw_line(Vector2(825,y),Vector2(908,y),Color("#577a81"),2)
	var spots := marks(c.stage)
	spots.nerisya = c.actor.position
	if c.speaking and beat[0] == "D3":
		spots.livia = c.actor.position+Vector2(-32,-5)
		spots.noa = c.actor.position+Vector2(33,3)
	if beat[0] == "C1" and beat[2] == "clock" and c.speaking:
		spots.livia = c.actor.position+Vector2(-30,5)
	if c.combat.active: spots.gareth = c.combat.enemies[0].position
	var ids := spots.keys()
	ids.sort_custom(func(a,b): return spots[a].y < spots[b].y)
	for id in ids:
		var at: Vector2 = spots[id]
		if id == "nerisya":
			c.draw_person(id)
			if beat[0] == "C2" and map == "hall":
				c.draw_colored_polygon(PackedVector2Array([at+Vector2(-14,-22),at+Vector2(12,-22),at+Vector2(20,-4),at+Vector2(0,0),at+Vector2(-20,-4)]),Color("#c8b5e0"))
				c.draw_arc(at+Vector2(0,-23),19,0.32,2.81,16,Color("#fff0ce"),2)
				c.draw_circle(at+Vector2(0,-56),3,Color("#ebc979"))
		elif id in ["livia","noa"]: Art.draw_character(c,id,at-Vector2(0,17),at.direction_to(c.actor.position))
		elif PEOPLE.has(id): c.prop(PEOPLE[id],at,84)
		elif Room.SPRITES.has(id): c.prop(Room.SPRITES[id],at,77)
		elif PROPS.has(id) and id != "seat": c.prop(PROPS[id],at,60)
	if not c.speaking and c.mode == "":
		c.marker(spots[beat[2]],true)
		if beat[0] == "D3": c.marker(spots.skip,false)
	if c.mode == "duel":
		for bolt in c.combat.skills.bolts: c.draw_line(bolt.p-bolt.dir*18,bolt.p,Color("#ffdfa8"),5)
