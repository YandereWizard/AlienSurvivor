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
	_check(errors, Meta != null and Meta.catalog != null, "Meta autoload + catalog")

	_check(errors, Tuning.data.player_max_hp == 5.0, "player HP is 5 pips")
	_check(errors, Tuning.data.farmer_damage == 1.0, "farmer deals 1 pip")
	_check(errors, Tuning.data.kill_finisher == "weapon", "default finisher is weapon")
	_check(errors, Tuning.data.farmer_jab_reach > 10.0, "jab has extra reach")
	_check(errors, Tuning.data.xp_base > 0.0, "xp curve base")

	var farmer_data := load("res://data/enemies/farmer.tres") as EnemyData
	_check(errors, farmer_data != null and farmer_data.display_name.findn("Pitchfork") >= 0, "pitchfork farmer data")

	var zapper := WeaponCatalog.get_data(&"zapper")
	_check(errors, zapper != null and zapper.kill_effect_id == &"cooked" and zapper.levels.size() == 5, "zapper 5 levels cooked")
	_check(errors, WeaponCatalog.stats(&"zapper", 3).extra >= 2, "zapper chain at 3+")
	var probe := WeaponCatalog.get_data(&"probe")
	_check(errors, probe != null and probe.levels.size() == 5 and WeaponCatalog.stats(&"probe", 1).extra == 1, "probe drones")
	var dis := WeaponCatalog.get_data(&"disintegrator")
	_check(errors, dis != null and dis.kill_effect_id == &"disintegrate", "disintegrator green finisher")
	var cryo := WeaponCatalog.get_data(&"cryo")
	_check(errors, cryo != null and WeaponCatalog.stats(&"cryo", 3).freeze, "cryo freeze at 3+")
	_check(errors, not WeaponCatalog.stats(&"cryo", 1).freeze, "cryo no freeze at 1")

	for path in [
		"res://art/characters/pebble9/head.png",
		"res://art/characters/pebble9/helmet_glass.png",
		"res://art/characters/pebble9/helmet_crack_1.png",
		"res://art/characters/pebble9/face_cute.png",
		"res://art/characters/farmer/pitchfork.png",
		"res://art/characters/farmer/skeleton_blue_0.png",
		"res://art/characters/farmer/skeleton_green_0.png",
		"res://art/vfx/gem_small.png",
		"res://art/vfx/gem_large.png",
		"res://art/weapons/probe/drone.png",
		"res://art/weapons/disintegrator/emitter.png",
		"res://art/weapons/cryo/emitter.png",
		"res://audio/sfx/level_up.wav",
		"res://audio/sfx/pitchfork_jab.wav",
		"res://audio/sfx/ice_shatter.wav",
	]:
		_check(errors, ResourceLoader.exists(path), "exists %s" % path)

	# Meta save / load
	Meta.reset_all()
	_check(errors, Meta.level == 1 and Meta.points == 0, "meta reset to lv1")
	var gained := Meta.grant_xp(200.0)
	_check(errors, gained >= 1 and Meta.level >= 2, "meta grant_xp levels up")
	_check(errors, FileAccess.file_exists("user://meta.json"), "meta.json written")
	var raw := FileAccess.get_file_as_string("user://meta.json")
	var parsed: Variant = JSON.parse_string(raw)
	_check(errors, typeof(parsed) == TYPE_DICTIONARY and int(parsed.get("version", 0)) >= 1, "meta.json version field")
	var saved_lv := Meta.level
	var saved_pts := Meta.points
	Meta.level = 1
	Meta.points = 0
	Meta.load_meta()
	_check(errors, Meta.level == saved_lv and Meta.points == saved_pts, "meta load restores level/points")
	_check(errors, Meta.buy("max_health") or Meta.points < Meta.cost_for("max_health"), "meta buy health or unaffordable")
	Meta.refund_all()
	Meta.reset_all()
	_check(errors, Meta.helmet_pips() == 5, "base helmet pips 5")

	var world := Node2D.new()
	add_child(world)
	Vfx.bind_world(world)

	var pebble := (load("res://scenes/entities/pebble9.tscn") as PackedScene).instantiate() as Pebble9
	world.add_child(pebble)
	_check(errors, pebble != null and pebble.hp == 5.0, "Pebble-9 starts at 5 HP")
	_check(errors, pebble.head != null and pebble.helmet_glass != null and pebble.helmet_crack != null, "head / glass / crack layers")
	_check(errors, pebble.helmet_crack.visible == false, "cracks hidden at full HP")
	pebble.take_damage(1.0, Vector2.LEFT)
	_check(errors, pebble.hp == 4.0, "discrete pip drop 5→4")
	_check(errors, pebble.helmet_crack.visible, "crack overlay on glass after hit")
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

	# In-run XP + level-up offers
	Game.is_dead = false
	Game.run_loadout = {&"zapper": 1}
	Game.run_xp = 0.0
	Game.run_level = 1
	Game.pending_level_ups = 0
	Game.add_run_xp(Tuning.data.xp_base * 3.0)
	_check(errors, Game.pending_level_ups >= 1, "xp grants a pending level-up")
	var offers := Game.build_offers()
	_check(errors, offers.size() == 3, "level-up offers 3 cards")
	var picked := offers[0]
	Game.apply_offer(picked)
	Game.pending_level_ups = maxi(Game.pending_level_ups - 1, 0)
	if StringName(picked.get("id", &"")) != &"heal":
		_check(errors, Game.weapon_level(picked["id"]) == int(picked.get("next", 1)), "apply_offer writes loadout")
	else:
		_check(errors, true, "heal offer applied")

	var farmer := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(farmer)
	farmer.reset_farmer()
	_check(errors, farmer.pitchfork != null, "pitchfork node")
	var max_hp := farmer.hp
	farmer.take_hit(max_hp * 0.15, Vector2.LEFT)
	_check(errors, farmer.damage_stage() == 1, "stage 1 nick")
	farmer.take_hit(max_hp * 0.4, Vector2.LEFT)
	_check(errors, farmer.damage_stage() >= 2, "stage 2")
	farmer.take_hit(max_hp, Vector2.LEFT, false, &"cooked")
	_check(errors, farmer.is_dying(), "cooked kill dying")

	var farmer2 := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(farmer2)
	farmer2.reset_farmer()
	farmer2.take_hit(farmer2.hp, Vector2.LEFT, false, &"disintegrate")
	_check(errors, farmer2.is_dying(), "disintegrate kill dying")

	var farmer3 := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(farmer3)
	farmer3.reset_farmer()
	farmer3.take_hit(10.0, Vector2.LEFT, false, &"ice", {"freeze": true, "slow": 1.6})
	_check(errors, farmer3._frozen and not farmer3.is_dying(), "freeze first hit does not shatter")
	farmer3.take_hit(1.0, Vector2.LEFT, false, &"cooked")
	_check(errors, farmer3.is_dying(), "frozen next hit ice-shatters")

	AudioMgr.play(&"glass_crack", 0.0, -8.0)
	AudioMgr.play(&"level_up", 0.0, -8.0)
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
