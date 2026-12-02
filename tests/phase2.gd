extends SceneTree

const Character = preload("res://systems/character.gd")
var failed := 0
var count := 0
var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/phase2/characters.json"))

func check(value: bool, label: String) -> void:
	count += 1
	print("PASS " if value else "FAIL ", label)
	if not value:
		failed += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var mage = Character.new("nerisya", profiles.nerisya)
	var warrior = Character.new("noa", profiles.noa)
	var helper = Character.new("livia", profiles.livia)
	check([mage.profile.role, warrior.profile.role, helper.profile.role] == ["mage","warrior","civilian"], "fixed roles")
	check(mage.spend("mp", 10000) and mage.pools.mp == 100, "unlimited MP")
	check(warrior.spend("sp", 10000) and warrior.pools.sp == 80, "unlimited SP")
	check(helper.spend("sp", 10) and helper.pools.hp == 70 and helper.pools.mp == 32 and helper.pools.sp == 60, "finite independent pools")
	check(is_equal_approx(mage.damage(10), 3) and mage.pools.sp == 28, "shield defense")
	var party = preload("res://systems/party.gd").new()
	var rider = party.actors.nerisya
	var pusher = party.actors.livia
	pusher.position = rider.position + Vector2(0, -30)
	rider.seated = true
	check(party.assistance("nerisya","livia"), "wheelchair interaction")
	check(party.move("nerisya",Vector2(50,0),"walk") and rider.pools.sp == 28 and is_equal_approx(pusher.pools.sp,68.2), "pusher alone pays discounted SP")
	check(rider.position == pusher.position + Vector2(0,22), "paired movement")
	party.tick(0.5)
	check(is_equal_approx(pusher.pools.sp,69.2), "aura regeneration")
	party.release()
	pusher.position = Vector2(1100,500)
	check(party.aura("livia","regen") == 0, "outside aura")
	party.select("control","noa")
	party.select("camera","livia")
	check(party.viewpoint == "nerisya" and party.controlled == "noa" and party.camera_target == "livia", "independent perspective")
	var session = preload("res://systems/session.gd").new(root.get_node("DialogueManager"))
	var stage = session.party
	session.runner.start("rehearsal")
	var start: Vector2 = stage.actors.livia.position
	session.tick(0.05)
	check(session.dialogue.is_active() and stage.actors.livia.position != start and stage.camera_target == "", "dialogue, move and camera overlap")
	session.runner.interrupt(true)
	var held: Vector2 = stage.actors.livia.position
	session.tick(1)
	check(held == stage.actors.livia.position, "interruption freezes progress")
	session.runner.interrupt(false)
	var speakers := []
	for i in 200:
		session.tick(0.05)
		if session.dialogue.is_active():
			speakers.append(session.dialogue.get_current_line().portrait)
			session.dialogue.advance()
	check(speakers == ["nerisya","livia"] and session.flag("assembled") and stage.input_enabled, "sequential speakers and control restoration")
	session.runner.catalog.bad = [{"op":"SetFlag","flag":"temporary"},{"op":"Call","id":"missing"}]
	session.runner.start("bad")
	session.tick(0.1)
	session.tick(0.1)
	check(not session.flag("temporary") and stage.input_enabled and session.runner.error != "", "failed call rolls back")
	print("Phase 2 checks: ", count, " failures: ", failed)
	quit(int(failed > 0))
