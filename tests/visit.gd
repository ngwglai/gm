extends "res://tests/volume1.gd"

const Visit = preload("res://volume1/visit.gd")
const SPOILERS := ["炸弹","爆炸","暗杀","定时","引爆","死因","交易系统"]

func check_visible_text() -> void:
	var visible_text: String = game.ui.banner.text + game.ui.hint.text + game.ui.objective.text + game.ui.caption.text
	if game.speaking: visible_text += game.ui.words.text
	check(not SPOILERS.any(func(word): return word in visible_text),"visit text respects viewpoint")

func run() -> void:
	SaveManager.set_storage_directory_override("user://visit_test_"+str(OS.get_process_id()))
	spawn()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixtures="): fixture_dir = arg.trim_prefix("--fixtures=")
	if fixture_dir.is_empty():
		game.stage = game.Departure.COMPLETE
		game.switch_actor("noa")
		game.change_map("quarters")
		game.clues = {"e3_complete":true,"e4_ready":true}
		game.save_game()
	else:
		# E3's actual last revisit was to the empty household, with Marco still alive.
		SaveManager.set_storage_directory_override(fixture_dir.path_join("11"))
	spawn()
	button("继续上次旅程")
	if game.map_id == "manor":
		await go(345,515)
		press(KEY_E)
		await go(185,365)
		press(KEY_E)
	check(game.flag("e3_complete") and game.flag("e4_ready"),"enter from settled household")
	for step in Visit.STEPS:
		var before: int = game.stage
		check(game.map_id == step[0],"map for "+step[2])
		# Approach via the open aisle, leaving space for the speaker.
		var at: Vector2 = game.points()[step[1]]
		if game.map_id == "street":
			await go(at.x,408)
			check(game.actor.position.distance_to(game.party.actors.nerisya.position) >= 25,"party spacing")
		else:
			await walk_axis("y",548)
			await walk_axis("x",at.x)
			await walk_axis("y",at.y+38)
		press(KEY_E)
		check(game.runner.active == step[2],"interact "+step[2])
		check(not game.party.input_enabled,"input locked during "+step[2])
		if step[2] in ["visit_gift","visit_evening"]:
			press(KEY_ESCAPE)
			button("返回标题")
			button("继续上次旅程")
			check(game.stage == before and not game.flag("marco_dead"),"interrupted event resumes safely")
			press(KEY_E)
		for tick in 240:
			await ticks(1)
			if game.speaking:
				check_visible_text()
				press(KEY_E)
			if game.runner.active == "": break
		check(game.stage == before+1,"committed "+step[2])
		var checkpoint: Dictionary = game.snapshot()
		spawn()
		button("继续上次旅程")
		check(game.snapshot() == checkpoint,"restore "+step[2])
		check_visible_text()
		for maid in game.Departure.MAIDS:
			check(Visit.residents(game.stage,"quarters",Vector2.ZERO).has(maid),"settlement retained")
	check(game.flag("marco_dead") and game.flag("e4_complete") and game.flag("e5_ready"),"E5 checkpoint")
	check(not Visit.residents(game.stage,"manor",Vector2.ZERO).has("marco"),"empty manor")
	check(game.rule("nerisya").is_empty() and game.rule("gate").is_empty(),"visit cannot replay")
	await go(360,520)
	press(KEY_E)
	await go(1260,390)
	press(KEY_E)
	check(game.map_id == "manor" and not game.points().has("marco"),"visit empty house after completion")
	spawn()
	button("继续上次旅程")
	check(game.map_id == "manor" and game.flag("e5_ready"),"free exploration persists")
	game.sound.stop()
	await get_tree().create_timer(0.3,true,false,true).timeout
	OS.delay_msec(150)
	print("E4 client checks: ",checks)
	get_tree().quit(int(failures>0))
