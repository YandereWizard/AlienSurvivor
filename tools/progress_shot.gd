extends Node
## End-of-round progression + pause-audio stills.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts/pebble-shots")
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	_seed_round()
	await _death_hold(RoundProgress.Hold.FILL, "progress_fill")
	await _death_hold(RoundProgress.Hold.FLOURISH, "progress_levelup")
	await _death_hold(RoundProgress.Hold.UNLOCKS, "progress_unlocks")
	await _death_hold(RoundProgress.Hold.DONE, "progress_death")
	await _pause_audio()
	print("PROGRESS SHOT DONE")
	get_tree().quit(0)


func _seed_round() -> void:
	Meta.reset_all()
	Game.kills = 28
	Game.run_time = 95.0
	Game.run_xp_earned = 64.0
	Game.bosses_downed = 1
	Game.best_combo = 9
	Game.run_cleared = false
	Game.award_meta_from_run()


func _death_hold(hold: RoundProgress.Hold, name: String) -> void:
	var death := (load("res://scenes/ui/death_screen.tscn") as PackedScene).instantiate() as DeathScreen
	death.shot_hold = hold
	add_child(death)
	death.visible = true
	await _frames(4)
	death.show_summary()
	await _frames(8)
	await _capture(name)
	death.queue_free()
	await _frames(2)


func _pause_audio() -> void:
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.god_mode = true
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(8)
	get_tree().paused = true
	var pause := game.get_node_or_null("PauseMenu") as CanvasLayer
	if pause:
		pause.visible = true
		var panel := pause.get_node_or_null("Root/SettingsPanel") as Control
		if panel:
			panel.visible = true
			if panel.has_method("refresh"):
				panel.refresh()
	await _frames(8)
	await _capture("pause_audio")
	get_tree().paused = false
	game.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame


func _capture(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png("%s/%s.png" % [OUT, shot_name])
	img.save_png("/opt/cursor/artifacts/pebble-shots/%s.png" % shot_name)
	print("SHOT ", shot_name)
