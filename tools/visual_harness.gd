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


func _shot_title() -> void:
	var n := (load("res://scenes/ui/title.tscn") as PackedScene).instantiate()
	add_child(n)
	await _frames(8)
	_capture("title")
	n.queue_free()
	await _frames(2)


func _shot_upgrades() -> void:
	var n := (load("res://scenes/ui/upgrades.tscn") as PackedScene).instantiate()
	add_child(n)
	await _frames(8)
	_capture("upgrades")
	n.queue_free()
	await _frames(2)


func _shot_run(level_id: StringName, tag: String) -> void:
	Meta.unlock_all()
	Game.selected_level_id = level_id
	Game.current_level = LevelCatalog.get_data(level_id)
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 8.0
	Game.god_mode = true
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
		Tuning.data.max_alive = Game.current_level.max_alive
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(12)
	if Game.player:
		Game.player.global_position = Vector2(0, 0)
	_capture("%s_early" % tag)

	var spawner := game.get_node_or_null("WaveSpawner") as WaveSpawner
	if spawner:
		for i in 6:
			spawner.spawn_wave(6)
	await _frames(16)
	_capture("%s_dense" % tag)

	# Level-up cards
	var lvup := game.get_node_or_null("LevelUp") as LevelUp
	if lvup:
		get_tree().paused = false
		lvup.offer(Game.build_offers())
		await _frames(8)
		_capture("%s_levelup" % tag)
		lvup.visible = false
		get_tree().paused = false

	# Finishers
	await _finisher(game, tag, &"cooked")
	await _finisher(game, tag, &"disintegrate")
	await _finisher(game, tag, &"ice")

	# Boss
	if spawner:
		var boss := spawner.spawn_boss()
		await _frames(10)
		if boss:
			boss.global_position = Vector2(80, 40)
			if Game.player:
				boss._dir = Vector2.RIGHT
				boss._begin_rev()
			await _frames(8)
			_capture("%s_boss_bar1" % tag)
			if boss.bars >= 2:
				boss.hp = 1.0
				boss.take_hit(2.0, Vector2.LEFT)
				boss._begin_charge()
				await _frames(6)
				_capture("%s_boss_bar2" % tag)
			if boss.bars >= 3:
				boss.hp = 1.0
				boss.take_hit(2.0, Vector2.LEFT)
				await _frames(6)
				_capture("%s_boss_bar3" % tag)
			# Don't actually defeat (would pause on victory); fake the screen.
			_capture("%s_boss_charge" % tag)

	var pause := game.get_node_or_null("PauseMenu") as CanvasLayer
	if pause:
		pause.visible = true
		await _frames(6)
		_capture("%s_pause" % tag)
		pause.visible = false

	var win := game.get_node_or_null("VictoryScreen") as CanvasLayer
	if win:
		Game.last_meta_award = 40.0
		win.visible = true
		if win.has_method("show_summary"):
			win.show_summary()
		await _frames(6)
		_capture("%s_victory" % tag)

	game.queue_free()
	Game.player = null
	Game.is_run_active = false
	await _frames(3)


func _finisher(game: Node, tag: String, kind: StringName) -> void:
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var f := packed.instantiate() as Farmer
	var layer: Node = game.get_node_or_null("Arena/Entities")
	if layer:
		layer.add_child(f)
	else:
		game.add_child(f)
	f.reset_farmer()
	f.global_position = Vector2(70, 20)
	if kind == &"ice":
		f.take_hit(8.0, Vector2.LEFT, false, &"ice", {"freeze": true})
		f.take_hit(99.0, Vector2.LEFT, false, &"ice")
	else:
		f.take_hit(f.hp, Vector2.LEFT, false, kind)
	await _frames(10)
	_capture("%s_finisher_%s" % [tag, String(kind)])
	if is_instance_valid(f):
		f.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		push_warning("no viewport tex for %s" % name)
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.get_width() > 1280:
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [OUT, name]
	img.save_png(path)
	print("SHOT ", path)
