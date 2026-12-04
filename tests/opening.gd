extends "res://tests/volume1.gd"

const Opening = preload("res://volume1/opening.gd")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="): captures = arg.trim_prefix("--captures=")
		if arg.begins_with("--fixtures="): fixture_dir = arg.trim_prefix("--fixtures=")
	SaveManager.set_storage_directory_override("user://opening_test_"+str(OS.get_process_id()) if fixture_dir == "" else fixture_dir.path_join("opening"))
	spawn()
	button("从卷首开始")
	button("去花园")
	await ticks(3)
	var skip := "--skip-rest" in OS.get_cmdline_user_args()
	for index in Opening.STEPS.size():
		var s := Opening.FIRST+index
		var beat := Opening.row(s)
		check(game.stage == s and game.map_id == beat[1] and game.party.controlled == "nerisya","entry "+beat[0]+" "+beat[2])
		var mark: String = "skip" if skip and beat[0] == "D3" else beat[2]
		var pos: Vector2 = game.points()[mark]
		if captures == "": await go(pos.x,pos.y+5)
		else: game.actor.position = pos+Vector2(-20,15)
		press(KEY_E)
		if mark != "skip":
			await ticks(2)
			check(game.runner.active == Opening.event_id(s),"interaction "+mark)
			if beat[2] == "roll":
				press(KEY_ESCAPE)
				button("返回标题")
				button("继续上次旅程")
				check(game.stage == s and game.runner.active == "","interrupted report resumes safely")
				press(KEY_E)
			for frame in 360:
				if game.runner.active == "": break
				if game.speaking:
					var portrait_id := str(game.ui.standing.texture.resource_path.get_file().get_basename()) if game.ui.standing.texture != null else ""
					if portrait_id != "" and not filmed.has(portrait_id):
						filmed[portrait_id] = true
						check(game.ui.standing.visible and game.ui.standing.size.y > 300,"illustrated speaker "+portrait_id)
						await capture(portrait_id)
					if not filmed.has(beat[0]) and beat[2] in ["ailin","seat","order"]:
						filmed[beat[0]] = true
						await capture(beat[0])
					press(KEY_E)
				elif game.combat.active:
					if not filmed.has("duel"):
						filmed.duel = true
						await capture("D1")
					press(KEY_1)
				elif game.mode == "rain": Input.action_press("ui_up")
				elif game.mode == "terminal": press(KEY_E)
				await ticks(1)
			Input.action_release("ui_up")
		check(game.stage == Opening.next(s),"advanced "+mark)
		if beat[2] == "canal":
			await ticks(2)
			await capture("D2")
		var before: Dictionary = game.snapshot()
		spawn()
		button("继续上次旅程")
		check(game.snapshot() == before,"disk roundtrip "+mark)
	for flag in Opening.prior(0): check(game.flag(flag),"handoff "+flag)
	check(game.flag("massage_skipped" if skip else "massage_seen"),"rest branch")
	check(game.stage == 0 and not game.flag("street_fight_won") and not game.flag("marco_dead") and not game.empowered(),"original kite entry")
	print("Opening client checks: ",checks)
	get_tree().quit()
