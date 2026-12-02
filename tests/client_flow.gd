extends Node

var failed := false

func verify(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL: ", label)
	failed = failed or not condition

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	get_viewport().push_input(event)
	event.pressed = false
	get_viewport().push_input(event)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	SaveManager.set_storage_directory_override("user://phase2_client_tests")
	var lab = preload("res://scenes/phase2.tscn").instantiate()
	add_child(lab)
	await get_tree().process_frame
	press(KEY_E)
	await get_tree().physics_frame
	verify(lab.session.runner.active == "encounter","E starts encounter from default client")
	press(KEY_P)
	verify(lab.session.runner.paused,"P pauses event from client")
	press(KEY_ESCAPE)
	verify(lab.session.runner.active == "" and lab.session.party.input_enabled,"Escape cancels paused event")
	press(KEY_F1)
	verify(lab.menu.visible,"F1 opens test selector")
	lab.menu.hide()
	lab.menu.id_pressed.emit(7)
	verify(lab.session.map_id == "Test_CombatArena","selector opens arena")
	press(KEY_F5)
	lab.menu.id_pressed.emit(6)
	press(KEY_F9)
	verify(lab.session.map_id == "Test_CombatArena","client save and restore")
	lab.menu.id_pressed.emit(2)
	for frame in 30:
		await get_tree().physics_frame
		if lab.session.combat.active:
			break
	verify(lab.session.combat.active and lab.session.party.controlled == "nerisya","test menu enters mage combat")
	press(KEY_1)
	verify(lab.session.combat.skills.bolts.size() == 1,"number key casts projectile")
	get_tree().quit(int(failed))
