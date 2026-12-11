extends Node
## Captures Companions shop + in-run level-up cards for UI polish.

const ART := "/opt/cursor/artifacts"
var prefix: String = "after"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ART)
	if OS.get_environment("UI_SHOT_PREFIX") != "":
		prefix = OS.get_environment("UI_SHOT_PREFIX")
	call_deferred("_go")


func _go() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	await _shot_companions()
	await _shot_levelup()
	print("UI_POLISH SHOT DONE prefix=", prefix)
	get_tree().quit(0)


func _shot_companions() -> void:
	Meta.reset_all()
	Meta.level = 14
	Meta.class_points = 14
	Meta.class_points_granted = 14
	Meta.buy_class_perk(&"support", &"quick_dispatch")
	Meta.buy_class_perk(&"support", &"quick_dispatch")
	Meta.buy_class_perk(&"support", &"field_medic")
	Meta.buy_class_perk(&"firepower", &"hot_barrels")
	Meta.class_points = 8
	var ui := (load("res://scenes/ui/companion_upgrades.tscn") as PackedScene).instantiate()
	add_child(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("%s_companions_1280" % prefix)
	get_tree().root.size = Vector2i(960, 540)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("%s_companions_960" % prefix)
	get_tree().root.size = Vector2i(1280, 720)
	ui.queue_free()
	await get_tree().process_frame


func _shot_levelup() -> void:
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_main = &"zapper"
	Game.run_level = 3
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.run_class_ranks = {}
	var dim := ColorRect.new()
	dim.color = Color("25354C")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var lv := (load("res://scenes/ui/level_up.tscn") as PackedScene).instantiate() as LevelUp
	add_child(lv)
	var zap := WeaponCatalog.get_data(&"zapper")
	var gren := WeaponCatalog.get_data(&"grenade")
	var choices: Array[Dictionary] = [
		{
			"id": &"grenade",
			"is_new": true,
			"is_crate": true,
			"path_id": &"",
			"from": 0,
			"next": 0,
			"title": "Weapon Crate",
			"tree_name": gren.display_name if gren else "Grenade Launcher",
			"body": "Grenade Launcher — lob a blinking red ball that pops a wide blast.",
			"icon": Game.upgrade_icon(&"grenade", &"", true),
			"accent": Color("EF765E"),
			"weapon_name": "Grenade Launcher",
			"extras": 0,
		},
		Game._tier_card(&"zapper", zap, zap.paths[0], 1, WeaponCatalog.epic_of(&"zapper")),
		Game._snack_card(),
	]
	lv.offer(choices)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("%s_levelup_1280" % prefix)
	dim.queue_free()
	lv.queue_free()


func _save(shot_name: String) -> void:
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	var path := "%s/%s.png" % [ART, shot_name]
	img.save_png(path)
	print("SHOT ", path)
