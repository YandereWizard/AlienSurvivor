extends Node
## Frame strip: Pebble aiming the main gun in 8 directions.

const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts"
const DIRS: Array[Vector2] = [
	Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1),
	Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1),
]
const LABELS: Array[String] = ["E", "NE", "N", "NW", "W", "SW", "S", "SE"]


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
	Game.run_main = &"zapper"
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(8)
	_mute(game)
	var p := Game.player as Pebble9
	if p == null:
		print("AIM SHOT FAIL no player")
		get_tree().quit(1)
		return
	p.global_position = Vector2.ZERO
	p.velocity = Vector2.ZERO
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(3.1, 3.1)
		cam.global_position = Vector2(0, -28)
		cam.position_smoothing_enabled = false
		cam.make_current()
	var layer: Node = game.get_node_or_null("Arena/Entities")
	var foe := Node2D.new()
	foe.name = "AimDummy"
	foe.add_to_group("enemies")
	if layer:
		layer.add_child(foe)
	else:
		add_child(foe)
	var crops: Array[Image] = []
	for i in DIRS.size():
		foe.global_position = p.global_position + DIRS[i].normalized() * 110.0
		p.zapper._target = foe
		p.zapper._cooldown = 9.0
		await _frames(18)
		await RenderingServer.frame_post_draw
		var tex := get_viewport().get_texture()
		if tex == null:
			continue
		var img: Image = tex.get_image()
		if img == null:
			continue
		var cx := img.get_width() / 2
		var cy := img.get_height() / 2 - 36
		var r := 100
		var rect := Rect2i(cx - r, cy - r, r * 2, r * 2)
		rect = rect.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
		crops.append(img.get_region(rect))
		img.save_png("%s/aim_%s.png" % [OUT, LABELS[i]])
	if not crops.is_empty():
		var w: int = crops[0].get_width()
		var h: int = crops[0].get_height()
		var strip := Image.create(w * crops.size(), h, false, Image.FORMAT_RGBA8)
		for i in crops.size():
			strip.blit_rect(crops[i], Rect2i(0, 0, w, h), Vector2i(i * w, 0))
		strip.save_png("%s/pebble_aim_strip.png" % OUT)
		strip.save_png("%s/pebble_aim_strip.png" % ART)
		print("AIM STRIP ", strip.get_width(), "x", strip.get_height())
	print("AIM SHOT DONE")
	get_tree().quit(0)


func _mute(game: Node) -> void:
	var rc := game as RunController
	if rc and Game.level_up_queued.is_connected(rc._on_level_up):
		Game.level_up_queued.disconnect(rc._on_level_up)
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path)
		if n:
			n.visible = false
	var sp := game.get_node_or_null("WaveSpawner")
	if sp:
		sp.set_process(false)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
