class_name XpGem
extends Node2D
## Teal XP gem. Never despawns. Far gems merge. Magnet vacuum pulls the whole map.

const TEX := {
	&"small": "res://art/fx/xp_gem_s.png",
	&"medium": "res://art/fx/xp_gem_m.png",
	&"large": "res://art/fx/xp_gem_l.png",
}

static var _pool: Array[XpGem] = []
static var live: Array[XpGem] = []
static var _merge_cd: float = 0.0

var _value: float = 3.0
var _vel: Vector2 = Vector2.ZERO
var _armed: bool = false
var _vacuum: bool = false
var _t: float = 0.0
var _trail: Line2D
var _spark: Sprite2D
var _hist: PackedVector2Array = PackedVector2Array()


static func spawn(tree: SceneTree, origin: Vector2, value: float) -> XpGem:
	var g: XpGem
	while not _pool.is_empty():
		g = _pool.pop_back()
		if is_instance_valid(g):
			break
		g = null
	if g == null:
		g = XpGem.new()
		var spr := Sprite2D.new()
		spr.name = "Sprite"
		g.add_child(spr)
		var spark := Sprite2D.new()
		spark.name = "Spark"
		if ResourceLoader.exists("res://art/vfx/buffs/sparkle.png"):
			spark.texture = load("res://art/vfx/buffs/sparkle.png") as Texture2D
		spark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		spark.scale = Vector2(0.55, 0.55)
		g.add_child(spark)
		var trail := Line2D.new()
		trail.name = "Trail"
		trail.width = 2.5
		trail.default_color = Color(0.45, 0.95, 0.9, 0.0)
		trail.antialiased = true
		trail.z_index = -1
		g.add_child(trail)
		var blob := Sprite2D.new()
		blob.name = "Shadow"
		if ResourceLoader.exists("res://art/vfx/shadow.png"):
			blob.texture = load("res://art/vfx/shadow.png") as Texture2D
		blob.position = Vector2(0, 8)
		blob.scale = Vector2(0.45, 0.22)
		blob.modulate = Color(0.08, 0.1, 0.16, 0.4)
		blob.z_index = -2
		g.add_child(blob)
	var parent := tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	if g.get_parent() != parent:
		if g.get_parent():
			g.get_parent().remove_child(g)
		parent.add_child(g)
	g._activate(origin, value)
	return g


static func clear_pool() -> void:
	_pool.clear()
	live.clear()


static func vacuum_all() -> void:
	for g in live:
		if g and is_instance_valid(g) and g._armed:
			g._vacuum = true


func _activate(origin: Vector2, value: float) -> void:
	global_position = origin
	_value = maxf(value, 1.0)
	_armed = true
	_vacuum = Game.has_buff(&"magnet")
	visible = true
	modulate = Color.WHITE
	z_index = 7
	_vel = Vector2.UP.rotated(randf_range(-0.7, 0.7)) * randf_range(40.0, 90.0)
	_t = randf() * TAU
	_hist = PackedVector2Array()
	_apply_tex()
	_spark = get_node_or_null("Spark") as Sprite2D
	_trail = get_node_or_null("Trail") as Line2D
	if _trail:
		_trail.clear_points()
		_trail.modulate.a = 0.0
	set_process(true)
	if not self in live:
		live.append(self)


func _apply_tex() -> void:
	var kind := &"small"
	if _value >= 8.0:
		kind = &"large"
	elif _value >= 3.0:
		kind = &"medium"
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr and ResourceLoader.exists(TEX[kind]):
		spr.texture = load(TEX[kind]) as Texture2D
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	if not _armed:
		return
	if Game.has_buff(&"magnet"):
		_vacuum = true
	_t += delta
	var player := Game.player
	var magnet := Tuning.data.pickup_radius * Meta.pickup_mult()
	if player and is_instance_valid(player) and player.is_alive():
		var to_p: Vector2 = player.global_position - global_position
		var dist := to_p.length()
		if dist <= 14.0:
			Game.add_run_xp(_value)
			Vfx.collect_pop(global_position)
			if _vacuum:
				Game.magnet_chime()
			else:
				AudioMgr.play_streak(&"xp_pickup", Game.combo, 0.04, -8.0)
			_release()
			return
		if _vacuum:
			var spd := 380.0 + minf(dist * 0.4, 560.0)
			_vel = _vel.lerp(to_p.normalized() * spd, clampf(delta * 6.0, 0.0, 1.0))
		elif dist <= magnet:
			_vel = _vel.lerp(to_p.normalized() * Tuning.data.gem_magnet, clampf(delta * 4.0, 0.0, 1.0))
		else:
			_vel = _vel.move_toward(Vector2.ZERO, 80.0 * delta)
	global_position += _vel * delta
	rotation += delta * (3.2 if _vacuum else 1.4)
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr:
		var pulse := 0.55 * (1.0 + sin(_t * 6.0) * 0.08)
		spr.scale = Vector2(pulse, pulse)
		spr.position.y = sin(_t * 3.2) * 3.0
		spr.modulate.a = 0.88 + 0.12 * sin(_t * 5.0)
	if _spark:
		_spark.modulate.a = 0.25 + 0.55 * maxf(0.0, sin(_t * 7.0))
		_spark.rotation = -rotation
	if _vacuum:
		_hist.append(Vector2.ZERO)
		if _hist.size() > 7:
			_hist.remove_at(0)
		if _trail:
			var pts := PackedVector2Array()
			for i in _hist.size():
				pts.append(-_vel.normalized() * float(_hist.size() - i) * 5.5)
			_trail.points = pts
			_trail.modulate.a = 0.7
			_trail.default_color = Color(0.55, 0.98, 0.92, 0.7)
	elif _trail:
		_trail.modulate.a = move_toward(_trail.modulate.a, 0.0, delta * 3.0)
	_merge_cd -= delta
	if _merge_cd <= 0.0:
		_merge_cd = 0.45
		_maybe_merge_far()


func _maybe_merge_far() -> void:
	var player := Game.player
	if player == null or live.size() < 28:
		return
	var ppos := player.global_position
	var far: Array[XpGem] = []
	for g in live:
		if g == null or not is_instance_valid(g) or not g._armed:
			continue
		if g._vacuum:
			continue
		if g.global_position.distance_squared_to(ppos) > 1100.0 * 1100.0:
			far.append(g)
	if far.size() < 4:
		return
	var host := far[0]
	var extra := 0.0
	for i in range(1, mini(far.size(), 5)):
		extra += far[i]._value
		far[i]._release()
	host._value += extra
	host._apply_tex()


func _release() -> void:
	_armed = false
	_vacuum = false
	visible = false
	set_process(false)
	if _trail:
		_trail.clear_points()
		_trail.modulate.a = 0.0
	live.erase(self)
	if self in _pool:
		return
	_pool.append(self)
