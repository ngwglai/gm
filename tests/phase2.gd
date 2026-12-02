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
	print("Phase 2 checks: ", count, " failures: ", failed)
	quit(int(failed > 0))
