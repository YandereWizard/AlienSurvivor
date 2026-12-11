extends Node
## Screenshots: bubble 1/2/3, pop, level-up trees, maxed Chain.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 12.0
	Game.god_mode = true
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(2)
	_mute(game)
	await _frames(8)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.velocity = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(2.2, 2.2)
		cam.global_position = Vector2(40, 0)
		cam.position_smoothing_enabled = false
	var layer: Node = game.get_node_or_null("Arena/Entities")
	_clear_enemies()

	await _shot_bubbles(layer, cam)
	await _shot_pop(layer, cam)
	await _shot_cards(game, cam)
	await _shot_maxed_chain(game, layer, cam)
	print("BATCH SHOT DONE")
	get_tree().quit(0)


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	var zap := game.get_node_or_null("Arena/Entities/Pebble9/Zapper")
	if zap:
		zap.set_process(false)
		zap.set_physics_process(false)
	var ars := game.get_node_or_null("Arena/Entities/Pebble9/Arsenal")
	if ars:
		ars.set_process(false)
		ars.set_physics_process(false)
	var sp := game.get_node_or_null("Arena/WaveSpawner")
	if sp:
		sp.set_process(false)


func _shot_bubbles(layer: Node, cam: Camera2D) -> void:
	get_tree().paused = false
	_hide_levelup()
	if cam:
		cam.zoom = Vector2(2.35, 2.35)
		cam.global_position = Vector2(70, 8)
	var ids := [&"juice_lime", &"juice_lemon", &"juice_grape"]
	var names := ["juice_lime", "juice_lemon", "juice_grape"]
	var xs := [48.0, 118.0, 198.0]
	var spawned: Array = []
	for i in 3:
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		var b := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate()
		if layer:
			layer.add_child(b)
		b.configure(d, Callable())
		b.global_position = Vector2(xs[i], 18)
		b.set_physics_process(false)
		spawned.append(b)
	await _frames(8)
	await _capture("bubble_family")
	for i in 3:
		for n in spawned:
			if is_instance_valid(n):
				n.visible = n == spawned[i]
		if cam:
			cam.global_position = spawned[i].global_position + Vector2(-28, -8)
			cam.zoom = Vector2(2.55, 2.55) if i == 2 else Vector2(2.9, 2.9)
		await _frames(4)
		await _capture(names[i])
		if is_instance_valid(spawned[i]):
			spawned[i].visible = true
	for b in spawned:
		if is_instance_valid(b):
			b.queue_free()


func _shot_pop(layer: Node, cam: Camera2D) -> void:
	_clear_enemies()
	var d := load("res://data/enemies/juice_grape.tres") as EnemyData
	var b := (load("res://scenes/entities/juice_bubble.tscn") as PackedScene).instantiate()
	if layer:
		layer.add_child(b)
	b.configure(d, Callable())
	b.global_position = Vector2(96, 12)
	b.set_physics_process(false)
	if cam:
		cam.global_position = b.global_position + Vector2(-8, -4)
		cam.zoom = Vector2(3.0, 3.0)
	await _frames(4)
	b.take_hit(999.0, Vector2(-40, 0))
	await _frames(3)
	await _capture("bubble_pop")
	if is_instance_valid(b):
		b.queue_free()


func _shot_cards(game: Node, cam: Camera2D) -> void:
	if cam:
		cam.zoom = Vector2(1.35, 1.35)
		cam.global_position = Vector2.ZERO
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"targets", "next": 2})
	Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"damage", "next": 1})
	var lvup := game.get_node_or_null("LevelUp") as LevelUp
	if lvup:
		var hud := game.get_node_or_null("HUD") as CanvasLayer
		if hud:
			hud.visible = false
		var data := WeaponCatalog.get_data(&"zapper")
		var forced: Array[Dictionary] = []
		for p in data.paths:
			var r := Game.path_rank(&"zapper", p.id)
			forced.append({
				"id": &"zapper",
				"is_new": false,
				"path_id": p.id,
				"from": r,
				"next": r + 1,
				"title": p.display_name,
				"body": p.line_for(r),
				"icon": Game.upgrade_icon(&"zapper", p.id, false),
				"accent": Game.upgrade_accent(&"zapper"),
				"weapon_name": data.display_name,
				"tree_name": p.display_name,
				"weapon_level": Game.weapon_level(&"zapper"),
				"weapon_cap": data.max_path_sum,
				"max_rank": p.max_rank,
			})
		lvup.offer(forced)
		await _frames(10)
		await _capture("levelup_trees")
		lvup.visible = false
		get_tree().paused = false
		if hud:
			hud.visible = true
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}


func _shot_maxed_chain(game: Node, layer: Node, cam: Camera2D) -> void:
	get_tree().paused = false
	_hide_levelup()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"targets", "next": 6})
	_clear_enemies()
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmers: Array = []
	var spots := [Vector2(90, -8), Vector2(130, 22), Vector2(168, -18), Vector2(150, 48), Vector2(112, 40)]
	for p in spots:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.global_position = p
		f.set_physics_process(false)
		farmers.append(f)
	if cam:
		cam.zoom = Vector2(2.15, 2.15)
		cam.global_position = Vector2(70, 8)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	await _frames(6)
	var zap: Zapper = game.get_node_or_null("Arena/Entities/Pebble9/Zapper") as Zapper
	if zap == null and Game.player:
		zap = Game.player.zapper
	if zap and farmers.size() > 0:
		zap.set_process(true)
		zap.set_physics_process(true)
		zap._target = farmers[0]
		zap._begin_fire(WeaponCatalog.resolve(&"zapper"))
	await _frames(16)
	await _capture("zapper_chain6")
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	Game.apply_offer({"id": &"zapper", "is_new": false, "path_id": &"damage", "next": 6})
	if zap and farmers.size() > 0:
		for f in farmers:
			if is_instance_valid(f) and f.has_method("reset_farmer"):
				f.reset_farmer()
		zap._target = farmers[0]
		zap._shot_done = false
		zap._firing = false
		zap._begin_fire(WeaponCatalog.resolve(&"zapper"))
	await _frames(8)
	await _capture("zapper_voltage6")


func _hide_levelup() -> void:
	for n in get_tree().get_nodes_in_group(""):
		pass
	get_tree().paused = false
	for c in get_children():
		var lv := c.get_node_or_null("LevelUp") as CanvasLayer
		if lv:
			lv.visible = false


func _clear_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if n and is_instance_valid(n) and not (n is TractorBoss):
			n.queue_free()


func _clear_except(keep: Node) -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == keep or n == null:
			continue
		if n is TractorBoss:
			n.visible = false
			continue
		n.visible = false


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			var path := "%s/%s.png" % [OUT, name]
			img.save_png(path)
			print("SHOT ", path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
