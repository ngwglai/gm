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
	var combat = preload("res://systems/combat.gd").new(stage,session.read_catalog("skills"),session.read_catalog("enemies"))
	var spec = {"actor":"livia","start":[500,300],"enemy":"sentinel","spawns":[[560,300]]}
	check(not combat.start(spec) and not combat.skills.unlock(stage.actors.livia,"strike"), "civilian cannot enter combat or learn attacks")
	for id in combat.skills.definitions:
		var d = combat.skills.definitions[id]
		spec.actor = d.owner
		combat.start(spec)
		var caster = stage.actors[d.owner]
		combat.skills.unlock(caster,id)
		var enemy = combat.enemies[0]
		stage.move(d.owner,Vector2(2,0),"default")
		check(combat.cast(id,enemy.position) and not combat.cast(id,enemy.position), id + " cast while moving and cooldown")
		combat.tick(0.18)
		check(enemy.pools.hp == 60 - d.damage, id + " hit resolution")
		combat.reset()
	spec.actor = "noa"
	combat.start(spec)
	combat.tick(0.15)
	check(combat.ai_state == "chase" and combat.enemies[0].position.x < 560, "AI pursuit")
	combat.tick(0.3)
	combat.tick(0.1)
	check(combat.ai_state == "attack" and stage.actors.noa.pools.hp < 110, "AI active attack")
	combat.enemies[0].damage(1000)
	combat.tick(0.1)
	check(combat.result == "victory", "enemy death and result")
	var story = preload("res://systems/session.gd").new(root.get_node("DialogueManager"))
	story.runner.start("encounter")
	var saw_battle := false
	var ending := false
	for frame in 900:
		story.tick(1.0/60)
		if story.dialogue.is_active():
			ending = ending or story.dialogue.get_current_line().get("text","").contains("欢迎回来")
			story.dialogue.advance()
		if story.combat.active:
			saw_battle = story.party.controlled == "noa" and story.party.viewpoint == "noa" and story.map_id == "Test_CombatArena"
			var target = story.combat.enemies[0].position
			story.party.move("noa", story.party.actors.noa.position.direction_to(target)*2,"walk")
			story.combat.cast("strike",target)
		if story.runner.active.is_empty():
			break
	check(saw_battle and ending and story.flag("battle_result") == "victory", "dialogue to active battle and debrief")
	check(story.runner.active == "" and story.party.controlled == "nerisya" and story.party.viewpoint == "nerisya" and story.party.input_enabled, "story returns to Nerisya")
	print("Phase 2 checks: ", count, " failures: ", failed)
	quit(int(failed > 0))
