extends Node

var destination := ""
var failed := false

func capture(name: String) -> void:
	if destination.is_empty(): return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.save_png(destination.path_join(name+".png")) != OK: failed = true

func key(code: Key) -> void:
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
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="): destination = arg.trim_prefix("--captures=")
	SaveManager.set_storage_directory_override("user://visual_client_"+str(OS.get_process_id()))
	var world := preload("res://world/world.tscn").instantiate()
	add_child(world)
	world.session.change_map("city")
	world.place_party(Vector2(4448,2382),Vector2.DOWN)
	world.snap_camera()
	for member in world.session.party.actors.size():
		var actor = world.session.party.actors[world.session.party.controlled]
		for direction in ["right","down","left","up"]:
			var start: Vector2 = actor.position
			Input.action_press("ui_"+direction)
			for tick in 10: await get_tree().physics_frame
			if actor.position.distance_to(start) < 1:
				printerr("FAIL: did not move ",actor.id," ",direction)
				failed = true
			await capture("walk-"+actor.id+"-"+direction)
			Input.action_release("ui_"+direction)
		key(KEY_TAB)
	remove_child(world)
	world.free()
	var legacy := preload("res://scenes/main.tscn").instantiate()
	add_child(legacy)
	await get_tree().physics_frame
	await capture("legacy-bedroom")
	key(KEY_ESCAPE)
	await capture("save-slots")
	key(KEY_ESCAPE)
	legacy.map_container.get_child(0).get_node("丽薇雅").interact()
	DialogueManager.advance()
	DialogueManager.advance()
	if DialogueManager.get_current_choices().size() != 3: failed = true
	await capture("dialogue-choices")
	DialogueManager.cancel()
	legacy.map_container.get_child(0).get_node("卧室门").interact()
	await capture("legacy-corridor")
	legacy.map_container.get_child(0).get_node("内庭方向").interact()
	await capture("legacy-gallery")
	print("Visual client movement, map transitions and dialogue choices: ", "failed" if failed else "passed")
	get_tree().quit(int(failed))
