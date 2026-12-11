class_name GoldenEgg
extends Node2D
## Big Cluck death drop. Silver-blue alien glass with gold accents; cracks, then chicks.

const CHICKS := 14
const CRACK := 1.75

var _life: float = 1.75
var _t: float = 0.0
var _wait: bool = false
var _popped: bool = false
var _dropping: bool = false
var _notified: bool = false
var _body: Sprite2D
var _glow: Sprite2D
var _rim: Sprite2D
var _shadow: Sprite2D
var _stage: int = 0


static func drop(tree: SceneTree, at: Vector2, wait_clear: bool = false) -> GoldenEgg:
	var e := GoldenEgg.new()
	e._wait = wait_clear
	e._life = CRACK
	var parent := tree.get_first_node_in_group("entity_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(e)
	e.global_position = at
	return e


static func clear_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("golden_egg"):
		if is_instance_valid(n):
			n.queue_free()
	for n in tree.get_nodes_in_group("golden_chicks"):
		if is_instance_valid(n):
			n.queue_free()


func _ready() -> void:
	add_to_group("golden_egg")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 9
	_shadow = Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		_shadow.texture = load("res://art/vfx/shadow.png") as Texture2D
	_shadow.position = Vector2(0, 14)
	_shadow.scale = Vector2(0.7, 0.32)
	_shadow.modulate = Color(0.08, 0.1, 0.16, 0.5)
	_shadow.z_index = -2
	add_child(_shadow)
	_glow = Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/ufo_glow.png"):
		_glow.texture = load("res://art/vfx/ufo_glow.png") as Texture2D
	_glow.centered = true
	_glow.position = Vector2(0, -12)
	_glow.z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.modulate = Color(0.85, 0.72, 0.28, 0.55)
	_glow.scale = Vector2(0.42, 0.42)
	add_child(_glow)
	_rim = Sprite2D.new()
	_rim.centered = true
	_rim.position = Vector2(0, -12)
	_rim.z_index = 0
	_rim.material = add
	_rim.modulate = Color(0.55, 0.9, 1.0, 0.55)
	_paint_glass(_rim, 22, Color(0.55, 0.88, 1.0, 0.55))
	add_child(_rim)
	_body = Sprite2D.new()
	_body.centered = true
	_body.position = Vector2(0, -12)
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint_egg()
	add_child(_body)
	AudioMgr.play(&"chicken_cluck", 0.04, -6.0)
	AudioMgr.play(&"ufo_hum", 0.0, -16.0)
	set_process(true)


func _process(delta: float) -> void:
	if _popped:
		_watch_chicks()
		return
	_t += delta
	_life -= delta
	rotation = sin(_t * 7.0) * 0.12
	_body.position.y = -12.0 + sin(_t * 9.0) * 2.4
	_glow.scale = Vector2.ONE * (0.38 + 0.08 * sin(_t * 6.0))
	_glow.modulate.a = 0.4 + 0.25 * absf(sin(_t * 5.0))
	var ripe := 1.0 - clampf(_life / CRACK, 0.0, 1.0)
	var stage := clampi(int(ripe * 4.0), 0, 3)
	if stage != _stage:
		_stage = stage
		_paint_egg()
		AudioMgr.play(&"glass_crack", 0.04, -10.0)
	if _life <= 0.0:
		_burst()


func _paint_glass(spr: Sprite2D, r: int, col: Color) -> void:
	var im := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	var c := float(r) - 0.5
	for y in r * 2:
		for x in r * 2:
			var u := (float(x) - c) / (c * 0.72)
			var v := (float(y) - c) / c
			var d := sqrt(u * u + v * v)
			if d < 1.0:
				var a := clampf(1.0 - d * 0.55, 0.15, 0.7) * col.a
				im.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	spr.texture = ImageTexture.create_from_image(im)


func _paint_egg() -> void:
	var im := Image.create(28, 36, false, Image.FORMAT_RGBA8)
	for y in 36:
		for x in 28:
			var u := (float(x) - 13.5) / 11.0
			var v := (float(y) - 18.0) / 16.0
			var d := sqrt(u * u + v * v * 0.85)
			if d > 1.0:
				continue
			var glass := Color(0.62, 0.86, 0.98, 0.92 - d * 0.25)
			var gold := Color(0.95, 0.78, 0.28, 0.95)
			if d > 0.78:
				im.set_pixel(x, y, gold)
			elif v < -0.35 and absf(u) < 0.45:
				im.set_pixel(x, y, Color(0.85, 0.95, 1.0, 0.7))
			else:
				im.set_pixel(x, y, glass)
			if _stage >= 1 and absf(u * 11.0 - v * 6.0) < 0.18 and v > -0.2:
				im.set_pixel(x, y, Color(0.2, 0.35, 0.45, 0.9))
			if _stage >= 2 and absf(u * 8.0 + v * 10.0) < 0.16 and v > 0.0:
				im.set_pixel(x, y, Color(0.15, 0.28, 0.38, 0.95))
			if _stage >= 3 and d > 0.55 and d < 0.7 and fmod(float(x + y), 5.0) < 1.2:
				im.set_pixel(x, y, Color(1.0, 0.9, 0.45, 0.9))
	_body.texture = ImageTexture.create_from_image(im)
	_body.scale = Vector2(1.35, 1.35)


func _burst() -> void:
	if _popped:
		return
	_popped = true
	_dropping = true
	visible = false
	set_process(true)
	AudioMgr.play(&"egg_hatch", 0.02, -4.0)
	AudioMgr.play(&"chicken_cluck", 0.06, -2.0)
	Vfx.sparks(global_position, 12)
	Vfx.smoke(global_position, 4)
	if Engine.is_in_physics_frame():
		call_deferred("_spawn_drop")
		return
	_spawn_drop()


func _spawn_drop() -> void:
	var tree := get_tree()
	if tree == null:
		_finish_wait()
		return
	var at := global_position
	for i in CHICKS:
		var ang := TAU * float(i) / float(CHICKS) + randf_range(-0.12, 0.12)
		var dest := at + Vector2.from_angle(ang) * randf_range(18.0, 52.0)
		Chick.spawn(tree, dest, true, Callable(), true)
	for i in 6:
		var jitter := Vector2.from_angle(randf() * TAU) * randf_range(6.0, 28.0)
		XpGem.spawn(tree, at + jitter, 4.0)
	_dropping = false
	if not _wait:
		_finish_wait()


func _watch_chicks() -> void:
	if not _wait or _notified or _dropping:
		return
	var tree := get_tree()
	if tree == null:
		_finish_wait()
		return
	for n in tree.get_nodes_in_group("golden_chicks"):
		if is_instance_valid(n):
			return
	_finish_wait()


func _finish_wait() -> void:
	if _notified:
		return
	_notified = true
	if _wait:
		Game.notify_boss_defeated(null)
	queue_free()
