extends Node
## Screenshot of all three companion divisions around Pebble.


const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(22.0, true, true, true).timeout.connect(func() -> void:
		printerr("COMPANION SHOT TIMEOUT")
		get_tree().quit(1)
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
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"goo": WeaponCatalog.blank_entry(&"goo"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
		&"telekinesis": WeaponCatalog.blank_entry(&"telekinesis"),
	}
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(6)
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(2.2, 2.2)
		cam.global_position = Vector2(8, 4)
		cam.position_smoothing_enabled = false
		cam.make_current()
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	for p in [Vector2(110, 8), Vector2(140, 24), Vector2(128, -18)]:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = p
	if Game.player:
		var host := Game.player.get_node_or_null("CompanionHost")
		if host and host.has_method("play_use"):
			host.play_use(&"goo")
			host.play_use(&"grenade")
			host.play_use(&"telekinesis")
		if Game.player.arsenal:
			Game.player.arsenal.force_fire(&"goo")
	await _frames(18)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/companions_three_divisions.png" % OUT)
			img.save_png("%s/companions_three_divisions.png" % ART)
			print("SHOT companions_three_divisions")
	print("COMPANION SHOT DONE")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
