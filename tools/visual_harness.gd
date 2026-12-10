extends Node
## xvfb screenshot pass. Instances real scenes; writes /tmp/pebble-shots.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_seq")


func _seq() -> void:
	await _shot_title()
	await _shot_upgrades()
	await _shot_run(&"level_1", "l1")
	await _shot_run(&"level_2", "l2")
	await _shot_run(&"level_3", "l3")
	print("HARNESS DONE")
	get_tree().quit(0)


func _ui_layer(scene_path: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	var n := (load(scene_path) as PackedScene).instantiate() as Control
	layer.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


func _shot_title() -> void:
	var layer := _ui_layer("res://scenes/ui/title.tscn")
	await _frames(12)
	await _capture("title")
	layer.queue_free()
	await _frames(2)


func _shot_upgrades() -> void:
	var layer := _ui_layer("res://scenes/ui/upgrades.tscn")
	await _frames(12)
	await _capture("upgrades")
	layer.queue_free()
	await _frames(2)


func _mute_run_overlays(game: Node) -> void:
	var rc := game as RunController
	if rc == null:
		return
	if Game.level_up_queued.is_connected(rc._on_level_up):
		Game.level_up_queued.disconnect(rc._on_level_up)
	if Game.run_won.is_connected(rc._on_won):
		Game.run_won.disconnect(rc._on_won)
	if Game.player_died.is_connected(rc._on_died):
		Game.player_died.disconnect(rc._on_died)
	var zap := game.get_node_or_null("Arena/Entities/Pebble9/Zapper")
	if zap:
		zap.set_process(false)
		zap.set_physics_process(false)
	var ars := game.get_node_or_null("Arena/Entities/Pebble9/Arsenal")
	if ars:
		ars.set_process(false)
		ars.set_physics_process(false)


func _hide_overlays(game: Node) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	for path in ["LevelUp", "PauseMenu", "VictoryScreen", "DeathScreen"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false


func _shot_run(level_id: StringName, tag: String) -> void:
	Meta.unlock_all()
	Game.selected_level_id = level_id
	Game.current_level = LevelCatalog.get_data(level_id)
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 8.0
	Game.god_mode = true
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
		Tuning.data.max_alive = Game.current_level.max_alive
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(14)
	_mute_run_overlays(game)
	_hide_overlays(game)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	await _capture("%s_early" % tag)

	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	if spawner:
		for i in 6:
			spawner.spawn_wave(6)
	await _frames(16)
	_hide_overlays(game)
	await _capture("%s_dense" % tag)

	var lvup := game.get_node_or_null("LevelUp") as LevelUp
	if lvup:
		get_tree().paused = false
		var offers := Game.build_offers()
		if tag == "l1":
			offers = _probe_offers(offers)
		lvup.offer(offers)
		await _frames(10)
		await _capture("%s_levelup" % tag)
		_hide_overlays(game)

	await _finisher(game, tag, &"cooked")
	await _finisher(game, tag, &"disintegrate")
	await _finisher(game, tag, &"ice")
	if tag == "l1":
		await _shot_abduct(game, tag)

	if spawner:
		var boss := spawner.spawn_boss()
		await _frames(10)
		if boss:
			boss.global_position = Vector2(80, 40)
			if Game.player:
				boss._dir = Vector2.RIGHT
				boss._begin_rev()
			await _frames(8)
			_hide_overlays(game)
			await _capture("%s_boss_bar1" % tag)
			if boss.bars >= 2:
				boss.hp = 1.0
				boss.take_hit(2.0, Vector2.LEFT)
				boss._begin_charge()
				await _frames(6)
				_hide_overlays(game)
				await _capture("%s_boss_bar2" % tag)
			if boss.bars >= 3:
				boss.hp = 1.0
				boss.take_hit(2.0, Vector2.LEFT)
				await _frames(6)
				_hide_overlays(game)
				await _capture("%s_boss_bar3" % tag)
			boss._begin_charge()
			await _frames(6)
			_hide_overlays(game)
			await _capture("%s_boss_charge" % tag)

	await _shot_buffs(game, tag)

	var pause := game.get_node_or_null("PauseMenu") as CanvasLayer
	if pause:
		_hide_overlays(game)
		pause.visible = true
		await _frames(8)
		await _capture("%s_pause" % tag)
		pause.visible = false

	var win := game.get_node_or_null("VictoryScreen") as CanvasLayer
	if win:
		_hide_overlays(game)
		Game.last_meta_award = 40.0
		win.visible = true
		if win.has_method("show_summary"):
			win.show_summary()
		await _frames(10)
		await _capture("%s_victory" % tag)

	game.queue_free()
	Bolt.clear_pool()
	EnemyShot.clear_pool()
	XpGem.clear_pool()
	Game.player = null
	Game.is_run_active = false
	Game.clear_buffs()
	get_tree().paused = false
	await _frames(3)


func _shot_buffs(game: Node, tag: String) -> void:
	if Game.player == null:
		return
	_hide_overlays(game)
	Game.apply_buff(&"speed", 9.0)
	Game.apply_buff(&"damage", 9.0)
	Game.apply_buff(&"shield", 9.0)
	await _frames(8)
	await _capture("%s_buff_hud" % tag)

	var far := Game.player.global_position + Vector2(1100, 0)
	BuffPickup.spawn(get_tree(), far, &"rapid")
	var bs := game.get_node_or_null("BuffSpawner") as BuffSpawner
	if bs:
		bs._hint_cd = 0.0
		bs._flash_hint()
		var screen := get_viewport().get_visible_rect().size
		bs._hint.position = Vector2(screen.x * 0.84, screen.y * 0.22)
		bs._glow.position = bs._hint.position
		bs._hint.modulate.a = 1.0
		bs._glow.modulate.a = 0.55
	await _frames(10)
	await _capture("%s_hint_orb" % tag)

	for i in 12:
		XpGem.spawn(get_tree(), Game.player.global_position + Vector2(randf_range(-280, 280), randf_range(-180, 180)), 4.0)
	Game.apply_buff(&"magnet", 6.0)
	XpGem.vacuum_all()
	await _frames(10)
	_hide_overlays(game)
	await _capture("%s_magnet" % tag)

	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(0.22, 0.22)
		cam.position_smoothing_enabled = false
		cam.global_position = Vector2.ZERO
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	_hide_overlays(game)
	await _frames(10)
	await _capture("%s_map_wide" % tag)
	if cam:
		cam.zoom = Vector2(1.35, 1.35)
		cam.position_smoothing_enabled = true


func _probe_offers(offers: Array[Dictionary]) -> Array[Dictionary]:
	var probe := {
		"id": &"probe",
		"is_new": true,
		"path_id": &"",
		"next": 0,
		"from": 0,
		"title": "Probe Drone",
		"body": "A purple buddy orbits Pebble and pokes nearby farmers.",
		"icon": "res://art/fx/drone.png",
		"weapon_name": "Probe Drone",
	}
	if offers.is_empty():
		return [probe]
	offers[mini(offers.size() - 1, 2)] = probe
	return offers


func _clear_crowd(keep: Node = null) -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or n == keep or not is_instance_valid(n):
			continue
		if n is TractorBoss:
			n.visible = false
			continue
		n.visible = false


func _shot_abduct(game: Node, tag: String) -> void:
	_hide_overlays(game)
	if Game.player == null:
		return
	_clear_crowd()
	var packed := load("res://scenes/entities/cow.tscn") as PackedScene
	var cow := packed.instantiate() as Cow
	var layer: Node = game.get_node_or_null("Arena/Entities")
	if layer:
		layer.add_child(cow)
	else:
		game.add_child(cow)
	cow.global_position = Game.player.global_position + Vector2(86, 6)
	Input.action_press("abduct")
	await _frames(22)
	_hide_overlays(game)
	await _capture("%s_abduct" % tag)
	Input.action_release("abduct")
	for n in get_tree().get_nodes_in_group("enemies"):
		if n and is_instance_valid(n):
			n.visible = true
	if is_instance_valid(cow):
		cow.queue_free()


func _finisher(game: Node, tag: String, kind: StringName) -> void:
	_hide_overlays(game)
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var f := packed.instantiate() as Farmer
	var layer: Node = game.get_node_or_null("Arena/Entities")
	if layer:
		layer.add_child(f)
	else:
		game.add_child(f)
	f.reset_farmer()
	_clear_crowd(f)
	f.global_position = Game.player.global_position + Vector2(96, 18) if Game.player else Vector2(96, 18)
	HitStop.cancel()
	Engine.time_scale = 1.0
	if kind == &"ice":
		f.take_hit(8.0, Vector2.LEFT, false, &"ice", {"freeze": true})
		f.take_hit(99.0, Vector2.LEFT, false, &"ice")
	else:
		f.take_hit(f.hp, Vector2.LEFT, false, kind)
	f.velocity = Vector2.ZERO
	f._knockback = Vector2.ZERO
	f.set_physics_process(false)
	HitStop.cancel()
	Engine.time_scale = 1.0
	if kind == &"disintegrate":
		await get_tree().create_timer(0.28, true, false, true).timeout
		if is_instance_valid(f):
			f.skeleton.sprite_frames = f._skel_green
			if f.skeleton.sprite_frames and f.skeleton.sprite_frames.has_animation("skeleton_green"):
				f.skeleton.play("skeleton_green")
			f.skeleton.visible = true
			f.body.visible = false
			f.modulate = Color.WHITE
			f.scale = Vector2.ONE
			f.z_index = 12
		await _frames(8)
	elif kind == &"cooked":
		await get_tree().create_timer(0.58, true, false, true).timeout
		if is_instance_valid(f) and f.body.sprite_frames and f.body.sprite_frames.has_animation("cooked"):
			f.body.visible = true
			f.skeleton.visible = false
			f.body.play("cooked")
		await _frames(6)
	else:
		await get_tree().create_timer(0.16, true, false, true).timeout
	await _capture("%s_finisher_%s" % [tag, String(kind)])
	for n in get_tree().get_nodes_in_group("enemies"):
		if n and is_instance_valid(n):
			n.visible = true
	if is_instance_valid(f):
		f.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame


func _capture(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		push_warning("no viewport tex for %s" % shot_name)
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [OUT, shot_name]
	img.save_png(path)
	print("SHOT ", path)
