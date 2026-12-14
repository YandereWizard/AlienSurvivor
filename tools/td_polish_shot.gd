extends Node
## Windowed captures of each menu, with keyboard focus showing, plus a
## mid-wave and a boss fight after the balance pass.


func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	await _menus()
	await _battle(1, true)
	await _battle(2, false)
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


func _battle(players: int, full: bool) -> void:
	TdNet.suppress_scene_changes = true
	TdNet.apply_map("farm_test")
	var peer := OfflineMultiplayerPeer.new()
	get_tree().get_multiplayer().multiplayer_peer = peer
	var fight := (load("res://td/scenes/match.tscn") as PackedScene).instantiate() as TdMatch
	add_child(fight)
	var session := fight.session
	var helper := (load("res://tools/td_balance_harness.gd") as GDScript).new() as Node
	helper.set_meta("shot_only", true)
	add_child(helper)
	var guard := 0
	while not session.spawned and guard < 180:
		await get_tree().process_frame
		guard += 1
	if players > 1:
		var ids: Array = []
		for i in players:
			ids.append(i + 1)
		session.spawn_players(ids)
		session.apply_run_stats(true)
	session.set_physics_process(false)
	_park_players(session)
	for _i in 8:
		helper.call("_spend", session, players)
	if full:
		var steps := 0
		while steps < 9000 and not session.defeated and (session.wave_index < 5 or session.enemies.is_empty()):
			session._physics_process(1.0 / 30.0)
			if steps % 40 == 0:
				helper.call("_spend", session, players)
			steps += 1
		session.announce_kind = 0
		session.announce_left = 0.0
		_park_players(session)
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
		for _i in 4:
			helper.call("_spend", session, players)
		_park_players(session)
		session._spawn_debug_boss()
		for _i in 40:
			session._physics_process(1.0 / 30.0)
		session.set_physics_process(true)
		await _frames(6)
		var boss_path := "/opt/cursor/artifacts/battle_boss.png" if players < 2 else "/opt/cursor/artifacts/battle_boss_2p.png"
		await _shot(boss_path)
		if full:
			session.open_rewards()
			await _frames(8)
			await _shot("/opt/cursor/artifacts/menu_reward.png")
	fight.queue_free()
	helper.queue_free()
	await _frames(2)


func _park_players(session: TdSession) -> void:
	# Open grass, south of the barn and clear of the pads' towers.
	var spots: Array[Vector2] = [Vector2(330, 500), Vector2(210, 560), Vector2(470, 620), Vector2(150, 480)]
	var i := 0
	for id in session.players.keys():
		session.players[id]["pos"] = spots[i % spots.size()]
		session.players[id]["input"] = Vector2.ZERO
		i += 1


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
