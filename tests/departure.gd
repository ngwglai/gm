extends "res://tests/volume1.gd"

func event_at(x: float,y: float,id: String) -> void:
	await go(x,y)
	press(KEY_E)
	await ticks(3)
	check(game.runner.active == id,"started "+id)
	if id in ["rebuke","recognize","welcome"]: await capture(id)
	for tick in 240:
		if game.runner.active == "": break
		if game.speaking: press(KEY_E)
		await ticks(1)
	check(game.runner.active == "", "finished "+id)
	var checkpoint: Dictionary = game.snapshot()
	spawn()
	button("继续上次旅程")
	check(game.snapshot() == checkpoint,"disk checkpoint after "+id)

func population(map: String, expected: Array) -> void:
	var people: Dictionary = game.Departure.residents(game.stage,map,game.actor.position)
	check(people.size() == expected.size(),"resident count "+map)
	for id in expected: check(people.has(id),"resident "+map+" "+id)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixtures="): fixture_dir = arg.trim_prefix("--fixtures=")
		if arg.begins_with("--captures="): captures = arg.trim_prefix("--captures=")
	SaveManager.set_storage_directory_override("user://e3_test_"+str(OS.get_process_id()))
	spawn()
	game.choose("departure")
	check(game.stage == 0,"E3 locked before E2 completion")
	if fixture_dir.is_empty():
		# Standalone CI/visual runs can start with the original E2 save shape.
		game.stage = 11
		game.clues.street_fight_won = true
		game.save_game()
	else:
		# Continue the real on-disk completion save from the E2 journey process.
		SaveManager.set_storage_directory_override(fixture_dir.path_join("11"))
	spawn()
	button("继续上次旅程")
	button("下一章 · 艾琳出走")
	check(game.stage == 12 and game.map_id == "manor","legacy E2 save enters manor")
	population("manor",["marco","ailin","linen","cook"])
	for id in game.Departure.MAIDS:
		check(game.Departure.affiliation(id,game.stage) == "manor","initial household "+id)
	await event_at(670,447,"laundry")
	population("manor",["marco","ailin","linen","cook"])
	await go(960,420)
	press(KEY_E)
	await ticks(4)
	press(KEY_ESCAPE)
	button("返回标题")
	button("继续上次旅程")
	check(game.stage == 13 and game.runner.active == "","interrupted rebuke restores safe entry")
	await event_at(960,420,"rebuke")
	await event_at(558,420,"pack")
	await event_at(342,495,"leave")
	population("manor",["marco"])
	for id in game.Departure.MAIDS:
		check(game.Departure.affiliation(id,game.stage) == "","resigned "+id)
	population("street",["ailin","linen","cook"])
	await go(705,385)
	await capture("street")
	await event_at(182,375,"arrive")
	await event_at(479,430,"recognize")
	await event_at(904,409,"welcome")
	await event_at(1100,348,"settle")
	check(game.stage == 20 and game.screen == "play","palace exploration unlocked")
	check(game.flag("e3_complete") and game.flag("e4_ready") and not game.flag("e4_complete"),"E4 prerequisite only")
	check(game.flag("street_fight_won"),"E2 result retained")
	for id in game.Departure.MAIDS:
		check(game.Departure.affiliation(id,game.stage) == "quarters","palace household "+id)
	population("quarters",["ailin","linen","cook","nerisya","livia"])
	press(KEY_E)
	check(game.runner.active == "","settlement cannot repeat")
	await capture("settled")
	await go(359,514)
	press(KEY_E)
	await ticks(4)
	await go(1257,389)
	press(KEY_E)
	await ticks(4)
	check(game.map_id == "manor","return to manor")
	population("manor",["marco"])
	await go(960,420)
	press(KEY_E)
	check(game.runner.active == "" and game.notice == game.Departure.SMALL_TALK.marco,"Marco alive and alone")
	await capture("manor-after")
	spawn()
	button("继续上次旅程")
	check(game.map_id == "manor" and game.stage == 20,"completed revisit persists")
	population("manor",["marco"])
	game.sound.stop()
	await get_tree().create_timer(0.3,true,false,true).timeout
	OS.delay_msec(150)
	print("E3 client checks: ",checks)
	get_tree().quit(int(failures>0))
