extends Node
## Headless smoke as a scene so autoloads compile as globals.


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []

	_check(errors, Tuning != null and Tuning.data != null, "Tuning autoload + GameTuning")
	_check(errors, AudioMgr != null, "AudioMgr autoload")
	_check(errors, Vfx != null, "Vfx autoload")
	_check(errors, HitStop != null, "HitStop autoload")
	_check(errors, Game != null, "Game autoload")

	_check(errors, Tuning.data.player_max_hp == 5.0, "player HP is 5 pips")
	_check(errors, Tuning.data.farmer_damage == 1.0, "farmer deals 1 pip")
	_check(errors, Tuning.data.combo_window >= 1.5, "combo window ~2s")
	_check(errors, Tuning.data.combo_mischief == 10, "mischief threshold")
	_check(errors, Tuning.data.combo_smug == 25, "smug threshold")
	_check(errors, Tuning.data.combo_evil == 50, "evil threshold")
	_check(errors, Tuning.data.kill_finisher == "electric", "default zapper finisher")

	var farmer_data := load("res://data/enemies/farmer.tres") as EnemyData
	_check(errors, farmer_data != null and farmer_data.id == &"farmer", "farmer EnemyData")
	var zapper := load("res://data/weapons/zapper.tres") as WeaponData
	_check(errors, zapper != null and zapper.kill_effect_id == &"electric", "zapper electric")
	var dis := load("res://data/weapons/disintegrator.tres") as WeaponData
	_check(errors, dis != null and dis.kill_effect_id == &"disintegrate", "disintegrator stub")

	for path in [
		"res://art/characters/pebble9/helmet_crack_5.png",
		"res://art/characters/pebble9/helmet_crack_1.png",
		"res://art/characters/pebble9/face_cute.png",
		"res://art/characters/pebble9/face_evil.png",
		"res://art/characters/farmer/skeleton_green_0.png",
		"res://audio/sfx/glass_crack.wav",
		"res://audio/sfx/disintegrate.wav",
		"res://shaders/vignette.gdshader",
	]:
		_check(errors, ResourceLoader.exists(path), "exists %s" % path)

	var world := Node2D.new()
	add_child(world)
	Vfx.bind_world(world)

	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	world.add_child(pebble)
	_check(errors, pebble != null and pebble.hp == 5.0, "Pebble-9 starts at 5 HP")
	pebble.take_damage(1.0, Vector2.LEFT)
	_check(errors, pebble.hp == 4.0, "discrete pip drop 5→4")
	_check(errors, pebble._iframes > 0.0, "i-frames after hit")

	Game.combo = 0
	_check(errors, Game.combo_mood() == &"cute", "mood cute at 0")
	Game.combo = 10
	_check(errors, Game.combo_mood() == &"mischief", "mood mischief at 10")
	Game.combo = 25
	_check(errors, Game.combo_mood() == &"smug", "mood smug at 25")
	Game.combo = 50
	_check(errors, Game.combo_mood() == &"evil", "mood evil at 50")
	Game.combo = 0

	var farmer := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(farmer)
	farmer.reset_farmer()
	var max_hp := farmer.hp
	farmer.take_hit(max_hp * 0.15, Vector2.LEFT)
	_check(errors, farmer.damage_stage() == 1, "stage 1 nick")
	farmer.take_hit(max_hp * 0.4, Vector2.LEFT)
	_check(errors, farmer.damage_stage() >= 2, "stage 2")
	Tuning.data.kill_finisher = "disintegrate"
	farmer.take_hit(max_hp, Vector2.LEFT)
	_check(errors, farmer.is_dying(), "disintegrate kill dying")
	Tuning.data.kill_finisher = "electric"

	AudioMgr.play(&"glass_crack", 0.0, -8.0)
	HitStop.freeze_ms(10.0)
	HitStop.cancel()

	Vfx.unbind()
	if errors.is_empty():
		print("SMOKE PASS")
		get_tree().quit(0)
	else:
		print("SMOKE FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _check(errors: PackedStringArray, cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		print("  FAIL  ", label)
		errors.append(label)
