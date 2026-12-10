extends Node
## Level-up card stills: several offer types + copies the PIL contact sheet.

const OUT := "/tmp/pebble-shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	call_deferred("_go")


func _go() -> void:
	Meta.unlock_all()
	await _shot_set("cards_new", [
		_new(&"disintegrator"),
		_new(&"probe"),
		_new(&"cryo"),
	])
	await _shot_set("cards_zapper", [
		_tree(&"zapper", &"targets"),
		_tree(&"zapper", &"damage"),
		_tree(&"zapper", &"stun"),
	])
	await _shot_set("cards_mix", [
		_tree(&"disintegrator", &"blast"),
		_tree(&"probe", &"drones"),
		_heal(),
	])
	await _shot_set("cards_cryo", [
		_tree(&"cryo", &"pierce"),
		_tree(&"cryo", &"damage"),
		_tree(&"cryo", &"freeze"),
	])
	print("CARD ICON SHOT DONE")
	get_tree().quit(0)


func _boot() -> Node:
	Game.selected_level_id = &"level_1"
	Game.current_level = LevelCatalog.get_data(&"level_1")
	Game.is_run_active = true
	Game.is_dead = false
	Game.run_cleared = false
	Game.run_time = 20.0
	Game.god_mode = true
	Game.clear_buffs()
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	return game


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc:
		if Game.level_up_queued.is_connected(rc._on_level_up):
			Game.level_up_queued.disconnect(rc._on_level_up)
		if Game.run_won.is_connected(rc._on_won):
			Game.run_won.disconnect(rc._on_won)
		if Game.player_died.is_connected(rc._on_died):
			Game.player_died.disconnect(rc._on_died)
		if Game.boss_spawned.is_connected(rc._on_boss_intro):
			Game.boss_spawned.disconnect(rc._on_boss_intro)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel"]:
		var n := game.get_node_or_null(path) as CanvasLayer
		if n:
			n.visible = false
	var hud := game.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)
	for c in game.get_children():
		if c is CanvasLayer and (c as CanvasLayer).layer >= 80:
			c.queue_free()


func _shot_set(shot: String, offers: Array[Dictionary]) -> void:
	var game := _boot()
	await _frames(6)
	_mute(game)
	await _frames(4)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.set_physics_process(false)
		cam.zoom = Vector2(1.35, 1.35)
		cam.global_position = Vector2.ZERO
	var lv := game.get_node_or_null("LevelUp") as LevelUp
	if lv:
		lv.offer(offers)
	await _frames(16)
	await _capture(shot)
	get_tree().paused = false
	game.queue_free()
	await _frames(2)


func _new(id: StringName) -> Dictionary:
	var data := WeaponCatalog.get_data(id)
	return {
		"id": id,
		"is_new": true,
		"path_id": &"",
		"from": 0,
		"next": 0,
		"title": data.display_name if data else String(id),
		"body": data.blurb if data else "",
		"icon": Game.upgrade_icon(id, &"", true),
		"accent": Game.upgrade_accent(id),
	}


func _tree(id: StringName, path_id: StringName) -> Dictionary:
	var data := WeaponCatalog.get_data(id)
	var p := data.path_by_id(path_id) if data else null
	var r := 2
	return {
		"id": id,
		"is_new": false,
		"path_id": path_id,
		"from": r,
		"next": r + 1,
		"title": p.display_name if p else String(path_id),
		"body": p.line_for(r) if p else "",
		"icon": Game.upgrade_icon(id, path_id, false),
		"accent": Game.upgrade_accent(id),
		"weapon_name": data.display_name if data else String(id),
		"tree_name": p.display_name if p else String(path_id),
		"weapon_level": 3,
		"weapon_cap": 6,
		"max_rank": 6,
	}


func _heal() -> Dictionary:
	return {
		"id": &"heal",
		"is_new": false,
		"path_id": &"",
		"from": 0,
		"next": 0,
		"title": "Emergency Patch",
		"body": "Restore 1 helmet pip. Always useful.",
		"icon": Game.upgrade_icon(&"heal"),
		"accent": Game.upgrade_accent(&"heal"),
	}


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex:
		var img: Image = tex.get_image()
		if img:
			if img.get_width() > 1280:
				img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/%s.png" % [OUT, name])
			print("SHOT ", name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
