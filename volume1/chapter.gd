extends Node2D

const Opening = preload("res://volume1/opening.gd")
const OpeningScene = preload("res://volume1/opening_scene.gd")
const Aftermath = preload("res://volume1/aftermath.gd")
const Visit = preload("res://volume1/visit.gd")
const Departure = preload("res://volume1/departure.gd")
const Room = preload("res://volume1/departure_room.gd")
const Grounds = preload("res://volume1/grounds.gd")
const Story = preload("res://volume1/story.gd")
const Art = preload("res://scripts/characters/character_art.gd")
const DOG := preload("res://assets/illustrated/dog.webp")
const MERCHANT := preload("res://assets/illustrated/merchant.webp")
const STRANGER := preload("res://assets/illustrated/stranger.webp")
const Runner = preload("res://systems/event_runner.gd")
const Combat = preload("res://systems/combat.gd")
var ui := preload("res://volume1/interface.gd").new()
var party := preload("res://systems/party.gd").new()
var combat: RefCounted
var battle_bounds := Rect2()
var encounter_enemy_position := Vector2.ZERO
var runner := Runner.new(self,Story.events())
var camera := Camera2D.new()
var sound := AudioStreamPlayer.new()
var map_id := "court"
var stage := 0
var clues := {}
var screen := "title"
var opening_intro := true
var mode := ""
var clock := 0.0
var velocity := Vector2.ZERO
var focus := Vector2.ZERO
var camera_override := false
var progress := 0.0
var plucked := false
var advance := false
var speaking := false
var notice := ""
var notice_time := 0.0
var target := ""
var last_saved := true
var actor:
	get: return party.actors[party.controlled]

func _ready() -> void:
	runner.catalog.merge(Opening.events())
	runner.catalog.merge(Departure.events())
	runner.catalog.merge(Visit.events())
	runner.catalog.merge(Aftermath.events())
	add_child(camera)
	camera.zoom = Vector2.ONE * 1.13
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1536
	camera.limit_bottom = 720
	add_child(ui)
	add_child(sound)
	ui.chosen.connect(choose)
	runner.finished.connect(finished)
	reset_chapter()
	title()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--chapter="):
			var code := arg.trim_prefix("--chapter=").to_upper()
			if not Opening.TITLES.has(code) and code != "E2": continue
			SaveManager.set_storage_directory_override("user://chapter_preview/"+code)
			if code == "E2": choose("start")
			else:
				for s in range(Opening.FIRST, Opening.FIRST+Opening.STEPS.size()):
					if Opening.row(s)[0] == code:
						begin_opening(s)
						break

func read_phase2_catalog(id: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/phase2/%s.json" % id))
	return value if value is Dictionary else {}

func reset_chapter() -> void:
	party = preload("res://systems/party.gd").new()
	combat = Combat.new(party,read_phase2_catalog("skills"),read_phase2_catalog("enemies"))
	battle_bounds = Rect2()
	encounter_enemy_position = Vector2.ZERO
	party.actors.livia.present = false
	party.actors.nerisya.position = Vector2(520,465)
	party.actors.noa.position = Vector2(1030,526)
	party.actors.noa.facing = Vector2.UP
	map_id = "court"
	stage = 0
	clues = {}
	clear_motion()

func clear_motion() -> void:
	mode = ""
	speaking = false
	advance = false
	plucked = false
	progress = 0
	camera_override = false
	velocity = Vector2.ZERO
	ui.dialog_box.hide()

func saved_chapter() -> Dictionary:
	var s := SaveManager.load_volume1()
	if not s.has_all(["stage","map","party","clues"]): return {}
	var e3: bool = s.get("chapter") == "v1.e3"
	var e4: bool = s.get("chapter") == "v1.e4"
	var e5: bool = s.get("chapter") == "v1.e5"
	if Opening.valid(int(s.stage)):
		var beat := Opening.row(int(s.stage))
		if s.get("chapter") != "v1."+beat[0].to_lower() or s.map != beat[1]: return {}
	elif e5:
		if int(s.stage) <= Aftermath.START or int(s.stage) > Aftermath.COMPLETE or s.map not in ["quarters","manor","street"]: return {}
	elif e4:
		if not Visit.valid_map(int(s.stage),s.map): return {}
	elif e3:
		if not Departure.valid_map(int(s.stage),s.map): return {}
	elif s.get("chapter") != "v1.e2" or int(s.stage) < 0 or int(s.stage) >= Story.GOALS.size() or not s.map in ["court","street"]: return {}
	if not s.party is Dictionary or not s.party.has_all(["actors","view","control","camera","passenger","pusher","input"]): return {}
	if not s.clues is Dictionary or not s.party.actors is Dictionary: return {}
	for id in party.actors:
		var saved: Variant = s.party.actors.get(id)
		if not saved is Dictionary or not saved.has_all(["pos","face","pools","present","seated","skills","cooldowns"]): return {}
		if not preload("res://systems/command_schema.gd").pair(saved.pos) or not preload("res://systems/command_schema.gd").pair(saved.face): return {}
		if not saved.pools is Dictionary or not saved.skills is Array or not saved.cooldowns is Dictionary: return {}
	var expected := "noa" if e3 or e4 or e5 or int(s.stage) in range(3,10) else "nerisya"
	if s.party.control != expected or s.party.camera != expected or s.party.view != expected: return {}
	return s

func title() -> void:
	screen = "title"
	opening_intro = true
	var choices := {}
	if not saved_chapter().is_empty(): choices["continue"] = "继续上次旅程"
	choices["new"] = "从卷首开始"
	choices["world"] = "进入既有王都世界"
	ui.menu("阿尔维恩王国　 /　 第一卷", "七支蜡烛","诺娅伸手护住火苗。长桌那头，奈莉茜给父王留了一把椅子。",choices)
	camera.position = Vector2(920,360)

func choose(id: String) -> void:
	match id:
		"world": get_tree().change_scene_to_file("res://world/world.tscn")
		"new":
			screen = "intro"
			ui.menu("第一卷　 /　 B1","七岁的生日","长桌搬进了花园。孤儿院的客人快到了，薇雅正等你来铺桌布。",{"birthday":"去花园","title":"返回标题"})
		"birthday": begin_opening(Opening.FIRST)
		"kite":
			opening_intro = false
			screen = "intro"
			ui.menu("第一卷　 /　 E2","宫苑的午后","罗兰正在追查腐败。宫墙之内，诺娅踮起脚，又往树冠里看了一眼。",{"start":"走进小院","title":"返回标题"})
		"start":
			reset_chapter()
			clues = Opening.prior(0)
			play()
			save_game()
		"continue":
			var saved := saved_chapter()
			if saved.is_empty():
				title()
				return
			restore(saved)
			if stage == 11: completion()
			else: play()
		"departure":
			if stage != 11 or screen != "complete": return
			stage = Departure.FIRST
			switch_actor("noa")
			change_map("manor")
			play()
			save_game()
		"resume": play()
		"review": play()
		"title":
			if screen == "pause": save_game()
			title()

func play() -> void:
	screen = "play"
	ui.play()
	camera.position = actor.position
	refresh()

func completion() -> void:
	screen = "complete"
	ui.menu("第一卷　 /　 章节完成","挂在树上的风筝","奈莉茜给了她一份力气。取回风筝、抱紧材料翻过矮墙的，都是诺娅自己。",{"departure":"下一章 · 艾琳出走","review":"重访宫苑","kite":"重新游玩本章","title":"返回标题"})

func begin_opening(at_stage: int) -> void:
	reset_chapter()
	stage = at_stage
	map_id = Opening.row(stage)[1]
	actor.position = Vector2(474,499)
	clues = Opening.prior(stage)
	play()
	save_game()

func snapshot() -> Dictionary:
	if stage < 0:
		return {"chapter":"v1."+Opening.row(stage)[0].to_lower(),"stage":stage,"map":map_id,"party":party.snapshot(),"clues":clues.duplicate(true)}
	return {"chapter":"v1.e5" if stage > Aftermath.START else "v1.e4" if stage > Visit.START else "v1.e3" if stage >= Departure.FIRST else "v1.e2","stage":stage,"map":map_id,"party":party.snapshot(),"clues":clues.duplicate(true)}

func restore(s: Dictionary) -> void:
	clear_motion()
	if combat != null:
		combat.reset()
	battle_bounds = Rect2()
	encounter_enemy_position = Vector2.ZERO
	stage = int(s.stage)
	map_id = s.map
	clues = s.clues.duplicate(true)
	if stage >= 0 and not clues.has("e1_complete"):
		clues.merge(Opening.prior(0))
	party.restore(s.party)
	party.input_enabled = true

func save_game() -> void:
	var s: Dictionary = snapshot() if runner.active == "" else runner.checkpoint
	last_saved = SaveManager.save_volume1(s)
	notify("已保存到安全落点" if last_saved else "存档写入失败，请检查磁盘后重试")

func notify(message: String) -> void:
	notice = message
	notice_time = 2.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and screen in ["play","pause"]:
		save_game()

func set_control(enabled: bool) -> void:
	party.input_enabled = enabled
	velocity = Vector2.ZERO

func flag(id: String) -> Variant:
	return clues.get(id,false)

func empowered() -> bool:
	return "e2_strength" in party.actors.noa.skills

func switch_actor(id: String) -> void:
	for channel in ["control","view","camera"]:
		party.select(channel,id)
	notify("现在操作　"+Story.NAMES[id])
	chime(1.3)

func change_map(id: String) -> void:
	var previous_map := map_id
	map_id = id
	actor.position = Grounds.COURT_GATE - Vector2(0,90) if id == "court" else Grounds.STREET_GATE + Vector2(98,25)
	if stage >= Departure.FIRST:
		match id:
			"bedroom": actor.position = Vector2(430,440)
			"manor","quarters": actor.position = Vector2(405,480)
			"street": actor.position = Vector2(1140,395) if previous_map == "manor" else Vector2(285,395)
	if stage > Visit.START and id == "street":
		party.actors.nerisya.position = actor.position + Vector2(0,-44)
	if stage == Visit.COMPLETE-1 and id == "quarters": actor.position = Vector2(646,497)
	if previous_map == "bedroom" and id == "manor": actor.position = Vector2(1195,380)
	actor.facing = Vector2.UP if id == "court" else Vector2.RIGHT
	velocity = Vector2.ZERO
	camera.position = actor.position
	chime(0.8)

func residents() -> Dictionary:
	if stage >= Aftermath.START: return Aftermath.residents(stage,map_id)
	if stage > Visit.START: return Visit.residents(stage,map_id,party.actors.nerisya.position)
	return Departure.residents(stage,map_id,actor.position)

func points() -> Dictionary:
	if stage < 0: return OpeningScene.marks(stage)
	if stage >= Aftermath.START:
		var marks := Visit.points(Visit.COMPLETE,map_id,Vector2.ZERO)
		marks.merge(residents(),true)
		return marks
	if stage > Visit.START: return Visit.points(stage,map_id,party.actors.nerisya.position)
	if stage >= Departure.FIRST: return Departure.points(stage,map_id,actor.position)
	if map_id == "street":
		if stage == 8: return {"alley":Grounds.ALLEY}
		return {"stall":Grounds.STALL,"wall":Grounds.WALL,"gate":Grounds.STREET_GATE}
	var result := {"root":Grounds.TRUNK,"kite":Vector2(1212,446),"thread":Vector2(1227,539),"flowers":Grounds.DOG,"south":Grounds.COURT_GATE}
	var other := "noa" if party.controlled == "nerisya" else "nerisya"
	result[other] = party.actors[other].position
	if stage >= 10:
		result.erase("flowers")
		result.dog = Grounds.DOG
	return result

func nearest() -> String:
	var best := ""
	var distance := 75.0
	var marks := points()
	for id in marks:
		var d: float = actor.position.distance_to(marks[id])
		if d < distance:
			distance = d
			best = id
	return best

func rule(id: String) -> Array:
	if stage >= Aftermath.START and stage < Aftermath.COMPLETE:
		var step: Array = Aftermath.STEPS[stage-Aftermath.START]
		if map_id == step[0] and id == step[1]:
			return [id,stage,"noa",step[3],step[2]]
	if stage >= Visit.START and stage < Visit.COMPLETE:
		var step: Array = Visit.STEPS[stage-Visit.START]
		if map_id == step[0] and id == step[1]:
			return [id,stage,"noa",step[3],step[2]]
	if stage >= Departure.FIRST:
		if stage < Departure.COMPLETE:
			var step: Array = Departure.STEPS[stage-Departure.FIRST]
			if id == step[0]: return [id,stage,"noa",Departure.NAMES[id],step[1]]
		return []
	for row in Story.RULES:
		if row[0] == id and row[1] == stage and row[2] == party.controlled:
			if row[4] in ["climb","vault"] and not empowered(): continue
			return row
	return []

func interact() -> void:
	if stage < 0:
		var id := nearest()
		var beat := Opening.row(stage)
		if id == beat[2]: runner.start(Opening.event_id(stage))
		elif id == "skip":
			clues.massage_skipped = true
			enter_next_opening(Opening.next(stage))
			save_game()
		elif id != "":
			notify(Opening.REMARKS.get(id,"身边的人安静地等待着。"))
		return
	if stage == 4:
		runner.start("inspect")
		return
	var id := nearest()
	if id == "": return
	var row := rule(id)
	if not row.is_empty():
		runner.start(row[4])
		return
	if stage >= Departure.FIRST:
		if (stage == Departure.COMPLETE or stage >= Aftermath.START) and id in ["gate","door"]:
			change_map(("quarters" if id == "gate" else "manor") if map_id == "street" else "street")
			save_game()
		elif stage >= Aftermath.START: notify(Aftermath.REMARKS.get(id,Departure.SMALL_TALK.get(id,"门外安静了下来。")))
		else: notify(Visit.REMARKS.get(id,Departure.SMALL_TALK.get(id,"先把手边的事办好。")) if stage > Visit.START else Departure.SMALL_TALK[id])
		return
	var message := ""
	match id:
		"south","gate":
			if stage in [5,9,10,11] and (party.controlled == "noa" or stage == 11):
				change_map("court" if map_id == "street" else "street")
				save_game()
				return
			message = "先去看看诺娅在等什么。" if stage < 5 else "直路上有人，只能沿矮墙绕过去。"
		"noa": message = "你看，树冠右边！那一角红色就是我的风筝。" if stage < 3 else "刚才那只狗，还在护着它的宝贝呢。"
		"root": message = "低枝正好能借力。让诺娅自己来吧。" if stage < 3 else "枝头已经空了。"
		"kite": message = "红布角在枝头轻轻抖动。" if stage < 4 else "树叶间再也看不到那抹红色了。"
		"thread":
			clues.thread = true
			message = "树皮上绕着一截断线，细丝在风里散开。"
		"wall":
			clues.wall = true
			message = "诺娅抬手比了比墙沿。另一边是通宫门的小巷。"
		"stall": message = "摊主指了指她怀里的竹条和线束，都配齐了。"
		"nerisya": message = "去吧，我在院子里等你。"
		"dog","flowers": message = "花圃边有几枚小小的爪印。"
	notify(message)
	save_clue(id)

func save_clue(id: String) -> void:
	if id in ["wall","thread"]:
		last_saved = SaveManager.save_volume1(snapshot())

func nearest_enemy() -> Variant:
	if combat == null:
		return null
	var closest: Variant = null
	var distance := INF
	for enemy in combat.enemies:
		if not enemy.alive():
			continue
		var candidate: float = actor.position.distance_to(enemy.position)
		if candidate < distance:
			distance = candidate
			closest = enemy
	return closest

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if screen != "play": return
	if combat.active:
		var skill := ""
		match event.keycode:
			KEY_1: skill = "strike"
			KEY_2: skill = "rush"
			KEY_3: skill = "sweep"
		if stage < 0:
			skill = {KEY_1:"star",KEY_2:"ray",KEY_3:"nova"}.get(event.keycode,"")
		if skill != "":
			var enemy = nearest_enemy()
			if enemy != null and combat.cast(skill,enemy.position):
				chime(1.2 if skill == "rush" else 1.45)
			get_viewport().set_input_as_handled()
			return
	match event.keycode:
		KEY_ESCAPE:
			save_game()
			if runner.active != "": runner.cancel()
			screen = "pause"
			ui.menu("旅途手记　 /　 暂停","歇一会儿",notice,{"resume":"继续探索","title":"返回标题"})
		KEY_F5: save_game()
		KEY_E,KEY_SPACE,KEY_ENTER:
			if speaking or mode in ["pluck","terminal"]: advance = true
			elif runner.active == "": interact()
		_: return
	get_viewport().set_input_as_handled()

func direction() -> Vector2:
	var h := Input.get_axis("ui_left","ui_right") + int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	var v := Input.get_axis("ui_up","ui_down") + int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	if h != 0: return Vector2(signf(h),0)
	return Vector2(0,signf(v))

func walk(delta: float) -> void:
	var input := direction()
	var speed := 221.0 if party.controlled == "noa" else 178.0
	if input != Vector2.ZERO: actor.facing = input
	velocity = velocity.move_toward(input*speed,delta*(1350 if input == Vector2.ZERO else 980))
	var next: Vector2 = actor.position + velocity*delta
	if stage < 0:
		actor.position = next.clamp(Vector2(285,354),Vector2(1200,555))
		return
	var other = party.actors.noa if party.controlled == "nerisya" else party.actors.nerisya
	if stage >= Departure.FIRST:
		var allowed := Grounds.can_walk(map_id,next,stage) if map_id == "street" else Rect2(215,330,1095,248).has_point(next)
		if allowed and stage > Visit.START:
			for at in residents().values():
				if next.distance_to(at) < 25 and next.distance_to(at) < actor.position.distance_to(at):
					allowed = false
					break
		if allowed: actor.position = next
		else: velocity = Vector2.ZERO
		if map_id == "street" and stage > Visit.START and stage < Visit.COMPLETE:
			var queen = party.actors.nerisya
			var offset := Vector2(-53 if stage == Visit.START+4 else 53,-34)
			var goal: Vector2 = (actor.position + offset).clamp(Vector2(103,346),Vector2(1456,442))
			var step: Vector2 = queen.position.move_toward(goal,delta*235)
			if step.distance_to(actor.position) >= 26 and queen.position.distance_to(step) > 0.01:
				queen.facing = queen.position.direction_to(step)
				queen.position = step
		return
	var clear := Grounds.can_walk(map_id,next,stage)
	if map_id == "court":
		clear = clear and next.distance_to(other.position) >= 28
		if stage >= 10: clear = clear and next.distance_to(Grounds.DOG) >= 27
	else:
		clear = clear and next.distance_to(Grounds.STALL) >= 22
	if combat.active:
		clear = clear and battle_bounds.has_point(next)
	if clear:
		actor.position = next
	else: velocity = Vector2.ZERO
	if stage == 6 and map_id == "street" and not combat.active and runner.active == "" and actor.position.distance_to(Grounds.STALL) > 105:
		runner.start("ambush")

# Walk back along the open path while Noa is busy. The same position persists off camera.
func return_to_arcade(delta: float) -> void:
	if stage < 3 or stage >= 10: return
	var mage = party.actors.nerisya
	var goal := Vector2(508,539)
	var next: Vector2 = mage.position.move_toward(goal,delta*70)
	if map_id == "court" and next.distance_to(party.actors.noa.position) < 31: return
	if Grounds.can_walk("court",next,stage):
		if mage.position.distance_to(next)>0.01: mage.facing = mage.position.direction_to(next)
		mage.position = next

func _physics_process(delta: float) -> void:
	clock += delta
	if screen == "play":
		notice_time -= delta
		if combat.active:
			party.tick(delta)
			if party.input_enabled:
				walk(delta)
			combat.tick(delta)
		if runner.active != "":
			runner.tick(delta)
		elif party.input_enabled:
			walk(delta)
			return_to_arcade(delta)
		camera.position = camera.position.lerp(focus if camera_override else actor.position,1-exp(-6*delta))
		refresh()
	queue_redraw()

func refresh() -> void:
	ui.caption.visible = not speaking
	if stage < 0:
		var beat := Opening.row(stage)
		ui.banner.text = "%s · %s　/　%s" % [beat[0],Opening.TITLES[beat[0]],Opening.PLACES[map_id]]
		ui.objective.text = beat[3]
		ui.caption.text = "奈莉茜　　F5 保存　　Esc 旅途手记"
		target = nearest()
		if combat.active:
			ui.hint.text = "方向键移动　　1 星矢　　2 星轨　　3 星落"
			ui.objective.text = "与加雷斯决斗 · 向团长施放魔法"
		elif speaking: ui.hint.text = "E　继续交谈"
		elif mode == "terminal": ui.hint.text = "交易终端　·　E 确认订购太阳能空调" if beat[2] == "receipt" else "交易终端　·　E 接通历史咨询服务"
		elif mode == "rain": ui.hint.text = "按住 ↑ 或 W　凝聚雨云"
		elif notice_time > 0: ui.hint.text = notice
		elif target != "": ui.hint.text = "E　"+Opening.NAMES.get(target,target)
		else: ui.hint.text = "方向键 / WASD　接近金色标记　　 E　互动"
		return
	if combat.active:
		var enemy = nearest_enemy()
		var enemy_hp := 0
		var enemy_max := 0
		if enemy != null:
			enemy_hp = int(enemy.pools.hp)
			enemy_max = int(enemy.profile.max.hp)
		ui.banner.text = "街口　 /　 遭遇战"
		ui.objective.text = "击退袭击者，保护修理材料"
		ui.caption.text = "诺娅 HP %d/%d　　袭击者 HP %d/%d" % [int(actor.pools.hp),int(actor.profile.max.hp),enemy_hp,enemy_max]
		ui.hint.text = "WASD 移动　　1 近身打击　　2 突进　　3 回旋击"
		return
	if stage >= Departure.FIRST:
		ui.banner.text = "第一卷 · 艾琳出走　 /　"+str(Departure.PLACES.get(map_id,""))
		if stage >= Aftermath.START:
			ui.banner.text = "第一卷 · 舆论收尾　 /　"+str(Departure.PLACES.get(map_id,""))
			ui.objective.text = "舆论收尾 · 自由探索" if stage == Aftermath.COMPLETE else Aftermath.STEPS[stage-Aftermath.START][3]
		elif stage > Visit.START:
			ui.banner.text = "第一卷 · 访问　 /　"+str(Departure.PLACES.get(map_id,Visit.EXTRA.get(map_id,"")))
			ui.objective.text = "访问结束 · 自由探索" if stage == Visit.COMPLETE else Visit.STEPS[stage-Visit.START][3]
		elif stage == Visit.START: ui.objective.text = "自由探索 · 去王宫找奈莉茜谈谈"
		else: ui.objective.text = Departure.GOALS[stage-Departure.FIRST]
		ui.caption.text = "诺娅　　F5 保存　　Esc 旅途手记"
		target = nearest()
		if speaking: ui.hint.text = "E　继续交谈"
		elif notice_time > 0: ui.hint.text = notice
		elif target != "": ui.hint.text = "E　"+str(Departure.NAMES.get(target,Visit.EXTRA.get(target,Aftermath.NAMES.get(target,target))))
		else: ui.hint.text = "方向键 / WASD　移动　　 E　调查或交谈"
		return
	ui.banner.text = "%s　 /　 %s%s" % ["宫苑小院" if map_id == "court" else "街口",Story.NAMES[party.controlled],"　✧ 强化中" if party.controlled == "noa" and empowered() else ""]
	ui.objective.text = Story.GOALS[stage]
	var cargo := ""
	if stage >= 6: cargo = "破损风筝 · 竹条和线束　　 "
	elif stage >= 4: cargo = "破损风筝　　 "
	ui.caption.text = cargo+"F5 保存　　Esc 旅途手记"
	target = nearest()
	if speaking: ui.hint.text = "E　继续交谈"
	elif mode != "": ui.hint.text = {"ascend":"按住 ↑ 或 W 攀向树枝","pluck":"E　伸手取下风筝","descend":"按住 ↓ 或 S 沿枝落地","vault":"按住 ↑ 或 W 蹬墙翻越","dig":"小狗用鼻尖推拢泥土……","cast":"强化魔法正在传递……","block":"一道人影拦住了归路……"}.get(mode,"")
	elif stage == 4: ui.hint.text = "E　检查怀中的风筝"
	elif notice_time > 0: ui.hint.text = notice
	elif target != "":
		var row := rule(target)
		ui.hint.text = "E　" + (str(row[3]) if not row.is_empty() else str(Story.MARKS[target]))
	else: ui.hint.text = "方向键 / WASD　移动　　 E　调查或交谈"

func visual_identity(id: String) -> String:
	if id == "nerisya" and stage < 0 and Opening.row(stage)[0] == "C2" and map_id == "hall":
		return "queen"
	return id

func expression_for(id: String) -> String:
	if id == "marco" and runner.active == "rebuke": return "marco_stern"
	if id == "roland" and runner.active == "af_pause": return "roland_worried"
	if id == "ailin" and runner.active == "welcome": return "ailin_relief"
	if id == "noa" and runner.active == "visit_leave_box": return "noa_confused"
	if stage >= 0: return ""
	var beat := Opening.row(stage)
	if id == "nerisya" and (beat[2] == "guard" and beat[0] == "B1" or beat[0] == "B2" and beat[2] == "model"):
		return "nerisya_sad"
	if id == "nerisya" and beat[0] == "C1" and beat[2] == "clock": return "nerisya_shy"
	if id == "gareth" and beat[0] == "D1" and beat[2] == "gareth" and not Opening.is_duel(stage): return "gareth_respect"
	if id == "noa" and beat[0] == "B1": return "noa_smile"
	if id == "livia" and beat[0] in ["B1","D3"]: return "livia_smile"
	return ""

func command(c: Dictionary, state: Dictionary, delta: float) -> int:
	match c.op:
		"Dialogue":
			if not state.has("open"):
				state.open = true
				speaking = true
				if stage >= Visit.START and c.actor != "noa":
					var people := points()
					if people.has(c.actor): actor.facing = actor.position.direction_to(people[c.actor])
				advance = false
				var speaker_name: String = Opening.NAMES.get(c.actor,"") if stage < 0 else Story.NAMES.get(c.actor,Departure.NAMES.get(c.actor,Aftermath.NAMES.get(c.actor,"")))
				ui.dialogue(visual_identity(c.actor),speaker_name,c.id,expression_for(c.actor))
			if not advance: return Runner.PENDING
			advance = false
			speaking = false
			ui.dialog_box.hide()
		"Camera":
			camera_override = true
			focus = Vector2(c.to[0],c.to[1])
		"Activity": return activity(c.id,state,delta)
		"CharacterSwitch": switch_actor(c.actor)
		"SceneChange": change_map(c.id)
		"SetFlag":
			if stage < 0:
				Opening.record(stage,clues)
				enter_next_opening(int(c.value))
				return Runner.DONE
			stage = c.value
			if stage == Departure.COMPLETE:
				clues.e3_complete = true
				clues.e4_ready = true
			if stage == Visit.COMPLETE:
				clues.marco_dead = true
				clues.e4_complete = true
				clues.e5_ready = true
			match stage:
				Aftermath.START+1: clues.nerisya_announced_accident = true
				Aftermath.START+3: clues.livia_suspects = true
				Aftermath.START+4: clues.nerisya_deflected_question = true
				Aftermath.START+5: clues.roland_uneasy = true
				Aftermath.COMPLETE:
					clues.roland_accepts_result = true
					clues.e5_complete = true
			if stage == 3: party.actors.noa.skills.append("e2_strength")
			if stage == 11: party.actors.noa.skills.erase("e2_strength")
		_: return Runner.FAILED
	return Runner.DONE

func enter_next_opening(next_stage: int) -> void:
	stage = next_stage
	if stage == 0:
		map_id = "court"
		actor.position = Vector2(520,465)
		actor.facing = Vector2.DOWN
		actor.cooldowns.clear()
		actor.recover("hp",actor.profile.max.hp)
	else:
		var location: String = Opening.row(stage)[1]
		if map_id != location:
			map_id = location
			actor.position = Vector2(474,499)
	camera.position = actor.position

func duel(state: Dictionary) -> int:
	if not state.has("started") or combat.result == "defeat":
		state.started = true
		actor.recover("hp",actor.profile.max.hp)
		for skill in ["star","ray","nova"]: combat.skills.unlock(actor,skill)
		combat.templates["gareth"] = {"name":"加雷斯","role":"enemy","max":{"hp":15,"mp":0,"sp":40},"speed":104,"reach":44,"notice":600,"damage":6,"cooldown":1.2}
		if not combat.start({"actor":"nerisya","enemy":"gareth","start":[665,463],"spawns":[[922,463]]}): return Runner.FAILED
		set_control(true)
		return Runner.PENDING
	if combat.active: return Runner.PENDING
	set_control(false)
	actor.cooldowns.clear()
	chime(1.55)
	return Runner.DONE if combat.result == "victory" else Runner.FAILED

func resolve_battle_dash(_origin: Vector2,target: Vector2,_assist: bool) -> Vector2:
	return target.clamp(battle_bounds.position,battle_bounds.end-Vector2.ONE)

func start_street_battle(start_position: Vector2) -> bool:
	for skill in ["strike","rush","sweep"]:
		if not combat.skills.unlock(party.actors.noa,skill):
			return false
	var left := maxf(813.0,start_position.x-260.0)
	var right := minf(1460.0,start_position.x+260.0)
	battle_bounds = Rect2(left,345.0,maxf(80.0,right-left),100.0)
	combat.skills.dash_resolver = Callable(self,"resolve_battle_dash")
	var enemy_x := maxf(left+70.0,start_position.x-150.0)
	encounter_enemy_position = Vector2(enemy_x,clampf(start_position.y,360.0,430.0))
	var spec := {
		"actor":"noa",
		"enemy":"street_ruffian",
		"start":[start_position.x,start_position.y],
		"spawns":[[encounter_enemy_position.x,encounter_enemy_position.y]],
		"allow_switch":false
	}
	if not combat.start(spec):
		return false
	set_control(true)
	return true

func street_battle(state: Dictionary) -> int:
	var battle_start: Vector2 = actor.position
	if not state.has("battle_initialized"):
		state.battle_initialized = true
		state.battle_start = actor.position
	else:
		battle_start = state.battle_start
	if not state.has("battle_started"):
		state.battle_started = true
		if not start_street_battle(battle_start):
			return Runner.FAILED
		notify("保护好风筝和修理材料！")
		return Runner.PENDING
	if combat.active:
		return Runner.PENDING
	if combat.result == "defeat":
		actor.recover("hp",actor.profile.max.hp)
		actor.cooldowns.clear()
		actor.position = battle_start
		if not start_street_battle(battle_start):
			return Runner.FAILED
		notify("诺娅稳住了脚步，再次迎上袭击者。")
		return Runner.PENDING
	if combat.result == "victory":
		clues.street_fight_won = true
		set_control(false)
		mode = ""
		velocity = Vector2.ZERO
		chime(1.55)
		return Runner.DONE
	return Runner.FAILED

func activity(id: String,state: Dictionary,delta: float) -> int:
	if not state.has("start"):
		state.start = actor.position
		state.elapsed = 0.0
		mode = id
		progress = 0
		advance = false
		if id == "nightfall": chime(0.28)
		if id == "block":
			actor.facing = Vector2.LEFT
			encounter_enemy_position = Vector2(maxf(813.0,actor.position.x-150.0),actor.position.y)
		if id in ["ascend","vault","cast"]: chime(1.0)
	if id == "cut_to_marco":
		camera_override = true
		focus = Vector2(780,420)
		return Runner.DONE
	if id == "terminal":
		if not advance: return Runner.PENDING
		mode = ""
		advance = false
		chime(1.45)
		return Runner.DONE
	if id == "rain" and direction().y >= 0: return Runner.PENDING
	if id == "duel": return duel(state)
	if id == "battle":
		return street_battle(state)
	var step := delta
	match id:
		"ascend","vault":
			if direction().y >= 0: step = 0
		"descend":
			if direction().y <= 0: step = 0
		"pluck":
			if not advance: return Runner.PENDING
			plucked = true
			chime(1.55)
			step = 2
	state.elapsed += step
	progress = clampf(state.elapsed / (1.45 if id in ["ascend","descend","vault"] else 0.85),0,1)
	match id:
		"block":
			var backstep: Vector2 = state.start + Vector2(12*progress,0)
			if Grounds.can_walk(map_id,backstep,stage): actor.position = backstep
		"ascend": actor.position = state.start.lerp(Grounds.BRANCH,progress)
		"descend": actor.position = state.start.lerp(Grounds.TRUNK+Vector2(0,20),progress)
		"vault": actor.position = state.start.lerp(Grounds.LANDING,progress) - Vector2(0,95*sin(PI*progress))
	if progress < 1: return Runner.PENDING
	mode = ""
	advance = false
	return Runner.DONE

func finished(_id: String,outcome: String) -> void:
	clear_motion()
	if outcome == "complete":
		save_game()
		if last_saved and _id in ["strengthen","return"]:
			notify("交接完成　·　现在操作"+Story.NAMES[party.controlled])
		if stage == 11: completion()

func _exit_tree() -> void:
	sound.stop()

func chime(pitch: float) -> void:
	sound.stream = preload("res://volume1/art/chime.wav")
	sound.pitch_scale = pitch
	sound.volume_db = -15
	sound.play()

func prop(texture: Texture2D, foot: Vector2, height: float, tilt := 0.0) -> void:
	var width := height*texture.get_width()/texture.get_height()
	draw_set_transform(foot,tilt)
	draw_texture_rect(texture,Rect2(-width/2,-height,width,height),false)
	draw_set_transform(Vector2.ZERO)

func draw_person(id: String) -> void:
	var person = party.actors[id]
	var at: Vector2 = person.position
	draw_set_transform(at,0,Vector2(1,0.28))
	draw_circle(Vector2.ZERO,23,Color("#24333262"))
	draw_set_transform(Vector2.ZERO)
	var moving := id == party.controlled and (velocity.length() > 5 or mode in ["ascend","descend","vault"])
	if id == "nerisya" and stage in range(3,10) and runner.active == "" and person.position.distance_to(Vector2(508,539)) > 1:
		moving = true
	var frame := 1 + int(clock * 9) % 2 if moving else 0
	if id == "noa" and person.animation in ["strike","hit"]:
		var action := preload("res://assets/illustrated/noa_strike.webp") if person.animation == "strike" else preload("res://assets/illustrated/noa_hit.webp")
		var width := 68.0*action.get_width()/action.get_height()
		draw_set_transform(at,0,Vector2(-1 if person.facing.x < 0 else 1,1))
		draw_texture_rect(action,Rect2(-width/2,-68,width,68),false)
		draw_set_transform(Vector2.ZERO)
	else:
		Art.draw_character(self,visual_identity(id),at-Vector2(0,17),person.facing,frame)
	if id == "noa" and (plucked or stage in range(4,11)):
		var grip := at + Vector2(14,-17)
		prop(preload("res://assets/illustrated/kite.webp"),grip+Vector2(0,7),27)
	if id == "noa" and (stage in range(Visit.CARRYING,Visit.BOX_PLACED) or mode == "take_box"):
		var grip := at + Vector2(5,-30)
		if mode == "take_box": grip = (points().nerisya+Vector2(5,-30)).lerp(grip,progress)
		if mode == "put_box": grip = grip.lerp(Vector2(1080,317),progress)
		prop(preload("res://assets/illustrated/gift.webp"),grip+Vector2(8,12),22)
	if screen == "play" and (mode == "cast" and id == "noa" or id == "noa" and mode in ["ascend","vault"]):
		for i in 9:
			var angle := clock*2 + i*TAU/9
			var spark := at + Vector2(cos(angle)*30,sin(angle)*13-16-fmod(clock*38+i*12,62))
			draw_circle(spark,2.7,Color("#ffe79c"))

func marker(at: Vector2, active: bool) -> void:
	var p := at + Vector2(0,-64 + sin(clock*2)*2)
	var shade := Color("#ffe09b") if active else Color("#f2ebda")
	draw_circle(p,10,Color("#20373be8"))
	draw_arc(p,10,0,TAU,24,shade,1.8,true)
	draw_circle(p,3,shade)

func draw_departure() -> void:
	if map_id == "street":
		draw_texture_rect(Grounds.STREET,Rect2(Vector2.ZERO,Grounds.SIZE),false)
	elif map_id == "bedroom":
		draw_texture_rect(preload("res://assets/illustrated/private_room.webp"),Rect2(Vector2.ZERO,Grounds.SIZE),false)
	else: Room.draw_room(self,map_id == "quarters")
	if map_id == "manor" and stage in range(Visit.START+5,Visit.START+10):
		draw_texture_rect(Room.RUG,Rect2(1150,311,105,45),false)
	if map_id == "bedroom":
		draw_texture_rect(Room.BED,Rect2(1030,211,110,116),false)
	var people := residents()
	people.noa = actor.position
	var ids := people.keys()
	ids.sort_custom(func(a,b): return people[a].y < people[b].y)
	for id in ids:
		var at: Vector2 = people[id]
		if id == "noa": draw_person(id)
		elif Room.SPRITES.has(id): prop(Room.SPRITES[id],at,75)
		else:
			var facing := Vector2.DOWN
			if stage > Visit.START:
				facing = at.direction_to(actor.position)
				if map_id == "manor" and id == "nerisya": facing = at.direction_to(people.marco)
				if stage >= Aftermath.START and speaking and id == "livia" and people.has("nerisya"): facing = at.direction_to(people.nerisya)
				if stage >= Aftermath.START and speaking and id == "nerisya": facing = at.direction_to(people.roland if stage == Aftermath.COMPLETE-1 else people.livia)
				if map_id == "street" and stage < Aftermath.START: facing = party.actors.nerisya.facing
			Art.draw_character(self,id,at-Vector2(0,17),facing)
	if not speaking:
		var marks := points()
		for id in marks:
			if not rule(id).is_empty() or id == target or id in ["gate","door"]:
				marker(marks[id],not rule(id).is_empty())

func _draw() -> void:
	if screen in ["title","intro"] and opening_intro:
		draw_texture_rect(preload("res://assets/illustrated/title.webp"),Rect2(camera.get_screen_center_position()-Vector2(640,360)/camera.zoom,Vector2(1280,720)/camera.zoom),false)
		return
	if stage < 0 and screen in ["play","pause"]:
		OpeningScene.draw(self)
		return
	if stage >= Departure.FIRST and screen in ["play","pause"]:
		draw_departure()
		if mode == "nightfall": draw_rect(Rect2(Vector2.ZERO,Grounds.SIZE),Color(0.04,0.06,0.13,progress))
		return
	var shown_map := "court" if screen in ["title","intro","complete"] else map_id
	draw_texture_rect(Grounds.COURT if shown_map == "court" else Grounds.STREET,Rect2(Vector2.ZERO,Grounds.SIZE),false)
	if shown_map == "court":
		if stage < 4 and not plucked or screen in ["title","intro"]:
			var p := Grounds.BRANCH + Vector2(16,-33+sin(clock*2)*2)
			prop(preload("res://assets/illustrated/kite.webp"),p+Vector2(0,22),56)
		if stage >= 10:
			prop(DOG,Grounds.DOG,47,0.08*sin(clock*5))
			for i in 4:
				var t := fmod(clock*1.8+i*0.23,1)
				draw_circle(Grounds.DOG+Vector2(-18+30*t,-4-sin(t*PI)*10),2,Color("#78563d"))
		var ids := ["nerisya","noa"]
		ids.sort_custom(func(a,b): return party.actors[a].position.y < party.actors[b].position.y)
		for id in ids: draw_person(id)
	else:
		prop(MERCHANT,Grounds.STALL-Vector2(0,15 if stage >= 7 else 0),80)
		if runner.active == "ambush" and not clues.get("street_fight_won",false) and not combat.active:
			var block_at := encounter_enemy_position
			if mode == "block":
				block_at = block_at.lerp(block_at+Vector2(-65,-15),1-progress)
			prop(STRANGER,block_at,89)
		draw_person(party.controlled)
		if mode == "battle" and combat != null:
			for enemy in combat.enemies:
				if not enemy.alive():
					continue
				prop(STRANGER,enemy.position,89)
				var ratio := clampf(enemy.pools.hp/float(enemy.profile.max.hp),0,1)
				draw_rect(Rect2(enemy.position+Vector2(-31,-105),Vector2(62,6)),Color("#382727"))
				draw_rect(Rect2(enemy.position+Vector2(-31,-105),Vector2(62*ratio,6)),Color("#f4ad78"))
			for bolt in combat.skills.bolts:
				Art.draw_bolt(self,bolt.p,bolt.dir)
			if actor.animation == "strike":
				draw_line(actor.position,actor.position+actor.facing*76,Color("#f7d48c"),5,true)
	if screen == "play" and not speaking and mode == "":
		var marks := points()
		for id in marks:
			if not rule(id).is_empty() or id == target or id in ["south","gate","alley"]:
				marker(marks[id],not rule(id).is_empty())
