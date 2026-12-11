extends Node
## Screenshots of Goo Blaster, Probe Rain, and Saucer Shadow in action.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(20.0).timeout.connect(func() -> void:
		print("NEW WEAPON SHOT TIMEOUT")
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
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	_solo(&"goo", 0)
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(4)
	_mute(game)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(1.7, 1.7)
		cam.global_position = Vector2(36, 8)
		cam.position_smoothing_enabled = false
	var layer: Node = game.get_node_or_null("Arena/Entities")
	await _shot(game, layer, cam, &"goo", "goo_blaster", 3)
	await _shot(game, layer, cam, &"probe_rain", "probe_rain", 3)
	await _shot(game, layer, cam, &"saucer", "saucer_shadow", 0)
	print("NEW WEAPON SHOT DONE")
	get_tree().quit(0)


func _solo(id: StringName, rank: int) -> void:
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		id: WeaponCatalog.blank_entry(id),
	}
	if rank <= 0:
		return
	var path_id := &"gloop"
	if id == &"goo":
		path_id = &"splatter"
	elif id == &"probe_rain":
		path_id = &"volley"
	elif id == &"saucer":
		path_id = &"squadron"
	Game.apply_offer({"id": id, "is_new": false, "path_id": path_id, "next": rank})


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	var zap := game.get_node_or_null("Arena/Entities/Pebble9/Zapper") as Node2D
	if zap:
		zap.set_process(false)
		zap.set_physics_process(false)
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)


func _shot(game: Node, layer: Node, cam: Camera2D, id: StringName, shot: String, rank: int) -> void:
	_solo(id, rank)
	if Game.player:
		Game.player.rebuild_arsenal()
		Game.player.global_position = Vector2.ZERO
	for n in get_tree().get_nodes_in_group("enemies"):
		if n and is_instance_valid(n) and not (n is TractorBoss):
			n.queue_free()
	Vfx.sweep_live()
	var packed := load("res://scenes/entities/farmer.tscn") as PackedScene
	var farmers: Array = []
	for p in [Vector2(64, 10), Vector2(96, 28), Vector2(88, -18), Vector2(120, 6)]:
		var f := packed.instantiate() as Farmer
		if layer:
			layer.add_child(f)
		f.reset_farmer()
		f.max_hp = 400.0
		f.hp = 400.0
		f.global_position = p
		farmers.append(f)
	if cam:
		cam.global_position = Vector2(40, 6)
		cam.zoom = Vector2(1.75, 1.75)
	await _frames(4)
	var ars: Arsenal = Game.player.arsenal if Game.player else null
	if ars and not farmers.is_empty():
		var st := WeaponCatalog.resolve(id)
		if id == &"goo":
			ars._fire_goo(st, Game.player.global_position + Vector2(18, -16), farmers[0].global_position, ars._emitters.get(&"goo"))
		elif id == &"probe_rain":
			ars._fire_rain(st)
		elif id == &"saucer":
			ars._sync_saucers()
			for s in ars._saucers:
				s._fire(st, farmers[0])
	var wait := 18
	if id == &"goo":
		wait = 28
	elif id == &"probe_rain":
		wait = 22
	elif id == &"saucer":
		wait = 5
	await _frames(wait)
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/%s.png" % [OUT, shot])
			img.save_png("%s/%s.png" % [ART, shot])
			img.save_png("/opt/cursor/artifacts/%s.png" % shot)
			print("SHOT ", shot)
	for f in farmers:
		if is_instance_valid(f):
			f.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
