extends RefCounted

const Story = preload("res://volume1/story.gd")
const Departure = preload("res://volume1/departure.gd")
# The first conversation runs from E3's existing free-roam checkpoint.
const START := Departure.COMPLETE
const STEPS := [
	["quarters","nerisya","visit_decision","和奈莉茜谈谈艾琳她们的安置"],
	["quarters","livia","visit_roll","找丽薇雅核对名册"],
	["quarters","nerisya","visit_gift","回茶桌边找奈莉茜"],
	["quarters","gate","visit_depart","到宫门口集合"],
	["street","door","visit_arrive","陪奈莉茜沿街向东，到马尔科家"],
	["manor","marco","visit_hearing","到客厅听马尔科答话"],
	["manor","passage","visit_aside","趁两人说话，走到内室"],
	["bedroom","bed","visit_leave_box","替奈莉茜把礼物放好"],
	["manor","nerisya","visit_farewell","回到奈莉茜身边"],
	["manor","door","visit_return","和奈莉茜一起告辞"],
	["street","gate","visit_evening","沿街向西，陪奈莉茜回宫"]
]
const CARRYING := 23
const BOX_PLACED := 28
const COMPLETE := 31
const EXTRA := {"passage":"内室门口","bed":"床沿","bedroom":"马尔科的内室"}
const REMARKS := {"passage":"门帘垂在门边。","bed":"被角整整齐齐地掖着。","nerisya":"一起走吧，诺娅。","livia":"三个人的名字都在这页上。"}

static func events() -> Dictionary:
	var dialogue := [
		[["nerisya","艾琳她们的名字都记好了？那我得去见一见马尔科。"],["noa","要我去请他来吗？"],["nerisya","我亲自去。他家里少了三个人，过继的事，他也该听我亲口说。"]],
		[["livia","你看，三行，各人自己报的差事。厨房那位还特意嘱咐我，把她排在早班。"],["noa","我记住了。陛下回来以前，她们还照常做工？"],["livia","当然。饭可等不了你们回来。"]],
		[["nerisya","诺娅，伸手。这个礼物盒你拿着。"],["noa","这么小，我一只手就捧得住。要递给他吗？"],["nerisya","等我跟他说话，你去把它埋在他房里。算是给他的惩罚。"],["noa","又是叫我埋东西呀。好，我拿着。"]],
		[["nerisya","名册的事说清楚了。走吧。"]],
		[["marco","陛下。让我把门再开大一点。家里只剩我，您得等我自己来应门了。"],["nerisya","门开到这里就够我过啦。我们进去说。"]],
		[["nerisya","艾琳她们三个已经在宫里安顿下来了。我今天来，就是同你说说她们过继的事。"],["marco","您连人数都点清了。看来我再叫她们回来，也得先问过她们自己了。"],["nerisya","是呀。我问过，她们愿意留下。"],["marco","那就请坐吧。杯子在这儿。我从前伸伸手就有人递来，如今连杯柄朝哪边都得自己摆。"]],
		[],
		[["noa","我又不会挖洞……好啦，就放在床底吧。"]],
		[["marco","茶还没喝完呢。"],["nerisya","今天要说的事已经说完了。谢谢你的茶。诺娅，走吗？"],["noa","嗯，我来开门。"]],
		[["marco","那我就送到门口了，陛下。"]],
		[["noa","快到家了。宫门那边已经点灯了。"]]
	]
	var destinations := {"visit_depart":"street","visit_aside":"bedroom","visit_leave_box":"manor","visit_return":"street","visit_evening":"quarters"}
	var result := {}
	for i in STEPS.size():
		var id: String = STEPS[i][2]
		var commands := []
		if id == "visit_arrive": commands.append({"op":"SceneChange","id":"manor"})
		for line in dialogue[i]: commands.append(Story.talk(line[0],line[1]))
		if id == "visit_gift": commands.append(Story.action("take_box"))
		if id == "visit_leave_box": commands.append(Story.action("put_box"))
		if id == "visit_evening": commands.append(Story.action("nightfall"))
		if destinations.has(id): commands.append({"op":"SceneChange","id":destinations[id]})
		if id == "visit_evening":
			commands.append(Story.talk("livia","今早送到宫里的讣告，写的是马尔科的名字。他昨夜过世了。"))
		commands.append(Story.phase(START+i+1))
		result[id] = commands
	return result

static func valid_map(stage: int, map: String) -> bool:
	if stage == COMPLETE: return map in ["quarters","street","manor"]
	return stage > START and stage < COMPLETE and STEPS[stage-START][0] == map

static func residents(stage: int, map: String, companion: Vector2) -> Dictionary:
	var people := Departure.residents(Departure.COMPLETE,map,Vector2.ZERO)
	if map == "quarters" and stage < COMPLETE:
		people.livia = Vector2(660,455)
	if map == "street" and stage < COMPLETE: people.nerisya = companion
	if map == "manor":
		if stage == COMPLETE: people.erase("marco")
		elif stage == START+4:
			people.marco = Vector2(530,440)
			people.nerisya = Vector2(458,482)
		else: people.nerisya = Vector2(890,425)
	return people

static func points(stage: int, map: String, companion: Vector2) -> Dictionary:
	var marks := Departure.points(Departure.COMPLETE,map,Vector2.ZERO)
	for id in Departure.NAMES:
		if id not in ["gate","beds","door"]: marks.erase(id)
	marks.merge(residents(stage,map,companion))
	if map == "bedroom": marks.bed = Vector2(1090,352)
	if map == "manor" and stage == START+6: marks.passage = Vector2(1200,365)
	return marks
