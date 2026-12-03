extends "res://tests/volume1.gd"

const Aftermath = preload("res://volume1/aftermath.gd")

func run() -> void:
	SaveManager.set_storage_directory_override("user://aftermath_test_"+str(OS.get_process_id()))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixtures="): fixture_dir = arg.trim_prefix("--fixtures=")
		if arg.begins_with("--captures="): captures = arg.trim_prefix("--captures=")
	spawn()
	if fixture_dir.is_empty():
		game.stage = game.Visit.COMPLETE-1
		game.switch_actor("noa")
		game.change_map("street")
		game.actor.position = game.points().gate + Vector2(10,30)
		game.clues = {"e3_complete":true,"e4_ready":true}
		game.play()
		press(KEY_E)
		await speech()
	else:
		SaveManager.set_storage_directory_override(fixture_dir.path_join("11"))
	spawn()
	button("继续上次旅程")
	if game.map_id == "manor":
		await go(345,515)
		press(KEY_E)
		await go(185,365)
		press(KEY_E)
	check(game.stage == Aftermath.START and game.flag("marco_dead"),"continue E4 death checkpoint")
	for step in Aftermath.STEPS:
		if game.map_id != step[0]:
			var gate: Vector2 = game.points().gate
			await walk_axis("y",548 if game.map_id == "quarters" else 425)
			await go(gate.x,gate.y+15)
			press(KEY_E)
		var at: Vector2 = game.points()[step[1]]
		await walk_axis("y",548 if game.map_id == "quarters" else 425)
		await go(at.x,at.y+40)
		press(KEY_E)
		check(game.runner.active == step[2] and not game.party.input_enabled,"interact "+step[2])
		if step[2] == "af_question":
			await ticks(3)
			press(KEY_ESCAPE)
			button("返回标题")
			button("继续上次旅程")
			check(game.flag("livia_suspects") and not game.flag("nerisya_deflected_question"),"interrupted question restored")
			press(KEY_E)
		var seen := {}
		for i in 140:
			await ticks(1)
			if game.speaking:
				var speaker: String = game.ui.speaker.text
				if not seen.has(speaker):
					check(not speaker.is_empty() and game.ui.portrait.texture != null,"speaker and portrait "+speaker)
					if (step[2] == "af_question" and speaker == "丽薇雅") or (step[2] == "af_pause" and speaker == "罗兰") or (step[2] == "af_street" and speaker == "贵族来客"):
						await capture(step[2])
					seen[speaker] = true
				var visible_text: String = game.ui.words.text + game.ui.objective.text
				check(not ["炸弹","暗杀","床底","交易系统"].any(func(secret): return secret in visible_text),"observable dialogue only")
				press(KEY_E)
			if game.runner.active == "": break
		var checkpoint: Dictionary = game.snapshot()
		spawn()
		button("继续上次旅程")
		check(game.snapshot() == checkpoint and game.party.input_enabled,"restored "+step[2])
	check(game.stage == Aftermath.COMPLETE and game.flag("e5_complete"),"E5 complete")
	for flag_id in ["marco_dead","e4_complete","livia_suspects","nerisya_announced_accident","nerisya_deflected_question","roland_uneasy","roland_accepts_result"]:
		check(game.flag(flag_id),flag_id)
	check(game.party.controlled == "noa" and game.rule("nerisya").is_empty(),"Noa free exploration")
	await walk_axis("y",548)
	await go(360,520)
	press(KEY_E)
	await walk_axis("y",428)
	await go(1260,390)
	press(KEY_E)
	spawn()
	button("继续上次旅程")
	check(game.map_id == "manor" and not game.points().has("marco") and game.flag("e5_complete"),"empty manor after reload")
	game.sound.stop()
	await get_tree().create_timer(0.3,true,false,true).timeout
	OS.delay_msec(150)
	print("E5 client checks: ",checks)
	get_tree().quit(int(failures>0))
