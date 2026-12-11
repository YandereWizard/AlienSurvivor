extends Node
## Visible playtest: Pink Disc throws from the companion, then widening loops around Pebble.


const OUT := "/tmp/pebble-shots"
const ART := "/opt/cursor/artifacts"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(ART)
	get_tree().create_timer(16.0).timeout.connect(func() -> void:
		print("DISC FEEL SHOT TIMEOUT")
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
	Game.damage_numbers = true
	Game.run_main = &"zapper"
	Game.run_loadout = {
		&"zapper": WeaponCatalog.blank_entry(&"zapper"),
		&"disc": WeaponCatalog.blank_entry(&"disc"),
	}
	if Game.current_level:
		Tuning.data.arena_size = Game.current_level.arena_size
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(4)
	if Game.player:
		Game.player.global_position = Vector2.ZERO
		Game.player.rebuild_arsenal()
		if Game.player.zapper:
			Game.player.zapper.set_process(false)
			Game.player.zapper.visible = false
	var cam := game.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(1.55, 1.55)
		cam.global_position = Vector2.ZERO
		cam.position_smoothing_enabled = false
	for path in ["PauseMenu", "VictoryScreen", "DeathScreen", "DebugPanel", "LevelUp", "HUD"]:
		var n := game.get_node_or_null(path)
		if n is CanvasLayer:
			(n as CanvasLayer).visible = false
		elif n is CanvasItem:
			(n as CanvasItem).visible = false
	var layer := get_tree().get_first_node_in_group("entity_layer")
	if layer == null:
		layer = game
	var dummies: Array = []
	var spots := [
		Vector2(70, 0), Vector2(-55, 30), Vector2(20, -62),
		Vector2(48, 52), Vector2(-40, -48), Vector2(90, 18),
	]
	for p in spots:
		var d := _Dummy.new()
		layer.add_child(d)
		d.global_position = p
		dummies.append(d)
	var ch := Game.player.get_node_or_null("CompanionHost") if Game.player else null
	print("DISC FEEL companions=", ch.get_child_count() if ch else 0)
	await _frames(18)
	await _capture("disc_feel_throw")
	await _frames(28)
	await _capture("disc_feel_loop")
	await _frames(36)
	await _capture("disc_feel_widen")
	var hits := 0
	var taken := 0.0
	var live_discs := 0
	for d in dummies:
		hits += d.hits
		taken += d.taken
	for n in get_tree().get_nodes_in_group("pink_disc"):
		if n is PinkDisc and (n as PinkDisc).visible:
			live_discs += 1
			print("  disc phase=%d r=%.1f hits=%d pos=%s" % [(n as PinkDisc)._phase, (n as PinkDisc)._radius, (n as PinkDisc)._hits, str((n as PinkDisc).global_position)])
	print("DISC FEEL hits=%d taken=%.1f discs=%d" % [hits, taken, live_discs])
	print("DISC FEEL SHOT DONE")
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


class _Dummy extends CharacterBody2D:
	var hp: float = 10000.0
	var taken: float = 0.0
	var hits: int = 0

	func _ready() -> void:
		add_to_group("enemies")
		collision_layer = 2
		collision_mask = 0
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		var sh := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 18.0
		sh.shape = circ
		add_child(sh)
		var spr := Polygon2D.new()
		spr.color = Color(0.35, 0.85, 0.4, 0.9)
		spr.polygon = PackedVector2Array([
			Vector2(-14, -12), Vector2(14, -12), Vector2(16, 12), Vector2(-16, 12),
		])
		add_child(spr)

	func is_targetable() -> bool:
		return true

	func take_hit(amount: float, _from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
		hits += 1
		taken += amount
		hp -= amount
		modulate = Color(1.4, 0.7, 1.2, 1.0)
