extends Node
## Screenshots: goo throw, puddle, slimed farmer. Optional GIF of the lob.

const ART := "/opt/cursor/artifacts"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ART)
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	Game.damage_numbers = false
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	Game.run_main = &"goo"
	Game.run_loadout = {
		&"goo": WeaponCatalog.blank_entry(&"goo"),
	}
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(6)
	_mute(game)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(2.0, 2.0)
		cam.global_position = Vector2(48, 6)
		cam.position_smoothing_enabled = false
		cam.make_current()
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmer := packed.instantiate() as Farmer
	if layer:
		layer.add_child(farmer)
	farmer.reset_farmer()
	farmer.max_hp = 800.0
	farmer.hp = 800.0
	farmer.global_position = Vector2(120, 16)
	farmer.set_physics_process(false)
	farmer.velocity = Vector2.ZERO
	if Game.player and Game.player.arsenal:
		Game.player.arsenal.set_process(false)
		Game.player.arsenal._cd[&"goo"] = 999.0
	var origin := Vector2(18, -16)
	var dest := Vector2(110, 18)
	GooBlob.launch(get_tree(), origin, dest, 0.0, {
		"arc": 0.55,
		"splash": 8.0,
		"puddle_radius": 55.0,
		"puddle_time": 4.0,
		"slow_remain": 0.70,
		"pool_dps": 0.0,
	})
	await _frames(12)
	await _capture("goo_throw")
	await _frames(30)
	farmer.global_position = dest + Vector2(-8, -6)
	await _frames(4)
	await _capture("goo_puddle")
	farmer.apply_slow(0.70, 3.0)
	await _frames(8)
	await _capture("goo_slimed")
	print("GOO SHOT DONE")
	get_tree().quit(0)


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp"]:
		var n := game.get_node_or_null(path)
		if n:
			n.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)


func _capture(stem: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [ART, stem]
	img.save_png(path)
	print("SHOT ", path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
