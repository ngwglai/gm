extends SceneTree

const Character = preload("res://systems/character.gd")
const CharacterArt = preload("res://scripts/characters/character_art.gd")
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

const Session = preload("res://systems/session.gd")

func run() -> void:
	test_character_art()
	test_resources()
	test_movement()
	test_events()
	test_skills()
	test_story_and_storage()
	print("Phase 2 checks: ", count, " failures: ", failed)
	quit(int(failed > 0))

func test_character_art() -> void:
	check(ResourceLoader.exists("res://assets/characters/noa.webp"), "Image2.6 Noa sprite imported")
	check(ResourceLoader.exists("res://assets/characters/livia.webp"), "Image2.6 Livia sprite imported")
	check(ResourceLoader.exists("res://assets/characters/nerisya.webp"), "Image2.6 Nerisya sprite imported")
	check(ResourceLoader.exists("res://assets/portraits/characters.webp"), "Image2.6 portrait atlas imported")
	for id in ["noa", "livia", "nerisya"]:
		var sprite: Texture2D = CharacterArt.texture_for(id)
		var portrait: Texture2D = CharacterArt.portrait_texture(id)
		check(sprite.get_width() == 576 and sprite.get_height() == 896, id + " uses the 3x4 walk atlas")
		check(portrait != null and portrait.get_width() == 256 and portrait.get_height() == 256, id + " dialogue portrait crop")
	for id in ["roland","marco","gareth","ailin"]:
		check(CharacterArt.STANDING[id] != CharacterArt.NPC[id] and CharacterArt.portrait_texture(id) != null, id + " has three dedicated render assets")
	for dir in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]:
		var first := CharacterArt.frame_region(dir,1)
		var second := CharacterArt.frame_region(dir,2)
		check(first.position.x == 192 and second.position.x == 384 and first.position.y == second.position.y,"alternating walk cells")
	check(CharacterArt.portrait_texture("narrator") == null, "narrator has no character portrait")
	check(CharacterArt.frame_region(Vector2.DOWN) == Rect2(0, 0, 192, 224), "Image2.6 front view mapping")
	check(CharacterArt.frame_region(Vector2.LEFT) == Rect2(0, 224, 192, 224), "Image2.6 left view mapping")
	check(CharacterArt.frame_region(Vector2.RIGHT) == Rect2(0, 448, 192, 224), "Image2.6 right view mapping")
	check(CharacterArt.frame_region(Vector2.UP) == Rect2(0, 672, 192, 224), "Image2.6 back view mapping")


func test_resources() -> void:
	var mage = Character.new("nerisya", profiles.nerisya)
	var warrior = Character.new("noa", profiles.noa)
	var helper = Character.new("livia", profiles.livia)
	check([mage.profile.role, warrior.profile.role, helper.profile.role] == ["mage","warrior","civilian"], "fixed roles")
	check(mage.spend("mp", 10000) and mage.pools.mp == 100, "unlimited MP")
	check(warrior.spend("sp", 10000) and warrior.pools.sp == 80, "unlimited SP")
	check(helper.spend("sp", 10) and helper.pools.hp == 70 and helper.pools.mp == 32 and helper.pools.sp == 60, "finite independent pools")
	check(is_equal_approx(mage.damage(10), 3) and mage.pools.sp == 28, "shield defense")

func test_movement() -> void:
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

func test_events() -> void:
	var session = Session.new(root.get_node("DialogueManager"))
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

func test_skills() -> void:
	var session = Session.new(root.get_node("DialogueManager"))
	var stage = session.party
	var combat = session.combat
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
	var finite = Character.new("noa",profiles.noa.duplicate(true))
	finite.profile.infinite = []
	combat.skills.unlock(finite,"strike")
	check(combat.skills.cast(finite,"strike",Vector2.RIGHT,[]) and finite.pools.sp == 72 and finite.pools.mp == 18, "skill pays declared finite pool")
	finite.cooldowns.clear()
	finite.pools.sp = 0
	check(not combat.skills.cast(finite,"strike",Vector2.RIGHT,[]) and finite.cooldowns.is_empty(), "insufficient pool rejects cast without cooldown")
	var miss = combat.skills
	for id in ["ray","fan","strike","rush","nova"]:
		var d = miss.definitions[id]
		check(not miss.intersects(d,Vector2.ZERO,Vector2(100,0),Vector2.ZERO,Vector2.RIGHT,Vector2(-300,300)),id + " excludes out-of-range target")

func test_story_and_storage() -> void:
	var story = Session.new(root.get_node("DialogueManager"))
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
	var saves = root.get_node("SaveManager")
	saves.set_storage_directory_override("user://phase2_regression")
	check(saves.save_stage(story.save_progress()), "write isolated phase2 save")
	story.party.actors.livia.position = Vector2.ZERO
	story.flags.clear()
	check(story.load_progress(saves.load_stage()) and story.flag("battle_result") == "victory" and story.party.actors.livia.position != Vector2.ZERO, "restore flags positions and result from disk")
	story.runner.start("chair")
	for i in 12:
		story.tick(0.1)
	check(story.party.pusher == "livia" and story.party.controlled == "livia", "authored wheelchair sequence")
	story.runner.start("dismount")
	story.tick(0.1)
	story.runner.cancel()
	check(story.party.pusher == "livia" and story.party.input_enabled, "explicit cancellation restores pair and input")
	story.runner.start("encounter")
	story.tick(0.05)
	var replay: Dictionary = story.save_progress()
	check(story.load_progress(replay) and story.runner.active == "encounter" and not story.party.input_enabled, "active save restarts authored event boundary")
	story.runner.cancel()
	story.runner.catalog.invalid = [{"op":"Move","actor":"livia"}]
	story.runner.start("invalid")
	story.tick(0.05)
	check(story.runner.active == "" and story.runner.error != "", "malformed command recovers")
	story.runner.catalog.props = [{"op":"Spawn","object":"bell","to":[20,30]},{"op":"Wait","seconds":0.5},{"op":"Despawn","object":"bell"}]
	story.runner.start("props")
	story.tick(0.1)
	check(story.objects.has("bell"), "object spawn")
	for i in 10:
		story.tick(0.1)
	check(not story.objects.has("bell") and story.runner.active == "", "timed wait and despawn")
	story.runner.catalog.mark = [{"op":"Wait","seconds":0.3},{"op":"SetFlag","flag":"mark"}]
	story.runner.catalog.observe = [{"op":"Wait","flag":"mark"},{"op":"SetFlag","flag":"observed"}]
	story.runner.catalog.fork = [{"op":"Parallel","branches":[[{"op":"Call","id":"mark"}],[{"op":"Call","id":"observe"}]]}]
	story.runner.start("fork")
	for i in 16:
		story.tick(0.05)
	check(story.flag("observed") and story.runner.active == "", "parallel child events synchronize on flag")
	story.runner.start("train_noa")
	var retreated := false
	for i in 600:
		story.tick(0.05)
		if story.dialogue.is_active():
			retreated = story.dialogue.get_current_line().portrait == "livia"
			story.dialogue.advance()
		if story.runner.active == "":
			break
	check(retreated and story.flag("battle_result") == "defeat" and story.party.actors.noa.alive(), "defeat follows retreat branch and recovers")
	story.change_map("Test_Corridor")
	story.party.actors[story.party.controlled].position = Vector2(840,360)
	story.tick(0.02)
	check(story.runner.active == "corridor_arrival", "corridor zone enters multi-actor event")
	for i in 180:
		story.tick(0.05)
		if story.dialogue.is_active():
			story.dialogue.advance()
	check(story.flag("corridor_seen") and story.runner.active == "", "completed zone does not repeat")
	var broken: Dictionary = story.save_progress()
	broken.world.party.actors.noa.pos = []
	check(not story.load_progress(broken) and story.flag("corridor_seen"), "damaged save preserves live session")
	saves.reset_storage_directory_override()
