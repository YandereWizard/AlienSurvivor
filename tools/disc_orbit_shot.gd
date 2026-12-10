extends Node
## Close-up of 2–3 flat pink discs looping on the elliptical orbit.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		print("DISC ORBIT SHOT TIMEOUT")
		get_tree().quit(0)
	)
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	Game.damage_numbers = false
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"disc": WeaponCatalog.blank_entry(&"disc"),
	}
	Game.apply_offer({"id": &"disc", "is_new": false, "path_id": &"volley", "next": 6})
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(2)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
		if Game.player.arsenal:
			Game.player.arsenal._cd[&"disc"] = 999.0
	PinkDisc.hide_live()
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(1.7, 1.7)
		cam.global_position = Vector2.ZERO
		cam.position_smoothing_enabled = false
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path)
		if n is CanvasLayer:
			(n as CanvasLayer).visible = false
		elif n is CanvasItem:
			(n as CanvasItem).visible = false
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	if ars:
		ars._cd[&"disc"] = 999.0
		ars._fire_discs(WeaponCatalog.resolve(&"disc"), Game.player.global_position, ars._emitters.get(&"disc"))
	print("DISC ORBIT SHOT frames")
	await _frames(40)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/disc_orbit.png" % OUT)
			img.save_png("%s/disc_orbit.png" % ART)
			print("SHOT disc_orbit")
	print("DISC ORBIT SHOT DONE")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
