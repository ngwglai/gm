extends Node
const Chapter = preload("res://volume1/chapter.tscn")
var game
var captures := ""
var filmed := {}
var failures := 0
var checks := 0
var alternate := false
var fixture_dir := ""
var restore_only := false

func _ready() -> void:
	call_deferred("run")

func check(ok: bool, result: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",result," map=",game.map_id," stage=",game.stage," mode=",game.mode," at=",game.actor.position)
		get_tree().quit(1)
		set_process(false)
		assert(ok,result)
	checks += 1
	print("PASS ",result)

func spawn() -> void:
	if game:
		remove_child(game)
		game.free()
	game = Chapter.instantiate()
	add_child(game)

func press(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	get_viewport().push_input(e)
	e.pressed = false
	get_viewport().push_input(e)

func button(label: String) -> void:
	for b in game.ui.buttons.get_children():
		if b.text == label:
			b.grab_focus()
			press(KEY_ENTER)
			return
	check(false,"missing button "+label)

func ticks(count: int) -> void:
	for i in count: await get_tree().physics_frame

func capture(id: String) -> void:
	if captures != "":
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		check(pic.save_png(captures+"/"+id+".png") == OK,"captured "+id)

func axis(action: String,count: int) -> void:
	Input.action_press(action)
	await ticks(count)
	Input.action_release(action)
	await ticks(8)

func walk_axis(axis_id: String,to: float) -> void:
	var start: float = game.actor.position[axis_id]
	var step := signf(to-start)
	if absf(start-to) < 6: return
	var action := ("ui_right" if step>0 else "ui_left") if axis_id=="x" else ("ui_down" if step>0 else "ui_up")
	Input.action_press(action)
	for i in 900:
		await get_tree().physics_frame
		if (to-game.actor.position[axis_id])*step <= 4 or game.runner.active != "": break
	Input.action_release(action)
	await ticks(9)
	check(absf(game.actor.position[axis_id]-to) < 32 or game.runner.active != "","walk "+axis_id+" to "+str(to))

func go(x: float,y: float) -> void:
	await walk_axis("x",x)
	await walk_axis("y",y)

func speech() -> void:
	for i in 1200:
		if game.runner.active == "": return
		if game.speaking:
			if captures != "" and game.runner.active in ["return","ambush"] and not filmed.has(game.runner.active):
				filmed[game.runner.active] = true
				await capture("dialogue-"+game.runner.active)
			await ticks(clampi(game.ui.words.text.length()*5,95,220) if captures != "" else 2)
			press(KEY_E)
		await ticks(1)
	check(false,"dialogue concluded")

func street_encounter() -> void:
	for i in 1200:
		if game.combat.active:
			break
		if game.speaking:
			await ticks(2)
			press(KEY_E)
		else:
			await ticks(1)
	check(game.combat.active,"street ambush starts combat")
	check(game.combat.participant == "noa" and game.party.controlled == "noa","Noa is the active combatant")
	for skill in ["strike","rush","sweep"]:
		check(skill in game.actor.skills,"street combat unlocks "+skill)
	press(KEY_F5)
	var safe_save: Dictionary = SaveManager.load_volume1()
	check(int(safe_save.stage) == 6 and safe_save.party.control == "noa","combat save returns to encounter boundary")
	await capture("battle")
	game.actor.pools.hp = 1
	var recovered := false
	for i in 360:
		await ticks(1)
		if game.combat.active and game.actor.pools.hp >= game.actor.profile.max.hp:
			recovered = true
			break
	check(recovered,"defeat restores Noa and retries the encounter")
	for attempt in 10:
		if not game.combat.active:
			break
		press(KEY_2)
		await ticks(50)
		if game.combat.active:
			press(KEY_3)
			await ticks(50)
		if game.combat.active:
			press(KEY_1)
			await ticks(50)
	check(game.combat.result == "victory","Noa can defeat the street attacker with combat skills")
	await speech()
	check(game.stage == 7 and game.clues.get("street_fight_won",false),"victory unlocks the wall route")

func checkpoint(n: int) -> void:
	check(game.stage == n,"stage "+str(n))
	if captures != "": return
	press(KEY_F5)
	var before: Dictionary = game.snapshot()
	if fixture_dir != "":
		var sample := fixture_dir.path_join(str(n))
		DirAccess.make_dir_recursive_absolute(sample)
		var original := ProjectSettings.globalize_path("user://e2_test_"+str(OS.get_process_id())+"/volume1_e2.json")
		if FileAccess.file_exists(fixture_dir.path_join("opening/volume1_e2.json")): original = fixture_dir.path_join("opening/volume1_e2.json")
		check(DirAccess.copy_absolute(original,sample.path_join("volume1_e2.json"))==OK,"archive actual checkpoint "+str(n))
		var expected := FileAccess.open(sample.path_join("expected.json"),FileAccess.WRITE)
		expected.store_string(JSON.stringify(before))
		expected.close()
	spawn()
	button("继续上次旅程")
	check(JSON.stringify(before,"",true) == JSON.stringify(game.snapshot(),"",true),"disk roundtrip at "+str(n))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixtures="): fixture_dir = arg.trim_prefix("--fixtures=")
		if arg == "--restore-only": restore_only = true
		if arg.begins_with("--captures="): captures = arg.trim_prefix("--captures=")
	if restore_only:
		for n in [3,4,6,7,8,9,11]:
			var sample := fixture_dir.path_join(str(n))
			SaveManager.set_storage_directory_override(sample)
			spawn()
			button("继续上次旅程")
			var expected := FileAccess.get_file_as_string(sample.path_join("expected.json"))
			check(game.stage == n and JSON.stringify(game.snapshot(),"",true)==expected,"fresh process restored stage "+str(n))
		get_tree().quit(int(failures>0))
		return
	alternate = "--kite-first" in OS.get_cmdline_user_args()
	SaveManager.set_storage_directory_override("user://e2_test_"+str(OS.get_process_id()))
	spawn()
	await ticks(8)
	await capture("01-title")
	if fixture_dir != "" and FileAccess.file_exists(fixture_dir.path_join("opening/volume1_e2.json")):
		SaveManager.set_storage_directory_override(fixture_dir.path_join("opening"))
		game.title()
		button("继续上次旅程")
	else:
		game.choose("kite")
		button("走进小院")
	await ticks(4)
	check(game.stage==0 and game.party.controlled=="nerisya","title and chapter intro")
	if captures == "" and not alternate:
		await axis("ui_up",140)
		check(game.actor.position.y >= 323,"arcade collision boundary")
		await walk_axis("y",568)
		press(KEY_E)
		check(game.runner.active=="","outside range ignores use")
		await go(1030,559)
		press(KEY_E)
		check(game.stage==0 and game.notice.contains("树冠"),"talk before observing")
		await go(1150,548)
		press(KEY_E)
		check(game.stage==0 and not game.empowered(),"mage cannot climb")
	await walk_axis("y",566)
	if alternate:
		await go(1227,555)
		press(KEY_E)
		check(game.clues.get("thread",false),"optional tree thread")
	await go(1250,446)
	press(KEY_E)
	await speech()
	check(game.stage==1,"kite located without optional clue")
	await walk_axis("y",575)
	await go(1028,562)
	press(KEY_E)
	await speech()
	press(KEY_E)
	await ticks(17)
	await capture("magic")
	press(KEY_F5)
	check(int(SaveManager.load_volume1().stage)==2,"casting saves pre-handoff boundary")
	if captures == "":
		spawn()
		button("继续上次旅程")
		check(not game.empowered() and game.party.controlled=="nerisya","quit during casting")
		press(KEY_E)
	if alternate:
		while game.party.controlled != "noa":
			if game.speaking: press(KEY_E)
			await ticks(1)
		press(KEY_F5)
		check(int(SaveManager.load_volume1().stage)==2,"save on control transfer is atomic")
	await speech()
	await checkpoint(3)
	check(game.empowered() and game.party.controlled=="noa","warrior receives control and strength")
	await capture("02-handoff")
	await walk_axis("x",1148)
	press(KEY_E)
	await ticks(6)
	check(game.mode=="ascend","tree accepts strengthened Noa")
	if captures == "":
		await axis("ui_up",30)
		press(KEY_ESCAPE)
		button("返回标题")
		button("继续上次旅程")
		check(game.stage==3 and game.actor.position.y>500,"interrupted climb restores feet to ground")
		press(KEY_E)
	await axis("ui_up",100)
	check(game.mode=="pluck","held climb reaches kite")
	await capture("03-climb")
	press(KEY_E)
	await ticks(4)
	await axis("ui_down",110)
	await checkpoint(4)
	press(KEY_E)
	await speech()
	press(KEY_E)
	check(game.stage==5,"repeat tree cannot grant another kite")
	await go(770,645)
	press(KEY_E)
	await ticks(6)
	check(game.map_id=="street" and game.empowered(),"gate preserves strength")
	if captures == "":
		for i in 3:
			press(KEY_E)
			check(game.map_id=="street","arrival clears gate trigger")
			await go(219,360)
			press(KEY_E)
			await ticks(3)
			check(game.map_id=="court","return to courtyard")
			await walk_axis("y",642)
			press(KEY_E)
			await ticks(3)
			check(game.map_id=="street" and game.stage==5,"return to street without premature ambush")
	if alternate:
		await go(886,420)
		press(KEY_E)
		check(game.clues.get("wall",false),"optional wall discovery")
	await go(1320,372)
	for i in 8: press(KEY_E)
	await speech()
	await checkpoint(6)
	press(KEY_E)
	check(game.stage==6 and game.runner.active=="","merchant cannot award materials twice")
	await capture("04-market")
	if alternate: await walk_axis("y",390)
	await walk_axis("x",1458 if alternate else 1175)
	await street_encounter()
	await checkpoint(7)
	check(game.Grounds.can_walk("street",game.actor.position,7),"backstep stays on street")
	await go(884,421)
	press(KEY_E)
	await ticks(4)
	await axis("ui_up",48)
	await capture("05-vault")
	await axis("ui_up",55)
	await checkpoint(8)
	await go(234,650)
	press(KEY_E)
	await speech()
	await checkpoint(9)
	check(game.map_id=="court","alley returns to courtyard")
	await walk_axis("y",580)
	var mage: Vector2 = game.party.actors.nerisya.position
	await go(mage.x+46,mage.y)
	press(KEY_E)
	await speech()
	check(game.stage==10 and game.party.controlled=="nerisya","princess listens then takes control")
	await walk_axis("y",564)
	await go(230,470)
	press(KEY_E)
	await ticks(15)
	await capture("06-garden")
	await speech()
	await checkpoint(11)
	check(game.screen=="complete" and not game.empowered(),"ending releases chapter effect")
	await capture("07-complete")
	if captures == "":
		button("重访宫苑")
		await go(770,650)
		press(KEY_E)
		await ticks(5)
		await go(219,360)
		press(KEY_E)
		await ticks(5)
		check(game.map_id=="court" and game.stage==11,"completed world can be revisited")
		press(KEY_ESCAPE)
		button("返回标题")
		button("继续上次旅程")
		button("重新游玩本章")
		button("走进小院")
		check(game.stage==0 and not game.empowered(),"explicit replay resets chapter")
	print("E2 client checks: ",checks)
	game.sound.stop()
	await get_tree().create_timer(0.3,true,false,true).timeout
	OS.delay_msec(150)
	get_tree().quit(int(failures>0))
