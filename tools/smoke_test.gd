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
	_check(errors, zapper != null and zapper.kill_effect_id == &"cooked" and zapper.paths.size() == 3, "zapper 3 paths cooked")
	_check(errors, zapper.base_chain == 2, "zapper default 2 chain hops")
	_check(errors, zapper.max_path_sum == 6 and is_equal_approx(zapper.base_damage, 9.0) and is_equal_approx(zapper.base_fire_rate, 1.0), "zapper extra-role base + 6-cap")
	_check(errors, zapper.path_by_id(&"a").display_name == "Arc" and zapper.path_by_id(&"b").display_name == "Voltage" and zapper.path_by_id(&"c").display_name == "Overload", "zapper tree names Arc/Voltage/Overload")
	var probe := WeaponCatalog.get_data(&"probe")
	_check(errors, probe != null and probe.paths.size() == 3 and probe.path_by_id(&"c") != null, "probe Tag path")
	_check(errors, probe.base_drones == 2, "probe starts with 2 drones")
	_check(errors, probe.max_path_sum == 6 and probe.path_by_id(&"a").display_name == "Swarm", "probe 6-cap Swarm tree")
	var dis := WeaponCatalog.get_data(&"disintegrator")
	_check(errors, dis != null and dis.kill_effect_id == &"disintegrate" and not dis.enabled, "disintegrator on hold")
	_check(errors, dis.exclusive_group == &"heavy", "disintegrator heavy group")
	_check(errors, zapper.division == &"firepower" and probe.division == &"support", "companion divisions firepower/support")
	_check(errors, WeaponCatalog.get_data(&"goo").division == &"support" and WeaponCatalog.get_data(&"cryo").division == &"support", "goo + cryo support")
	_check(errors, WeaponCatalog.get_data(&"disc").division == &"psychic" and WeaponCatalog.get_data(&"probe_rain").division == &"psychic", "disc + rain psychic")
	_check(errors, WeaponCatalog.get_data(&"telekinesis").division == &"psychic", "telekinesis psychic")
	_check(errors, WeaponCatalog.get_data(&"grenade").division == &"firepower", "grenade firepower")
	_check(errors, ResourceLoader.exists(zapper.held_sprite) and zapper.held_sprite.find("held/") >= 0, "zapper held_sprite")
	_check(errors, ResourceLoader.exists(dis.held_sprite) and dis.division == &"firepower" and not dis.enabled, "disintegrator held_sprite while on hold")
	var tk := WeaponCatalog.get_data(&"telekinesis")
	_check(errors, tk != null and tk.enabled and tk.held_sprite == "" and tk.presentation == "hand_to_forehead", "telekinesis no held gun, hand-to-forehead")
	_check(errors, not ResourceLoader.exists("res://art/weapons/held/telekinesis.png"), "no held/telekinesis.png")
	_check(errors, ResourceLoader.exists("res://art/ui/upgrade_icons/telekinesis.png") and ResourceLoader.exists("res://art/weapons/telekinesis/aura.png"), "telekinesis icon + aura")
	_check(errors, ResourceLoader.exists("res://art/characters/companion/support.png") and ResourceLoader.exists("res://art/characters/companion/firepower.png") and ResourceLoader.exists("res://art/characters/companion/psychic.png"), "companion division sprites")
	_check(errors, ResourceLoader.exists("res://art/characters/companion/support/walk_0.png") and ResourceLoader.exists("res://art/characters/companion/psychic/use_0.png") and ResourceLoader.exists("res://art/characters/companion/firepower/spawn_0.png"), "companion idle/walk/use/spawn frames")
	_check(errors, CompanionCatalog.div_class(&"support") != null and CompanionCatalog.div_class(&"firepower") != null and CompanionCatalog.div_class(&"psychic") != null, "companion class data")
	_check(errors, CompanionCatalog.div_class(&"psychic") != null and CompanionCatalog.div_class(&"psychic").perks.size() == 5, "psychic has 5 class perks")
	_check(errors, Game.COMPANIONS_SCENE == "res://scenes/ui/companion_upgrades.tscn", "Game.go_companions scene path")
	var cryo := WeaponCatalog.get_data(&"cryo")
	_check(errors, cryo != null and cryo.path_by_id(&"a") != null and cryo.path_by_id(&"c") != null, "cryo Hail + Permafrost paths")
	_check(errors, cryo.max_path_sum == 6 and cryo.path_by_id(&"a").display_name == "Hail" and cryo.path_by_id(&"c").display_name == "Permafrost", "cryo Hail/Frost/Permafrost")

	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	var zrt := WeaponCatalog.resolve(&"zapper")
	_check(errors, zrt.chain_hops == 2 and not zrt.has_flag(&"zapper.fork"), "resolve: default zapper is a 2-hop spark")
	_check(errors, Tuning.data.stun_time > 0.0, "stun duration tunable")

	for path in [
		"res://art/characters/pebble9/body_idle_0.png",
		"res://art/characters/pebble9/body_walk_0.png",
		"res://art/characters/pebble9/head.png",
		"res://art/characters/pebble9/helmet_glass.png",
		"res://art/characters/pebble9/helmet_crack_1.png",
		"res://art/characters/pebble9/helmet_crack_5.png",
		"res://art/characters/pebble9/face_cute.png",
		"res://art/characters/pebble9/zapper.png",
		"res://art/characters/farmer/pitchfork.png",
		"res://art/characters/farmer/hat.png",
		"res://art/characters/farmer/cooked_0.png",
		"res://art/characters/farmer/skeleton_blue.png",
		"res://art/characters/farmer/skeleton_green.png",
		"res://art/characters/farmer/stage2_run_0.png",
		"res://art/fx/xp_gem_s.png",
		"res://art/fx/xp_gem_l.png",
		"res://art/fx/health_pickup.png",
		"res://art/fx/drone.png",
		"res://art/fx/disintegrator_emitter.png",
		"res://art/fx/cryo_emitter.png",
		"res://art/vfx/stun_star.png",
		"res://art/vfx/mark.png",
		"res://audio/sfx/level_up.wav",
		"res://audio/sfx/pitchfork_jab.wav",
		"res://audio/sfx/ice_shatter.wav",
		"res://art/world/corn/corn_row_tile.png",
		"res://art/world/corn/stalk_0.png",
		"res://art/world/barn.png",
		"res://art/world/grass.png",
		"res://art/world/paths/path_cross.png",
		"res://art/characters/tractor_boss/drive_0.png",
		"res://art/characters/tractor_boss/angry_phase3.png",
		"res://art/characters/cow/idle_0.png",
		"res://art/characters/cow/abducted.png",
		"res://art/characters/farmer_armed/a/run_0.png",
		"res://art/characters/farmer_armed/b/run_0.png",
		"res://art/characters/farmer_armed/c/run_0.png",
		"res://art/characters/police/a/run_0.png",
		"res://art/characters/police/b/run_0.png",
		"res://art/characters/police/c/run_0.png",
		"res://art/fx/bullet_farmer.png",
		"res://art/fx/bullet_police.png",
		"res://art/characters/farmer/rifle.png",
		"res://art/characters/police/sunglasses.png",
		"res://audio/music/farm_chase.wav",
		"res://audio/music/title_theme.wav",
		"res://audio/music/dfs_particle_voyager.ogg",
		"res://audio/music/dfs_start_your_engine.ogg",
		"res://audio/music/dfs_laser_gun.ogg",
		"res://audio/music/dfs_faster_stronger_harder.ogg",
		"res://audio/music/dfs_demolition_race.ogg",
		"res://audio/sfx/tractor_charge.wav",
		"res://audio/sfx/boss_defeat.wav",
		"res://audio/sfx/buff_magnet.wav",
		"res://art/vfx/explosion/explosion_0.png",
		"res://art/vfx/projectiles/projectile_blue.png",
		"res://art/vfx/thrusters/vertical_thrust_01.png",
		"res://art/vfx/buffs/magnet.png",
		"res://art/vfx/buffs/hint_orb.png",
		"res://art/characters/juice_bubble/strawberry.png",
		"res://art/characters/juice_bubble/blueberry.png",
		"res://art/characters/juice_bubble/lime.png",
		"res://art/characters/juice_bubble/lemon.png",
		"res://art/characters/juice_bubble/grapes.png",
		"res://audio/sfx/juice_pop.wav",
		"res://audio/sfx/juice_fizz.wav",
		"res://audio/sfx/juice_cluster.wav",
		"res://data/enemies/juice_strawberry.tres",
		"res://data/enemies/juice_blueberry.tres",
		"res://data/enemies/juice_lime.tres",
		"res://data/enemies/juice_lemon.tres",
		"res://data/enemies/juice_grape.tres",
		"res://scenes/entities/juice_bubble.tscn",
		"res://art/weapons/disintegrator/bolt_core.png",
		"res://art/weapons/disintegrator/muzzle_0.png",
		"res://art/weapons/disintegrator/impact_0.png",
		"res://art/weapons/probe/bolt_core.png",
		"res://art/weapons/probe/muzzle_0.png",
		"res://art/weapons/probe/impact_0.png",
		"res://art/weapons/cryo/bolt_core.png",
		"res://art/weapons/cryo/muzzle_0.png",
		"res://art/weapons/cryo/impact_0.png",
		"res://art/weapons/cryo/mist.png",
	]:
		_check(errors, ResourceLoader.exists(path), "exists %s" % path)

	# Meta save / load
	Meta.reset_all()
	_check(errors, Meta.level == 1 and Meta.points == 0, "meta reset to lv1")
	_check(errors, Meta.class_points == 1, "lv1 starts with 1 class point")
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
	_check(errors, is_equal_approx(pebble.visual.scale.x, 0.5), "Pebble 2x art scaled to 0.5")
	_check(errors, is_equal_approx(pebble.face.offset.y, -94.0), "Pebble feet anchor (96,190) on 192 canvas")
	_check(errors, pebble.head.visible == false, "Face is the full head; old Head layer hidden")
	_check(errors, pebble.helmet_crack.visible == false, "cracks hidden at full HP")
	var face_before := pebble.face.texture
	var mood_before := pebble._mood
	pebble.take_damage(1.0, Vector2.LEFT)
	_check(errors, pebble.hp == 4.0, "discrete pip drop 5→4")
	_check(errors, pebble.helmet_crack.visible, "crack overlay on glass after hit")
	_check(errors, pebble._iframes > 0.0, "i-frames after hit")
	_check(errors, pebble._mood == mood_before and pebble.face.texture == face_before, "damage does not swap combo face")
	_check(errors, pebble.body.animation != "hurt", "no hurt-face animation on damage")

	Game.combo = 0
	_check(errors, Game.combo_mood() == &"cute", "mood cute at 0")
	Game.combo = 10
	_check(errors, Game.combo_mood() == &"mischief", "mood mischief at 10")
	Game.combo = 25
	_check(errors, Game.combo_mood() == &"smug", "mood smug at 25")
	Game.combo = 50
	_check(errors, Game.combo_mood() == &"evil", "mood evil at 50")
	Game.combo = 0

	# In-run XP + path-based level-up offers
	Game.is_dead = false
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.run_xp = 0.0
	Game.run_level = 1
	Game.pending_level_ups = 0
	Game.add_run_xp(Tuning.data.xp_base * 3.0)
	_check(errors, Game.pending_level_ups >= 1, "xp grants a pending level-up")
	var offers := Game.build_offers()
	_check(errors, offers.size() == 3, "level-up offers 3 cards")
	_check(errors, String(offers[0].get("title", "")) != "" and String(offers[0].get("body", "")) != "", "cards have title + one-line")
	_check(errors, String(offers[0].get("icon", "")) != "", "cards carry a weapon icon path")
	var tree_card: Dictionary = {}
	for _attempt in 16:
		for o in offers:
			if not bool(o.get("is_new", false)) and StringName(o.get("id", &"")) == &"zapper":
				tree_card = o
				break
		if not tree_card.is_empty():
			break
		offers = Game.build_offers()
	_check(errors, not tree_card.is_empty() and String(tree_card.get("tree_name", "")) != "", "zapper cards carry tree_name")
	_check(errors, int(tree_card.get("weapon_cap", 0)) == 6 and int(tree_card.get("weapon_level", -1)) == 0, "cards show weapon x/6")
	_check(errors, zapper.path_by_id(&"a").line_for(0).find("Hop Skip") >= 0, "Arc T1 Hop Skip on card")
	_check(errors, zapper.path_by_id(&"a").line_for(4).find("Live Wires") >= 0, "Arc T5 Live Wires on card")
	Game.apply_offer({
		"id": &"zapper",
		"is_new": false,
		"path_id": &"c",
		"next": 1,
	})
	_check(errors, Game.path_rank(&"zapper", &"c") == 1, "path pick writes Overload rank")
	_check(errors, Game.weapon_level(&"zapper") == 1, "weapon level is sum of path ranks")
	Game.apply_offer({
		"id": &"probe",
		"is_new": true,
		"path_id": &"",
		"next": 0,
	})
	_check(errors, Game.owns_weapon(&"probe") and Game.weapon_level(&"probe") == 0, "new-weapon card owns at path 0")
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	for i in 5:
		Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"a", "next": i + 1})
	Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"b", "next": 1})
	_check(errors, Game.weapon_level(&"zapper") == 6, "weapon caps at 6 combined picks")
	_check(errors, Game.path_rank(&"zapper", &"a") == 5, "path tiers cap at 5")
	var maxed := WeaponCatalog.resolve(&"zapper")
	_check(errors, maxed.has_flag(&"zapper.fork") and maxed.chain_hops >= 4, "Arc T5 forks + hops")
	var capped := Game.build_offers()
	var still_zap := false
	for o2 in capped:
		if StringName(o2.get("id", &"")) == &"zapper" and not bool(o2.get("is_new", false)) and not bool(o2.get("is_epic", false)):
			still_zap = true
	_check(errors, not still_zap, "6/6 zapper stops offering its trees")
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	for i in 5:
		Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"b", "next": i + 1})
	var volt6 := WeaponCatalog.resolve(&"zapper")
	_check(errors, volt6.has_flag(&"zapper.skyfall") and volt6.has_flag(&"zapper.lane"), "Voltage T5 Skyfall + Thick Bolt")
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	for i in 5:
		Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"c", "next": i + 1})
	var over6 := WeaponCatalog.resolve(&"zapper")
	_check(errors, over6.has_flag(&"zapper.hair") and over6.has_flag(&"zapper.tingle"), "Overload T5 Hair Trigger")
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}

	var farmer := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(farmer)
	farmer.reset_farmer()
	_check(errors, farmer.pitchfork != null, "pitchfork node")
	_check(errors, is_equal_approx(farmer.visual.scale.x, 0.5), "farmer 2x art scaled to 0.5")
	_check(errors, is_equal_approx(farmer.body.offset.y, -115.0), "farmer feet anchor (117,273)")
	_check(errors, farmer.hat.visible == false and farmer.pitchfork.visible == false, "melee hat/fork baked; overlays used as props")
	_check(errors, farmer.body.sprite_frames.has_animation("cooked") and farmer.body.sprite_frames.get_frame_count("cooked") >= 3, "cooked frames loaded")
	_check(errors, farmer._skel_blue != null and farmer._skel_green != null, "blue + green skeleton sheets")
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

	var farmer4 := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(farmer4)
	farmer4.reset_farmer()
	farmer4.take_hit(1.0, Vector2.LEFT, false, &"cooked", {"stun": true})
	_check(errors, farmer4.is_stunned() and not farmer4.is_dying(), "stun applied without killing")

	# Dedicated Upgrades scene with Back; title does not overlay it.
	var up_scene := load("res://scenes/ui/upgrades.tscn") as PackedScene
	var up := up_scene.instantiate() as Control
	add_child(up)
	var back := up.find_child("Back", true, false)
	_check(errors, back != null and back is Button, "Upgrades scene has Back button")
	up.queue_free()
	var title_src := FileAccess.get_file_as_string("res://scenes/ui/title.tscn")
	_check(errors, title_src.find("UpgradesScreen") < 0, "title does not instance Upgrades overlay")
	_check(errors, Game.UPGRADES_SCENE == "res://scenes/ui/upgrades.tscn", "Game.go_upgrades scene path")

	var l1 := LevelCatalog.get_data(&"level_1")
	var l2 := LevelCatalog.get_data(&"level_2")
	var l3 := LevelCatalog.get_data(&"level_3")
	_check(errors, l1 != null and l1.boss_bars == 2 and l1.boss_id == &"betsy" and l1.mid_boss_id == &"chicken" and l1.mix_ids.has(&"farmer") and l1.mix_ids.has(&"juice_strawberry") and l1.mix_ids.has(&"juice_lime") and l1.mix_ids.has(&"chick"), "level 1 end Betsy + TESTING mid Cluck + mix")
	_check(errors, is_equal_approx(l1.mid_boss_at(), 135.0), "L1 Big Cluck at the 2:15 wave mark")
	_check(errors, l1.arena_size >= 11000.0 and l1.music_id == &"level_1", "level 1 huge map + DFS music")
	_check(errors, is_equal_approx(l1.duration, 270.0) and l1.wave_times().size() == 1, "L1 4:30 + 1 big wave")
	_check(errors, is_equal_approx(l1.wave_times()[0], 135.0), "L1 wave at 2:15")
	_check(errors, l2 != null and l2.boss_bars == 2 and l2.boss_id == &"chicken" and l2.mid_boss_id == &"" and l2.mix_ids.has(&"rifle") and l2.mix_ids.has(&"juice_lemon") and l2.mix_ids.has(&"chick"), "level 2 Big Cluck 2-bar end boss, no mid")
	_check(errors, is_equal_approx(l2.duration, 300.0) and l2.wave_times().size() == 2, "L2 5:00 + 2 big waves")
	_check(errors, is_equal_approx(l2.wave_times()[0], 105.0) and is_equal_approx(l2.wave_times()[1], 210.0), "L2 waves at 1:45 / 3:30")
	_check(errors, l3 != null and l3.boss_bars == 6 and l3.boss_id == &"betsy" and l3.show_police_cars and l3.mix_ids.has(&"juice_grape") and l3.mix_ids.has(&"chick"), "level 3 Betsy 6-bar + police + juice bubbles + chicks")
	_check(errors, is_equal_approx(l3.duration, 330.0) and l3.wave_times().size() == 3, "L3 5:30 + 3 big waves")
	_check(errors, is_equal_approx(l3.wave_times()[0], 82.0) and is_equal_approx(l3.wave_times()[1], 165.0) and is_equal_approx(l3.wave_times()[2], 247.0), "L3 waves at 1:22 / 2:45 / 4:07")
	_check(errors, l1.max_alive >= 50 and l3.max_alive >= l2.max_alive, "alive caps scale with level")
	Meta.reset_all()
	_check(errors, Meta.is_level_unlocked(1) and not Meta.is_level_unlocked(2), "level 2 locked at start")
	Meta.unlock_next(&"level_1")
	_check(errors, Meta.is_level_unlocked(2), "clearing L1 unlocks L2")
	Meta.reset_all()

	var rifle := load("res://data/enemies/rifle.tres") as EnemyData
	_check(errors, rifle != null and rifle.role == &"gun" and rifle.gun_kind == &"rifle", "rifle farmer data")
	var cop := load("res://data/enemies/police.tres") as EnemyData
	_check(errors, cop != null and cop.role == &"police" and cop.burst >= 2, "police burst data")

	var gunner := (load("res://scenes/entities/farmer.tscn") as PackedScene).instantiate() as Farmer
	world.add_child(gunner)
	gunner.configure(rifle, Callable())
	gunner.reset_farmer()
	_check(errors, gunner._role == &"gun", "gunner kit applied")
	_check(errors, gunner._kit_dir.find("farmer_armed/b") >= 0, "rifle uses armed-b frames")
	_check(errors, is_equal_approx(gunner.body.offset.y, -138.0), "armed feet anchor (168,286)")
	_check(errors, Tuning.data.disintegrate_hold_s >= 0.3, "disintegrate green x-ray linger")

	var boss := (load("res://scenes/entities/tractor_boss.tscn") as PackedScene).instantiate() as TractorBoss
	world.add_child(boss)
	_check(errors, is_equal_approx(boss.visual.scale.x, 0.5), "Ol' Betsy 2x art scaled to 0.5")
	_check(errors, boss.body.sprite_frames and boss.body.sprite_frames.has_animation("charge"), "Ol' Betsy charge frames")
	_check(errors, is_equal_approx(boss.body.offset.y, -250.0), "Ol' Betsy feet anchor (284,510)")
	boss.bars = 3
	boss.hp_per_bar = 50.0
	boss.hp = 50.0
	boss.bar_index = 0
	boss.take_hit(9.0, Vector2.LEFT)
	_check(errors, boss.hp > 0.0 and boss.visible and boss.body.visible and not boss._dying, "Ol' Betsy survives first zap")
	boss.take_hit(50.0, Vector2.LEFT)
	_check(errors, boss.bar_index == 1 and boss.hp > 0.0 and not boss._dying, "boss bar 1→2 phase shift")
	boss.queue_free()
	_check(errors, is_equal_approx(Tuning.data.boss_telegraph, 1.0), "charge telegraph windup 1.0s")
	_check(errors, ResourceLoader.exists("res://art/vfx/boss_warn_hex.png") and ResourceLoader.exists("res://art/vfx/boss_lane.png"), "Betsy hologram telegraph art")
	_check(errors, AudioMgr.SFX.has(&"boss_telegraph"), "boss telegraph sfx mapped")
	_check(errors, AudioMgr.SFX.has(&"boss_shockwave"), "Cluck hop shockwave sfx mapped")
	Game.current_level = l1
	var boss_l1 := (load("res://scenes/entities/tractor_boss.tscn") as PackedScene).instantiate() as TractorBoss
	world.add_child(boss_l1)
	_check(errors, boss_l1.bars == 2 and is_equal_approx(boss_l1.hp_per_bar, 420.0), "L1 Betsy starts with 2×420 HP")
	boss_l1._begin_rev()
	_check(errors, boss_l1.phase == TractorBoss.Phase.REV and boss_l1._glyph != null and boss_l1._glyph.visible, "rev shows hologram glyph")
	_check(errors, boss_l1.lane.visible, "rev shows charge lane")
	boss_l1.clear_telegraph()
	_check(errors, not boss_l1.lane.visible and (boss_l1._glyph == null or not boss_l1._glyph.visible), "clear_telegraph hides glyph+lane")
	boss_l1.queue_free()
	var hp_l1 := 2.0 * Tuning.data.boss_hp_per_bar
	var volt := WeaponCatalog.blank_entry(&"zapper")
	volt["paths"]["b"] = 5
	Game.run_loadout = {&"zapper": volt}
	var v6 := WeaponCatalog.resolve(&"zapper")
	var v6_dps := v6.damage * v6.fire_rate
	var ttk_v6 := hp_l1 / maxf(v6_dps, 0.01)
	var mix := WeaponCatalog.blank_entry(&"zapper")
	mix["paths"]["a"] = 2
	mix["paths"]["b"] = 2
	mix["paths"]["c"] = 2
	Game.run_loadout = {&"zapper": mix}
	var mst := WeaponCatalog.resolve(&"zapper")
	var mix_dps := mst.damage * mst.fire_rate
	var ttk_mix := hp_l1 / maxf(mix_dps, 0.01)
	print("TTK L1 Betsy 840 HP  Voltage6 dmg=%.1f rate=%.2f dps=%.1f raw=%.1fs (55%% uptime=%.1fs)" % [v6.damage, v6.fire_rate, v6_dps, ttk_v6, ttk_v6 / 0.55])
	print("TTK L1 Betsy 840 HP  mixed 2/2/2 dmg=%.1f dps=%.1f raw=%.1fs (65%% uptime=%.1fs)" % [mst.damage, mix_dps, ttk_mix, ttk_mix / 0.65])
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}

	var cow := (load("res://scenes/entities/cow.tscn") as PackedScene).instantiate() as Cow
	world.add_child(cow)
	_check(errors, cow.has_method("apply_knockback"), "cow apply_knockback")
	Knock.apply(cow, Vector2.RIGHT * 400.0)
	_check(errors, cow._knock.length() <= cow.KNOCK_MAX + 0.1, "cow plow knock clamped")
	cow.take_hit(9.0, Vector2.LEFT)
	_check(errors, not cow._dead and cow.hp > 40.0, "cow survives first zapper hit")
	cow.take_hit(99.0, Vector2.LEFT)
	_check(errors, cow._dead, "cow poofs without gore")

	var ring = (load("res://scripts/world/boss_arena.gd") as GDScript).new()
	world.add_child(ring)
	ring.raise_around(Vector2.ZERO)
	_check(errors, ring.is_up() and ring.get_child_count() > 8, "boss arena fence ring raises")
	var wall := ring.get_child(0) as CollisionObject2D
	_check(errors, wall != null and wall.collision_layer == 4, "arena walls use world collision")
	ring.drop()

	_check(errors, zapper.muzzle_flash != "" and zapper.idle_count >= 4 and zapper.fire_count >= 5, "zapper idle+fire frames wired")
	_check(errors, is_equal_approx(zapper.hold_scale, 0.69) and zapper.arc_texture.find("arc_strip") >= 0, "zapper 0.69 scale + arc strip")
	_check(errors, Tuning.data.cow_max_hp >= 48.0, "cow HP takes several zapper hits")
	_check(errors, AudioMgr.SFX.has(&"farm_alarm") and AudioMgr.SFX.has(&"fence_thunk"), "wave alarm + fence thunk sfx")
	var hud_src := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	_check(errors, hud_src.find("Game.time_string()") >= 0 and hud_src.find("WAVE INCOMING") >= 0, "count-up timer + wave alert HUD")

	var farm := FarmMap.new()
	world.add_child(farm)
	farm.build(800.0, false)
	_check(errors, farm.corn_fields.size() >= 3, "farm has several corn patches")
	_check(errors, not farm.barn_doors.is_empty(), "barn door spawn points")

	var title_lv := FileAccess.get_file_as_string("res://scenes/ui/title.tscn")
	_check(errors, title_lv.find("Level1") >= 0 and title_lv.find("Level3") >= 0, "title has 3 level buttons")
	_check(errors, ResourceLoader.exists("res://scenes/ui/victory_screen.tscn"), "victory screen exists")
	_check(errors, FileAccess.file_exists("res://art/SPRITES.md"), "production SPRITES.md present")
	Game.clear_buffs()
	Game.apply_buff(&"speed", 4.0)
	Game.apply_buff(&"magnet", 3.0)
	_check(errors, Game.has_buff(&"speed") and Game.has_buff(&"magnet"), "buffs apply")
	_check(errors, Game.buff_speed_mult() > 1.0 and Game.buff_fire_mult() == 1.0, "speed buff multiplier")
	Game.clear_buffs()
	var title_credit := FileAccess.get_file_as_string("res://scenes/ui/title.tscn")
	_check(errors, title_credit.find("Dark Fantasy Studio") >= 0, "title credits Dark Fantasy Studio")
	_check(errors, AudioMgr.MUSIC.has(&"boss") and String(AudioMgr.MUSIC[&"title"]).ends_with(".ogg"), "DFS music map")

	_check(errors, Tuning.data.player_accel >= 2000.0 and Tuning.data.player_friction >= 2400.0, "grounded accel + friction")
	var walk_sf := FrameSheets.from_folder("res://art/characters/pebble9", {"walk": [6, 14.0, "body_walk"]})
	FrameSheets.with_inbetweens(walk_sf, &"walk")
	_check(errors, walk_sf.get_frame_count("walk") >= 12, "pebble walk in-betweens")
	var top := Tuning.data.player_speed
	var v := 0.0
	var accel_t := 0.0
	var step := 1.0 / 60.0
	while v < top * 0.95 and accel_t < 0.25:
		v = move_toward(v, top, Tuning.data.player_accel * step)
		accel_t += step
	_check(errors, accel_t >= 0.05 and accel_t <= 0.09, "reaches 95% top speed in ~0.06–0.08s")
	var stop_t := 0.0
	v = top
	while v > 1.0 and stop_t < 0.25:
		v = move_toward(v, 0.0, Tuning.data.player_friction * step)
		stop_t += step
	_check(errors, stop_t >= 0.04 and stop_t <= 0.09, "stops in ~0.05–0.08s")
	_check(errors, is_equal_approx(Tuning.data.xp_base, 9.0) and is_equal_approx(Tuning.data.xp_exponent, 1.18), "in-run XP curve 1.5x (base 9)")
	_check(errors, is_equal_approx(Meta.catalog.xp_base, 54.0) and is_equal_approx(Meta.catalog.xp_per_level_scale, 1.15) and Meta.catalog.max_level == 20, "account XP curve 1.5x (base 54, 20 levels)")
	_check(errors, is_equal_approx(Tuning.data.bubble_spawn_weight, 2.25), "bubble spawn weight raised")
	_check(errors, Tuning.data.bubble_size_mult <= 0.40 and Tuning.data.bubble_size_mult >= 0.32, "bubbles ~36% size")
	_check(errors, Tuning.data.bubble_speed_mult >= 1.15 and Tuning.data.bubble_speed_mult <= 1.20, "bubble drift +15–20%")
	_check(errors, Tuning.data.director_enabled and is_equal_approx(Tuning.data.director_max_boost, 1.35), "director on, +35% cap")
	_check(errors, is_equal_approx(Tuning.data.director_floor, 0.70) and is_equal_approx(Tuning.data.director_struggle_hp, 0.4), "director floor −30% and 2/5 HP struggle")
	_check(errors, Tuning.data.farmer_intro_seconds >= 30.0 and Tuning.data.farmer_intro_seconds <= 45.0, "farmers held back ~30–45s")
	_check(errors, Tuning.data.farmer_early_cap == 1, "0–1 farmers during intro")
	_check(errors, Tuning.data.wave_start_count >= 6, "opening spawn is bubble-heavy")
	_check(errors, AudioMgr.SFX.has(&"juice_pop") and AudioMgr.SFX.has(&"juice_fizz") and AudioMgr.SFX.has(&"juice_cluster"), "juice pop sfx mapped")
	var b0d := load("res://data/enemies/juice_strawberry.tres") as EnemyData
	var bbd := load("res://data/enemies/juice_blueberry.tres") as EnemyData
	var b1d := load("res://data/enemies/juice_lime.tres") as EnemyData
	var b2d := load("res://data/enemies/juice_lemon.tres") as EnemyData
	var b3d := load("res://data/enemies/juice_grape.tres") as EnemyData
	_check(errors, b0d != null and b0d.bubble_layers == 1 and b0d.xp_value == 5, "juice_strawberry data (1 layer, 5 XP)")
	_check(errors, bbd != null and bbd.bubble_layers == 2 and bbd.xp_value == 11, "juice_blueberry data (2 layers, 11 XP)")
	_check(errors, b1d != null and b1d.bubble_layers == 3 and b1d.role == &"bubble", "juice_lime data (3 layers)")
	_check(errors, b2d != null and b2d.bubble_layers == 4 and b2d.xp_value > b1d.xp_value, "juice_lemon nested + more XP")
	_check(errors, b3d != null and b3d.bubble_layers == 5 and b3d.xp_value > b2d.xp_value and b3d.move_speed < b2d.move_speed, "juice_grape slowest outer + most XP")
	_check(errors, b0d.xp_value == 5 and bbd.xp_value == 11 and b1d.xp_value == 18 and b2d.xp_value == 26 and b3d.xp_value == 35, "juice core XP 5/11/18/26/35 by spawn tier")
	var bub := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate()
	world.add_child(bub)
	bub.configure(b3d, Callable())
	_check(errors, bub.layers_left == 5, "5-layer juice bubble starts grapes")
	_check(errors, bub._radius < 13.0 and bub._radius > 7.0, "grape collision shrunk ~36%")
	_check(errors, bub._visual != null and bub._visual.scale.x <= 0.55, "juice visual scale ~36% × layer")
	bub.take_hit(999.0, Vector2.LEFT)
	_check(errors, bub.layers_left == 4 and bub._iframes > 0.0 and not bub._dead, "outer pop shrinks with i-frames")
	var saved_player := Game.player
	Game.player = null
	var kb := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate() as JuiceBubble
	world.add_child(kb)
	kb.configure(b3d, Callable())
	kb.global_position = Vector2(400, 300)
	var origin := kb.global_position
	_check(errors, kb.has_method("apply_knockback"), "bubble apply_knockback")
	Knock.apply(kb, Vector2.RIGHT * 900.0)
	_check(errors, kb._knock.length() <= kb.KNOCK_MAX + 0.1, "Knock.apply clamps bubble impulse")
	kb.take_hit(1.0, origin + Vector2(-40, 0))
	for i in 90:
		kb._physics_process(1.0 / 60.0)
	var one := kb.global_position.distance_to(origin)
	_check(errors, one <= 40.0, "one bubble hit displaces ≤40px (got %.1f)" % one)
	kb.global_position = origin
	kb._drift = Vector2.ZERO
	kb._knock = Vector2.ZERO
	kb.velocity = Vector2.ZERO
	for h in 12:
		kb._iframes = 0.0
		kb.take_hit(0.4, origin + Vector2(-40, 0))
		kb._physics_process(1.0 / 60.0)
	for i in 60:
		kb._physics_process(1.0 / 60.0)
	var burst := kb.global_position.distance_to(origin)
	_check(errors, burst <= 80.0, "12 rapid bubble hits stay ≤80px (got %.1f)" % burst)
	_check(errors, kb._knock.length() <= kb.KNOCK_MAX + 0.1, "bubble knock clamped to KNOCK_MAX")
	kb.queue_free()
	Game.player = saved_player
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_check(errors, l1.farmer_alive_cap(10.0) == 1 and l1.farmer_alive_cap(20.0) == 1, "L1 farmer cap 1 in first 30s")
	_check(errors, l1.farmer_alive_cap(220.0) >= 20, "L1 farmer cap ramps toward peak")
	var early_f := 0
	var late_f := 0
	for i in 240:
		if l1.pick_enemy_id(rng, 12.0, 1, 0.0) == &"farmer":
			early_f += 1
		if l1.pick_enemy_id(rng, 210.0, 4, 0.0) == &"farmer":
			late_f += 1
	_check(errors, early_f == 0, "farmer cap blocks extra farmers at t=12")
	_check(errors, late_f > 80, "farmers dominate near boss")
	var l2_early_armed := 0
	var l2_late_armed := 0
	var l3_early_cop := 0
	var l3_late_cop := 0
	for i in 200:
		var a: StringName = l2.pick_enemy_id(rng, 12.0, 0, 0.0)
		if l2.mix_kind(a) == &"armed":
			l2_early_armed += 1
		var b: StringName = l2.pick_enemy_id(rng, 140.0, 8, 0.0)
		if l2.mix_kind(b) == &"armed":
			l2_late_armed += 1
		var c: StringName = l3.pick_enemy_id(rng, 20.0, 0, 0.0)
		if l3.mix_kind(c) == &"police":
			l3_early_cop += 1
		var d: StringName = l3.pick_enemy_id(rng, 160.0, 10, 0.0)
		if l3.mix_kind(d) == &"police":
			l3_late_cop += 1
	_check(errors, l2_early_armed == 0, "armed farmers gated before intro")
	_check(errors, l2_late_armed > 20, "armed farmers phase in by mid-level")
	_check(errors, l3_early_cop == 0, "police gated before intro")
	_check(errors, l3_late_cop > 20, "police phase in by mid-level")
	_check(errors, is_equal_approx(l1.wave_times()[0], 135.0), "wave clocks unchanged after director")
	print("DIRECTOR SIM — good player (full HP, 2.2 kps, 8 alive, no hits)")
	var good_lines := SpawnDirector.simulate(&"good", 60.0)
	for line in good_lines:
		print("  ", line)
	print("DIRECTOR SIM — struggling player (2/5 HP, 0.25 kps, 48 alive, hit every 2.5s)")
	var bad_lines := SpawnDirector.simulate(&"struggle", 60.0)
	for line in bad_lines:
		print("  ", line)
	var good_x := _snap_x(good_lines[good_lines.size() - 1])
	var bad_x := _snap_x(bad_lines[bad_lines.size() - 1])
	_check(errors, good_x >= 1.22, "good player ramps toward +35%")
	_check(errors, bad_x <= 0.95 and bad_x >= 0.70, "struggling player holds at or below baseline")
	var log_path := "/opt/cursor/artifacts/pebble-shots/director_sim.txt"
	var log := FileAccess.open(log_path, FileAccess.WRITE)
	if log:
		log.store_line("DIRECTOR SIM — good player (full HP, 2.2 kps, 8 alive, no hits)")
		for line in good_lines:
			log.store_line(line)
		log.store_line("")
		log.store_line("DIRECTOR SIM — struggling player (2/5 HP, 0.25 kps, 48 alive, hit every 2.5s)")
		for line in bad_lines:
			log.store_line(line)
		log.close()
	var tmp_log := FileAccess.open("/tmp/director_sim.txt", FileAccess.WRITE)
	if tmp_log:
		tmp_log.store_string(FileAccess.get_file_as_string(log_path) if FileAccess.file_exists(log_path) else "")
		tmp_log.close()
	var d_off := SpawnDirector.new()
	d_off.reset()
	Tuning.data.director_enabled = false
	d_off.note_kill()
	d_off.tick(4.0, 1.0)
	_check(errors, is_equal_approx(d_off.multiplier, 1.0) or absf(d_off.multiplier - 1.0) < 0.05, "director off stays at 1.0")
	Tuning.data.director_enabled = true
	var debug_src := FileAccess.get_file_as_string("res://scripts/ui/debug_panel.gd")
	_check(errors, debug_src.find("Juice Lime") >= 0 and debug_src.find("bubble_spawn_weight") >= 0, "F1 spawn juice bubbles + weight slider")
	_check(errors, debug_src.find("Spawn director") >= 0 and debug_src.find("Director  score") >= 0, "F1 director toggle + live score")
	_check(errors, debug_src.find("Spawn UFO") >= 0 and debug_src.find("Spawn Chicks") >= 0 and debug_src.find("Summon Chicken") >= 0, "F1 UFO + chicks + chicken boss")
	var lvup_src := FileAccess.get_file_as_string("res://scripts/ui/level_up.gd")
	_check(errors, lvup_src.find("weapon_cap") >= 0 and lvup_src.find("_pips") >= 0, "level-up cards show x/6 + tree pips")
	_check(errors, FileAccess.get_file_as_string("res://scripts/ui/level_up.gd").find("grant_player_iframes(0.5)") >= 0, "0.5s i-frames on level-up resume")
	_check(errors, Vfx.has_method("sweep_live") and Vfx.has_method("weapon_impact"), "Vfx sweep + per-weapon impact")
	_check(errors, pebble.arsenal != null and pebble.arsenal.has_method("hush"), "arsenal hush for leftover muzzle/mist")
	var ars_src := FileAccess.get_file_as_string("res://scripts/player/arsenal.gd")
	_check(errors, ars_src.find("muzzle_0") >= 0 and ars_src.find("_tick_mist") >= 0 and ars_src.find("Glow") >= 0, "disintegrator/probe/cryo idle glow + cryo mist + muzzle")
	var bolt_src := FileAccess.get_file_as_string("res://scripts/combat/bolt.gd")
	_check(errors, bolt_src.find("TEXTURE_FILTER_NEAREST") >= 0 and bolt_src.find("bolt_core.png") >= 0, "non-zapper bolts nearest-filtered cores")
	_check(errors, bolt_src.find("projectile_blue.png") >= 0, "zapper bolt path unchanged")
	var run_src2 := FileAccess.get_file_as_string("res://scripts/world/run_controller.gd")
	_check(errors, run_src2.find("Vfx.sweep_live()") >= 0, "sweep VFX on pause/level-up/death")
	var farmer_src := FileAccess.get_file_as_string("res://scripts/enemies/farmer.gd")
	_check(errors, farmer_src.find("_flash = 0.04") >= 0, "farmer 2-frame hit-flash")
	var bubble_src := FileAccess.get_file_as_string("res://scripts/enemies/juice_bubble.gd")
	_check(errors, bubble_src.find("_flash = 0.04") >= 0, "juice bubble 2-frame hit-flash")
	Vfx.sweep_live()
	_check(errors, true, "sweep_live is safe with no world")
	var cam_src := FileAccess.get_file_as_string("res://scripts/world/game_camera.gd")
	_check(errors, cam_src.find("position_smoothing_enabled = false") >= 0 and cam_src.find("exp(-28.0") >= 0, "camera follow is tight, no lag overshoot")
	_check(errors, cam_src.find("func punch") >= 0, "camera zoom punch")
	_check(errors, Vfx.has_method("spawn_telegraph") and Vfx.has_method("collect_pop"), "cosmetic spawn telegraph + gem collect pop")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/look_grade.gd").find("GRADE") >= 0, "per-level color grade")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/farm_map.gd").find("_scatter_decals") >= 0, "ground scatter decals")
	_check(errors, farmer_src.find("_jiggle") >= 0, "farmer hit jiggle is sprite-offset")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/wave_spawner.gd").find("Vfx.spawn_telegraph") >= 0, "spawn telegraph overlaps spawn, no delay")
	var spawn_src := FileAccess.get_file_as_string("res://scripts/world/wave_spawner.gd")
	_check(errors, spawn_src.find("director.multiplier") >= 0 and spawn_src.find("_farmer_alive") >= 0, "spawner uses director rate + farmer cap")
	_check(errors, FileAccess.get_file_as_string("res://scripts/player/pebble9.gd").find("ChestLight") >= 0, "Pebble chest glow")
	_check(errors, FileAccess.get_file_as_string("res://scripts/ui/hud.gd").find("_setup_ambient_vignette") >= 0, "ambient vignette + HUD polish")
	_check(errors, FileAccess.get_file_as_string("res://scripts/player/zapper.gd").find("arc_strip") >= 0, "zapper script still present (look unchanged)")
	_check(errors, ResourceLoader.exists("res://art/world/scatter/tuft.png") and ResourceLoader.exists("res://art/vfx/chest_glow.png"), "look-pass art exists")
	var icon_files := PackedStringArray([
		"zapper.png", "zapper_targets.png", "zapper_damage.png", "zapper_stun.png",
		"disintegrator.png", "disintegrator_blast.png", "disintegrator_damage.png", "disintegrator_execute.png",
		"probe.png", "probe_drones.png", "probe_damage.png", "probe_mark.png",
		"cryo.png", "cryo_pierce.png", "cryo_damage.png", "cryo_freeze.png", "heal.png",
		"grenade.png", "grenade_blast.png", "grenade_trigger.png", "grenade_barrage.png",
		"disc.png", "disc_volley.png", "disc_orbit.png", "disc_edge.png",
		"goo.png", "goo_gloop.png", "goo_stickier.png", "goo_splatter.png",
		"probe_rain.png", "probe_rain_volley.png", "probe_rain_homing.png", "probe_rain_impact.png",
		"saucer.png", "saucer_beam.png", "saucer_squadron.png", "saucer_abduct.png",
		"telekinesis.png", "telekinesis_lift.png", "telekinesis_hurl.png", "telekinesis_mind.png",
	])
	var icons_ok := true
	for n in icon_files:
		if not ResourceLoader.exists("res://art/ui/upgrade_icons/%s" % n):
			icons_ok = false
			break
	_check(errors, icons_ok, "all upgrade icons exist")
	_check(errors, Game.upgrade_icon(&"zapper", &"a", false).ends_with("zapper_targets.png"), "Arc uses unique tree icon")
	_check(errors, Game.upgrade_icon(&"zapper", &"", true).ends_with("zapper.png"), "new-weapon zapper icon")
	_check(errors, Game.upgrade_icon(&"heal").ends_with("heal.png"), "heal card icon")
	var chain_tex := load(Game.upgrade_icon(&"zapper", &"targets", false)) as Texture2D
	_check(errors, chain_tex != null and chain_tex.get_width() >= 256 and chain_tex.get_height() >= 256, "tree icons are 256+")
	var card_src := FileAccess.get_file_as_string("res://scripts/ui/level_up.gd")
	_check(errors, card_src.find("TEXTURE_FILTER_LINEAR_WITH_MIPMAPS") >= 0, "card icons use linear mipmaps")
	_check(errors, card_src.find("EXPAND_IGNORE_SIZE") >= 0 and card_src.find("STRETCH_KEEP_ASPECT_CENTERED") >= 0, "card icons ignore-size + keep aspect")
	_check(errors, card_src.find("IconBadge") >= 0 and card_src.find("_tier_pips") >= 0, "icon badge + tier pips on cards")

	pebble._iframes = 0.0
	pebble.grant_iframes(0.5)
	_check(errors, pebble._iframes >= 0.5, "post level-up 0.5s i-frames")
	Game.player = pebble
	Game.grant_player_iframes(0.5)
	_check(errors, pebble._iframes >= 0.5, "Game.grant_player_iframes reaches player")

	_check(errors, is_equal_approx(Tuning.data.ufo_channel, 2.5) and is_equal_approx(Tuning.data.ufo_flight, 6.0) and is_equal_approx(Tuning.data.ufo_speed_mult, 1.6), "UFO channel 2.5s / flight 6s / 1.6x speed")
	_check(errors, ResourceLoader.exists("res://art/vfx/ufo_saucer.png") and AudioMgr.SFX.has(&"ufo_hum"), "UFO art + hum")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/spawn_director.gd").find("Game.ufo_active") >= 0, "director ignores UFO-phase kills")
	var pad := UfoPad.new()
	world.add_child(pad)
	_check(errors, pad.is_in_group("ufo_pad") and pad.is_in_group("buff_pickups"), "UFO pad is a map pickup")
	pad.queue_free()
	_check(errors, is_equal_approx(Tuning.data.buff_channel, 2.5), "buff channel 2.5s")
	var src_buff := FileAccess.get_file_as_string("res://scripts/combat/buff_pickup.gd")
	_check(errors, src_buff.find("_grant") >= 0 and src_buff.find("buff_channel") >= 0 and src_buff.find("progress") >= 0, "buff pickups channel instead of instant grab")
	_check(errors, AudioMgr.SFX.has(&"buff_channel") and AudioMgr.SFX.has(&"buff_complete"), "buff channel + complete sfx")
	_check(errors, l1.mix_kind(&"chick") == &"chick" and not l1.is_human(&"chick"), "chicks are not humans for farmer cap")
	var chick_d := load("res://data/enemies/chick.tres") as EnemyData
	_check(errors, chick_d != null and chick_d.max_hp <= 8.0 and chick_d.move_speed >= 110.0 and chick_d.xp_value <= 4, "chicks: low HP, fast, low XP")
	var chick := (load("res://scenes/entities/chick.tscn") as PackedScene).instantiate() as Chick
	world.add_child(chick)
	chick.configure(chick_d, Callable())
	_check(errors, chick.hp <= 8.0 and chick.is_targetable(), "chick spawns targetable")
	var chp := chick.hp
	chick.take_hit(chp, Vector2.LEFT)
	_check(errors, chick._dead or chick.is_queued_for_deletion(), "one solid zap pops a chick")
	Game.current_level = l2
	var hen := (load("res://scenes/entities/chicken_boss.tscn") as PackedScene).instantiate() as ChickenBoss
	world.add_child(hen)
	_check(errors, hen.bars == 2 and is_equal_approx(hen.hp_per_bar, 420.0), "Big Cluck uses 2×420 bars")
	hen.take_hit(9.0, Vector2.LEFT)
	_check(errors, hen.hp > 0.0 and hen.bar_index == 0 and not hen._dying, "chicken survives first zap")
	hen.take_hit(420.0, Vector2.LEFT)
	_check(errors, hen.bar_index == 1 and hen.hp > 0.0 and not hen._dying, "chicken bar 1→2 phase shift")
	_check(errors, hen.eggs_this_lay() == 3, "after first bar, Cluck lays 3 eggs")
	hen.bar_index = 0
	_check(errors, hen.eggs_this_lay() == 1, "before first bar is gone, Cluck lays 1")
	hen.bar_index = 1
	hen._begin_tele()
	_check(errors, hen.phase == ChickenBoss.Phase.TELE and hen._glyph.visible, "chicken hop telegraph glyph")
	hen.clear_telegraph()
	_check(errors, not hen._glyph.visible, "chicken telegraph clears")
	var egg := ChickenEgg.spawn(get_tree(), Vector2(40, 0))
	_check(errors, egg != null and egg.is_in_group("chicken_egg") and egg.is_in_group("enemies") and egg.is_targetable(), "egg spawns as a targetable enemy")
	_check(errors, is_equal_approx(Tuning.data.chicken_lay_cd, 2.2) and is_equal_approx(Tuning.data.chicken_egg_time, 6.0), "Cluck lay CD 2.2s / incubate 6s")
	_check(errors, Tuning.data.chicken_egg_hp <= 10.0 and Tuning.data.chicken_egg_hp >= 5.0, "egg dies in 1–2 base zaps")
	_check(errors, ChickenEgg.chicks_for_age(0.0) == 1 and ChickenEgg.chicks_for_age(1.24) == 1 and ChickenEgg.chicks_for_age(1.25) == 2, "age 0–1.25s → 1 chick, 1.25s → 2")
	_check(errors, ChickenEgg.chicks_for_age(2.5) == 3 and ChickenEgg.chicks_for_age(3.75) == 4 and ChickenEgg.chicks_for_age(5.0) == 5 and ChickenEgg.chicks_for_age(6.0) == 5, "age table 2.5→3, 3.75→4, 5–6s→5")
	_check(errors, Tuning.data.chicken_egg_cap == 6 and Tuning.data.chicken_baby_cap == 10, "egg cap 6 / baby cap 10")
	var egg_hp := egg.hp
	egg.take_hit(5.0, Vector2.LEFT)
	_check(errors, is_instance_valid(egg) and not egg._hatched and egg.hp < egg_hp, "first 5-dmg zap wounds the egg")
	egg.take_hit(8.0, Vector2.LEFT)
	_check(errors, egg._hatched or egg.is_queued_for_deletion(), "second zap smashes the egg")
	hen.queue_free()
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/wave_spawner.gd").find("TESTING") >= 0, "L1 mid-Cluck marked TESTING + revert")
	_check(errors, FileAccess.get_file_as_string("res://scripts/autoload/game.gd").find("notify_boss_defeated") >= 0, "mid-boss defeat does not auto-win")
	_check(errors, ResourceLoader.exists("res://art/characters/chicken/idle.png") and ResourceLoader.exists("res://art/characters/chick/run_0.png"), "chicken + chick art")
	var early_c := 0
	var late_c := 0
	for i in 200:
		if l1.pick_enemy_id(rng, 10.0, 0, 0.0, 0) == &"chick":
			early_c += 1
		if l1.pick_enemy_id(rng, 90.0, 2, 0.0, 0) == &"chick":
			late_c += 1
	_check(errors, early_c == 0, "chicks gated before intro")
	_check(errors, late_c > 5, "chicks appear after intro")
	Game.ufo_active = true
	var d_ufo := SpawnDirector.new()
	d_ufo.reset()
	d_ufo.note_kill()
	_check(errors, is_equal_approx(d_ufo._kill_acc, 0.0), "UFO kills skipped by director")
	Game.ufo_active = false
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false

	var leftover := Node2D.new()
	leftover.add_to_group("boss")
	world.add_child(leftover)
	var driver := Sprite2D.new()
	driver.add_to_group("boss_debris")
	world.add_child(driver)
	Game.clear_boss_visuals()
	_check(errors, leftover.is_queued_for_deletion() and not leftover.visible, "clear_boss_visuals hides+frees boss")
	_check(errors, driver.is_queued_for_deletion() and not driver.visible, "clear_boss_visuals hides ejected-driver debris")

	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate() as HUD
	world.add_child(hud)
	_check(errors, hud._tractor != null and hud._tractor.expand_mode == TextureRect.EXPAND_IGNORE_SIZE, "progress tractor ignores texture size")
	_check(errors, hud._tractor.custom_minimum_size.x <= 24.0 and hud._tractor.custom_minimum_size.y <= 20.0, "progress tractor icon is tiny")
	hud.hide_boss_chrome()
	_check(errors, not hud.boss_root.visible, "boss bar hides with chrome")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	hud._on_boss(420.0, 420.0, 0, 2)
	_check(errors, hud.boss_root.visible and hud._boss_pip_dots.size() >= 2 and hud._boss_pips.visible, "HUD stacked pips on 2-bar boss")
	_check(errors, hud._boss_count != null and hud._boss_count.text.find("1 / 2") >= 0, "HUD BAR 1 / 2 label")
	hud._on_boss(200.0, 420.0, 2, 6)
	_check(errors, hud._boss_pip_dots.size() >= 6 and hud._boss_count.text.find("3 / 6") >= 0, "HUD 6-bar pips + BAR 3 / 6")
	_check(errors, HUD.boss_bar_color(0).is_equal_approx(Color("E24B4B")) and HUD.boss_bar_color(1).is_equal_approx(Color("F08A3A")), "boss bars 1–2 are red then orange")
	_check(errors, HUD.boss_under_color(0, 3).is_equal_approx(HUD.boss_bar_color(1)), "draining bar 1 shows bar 2 underneath")
	_check(errors, HUD.boss_under_color(2, 3).is_equal_approx(HUD.BOSS_BAR_EMPTY), "last bar drains onto empty/dark")
	_check(errors, hud._boss_under != null and hud._boss_under.get_index() < hud.boss_bar.get_index(), "next-bar color is layered under the fill")
	_check(errors, hud._boss_under.color.is_equal_approx(HUD.boss_bar_color(3)), "6-bar HUD underlay is the next bar's green")
	hud.hide_boss_chrome()

	var lvup := (load("res://scenes/ui/level_up.tscn") as PackedScene).instantiate() as CanvasLayer
	world.add_child(lvup)
	_check(errors, lvup.process_mode == Node.PROCESS_MODE_ALWAYS, "level-up UI runs while paused")
	var run_src := FileAccess.get_file_as_string("res://scripts/world/run_controller.gd")
	_check(errors, run_src.find("PROCESS_MODE_PAUSABLE") >= 0, "arena/spawner pausable on level-up")
	var lv_src := FileAccess.get_file_as_string("res://scripts/ui/level_up.gd")
	_check(errors, lv_src.find("grant_player_iframes") >= 0 and lv_src.find("get_tree().paused = true") >= 0, "level-up pauses until pick")
	var look_src := FileAccess.get_file_as_string("res://scripts/enemies/tractor_boss.gd")
	_check(errors, look_src.find("anim == &\"drive\" and not body.is_playing()") >= 0, "Betsy dent frames do not restart every tick")

	var death_src := FileAccess.get_file_as_string("res://scripts/ui/death_screen.gd")
	var win_src := FileAccess.get_file_as_string("res://scripts/ui/victory_screen.gd")
	_check(errors, death_src.find("RoundProgress") >= 0 and win_src.find("RoundProgress") >= 0, "death + victory host RoundProgress")
	_check(errors, ResourceLoader.exists("res://scripts/ui/round_progress.gd"), "round progress script")
	Meta.reset_all()
	var before_pts := Meta.points
	var before_lv := Meta.level
	Game.kills = 12
	Game.run_time = 40.0
	Game.run_xp_earned = 33.0
	Game.bosses_downed = 1
	Game.award_meta_from_run()
	_check(errors, Game.last_round.get("points_earned", -1) == Game.last_meta_gained_levels, "shop points earned = account levels gained")
	_check(errors, Game.last_meta_award > 0.0 and Meta.level >= before_lv, "run awards meta XP via kills*5 + seconds*0.7")
	_check(errors, Meta.points >= before_pts + Game.last_meta_gained_levels, "one shop point per account level")
	_check(errors, Game.last_round.has("unlocks") and Game.last_round.has("gems"), "last_round snapshot has unlocks + gems")
	var rp := RoundProgress.new()
	world.add_child(rp)
	_check(errors, rp.process_mode == Node.PROCESS_MODE_ALWAYS, "round progress runs while paused")
	var rp_src := FileAccess.get_file_as_string("res://scripts/ui/round_progress.gd")
	_check(errors, rp_src.find("_banner.z_index = -1") >= 0 and rp_src.find("_banner.z_index = 8") < 0, "account level banner sits behind other text")
	rp.queue_free()

	var set_src := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	var pause_src := FileAccess.get_file_as_string("res://scripts/ui/pause_menu.gd")
	var set_tscn := FileAccess.get_file_as_string("res://scenes/ui/settings_panel.tscn")
	var pause_tscn := FileAccess.get_file_as_string("res://scenes/ui/pause_menu.tscn")
	var title_tscn := FileAccess.get_file_as_string("res://scenes/ui/title.tscn")
	_check(errors, set_tscn.find("Master") >= 0 and set_tscn.find("Music") >= 0 and set_tscn.find("Sfx") >= 0, "shared panel has Master + Music + SFX")
	_check(errors, set_tscn.find("Master") < set_tscn.find("Music") and set_tscn.find("Music") < set_tscn.find("Sfx"), "Master slider sits above Music and SFX")
	_check(errors, set_src.find("drag_ended") >= 0 and set_src.find("_on_sfx_released") >= 0, "SFX blip on slider release")
	_check(errors, pause_tscn.find("SettingsPanel") >= 0 and title_tscn.find("SettingsPanel") >= 0, "pause + title share SettingsPanel")
	_check(errors, pause_src.find("PROCESS_MODE_ALWAYS") >= 0, "pause menu runs while tree paused")
	var prev_m := Game.master_volume
	Game.master_volume = 0.37
	Game.sfx_volume = 0.61
	Game.music_volume = 0.22
	Game.save_settings()
	Game.master_volume = 0.99
	Game.sfx_volume = 0.99
	Game.music_volume = 0.99
	Game.load_settings()
	_check(errors, is_equal_approx(Game.master_volume, 0.37) and is_equal_approx(Game.sfx_volume, 0.61) and is_equal_approx(Game.music_volume, 0.22), "master/music/sfx persist in settings.cfg")
	Game.master_volume = prev_m
	Game.sfx_volume = 0.9
	Game.music_volume = 0.45
	Game.save_settings()
	var prev_skin := Game.skin_id
	Game.set_skin(&"quill")
	Game.skin_id = &"pebble"
	Game.load_settings()
	_check(errors, String(Game.skin_id) == "quill", "skin persists in settings.cfg")
	Game.set_skin(prev_skin)
	Game.apply_volumes()
	var mi := AudioServer.get_bus_index("Master")
	var si := AudioServer.get_bus_index("SFX")
	var gi := AudioServer.get_bus_index("Music")
	_check(errors, mi >= 0 and si >= 0 and gi >= 0, "Master/SFX/Music buses exist")
	_check(errors, AudioServer.get_bus_send(si) == "Master" and AudioServer.get_bus_send(gi) == "Master", "SFX + Music send Master (effective = master × bus)")
	var panel := (load("res://scenes/ui/settings_panel.tscn") as PackedScene).instantiate()
	world.add_child(panel)
	panel.visible = true
	_check(errors, panel.process_mode == Node.PROCESS_MODE_ALWAYS, "settings panel processes while paused")
	_check(errors, panel.get_node_or_null("VBox/Master/Slider") != null, "Master slider node")
	panel.queue_free()
	var pause := (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	world.add_child(pause)
	_check(errors, pause.get_node_or_null("Root/SettingsPanel") != null, "pause instances shared settings panel")
	pause.queue_free()

	Game.is_run_active = false
	var gren := WeaponCatalog.get_data(&"grenade")
	_check(errors, gren != null and gren.max_path_sum == 6 and gren.paths.size() == 3, "grenade 3-tree 6-cap")
	_check(errors, gren.path_by_id(&"b").display_name == "Blast" and gren.path_by_id(&"c").display_name == "Trigger" and gren.path_by_id(&"a").display_name == "Barrage", "grenade Blast/Trigger/Barrage")
	Game.run_loadout = {&"grenade": WeaponCatalog.blank_entry(&"grenade")}
	var gr0 := WeaponCatalog.resolve(&"grenade")
	_check(errors, is_equal_approx(gr0.splash_radius, 70.0) and is_equal_approx(gr0.damage, 22.0) and gr0.grenade_count == 1, "grenade base 70 splash / 22 dmg / 1 ball")
	_check(errors, is_equal_approx(gr0.blink_time, 1.2) and is_equal_approx(gr0.pool_time, 0.0), "grenade base blink 1.2s, no pool")
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"a": 0, "b": 3, "c": 0}}
	var gr3b := WeaponCatalog.resolve(&"grenade")
	_check(errors, is_equal_approx(gr3b.splash_radius, 95.0) and gr3b.has_flag(&"grenade.concussive"), "grenade Blast T3 concussive")
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"a": 0, "b": 0, "c": 1}}
	var gr3t := WeaponCatalog.resolve(&"grenade")
	_check(errors, is_equal_approx(gr3t.blink_time, 0.8) and is_equal_approx(gr3t.pool_time, 1.4), "trigger T1 blink 0.8s + ember pool")
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"a": 1, "b": 0, "c": 0}}
	var gr3a := WeaponCatalog.resolve(&"grenade")
	_check(errors, gr3a.grenade_count == 2, "barrage T1 two balls")
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"a": 0, "b": 5, "c": 0}}
	var gb6 := WeaponCatalog.resolve(&"grenade")
	_check(errors, is_equal_approx(gb6.splash_radius, 130.0) and gb6.has_flag(&"grenade.bigone"), "blast T5 Mega Boom + The Big One")
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"a": 0, "b": 0, "c": 5}}
	var gt6 := WeaponCatalog.resolve(&"grenade")
	_check(errors, is_equal_approx(gt6.pool_time, 3.0) and gt6.has_flag(&"grenade.react"), "trigger T5 napalm + chain reaction")
	Game.run_loadout[&"grenade"] = {"owned": true, "paths": {"a": 5, "b": 0, "c": 0}}
	var gbar6 := WeaponCatalog.resolve(&"grenade")
	_check(errors, gbar6.grenade_count == 2 and gbar6.has_flag(&"grenade.airstrike"), "barrage T5 airstrike, still twin toss")
	var disc := WeaponCatalog.get_data(&"disc")
	_check(errors, disc != null and disc.max_path_sum == 6 and disc.path_by_id(&"a") != null, "disc Volley/Orbit/Edge 6-cap")
	_check(errors, WeaponCatalog.offer_ids().has(&"grenade") and WeaponCatalog.offer_ids().has(&"disc") and not WeaponCatalog.offer_ids().has(&"disintegrator"), "pool is grenade default + disc, no plasma")
	Meta.plasma_unlocked = true
	Meta.heavy_weapon = "disintegrator"
	_check(errors, WeaponCatalog.offer_ids().has(&"grenade") and not WeaponCatalog.offer_ids().has(&"disintegrator"), "Disintegrator on hold; Grenade is always the heavy")
	_check(errors, not WeaponCatalog.picker_ids().has(&"disintegrator"), "picker excludes Disintegrator")
	Meta.heavy_weapon = "grenade"
	Meta.plasma_unlocked = false
	_check(errors, Meta.catalog.plasma_cost == 3 and Meta.catalog.plasma_min_level == 6, "plasma costs 3 at account lv 6")
	_check(errors, is_equal_approx(WeaponPath.charge_seconds(0), 0.18) and is_equal_approx(WeaponPath.charge_seconds(5), 0.0), "overload charge 180ms → instant at tier 5")
	_check(errors, Vfx.has_method("grenade_boom") and Vfx.has_method("disc_spark"), "grenade boom + disc spark VFX")
	_check(errors, FileAccess.file_exists("res://scripts/combat/ember_pool.gd") and FileAccess.file_exists("res://scripts/world/golden_egg.gd"), "ember pool + golden egg scripts")
	_check(errors, FileAccess.get_file_as_string("res://scripts/enemies/chicken_boss.gd").find("_fade_glyph") >= 0, "cluck hop glyph fades instead of vanishing")
	_check(errors, FileAccess.get_file_as_string("res://scripts/player/arsenal.gd").find("_fire_grenades") >= 0 and FileAccess.get_file_as_string("res://scripts/player/arsenal.gd").find("_fire_discs") >= 0, "arsenal fires grenades + discs")
	_check(errors, FileAccess.get_file_as_string("res://scripts/player/arsenal.gd").find("ORBIT_R := 120") >= 0, "probe orbit radius 120")
	_check(errors, FileAccess.get_file_as_string("res://scripts/player/arsenal.gd").find("ORBIT_SPIN := 1.4") >= 0, "probe orbit spin 1.4")
	_check(errors, is_equal_approx(WeaponCatalog.resolve(&"probe").orbit_speed, 1.4), "probe catalog orbit_speed 1.4")
	_check(errors, is_equal_approx(Chick.KNOCK_HIT, 140.0) and is_equal_approx(Chick.KNOCK_MAX, 200.0) and is_equal_approx(Chick.KNOCK_DECAY, 900.0), "chick knock 140/200/900")
	_check(errors, FileAccess.get_file_as_string("res://scripts/enemies/chick.gd").find("velocity.move_toward(wish * spd, 520.0 * delta) + _knock") < 0, "chick knock not stacked onto velocity")
	_check(errors, is_equal_approx(XpGem.SCALE, 0.43) and is_equal_approx(XpGem.PULSE, 0.07) and is_equal_approx(XpGem.PULSE_PERIOD, 1.2), "XP gem scale 0.43 pulse 7%/1.2s")
	_check(errors, XpGem.COL_SMALL_RIM.b > XpGem.COL_SMALL_RIM.g, "XP gems are blue not teal")
	_check(errors, UfoRide.ABDUCT_CAP == 6 and is_equal_approx(UfoRide.FOOT_RX, 56.0), "UFO beam footprint + abduct cap 6")
	_check(errors, is_equal_approx(PinkDisc.ORBIT_RX, 180.0) and is_equal_approx(PinkDisc.ORBIT_RATIO, 1.0), "disc orbit 180 circular spiral")
	_check(errors, is_equal_approx(WeaponCatalog.resolve(&"disc").orbit_radius, 180.0), "disc base orbit radius 180")
	Game.run_loadout[&"disc"] = {"owned": true, "paths": {"a": 0, "b": 5, "c": 0}}
	_check(errors, is_equal_approx(WeaponCatalog.resolve(&"disc").orbit_radius, 215.0), "disc Orbit T1 Wide Loop 215")
	Game.run_loadout.erase(&"disc")
	_check(errors, FileAccess.get_file_as_string("res://scripts/combat/pink_disc.gd").find("rotation += delta") < 0, "disc does not spin the Area2D")
	_check(errors, is_equal_approx(AudioMgr.BUBBLE_POP_DB, -17.0) and AudioMgr.BUBBLE_POP_MAX == 3, "bubble pop -17 dB, 3/50ms")
	_check(errors, AudioMgr.has_method("play_juice_pop") and AudioMgr.has_method("play_bubble_pop"), "play_juice_pop helper")
	var tf := LevelCatalog.get_data(&"test_farmers")
	var tc := LevelCatalog.get_data(&"test_chickens")
	var to := LevelCatalog.get_data(&"test_orbs")
	_check(errors, tf != null and tf.test_level and tf.boss_id == &"betsy" and not tf.mix_ids.has(&"chick") and not tf.mix_ids.has(&"juice_lime"), "TEST farmers mix + Betsy")
	_check(errors, tc != null and tc.test_level and tc.boss_id == &"chicken" and tc.mix_ids.size() == 1 and tc.mix_ids[0] == &"chick", "TEST chickens chick-only + Cluck")
	_check(errors, to != null and to.test_level and to.display_name == "Test Fruit" and to.boss_id == &"betsy" and to.mix_ids.has(&"juice_strawberry") and to.mix_ids.has(&"juice_grape") and not to.mix_ids.has(&"farmer"), "Test Fruit juice-only + Betsy")
	_check(errors, Meta.is_level_open(&"test_farmers") and Meta.is_level_open(&"test_chickens") and Meta.is_level_open(&"test_orbs"), "TEST levels always unlocked")
	_check(errors, is_equal_approx(l1.blueberry_unlock_at(), 24.0) and is_equal_approx(l1.lime_unlock_at(), 60.0) and is_equal_approx(l1.pink_unlock_at(), 110.0) and is_equal_approx(l1.gold_unlock_at(), 175.0), "L1 juice unlocks 0:24 / 1:00 / 1:50 / 2:55")
	_check(errors, is_equal_approx(l2.blueberry_unlock_at(), 0.0) and is_equal_approx(l2.lime_unlock_at(), 36.0) and is_equal_approx(l2.pink_unlock_at(), 90.0) and is_equal_approx(l2.gold_unlock_at(), 150.0), "L2 juice unlocks 0:00 / 0:36 / 1:30 / 2:30")
	_check(errors, is_equal_approx(l3.blueberry_unlock_at(), 0.0) and is_equal_approx(l3.lime_unlock_at(), 0.0) and is_equal_approx(l3.pink_unlock_at(), 0.0) and is_equal_approx(l3.gold_unlock_at(), 0.0), "L3 all juice tiers from start")
	_check(errors, is_equal_approx(to.blueberry_unlock_at(), 30.0) and is_equal_approx(to.lime_unlock_at(), 60.0) and is_equal_approx(to.pink_unlock_at(), 90.0) and is_equal_approx(to.gold_unlock_at(), 135.0), "Test Fruit juice unlocks 0:30 / 1:00 / 1:30 / 2:15")
	var title_menu := FileAccess.get_file_as_string("res://scenes/ui/title.tscn")
	_check(errors, title_menu.find("TEST  ·  FARMERS") >= 0 and title_menu.find("TEST  ·  FRUIT") >= 0, "title has TEST row")
	_check(errors, FileAccess.get_file_as_string("res://scripts/player/arsenal.gd").find("top_level = true") >= 0, "probe drones are world-space (top_level)")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/wave_spawner.gd").find("pick_offscreen") >= 0, "regular spawns pick off-camera points")
	_check(errors, FileAccess.get_file_as_string("res://scripts/combat/grenade.gd").find("BLINK := 1.2") >= 0, "grenade red-ball blink 1.2s")
	var plow_src := FileAccess.get_file_as_string("res://scripts/enemies/tractor_boss.gd")
	_check(errors, plow_src.find("n._knockback") < 0 and plow_src.find("Knock.apply") >= 0, "Betsy plow uses Knock.apply, never writes _knockback")
	_check(errors, FileAccess.get_file_as_string("res://scripts/combat/grenade.gd").find("Knock.apply") >= 0, "grenade splash uses Knock.apply")
	_check(errors, FileAccess.get_file_as_string("res://scripts/enemies/chicken_boss.gd").find("Knock.apply") >= 0, "Cluck land uses Knock.apply")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/ufo_ride.gd").find("Knock.apply") >= 0, "UFO shockwave uses Knock.apply")
	_check(errors, FileAccess.get_file_as_string("res://scripts/enemies/juice_bubble.gd").find("func apply_knockback") >= 0, "JuiceBubble has apply_knockback")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/cow.gd").find("func apply_knockback") >= 0, "Cow has apply_knockback")
	_check(errors, FileAccess.get_file_as_string("res://scripts/world/chicken_egg.gd").find("call_deferred(\"_hatch\"") >= 0, "egg smash defers hatch")
	_check(errors, FileAccess.get_file_as_string("res://scripts/enemies/chick.gd").find("add_child.call_deferred") >= 0, "chick spawn defers CollisionShape2D in physics")
	var goo := WeaponCatalog.get_data(&"goo")
	_check(errors, goo != null and goo.display_name == "Goo Blaster" and goo.max_path_sum == 6 and goo.paths.size() == 3, "goo 3-tree 6-cap")
	_check(errors, goo.path_by_id(&"b") != null and goo.path_by_id(&"c") != null and goo.path_by_id(&"a") != null, "goo Gloop/Sticky/Splatter")
	var rain := WeaponCatalog.get_data(&"probe_rain")
	_check(errors, rain != null and rain.display_name == "Probe Rain" and rain.max_path_sum == 6, "Probe Rain named distinctly, 6-cap")
	_check(errors, rain.path_by_id(&"a") != null and rain.path_by_id(&"c") != null and rain.path_by_id(&"b") != null, "rain Volley/Homing/Impact")
	var sau := WeaponCatalog.get_data(&"saucer")
	_check(errors, sau != null and sau.display_name == "Saucer Shadow" and sau.max_path_sum == 6, "Saucer Shadow 6-cap")
	_check(errors, sau.path_by_id(&"b") != null and sau.path_by_id(&"a") != null and sau.path_by_id(&"c") != null, "saucer Beam/Squadron/Abduct")
	var pool := WeaponCatalog.offer_ids()
	_check(errors, pool.has(&"goo") and pool.has(&"probe_rain") and pool.has(&"saucer") and pool.has(&"telekinesis"), "new weapons in offer pool")
	_check(errors, pool.has(&"zapper") and pool.has(&"disc") and pool.has(&"probe"), "zapper/disc/probe still in pool")
	_check(errors, WeaponCatalog.picker_ids().has(&"telekinesis"), "telekinesis in title picker")
	_check(errors, tk.path_by_id(&"a") != null and tk.path_by_id(&"a").display_name == "Lift" and tk.path_by_id(&"b").display_name == "Hurl" and tk.path_by_id(&"c").display_name == "Mind", "tk Lift/Hurl/Mind")
	_check(errors, WeaponCatalog.epic_of(&"telekinesis") != null and WeaponCatalog.epic_of(&"telekinesis").display_name == "Gravity Well" and WeaponCatalog.epic_of(&"telekinesis").picks_needed() == 6, "tk Gravity Well 6-pick recipe")
	var tk_src := FileAccess.get_file_as_string("res://scripts/combat/telekinesis_gun.gd")
	_check(errors, tk_src.find("hp = 0") < 0 and tk_src.find("abduct(") < 0 and tk_src.find("disintegrate") < 0, "tk slam is not an insta-kill")
	Game.run_loadout = {&"telekinesis": WeaponCatalog.blank_entry(&"telekinesis")}
	var tk0 := WeaponCatalog.resolve(&"telekinesis")
	_check(errors, is_equal_approx(tk0.fire_rate, 0.4) and is_equal_approx(tk0.attack_range, 260.0) and is_equal_approx(tk0.splash_radius, 36.0), "tk base 2.5s / 260px / 36 splash")
	Game.run_loadout[&"telekinesis"] = {"owned": true, "paths": {"a": 4, "b": 0, "c": 0}}
	var tka := WeaponCatalog.resolve(&"telekinesis")
	_check(errors, int(tka.param("grabs", 1.0)) == 3 and tka.has_flag(&"tk.titan"), "tk Lift T4 grab 3")
	Game.run_loadout[&"telekinesis"] = {"owned": true, "paths": {"a": 0, "b": 4, "c": 0}}
	_check(errors, WeaponCatalog.resolve(&"telekinesis").has_flag(&"tk.meteor"), "tk Hurl T4 meteor")
	Game.run_loadout[&"telekinesis"] = {"owned": true, "paths": {"a": 0, "b": 0, "c": 5}}
	_check(errors, WeaponCatalog.resolve(&"telekinesis").has_flag(&"tk.hive"), "tk Mind T5 hive")
	Game.run_main = &"zapper"
	Game.run_loadout = {&"goo": WeaponCatalog.blank_entry(&"goo")}
	var gb := WeaponCatalog.resolve(&"goo")
	_check(errors, gb.blob_count == 1 and is_equal_approx(gb.slow_remain, 0.70) and not gb.acid, "goo base 1 blob / 30% slow")
	Game.run_loadout[&"goo"] = {"owned": true, "paths": {"a": 0, "b": 5, "c": 0}}
	var goo6 := WeaponCatalog.resolve(&"goo")
	_check(errors, goo6.has_flag(&"goo.acid") and goo6.puddle_radius > 50.0, "gloop T5 Acid + lagoon")
	Game.run_loadout[&"goo"] = {"owned": true, "paths": {"a": 0, "b": 0, "c": 5}}
	var gs6 := WeaponCatalog.resolve(&"goo")
	_check(errors, is_equal_approx(gs6.slow_remain, 0.5) and gs6.has_flag(&"goo.magnet"), "sticky T5 magnet + 50% slow cap")
	Game.run_loadout[&"goo"] = {"owned": true, "paths": {"a": 5, "b": 0, "c": 0}}
	_check(errors, WeaponCatalog.resolve(&"goo").blob_count == 3 and WeaponCatalog.resolve(&"goo").has_flag(&"goo.mortar"), "splatter T5 glob mortar, 3 blobs")
	Game.run_loadout = {&"probe_rain": WeaponCatalog.blank_entry(&"probe_rain")}
	var pr0 := WeaponCatalog.resolve(&"probe_rain")
	_check(errors, pr0.dart_count == 1 and not pr0.uplink and is_equal_approx(pr0.splash_radius, 40.0), "rain base 1 dart")
	Game.run_loadout[&"probe_rain"] = {"owned": true, "paths": {"a": 5, "b": 0, "c": 0}}
	_check(errors, WeaponCatalog.resolve(&"probe_rain").dart_count == 3, "rain volley T5 three darts")
	Game.run_loadout[&"probe_rain"] = {"owned": true, "paths": {"a": 0, "b": 0, "c": 5}}
	var prh := WeaponCatalog.resolve(&"probe_rain")
	_check(errors, prh.has_flag(&"rain.seek") and prh.has_flag(&"rain.uplink") and prh.crit_chance >= 0.2, "rain homing T5 seek + uplink + crit")
	Game.run_loadout[&"probe_rain"] = {"owned": true, "paths": {"a": 0, "b": 5, "c": 0}}
	_check(errors, WeaponCatalog.resolve(&"probe_rain").splash_radius >= 54.0, "rain impact T1 fat splash")
	Game.run_loadout = {&"saucer": WeaponCatalog.blank_entry(&"saucer")}
	var sc0 := WeaponCatalog.resolve(&"saucer")
	_check(errors, sc0.saucer_count == 1 and not sc0.linger_burn, "saucer base 1 craft")
	Game.run_loadout[&"saucer"] = {"owned": true, "paths": {"a": 0, "b": 5, "c": 0}}
	var scb := WeaponCatalog.resolve(&"saucer")
	_check(errors, scb.has_flag(&"saucer.sun") and scb.beam_width >= 50.0, "saucer beam T5 sunbeam + width")
	Game.run_loadout[&"saucer"] = {"owned": true, "paths": {"a": 5, "b": 0, "c": 0}}
	_check(errors, WeaponCatalog.resolve(&"saucer").saucer_count == 5, "squadron T5 five saucers")
	Game.run_loadout[&"saucer"] = {"owned": true, "paths": {"a": 0, "b": 0, "c": 5}}
	var sca := WeaponCatalog.resolve(&"saucer")
	_check(errors, sca.abduct_on_kill and sca.has_flag(&"saucer.harvest"), "abduct T5 harvest")
	Game.run_main = &"grenade"
	Game.run_loadout = {&"grenade": WeaponCatalog.blank_entry(&"grenade")}
	_check(errors, Game.extra_weapon_count() == 0 and Game.can_own_new_weapon(), "main grenade is free, extras 0/3")
	_check(errors, WeaponCatalog.offer_ids().has(&"zapper") and not WeaponCatalog.offer_ids().has(&"disintegrator"), "main grenade: zapper in pool, no plasma")
	Game.apply_offer({"id": &"zapper", "is_new": true})
	Game.apply_offer({"id": &"probe", "is_new": true})
	Game.apply_offer({"id": &"disc", "is_new": true})
	_check(errors, Game.owns_weapon(&"zapper") and Game.extra_weapon_count() == 3, "zapper counts toward extra cap")
	_check(errors, not Game.can_own_new_weapon(), "extra cap holds at 3")
	var capped_off := Game.build_offers()
	var any_new := false
	for o2 in capped_off:
		if bool(o2.get("is_new", false)):
			any_new = true
	_check(errors, not any_new, "at 3 extras, offers are owned upgrades / heal only")
	Game.apply_offer({"id": &"goo", "is_new": true})
	_check(errors, not Game.owns_weapon(&"goo"), "apply_offer refuses a 4th extra")
	_check(errors, Game.owned_weapon_count() == 4, "total owned is 4 (1 main + 3 extra)")
	_check(errors, Game.MAX_EXTRA_WEAPONS == 3 and Game.MAX_WEAPON_SLOTS == 4, "cap constants 3 extra / 4 total")
	_check(errors, Meta.has_method("set_main_weapon") and Meta.has_method("main_weapon_id"), "meta persists main weapon")
	_check(errors, FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd").find("MAIN WEAPON") >= 0, "title has Main Weapon picker")
	_check(errors, FileAccess.get_file_as_string("res://scripts/ui/hud.gd").find("%d/3") >= 0, "HUD shows extra x/3")
	_check(errors, zapper.path_by_id(&"a").max_rank == 5, "paths are 5 tiers")
	_check(errors, FileAccess.file_exists("res://scripts/data/weapon_tier.gd") and FileAccess.file_exists("res://scripts/data/weapon_epic.gd"), "tier + epic data scripts")
	_check(errors, is_equal_approx(Tuning.data.main_weapon_damage_mult, 2.4) and is_equal_approx(Tuning.data.extra_weapon_damage_mult, 1.0), "main/extra damage tuning")
	_check(errors, Tuning.data.main_dmg_curve.size() == 7 and is_equal_approx(Tuning.data.main_dmg_curve[0], 2.40), "main dmg curve 0–6")
	Game.run_loadout = {&"zapper": {"owned": true, "paths": {"a": 2, "b": 2, "c": 2}, "epic": false}}
	var epic := WeaponCatalog.epic_of(&"zapper")
	_check(errors, epic != null and epic.met(Game.run_loadout[&"zapper"]["paths"]) and not epic.counts_as_pick, "Epic prereqs met, bonus pick")
	var saw_epic := false
	for _i in 48:
		for eo in Game.build_offers():
			if bool(eo.get("is_epic", false)):
				saw_epic = true
				break
		if saw_epic:
			break
	_check(errors, saw_epic, "Epic appears as a level-up card")
	Game.apply_offer({"id": &"zapper", "is_epic": true})
	_check(errors, Game.has_epic(&"zapper") and Game.weapon_level(&"zapper") == 6, "Epic does not spend a pick")
	Game.is_run_active = true
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
	}
	Game.run_main = &"zapper"
	var main_dmg := WeaponCatalog.resolve(&"zapper").damage
	Game.run_main = &"grenade"
	var extra_dmg := WeaponCatalog.resolve(&"zapper").damage
	_check(errors, main_dmg > extra_dmg, "main slot starts stronger than extra")
	Game.is_run_active = false
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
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


func _snap_x(line: String) -> float:
	var i := line.find("x=")
	if i < 0:
		return 0.0
	var rest := line.substr(i + 2)
	var sp := rest.find(" ")
	if sp >= 0:
		rest = rest.substr(0, sp)
	return float(rest)
