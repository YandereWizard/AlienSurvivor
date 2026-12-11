class_name GooBlob
extends Node2D
## Lime goo blob. Lobs with squash/stretch, then splats into a sticky puddle.

const BLOB := "res://art/weapons/goo/blob.png"
const DRIP := "res://art/weapons/goo/drip.png"
const SPLAT := "res://art/weapons/goo/splat.png"
const SHADOW := "res://art/vfx/shadow.png"

static var _pool: Array[GooBlob] = []

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _u: float = 0.0
var _air: float = 0.42
var _height: float = 64.0
var _dmg: float = 8.0
var _opts: Dictionary = {}
var _spent: bool = false
var _spr: Sprite2D
var _shadow: Sprite2D
var _wobble: float = 0.0
var _drip_cd: float = 0.0


static func launch(tree: SceneTree, origin: Vector2, dest: Vector2, dmg: float, opts: Dictionary = {}) -> GooBlob:
	var g: GooBlob = null
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			g = raw as GooBlob
			if g:
				break
		g = null
	if g == null:
		g = GooBlob.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.current_scene
	if g.get_parent() != parent:
		if g.get_parent():
			g.get_parent().remove_child(g)
		parent.add_child(g)
	g._activate(origin, dest, dmg, opts)
	return g


static func hide_live() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group("goo_blob"):
		if not is_instance_valid(n):
			continue
		if n is GooBlob:
			(n as GooBlob)._release()


func _ready() -> void:
	add_to_group("goo_blob")
	z_index = 10
	if _shadow == null:
		_shadow = Sprite2D.new()
		_shadow.z_index = -3
		_shadow.z_as_relative = false
		if ResourceLoader.exists(SHADOW):
			_shadow.texture = load(SHADOW) as Texture2D
		_shadow.modulate = Color(0.08, 0.1, 0.16, 0.45)
		_shadow.scale = Vector2(0.42, 0.2)
		add_child(_shadow)
	if _spr == null:
		_spr = Sprite2D.new()
		_spr.centered = true
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(BLOB):
			_spr.texture = load(BLOB) as Texture2D
		_spr.modulate = Color(1.0, 1.0, 1.0, 0.88)
		add_child(_spr)


func _activate(origin: Vector2, dest: Vector2, dmg: float, opts: Dictionary) -> void:
	_from = origin
	_to = dest
	_u = 0.0
	_air = maxf(float(opts.get("arc", 0.42)), 0.22)
	_height = 58.0 + randf_range(-8.0, 10.0)
	_dmg = dmg
	_opts = opts.duplicate()
	_spent = false
	_wobble = randf() * TAU
	_drip_cd = 0.0
	global_position = origin
	visible = true
	modulate = Color.WHITE
	rotation = 0.0
	scale = Vector2.ONE
	if _spr:
		_spr.modulate = Color(1.0, 1.0, 1.0, 0.88)
	set_process(true)


func _process(delta: float) -> void:
	if _spent:
		return
	_u = minf(_u + delta / _air, 1.0)
	_wobble += delta * 14.0
	var ground := _from.lerp(_to, _u)
	var h := sin(_u * PI) * _height
	global_position = ground + Vector2(0, -h)
	var stretch := 1.0 + 0.28 * sin(_wobble)
	var squash := 1.0 / maxf(stretch, 0.55)
	# Extra squash-stretch from arc speed (rising vs falling).
	var climb := cos(_u * PI)
	scale = Vector2(stretch * (1.0 - 0.08 * climb), squash * (1.0 + 0.08 * climb))
	rotation = sin(_wobble * 0.7) * 0.35
	if _shadow:
		_shadow.global_position = ground + Vector2(0, 8)
		var sh := clampf(1.0 - h / 180.0, 0.35, 1.0)
		_shadow.scale = Vector2(0.46, 0.2) * sh
		_shadow.modulate.a = clampf(0.5 - h / 260.0, 0.14, 0.5)
		_shadow.z_index = -3
	_drip_cd -= delta
	if _drip_cd <= 0.0 and h > 8.0:
		_drip_cd = 0.05
		_spawn_drip(ground + Vector2(randf_range(-3.0, 3.0), 2.0))
	if _u >= 1.0:
		_splat()


func _spawn_drip(at: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var d := Sprite2D.new()
	d.centered = true
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.z_index = 9
	if ResourceLoader.exists(DRIP):
		d.texture = load(DRIP) as Texture2D
	d.global_position = at
	d.scale = Vector2(0.7, 0.7)
	d.modulate = Color(0.75, 1.0, 0.45, 0.85)
	parent.add_child(d)
	var tw := d.create_tween()
	tw.tween_property(d, "global_position:y", at.y + 16.0, 0.26)
	tw.parallel().tween_property(d, "modulate:a", 0.0, 0.26)
	tw.parallel().tween_property(d, "scale", Vector2(0.35, 0.9), 0.26)
	tw.tween_callback(func() -> void:
		if is_instance_valid(d):
			d.queue_free()
	)


func _splat() -> void:
	if _spent:
		return
	_spent = true
	set_process(false)
	visible = false
	var at := _to
	AudioMgr.play(&"grenade_thump", 0.08, -16.0)
	Vfx.sparks(at, 3)
	if Vfx.has_method("green_crumble"):
		Vfx.green_crumble(at, 8)
	_burst_drops(at)
	var splash := float(_opts.get("splash", 18.0))
	var tree := get_tree()
	if tree:
		for n in tree.get_nodes_in_group("enemies"):
			var foe := Foes.as_live(n)
			if foe == null:
				continue
			if foe.has_method("is_targetable") and not foe.is_targetable():
				continue
			if at.distance_squared_to(foe.global_position) > splash * splash:
				continue
			if foe.has_method("take_hit"):
				foe.take_hit(_dmg, at, false, &"cooked", {})
		GooPuddle.drop(tree, at, _opts)
		if bool(_opts.get("bounce", false)) and not bool(_opts.get("bounced", false)):
			var nxt := _opts.duplicate()
			nxt["bounced"] = true
			var bounce := at + Vector2.from_angle(randf() * TAU) * float(_opts.get("bounce_px", 40.0))
			GooPuddle.drop(tree, bounce, nxt)
	_release()


func _burst_drops(at: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var tex: Texture2D = null
	if ResourceLoader.exists(SPLAT):
		tex = load(SPLAT) as Texture2D
	elif ResourceLoader.exists(DRIP):
		tex = load(DRIP) as Texture2D
	for i in 10:
		var d := Sprite2D.new()
		d.centered = true
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.texture = tex
		d.z_index = 11
		d.global_position = at
		d.scale = Vector2(0.85, 0.85)
		parent.add_child(d)
		var ang := TAU * float(i) / 10.0 + randf() * 0.2
		var dest := at + Vector2.from_angle(ang) * randf_range(14.0, 28.0)
		var tw := d.create_tween()
		tw.tween_property(d, "global_position", dest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(d, "modulate:a", 0.0, 0.22)
		tw.parallel().tween_property(d, "scale", Vector2(0.3, 0.3), 0.22)
		tw.tween_callback(func() -> void:
			if is_instance_valid(d):
				d.queue_free()
		)


func _release() -> void:
	visible = false
	set_process(false)
	if self in _pool:
		return
	_pool.append(self)
