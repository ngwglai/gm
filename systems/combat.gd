extends RefCounted

const Character = preload("res://systems/character.gd")
const Skills = preload("res://systems/skills.gd")
var skills: RefCounted
var party: RefCounted
var enemies: Array = []
var templates: Dictionary
var active := false
var participant := ""
var allow_switch := false
var switch_flag := ""
var result := ""
var ai_state := "idle"

func _init(roster: RefCounted, skill_data: Dictionary, enemy_data: Dictionary) -> void:
	party = roster
	skills = Skills.new(skill_data)
	templates = enemy_data

func eligible(id: String) -> bool:
	return party.visible_actor(id) and party.actors[id].profile.role != "civilian"

func start(spec: Dictionary) -> bool:
	if active or not eligible(spec.actor) or not templates.has(spec.enemy) or spec.spawns.is_empty():
		return false
	reset()
	participant = spec.actor
	switch_flag = spec.get("switch_flag","")
	allow_switch = spec.get("allow_switch",false)
	party.release()
	var actor = party.actors[participant]
	actor.position = Vector2(spec.start[0],spec.start[1])
	party.select("control",participant)
	for pos in spec.spawns:
		var enemy = Character.new(spec.enemy,templates[spec.enemy])
		enemy.position = Vector2(pos[0],pos[1])
		enemies.append(enemy)
	active = true
	return true

func switch_to(id: String) -> bool:
	if not active or not allow_switch or not eligible(id):
		return false
	participant = id
	return party.select("control",id)

func reset() -> void:
	active = false
	result = ""
	enemies.clear()
	skills.bolts.clear()
	ai_state = "idle"

func finish(outcome: String) -> void:
	active = false
	result = outcome
	skills.bolts.clear()

func cast(id: String, aim: Vector2) -> bool:
	return active and party.input_enabled and skills.cast(party.actors[participant],id,aim,enemies)

func tick(delta: float) -> void:
	if not active:
		return
	var actor = party.actors[participant]
	skills.tick(delta,enemies)
	var living := 0
	for enemy in enemies:
		if not enemy.alive():
			continue
		living += 1
		enemy.tick(delta)
		var distance: float = enemy.position.distance_to(actor.position)
		if distance > enemy.profile.notice:
			ai_state = "idle"
		elif distance > enemy.profile.reach:
			ai_state = "chase"
			enemy.position = enemy.position.move_toward(actor.position,minf(distance-enemy.profile.reach,enemy.profile.speed*delta))
		else:
			ai_state = "attack"
			if enemy.cooldowns.get("attack",0) <= 0:
				actor.damage(enemy.profile.damage)
				enemy.cooldowns.attack = enemy.profile.cooldown
	if not actor.alive():
		finish("defeat")
	elif living == 0:
		finish("victory")
