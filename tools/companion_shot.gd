extends Node
## Screenshots: three companions next to Pebble (idle + walk).


const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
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
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"goo": WeaponCatalog.blank_entry(&"goo"),
		&"grenade": WeaponCatalog.blank_entry(&"grenade"),
		&"telekinesis": WeaponCatalog.blank_entry(&"telekinesis"),
	}
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(8)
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
		cam.zoom = Vector2(2.4, 2.4)
		cam.global_position = Vector2(4, -6)
		cam.position_smoothing_enabled = false
		cam.make_current()
	await _frames(20)
	await _capture("companions_triangle")
	await _capture("companions_three_divisions")
	await _capture("companions_with_pebble")
	await _capture("mini_pebbles_idle")
	if Game.player:
		var host := Game.player.get_node_or_null("CompanionHost")
		if host and host.has_method("play_use"):
			host.play_use(&"goo")
			host.play_use(&"grenade")
			host.play_use(&"telekinesis")
	await _frames(8)
	await _capture("companions_use")
	Input.action_press("move_right")
	await _frames(16)
	await _capture("companions_walk")
	await _capture("mini_pebbles_moving")
	Input.action_release("move_right")
	print("COMPANION SHOT DONE")
	get_tree().quit(0)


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
	img.save_png("%s/%s.png" % [OUT, stem])
	img.save_png("%s/%s.png" % [ART, stem])
	print("SHOT ", stem)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
