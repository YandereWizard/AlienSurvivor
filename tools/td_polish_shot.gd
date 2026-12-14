extends Node
## Windowed captures of each menu, with keyboard focus showing, plus a
## mid-wave and a boss fight after the balance pass.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	await _menus()
	await _battle()
	print("POLISH_SHOTS DONE")
	get_tree().quit(0)


func _menus() -> void:
	var title := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	await _frames(10)
	await _shot("/opt/cursor/artifacts/menu_title.png")
	title._on_settings()
	await _frames(6)
	await _shot("/opt/cursor/artifacts/menu_settings.png")
	title.settings.visible = false
	title.settings_btn.grab_focus()
	title.open_legacy()
	await _frames(6)
	await _shot("/opt/cursor/artifacts/menu_legacy.png")
	title.queue_free()
	await _frames(2)

	var pause := (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	add_child(pause)
	pause.visible = true
	await _frames(6)
	pause.resume_btn.grab_focus()
	await _frames(2)
	await _shot("/opt/cursor/artifacts/menu_pause.png")
	pause.queue_free()
	await _frames(2)

	var death := (load("res://scenes/ui/death_screen.tscn") as PackedScene).instantiate()
	death.shot_hold = RoundProgress.Hold.DONE
	add_child(death)
	death.show_summary()
	await _seconds(0.45)
	await _shot("/opt/cursor/artifacts/menu_defeat.png")
	death.queue_free()
	await _frames(2)

	var victory := (load("res://scenes/ui/victory_screen.tscn") as PackedScene).instantiate()
	victory.shot_hold = RoundProgress.Hold.DONE
	add_child(victory)
	victory.show_summary()
	await _seconds(0.45)
	await _shot("/opt/cursor/artifacts/menu_victory.png")
	victory.queue_free()
	await _frames(2)


func _battle() -> void:
	TdNet.suppress_scene_changes = true
	TdNet.apply_map("farm_test")
	var peer := OfflineMultiplayerPeer.new()
	get_tree().get_multiplayer().multiplayer_peer = peer
	var match := (load("res://td/scenes/match.tscn") as PackedScene).instantiate() as TdMatch
	add_child(match)
	var session := match.session
	var helper := (load("res://tools/td_balance_harness.gd") as GDScript).new() as Node
	helper.set_meta("shot_only", true)
	add_child(helper)
	var guard := 0
	while not session.spawned and guard < 180:
		await get_tree().process_frame
		guard += 1
	session.set_physics_process(false)
	for _i in 6:
		helper.call("_spend", session, 2)
	var steps := 0
	while steps < 9000 and not session.defeated and (session.wave_index < 5 or session.enemies.is_empty()):
		session._physics_process(1.0 / 30.0)
		if steps % 40 == 0:
			helper.call("_spend", session, 2)
		steps += 1
	session.set_physics_process(true)
	await _frames(4)
	await _shot("/opt/cursor/artifacts/battle_midwave.png")
	session.local_set_pause(true)
	await _frames(4)
	await _shot("/opt/cursor/artifacts/menu_td_pause.png")
	session.local_set_pause(false)
	await _frames(2)
	if not session.defeated:
		session.set_physics_process(false)
		session._spawn_debug_boss()
		for _i in 50:
			session._physics_process(1.0 / 30.0)
		session.set_physics_process(true)
		await _frames(4)
		await _shot("/opt/cursor/artifacts/battle_boss.png")
		session.open_rewards()
		await _frames(8)
		await _shot("/opt/cursor/artifacts/menu_reward.png")


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % path)
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png(path)
	print("POLISH_SHOT %s" % path)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout
