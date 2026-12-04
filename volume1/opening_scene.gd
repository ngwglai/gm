extends RefCounted

const Opening = preload("res://volume1/opening.gd")
const Room = preload("res://volume1/departure_room.gd")
const Grounds = preload("res://volume1/grounds.gd")
const Art = preload("res://scripts/characters/character_art.gd")
const THRONE = preload("res://assets/illustrated/throne.webp")
const FLAG = preload("res://assets/illustrated/banner.webp")
const DUMMY = preload("res://assets/illustrated/dummy.webp")
const RACK = preload("res://assets/illustrated/rack.webp")
const PLOTS = preload("res://assets/illustrated/seedbed.webp")
const DESK = preload("res://assets/illustrated/desk.webp")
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
const PROPS := {"seal":DESK,"model":preload("res://assets/illustrated/terminal.webp"),"receipt":preload("res://assets/illustrated/terminal.webp"),"ledger":preload("res://assets/illustrated/ledger.webp"),"robe":Room.CLOTHES,"ribbon":preload("res://assets/illustrated/ribbon.webp"),"seat":THRONE,"list":DESK,"basket":preload("res://assets/illustrated/basket.webp"),"bed":preload("res://assets/illustrated/rocker.webp"),"well":preload("res://assets/illustrated/well.webp"),"roll":preload("res://assets/illustrated/lectern.webp"),"clock":preload("res://assets/illustrated/clock.webp"),"paper":preload("res://assets/illustrated/ledger.webp"),"book":preload("res://assets/illustrated/ledger.webp"),"order":DESK,"letter":DESK,"field":PLOTS,"canal":preload("res://assets/illustrated/canal.webp"),"skip":Room.LAMP}
const BACKDROPS := {
	"garden": preload("res://assets/illustrated/garden.webp"),
	"yard": preload("res://assets/illustrated/yard.webp"),
	"suite": preload("res://assets/illustrated/suite.webp"),
	"hall": preload("res://assets/illustrated/hall.webp"),
	"office": preload("res://assets/illustrated/office.webp"),
	"house": preload("res://assets/illustrated/house.webp"),
	"well": preload("res://assets/illustrated/well_land.webp"),
}
const PEOPLE := {"maid":Room.SPRITES.linen}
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

# Painted props and actors share the same ground plane. Interaction coordinates
# stay in marks(), independent of decorative furniture and spectators.
static func scenery(beat: Array) -> Array:
	var pieces := []
	match beat[0]:
		"B1":
			pieces.append_array([[Vector2(712,437),Room.SPRITES.guest,60],
				[Vector2(878,442),Room.SPRITES.orphan,60],
				[Vector2(800,454),preload("res://assets/illustrated/cake.webp"),86]])
		"C2":
			if beat[1] == "hall":
				pieces.append([Vector2(755,365),THRONE,110])
				for x in [620,850]:
					for y in [399,467,535]:
						pieces.append([Vector2(x,y),Room.SPRITES.linen,68])
		"D1":
			for x in [494,697,1004]:
				pieces.append([Vector2(x,374),DUMMY,100])
			pieces.append([Vector2(822,385),RACK,90])
		"D2":
			if beat[1] == "well":
				for x in range(525,999,119):
					pieces.append([Vector2(x,419),PLOTS,56])
	return pieces

static func draw(c) -> void:
	var beat := Opening.row(c.stage)
	var map: String = beat[1]
	if c.mode == "cut_to_marco":
		Room.draw_room(c,false)
		c.prop(Room.SPRITES.marco,Vector2(781,431),90)
		return
	c.draw_texture_rect(BACKDROPS[map],Rect2(Vector2.ZERO,Grounds.SIZE),false)
	if map == "well":
		var wet: bool = c.mode == "rain" or beat[2] == "field"
		c.draw_rect(Rect2(Vector2.ZERO,Grounds.SIZE),Color("#59809a47") if wet else Color("#c1935720"))
		c.draw_line(Vector2(325,529),Vector2(1150,510),Color("#599baf") if wet else Color("#926d4b"),8,true)
		if wet:
			for i in 110:
				var drop := Vector2(fmod(i*177.0-c.clock*100+153600.0,1536),fmod(i*93+c.clock*440,720))
				c.draw_line(drop,drop+Vector2(-3,12),Color("#ceeaf49f"),1.7)
	if beat[0] == "B1" and beat[2] == "guard":
		c.draw_rect(Rect2(Vector2.ZERO,Grounds.SIZE),Color("#1d294b80"))
	if map == "suite" and c.flag("solar_ac_purchased"):
		c.draw_texture_rect(preload("res://assets/illustrated/air.webp"),Rect2(817,253,99,35),false)
	var spots := marks(c.stage)
	spots.nerisya = c.actor.position
	if c.speaking and beat[0] == "D3":
		spots.livia = c.actor.position+Vector2(-32,-5)
		spots.noa = c.actor.position+Vector2(33,3)
	if beat[0] == "C1" and beat[2] == "clock" and c.speaking:
		spots.livia = c.actor.position+Vector2(-30,5)
	if c.combat.active: spots.gareth = c.combat.enemies[0].position
	var pieces := scenery(beat)
	for id in spots:
		pieces.append([spots[id],id])
	pieces.sort_custom(func(a,b): return a[0].y < b[0].y)
	for piece in pieces:
		var at: Vector2 = piece[0]
		if piece.size() == 3:
			c.prop(piece[1],at,piece[2])
			continue
		var id: String = piece[1]
		if id == "nerisya":
			c.draw_person(id)
		elif id in ["livia","noa"]: Art.draw_character(c,id,at-Vector2(0,17),at.direction_to(c.actor.position))
		elif id == "gareth" and c.combat.active:
			c.prop(preload("res://assets/illustrated/gareth_guard.webp"),at,79)
		elif PEOPLE.has(id): c.prop(PEOPLE[id],at,84)
		elif Room.SPRITES.has(id): c.prop(Room.SPRITES[id],at,77)
		elif PROPS.has(id) and id != "seat": c.prop(PROPS[id],at,60)
	if not c.speaking and c.mode == "":
		c.marker(spots[beat[2]],true)
		if beat[0] == "D3": c.marker(spots.skip,false)
	if c.combat.active and c.mode == "duel":
		var rival = c.combat.enemies[0]
		var bar := Rect2(rival.position-Vector2(28,97),Vector2(56,5))
		c.draw_rect(bar,Color("#292336"))
		bar.size.x *= clampf(rival.pools.hp/float(rival.profile.max.hp),0,1)
		c.draw_rect(bar,Color("#efb986"))
		for bolt in c.combat.skills.bolts: Art.draw_bolt(c,bolt.p,bolt.dir)
