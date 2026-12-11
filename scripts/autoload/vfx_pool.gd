extends Node
## Autoload `Vfx` — pooled sparks, smoke, bursts, numbers, scorches, kill pops, arcs.

const SPARK_TEX := "res://art/vfx/spark.png"
const SMOKE_TEX := "res://art/vfx/smoke.png"
const BURST_TEX := "res://art/vfx/burst.png"
const SCORCH_TEX := "res://art/vfx/scorch.png"
const GREEN_TEX := "res://art/vfx/green_burst.png"
const ICE_TEX := "res://art/vfx/ice_burst.png"
const ASH_TEX := "res://art/vfx/ash.png"

var _layer: Node2D
var _spark_pool: Array[CPUParticles2D] = []
var _smoke_pool: Array[CPUParticles2D] = []
var _burst_pool: Array[CPUParticles2D] = []
var _green_pool: Array[CPUParticles2D] = []
var _ice_pool: Array[CPUParticles2D] = []
var _ash_pool: Array[CPUParticles2D] = []
var _scorch_pool: Array[Sprite2D] = []
var _number_pool: Array[Node2D] = []
var _pop_pool: Array[Node2D] = []
const LightningBolt := preload("res://scripts/vfx/lightning_arc.gd")
var _arc_pool: Array = []
var _boom_pool: Array[AnimatedSprite2D] = []
var _boom_frames: SpriteFrames
var _impact_frames: SpriteFrames
var _fork_frames: SpriteFrames
var _add_mat: CanvasItemMaterial
var _shake: float = 0.0
var camera: Camera2D
var _impact_pool: Dictionary = {}
var _weapon_impact_frames: Dictionary = {}
var _splash_pool: Array[Sprite2D] = []
const PARTICLE_CAP := 12


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind_world(layer: Node2D) -> void:
	_layer = layer
	_spark_pool.clear()
	_smoke_pool.clear()
	_burst_pool.clear()
	_green_pool.clear()
	_ice_pool.clear()
	_ash_pool.clear()
	_scorch_pool.clear()
	_number_pool.clear()
	_pop_pool.clear()
	_arc_pool.clear()
	for i in 18:
		_spark_pool.append(_make_particles(SPARK_TEX, 18, 80.0, 0.28, Color("AFCEDB")))
		_smoke_pool.append(_make_particles(SMOKE_TEX, 10, 36.0, 0.55, Color("8879C4")))
		_burst_pool.append(_make_particles(BURST_TEX, 28, 110.0, 0.35, Color("51BFB4")))
		_green_pool.append(_make_particles(GREEN_TEX, 32, 90.0, 0.5, Color("5CE0A8")))
		_ice_pool.append(_make_particles(ICE_TEX if ResourceLoader.exists(ICE_TEX) else SPARK_TEX, 28, 100.0, 0.4, Color("8CE8FF")))
		_ash_pool.append(_make_particles(ASH_TEX if ResourceLoader.exists(ASH_TEX) else SMOKE_TEX, 22, 70.0, 0.55, Color("25354C")))
	for i in 20:
		_scorch_pool.append(_make_scorch())
	for i in 24:
		_number_pool.append(_make_label(16))
		_pop_pool.append(_make_label(20))
	for i in 12:
		_arc_pool.append(_make_lightning())
	_boom_frames = FrameSheets.from_folder("res://art/vfx/explosion", {"boom": [11, 16.0]}, {"boom": false})
	for i in 10:
		_boom_pool.append(_make_boom())


func unbind() -> void:
	sweep_live()
	_layer = null
	camera = null
	_spark_pool.clear()
	_smoke_pool.clear()
	_burst_pool.clear()
	_green_pool.clear()
	_ice_pool.clear()
	_ash_pool.clear()
	_scorch_pool.clear()
	_number_pool.clear()
	_pop_pool.clear()
	_arc_pool.clear()
	_boom_pool.clear()
	_impact_pool.clear()
	_weapon_impact_frames.clear()
	_splash_pool.clear()


func spawn_telegraph(at: Vector2, scale: float = 1.0) -> void:
	## Cosmetic only — does not delay the spawn that already happened.
	dust(at, mini(3, PARTICLE_CAP))
	if _layer == null:
		return
	if not ResourceLoader.exists("res://art/vfx/spawn_ring.png"):
		return
	var s := Sprite2D.new()
	s.texture = load("res://art/vfx/spawn_ring.png") as Texture2D
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = 3
	s.add_to_group("vfx_ephemeral")
	s.scale = Vector2.ONE * 0.4 * scale
	s.modulate = Color(0.85, 0.95, 1.0, 0.85)
	_layer.add_child(s)
	s.global_position = at + Vector2(0, 10)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE * 1.35 * scale, 0.22)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.22)
	tw.tween_callback(s.queue_free)


func collect_pop(at: Vector2) -> void:
	sparks(at, mini(3, PARTICLE_CAP))
	if _layer == null:
		return
	var s := Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/buffs/sparkle.png"):
		s.texture = load("res://art/vfx/buffs/sparkle.png") as Texture2D
	s.centered = true
	s.z_index = 14
	s.add_to_group("vfx_ephemeral")
	_layer.add_child(s)
	s.global_position = at
	s.scale = Vector2(0.4, 0.4)
	s.modulate = Color("51BFB4")
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(1.15, 1.15), 0.12)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.18)
	tw.tween_callback(s.queue_free)


func sweep_live() -> void:
	for pool in [_spark_pool, _smoke_pool, _burst_pool, _green_pool, _ice_pool, _ash_pool]:
		for p in pool:
			if is_instance_valid(p) and p is CPUParticles2D:
				(p as CPUParticles2D).emitting = false
	for s in _boom_pool:
		if is_instance_valid(s):
			s.visible = false
			s.stop()
	for arc in _arc_pool:
		if is_instance_valid(arc):
			arc.visible = false
			arc.set_process(false)
	var pnode := Game.live_player()
	if pnode and is_instance_valid(pnode.get("arsenal")) and pnode.arsenal.has_method("hush"):
		pnode.arsenal.hush()
	if pnode and is_instance_valid(pnode.get("zapper")) and pnode.zapper.has_method("hush"):
		pnode.zapper.hush()
	var farm := Game.live_farm()
	if farm:
		var grade := farm.get_node_or_null("LookGrade")
		if grade and grade.has_method("hush"):
			grade.hush()
	for n in get_tree().get_nodes_in_group("look_grade"):
		if n and is_instance_valid(n) and n.has_method("hush"):
			n.hush()
	if not is_instance_valid(_layer):
		_layer = null
	if _layer:
		for n in _layer.get_children():
			if n and is_instance_valid(n) and n.has_method("is_busy") and n.has_method("fire"):
				n.visible = false
				n.set_process(false)
			if n and is_instance_valid(n) and n.is_in_group("vfx_ephemeral"):
				n.visible = false
				if n is AnimatedSprite2D:
					(n as AnimatedSprite2D).stop()
				if n.has_meta("pooled"):
					var key := String(n.get_meta("pooled"))
					if not _impact_pool.has(key):
						_impact_pool[key] = []
					(_impact_pool[key] as Array).append(n)
				else:
					n.queue_free()
	for key in _impact_pool.keys():
		for n in _impact_pool[key]:
			if is_instance_valid(n):
				n.visible = false
				if n is AnimatedSprite2D:
					(n as AnimatedSprite2D).stop()
	Bolt.hide_live()
	Grenade.hide_live()
	PinkDisc.hide_live()
	EmberPool.hide_live()
	GooBlob.hide_live()
	GooPuddle.hide_live()
	ProbeDart.hide_live()
	for n in get_tree().get_nodes_in_group("boss"):
		if n and is_instance_valid(n) and n.has_method("clear_telegraph"):
			n.clear_telegraph()
	for n in get_tree().get_nodes_in_group("boss_telegraph"):
		if n and is_instance_valid(n):
			if n is CanvasItem:
				(n as CanvasItem).visible = false
	for n in get_tree().get_nodes_in_group("ufo_pad"):
		if n and is_instance_valid(n) and n.has_method("sweep_away"):
			n.sweep_away()
	for n in get_tree().get_nodes_in_group("ufo_ride"):
		if n and is_instance_valid(n) and n.has_method("abort"):
			n.abort()
	for n in get_tree().get_nodes_in_group("chicken_egg"):
		if n and is_instance_valid(n):
			if n is CanvasItem:
				(n as CanvasItem).visible = false
			n.queue_free()


func _process(delta: float) -> void:
	if camera == null:
		return
	if _shake > 0.0:
		_shake = maxf(_shake - Tuning.data.shake_decay * delta, 0.0)
		var mag := minf(_shake, Tuning.data.shake_max)
		var ang := Time.get_ticks_msec() * 0.018
		camera.offset = Vector2(cos(ang), sin(ang * 1.37)) * mag
	else:
		camera.offset = camera.offset.lerp(Vector2.ZERO, 0.35)


func impulse_shake(amount: float) -> void:
	_shake = minf(_shake + amount, Tuning.data.shake_max)


func sparks(at: Vector2, count: int = 6) -> void:
	_burst(_spark_pool, at, count)


func smoke(at: Vector2, count: int = 4) -> void:
	_burst(_smoke_pool, at, count)


func dust(at: Vector2, count: int = 2) -> void:
	if _layer == null:
		return
	var tex: Texture2D = load("res://art/vfx/air_puff.png") as Texture2D
	if tex == null:
		smoke(at, count)
		return
	for i in count:
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_index = 4
		s.centered = true
		s.scale = Vector2(0.42, 0.42)
		s.modulate = Color(0.86, 0.78, 0.58, 0.9)
		_layer.add_child(s)
		s.global_position = at + Vector2(randf_range(-7.0, 7.0), randf_range(-2.0, 4.0))
		var dest := s.global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-10.0, -2.0))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", dest, 0.22).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.24)
		tw.parallel().tween_property(s, "scale", Vector2(0.72, 0.5), 0.24)
		tw.tween_callback(s.queue_free)


func electric_burst(at: Vector2, count: int = 24) -> void:
	_burst(_burst_pool, at, count)
	explosion(at, 0.85)
	scorch(at)


func green_crumble(at: Vector2, count: int = 32) -> void:
	_burst(_green_pool, at, count)
	explosion(at, 0.9, Color("5CE0A8"))


func ice_burst(at: Vector2, count: int = 24) -> void:
	_burst(_ice_pool, at, count)


func ash_burst(at: Vector2, count: int = 20) -> void:
	_burst(_ash_pool, at, count)
	explosion(at, 0.8)
	scorch(at)


func scorch(at: Vector2) -> void:
	if _layer == null:
		return
	var s := _take(_scorch_pool) as Sprite2D
	if s == null:
		return
	s.global_position = at + Vector2(0, 10)
	s.modulate.a = 0.85
	s.rotation = randf_range(-0.4, 0.4)
	s.visible = true
	s.z_index = -2
	var tw := s.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(s, "modulate:a", 0.0, 6.0)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(s):
			return
		s.visible = false
		_scorch_pool.append(s)
	)


func damage_number(at: Vector2, amount: float, big: bool = false) -> void:
	if not Game.damage_numbers or not Tuning.data.damage_numbers:
		return
	if _layer == null:
		return
	var holder := _take(_number_pool) as Node2D
	if holder == null:
		return
	var lab := holder.get_node("Label") as Label
	lab.text = str(maxi(1, int(round(amount))))
	holder.modulate = Color("F3C75E") if big else Color("F4E8D1")
	holder.scale = Vector2.ONE * (1.15 if big else 0.9)
	_float_label(holder, at + Vector2(randf_range(-8, 8), -12), _number_pool)


func explosion(at: Vector2, scale: float = 1.0, tint: Color = Color.WHITE) -> void:
	if _layer == null:
		return
	var spr := _take(_boom_pool) as AnimatedSprite2D
	if spr == null:
		spr = _make_boom()
	spr.global_position = at
	spr.scale = Vector2.ONE * scale
	spr.modulate = tint
	spr.visible = true
	spr.play("boom")
	var tw := spr.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(spr):
			return
		spr.visible = false
		spr.stop()
		_boom_pool.append(spr)
	)


func buff_burst(at: Vector2, col: Color) -> void:
	sparks(at, 10)
	smoke(at, 3)
	explosion(at, 0.55, col)


func _make_boom() -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _boom_frames
	s.visible = false
	s.z_index = 12
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if _layer:
		_layer.add_child(s)
	return s


func kernels(at: Vector2, count: int = 5) -> void:
	for i in count:
		var s := Sprite2D.new()
		var husk := i % 2 == 0
		var path := "res://art/vfx/husk.png" if husk else "res://art/vfx/kernel.png"
		if ResourceLoader.exists(path):
			s.texture = load(path) as Texture2D
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if _layer:
			_layer.add_child(s)
		s.global_position = at
		s.z_index = 9
		var dest := at + Vector2(randf_range(-22, 22), randf_range(-28, 8))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", dest, 0.28).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.3)
		tw.tween_callback(s.queue_free)


func kill_pop(at: Vector2, combo: int) -> void:
	if _layer == null:
		return
	var holder := _take(_pop_pool) as Node2D
	if holder == null:
		return
	var lab := holder.get_node("Label") as Label
	lab.text = "ZAP!" if combo <= 1 else "x%d" % combo
	holder.modulate = Color("F3C75E")
	holder.scale = Vector2.ONE * (1.0 + minf(combo * 0.08, 0.6))
	_float_label(holder, at + Vector2(0, -20), _pop_pool, 0.55)
	AudioMgr.play(&"kill_pop", 0.06, -6.0)


func chain_arc(from: Vector2, to: Vector2, opts: Dictionary = {}) -> void:
	if _layer == null:
		return
	var arc = _take(_arc_pool)
	if arc == null:
		arc = _make_lightning()
	if arc.get_parent() != _layer:
		if arc.get_parent():
			arc.get_parent().remove_child(arc)
		_layer.add_child(arc)
	arc.fire(from, to, opts)


func zap_impact(at: Vector2) -> void:
	if _layer == null:
		return
	_ensure_zap_fx()
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _impact_frames
	s.material = _add_mat
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.z_index = 16
	s.rotation = randf() * TAU
	s.scale = Vector2(1.35, 1.35)
	_layer.add_child(s)
	s.global_position = at
	s.play("hit")
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw2 := s.create_tween()
	tw2.tween_interval(0.3)
	tw2.tween_callback(s.queue_free)


func chain_fork(from: Vector2, to: Vector2) -> void:
	if _layer == null:
		return
	_ensure_zap_fx()
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _fork_frames
	s.material = _add_mat
	s.centered = true
	# Pack pivot is the root node at (14, 48) on a 144×96 canvas.
	s.offset = Vector2(58.0, 0.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.z_index = 15
	_layer.add_child(s)
	s.global_position = from
	s.rotation = (to - from).angle()
	var dist := from.distance_to(to)
	s.scale = Vector2(clampf(dist / 130.0, 0.55, 1.6), 1.0)
	s.play("fork")
	var tw := s.create_tween()
	tw.tween_interval(0.22)
	tw.tween_callback(s.queue_free)


func _ensure_zap_fx() -> void:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if _impact_frames == null:
		_impact_frames = FrameSheets.from_folder("res://art/weapons/zapper", {
			"hit": [5, 20.0, "impact_spark"],
		}, {"hit": false})
	if _fork_frames == null:
		_fork_frames = FrameSheets.from_folder("res://art/weapons/zapper", {
			"fork": [3, 15.0, "chain_fork"],
		}, {"fork": false})


func weapon_impact(kind: StringName, at: Vector2, tier: float = 1.0) -> void:
	if _layer == null:
		return
	var folder := ""
	match String(kind):
		"disintegrator":
			folder = "res://art/weapons/disintegrator"
			_burst(_green_pool, at, mini(5, PARTICLE_CAP))
			plasma_splash(at, tier)
		"probe":
			folder = "res://art/weapons/probe"
			AudioMgr.play(&"probe_impact", 0.08, -10.0)
		"cryo":
			folder = "res://art/weapons/cryo"
			ice_burst(at, mini(6, PARTICLE_CAP))
			frost_shards(at, mini(5, PARTICLE_CAP))
		_:
			sparks(at, mini(4, PARTICLE_CAP))
			return
	if not ResourceLoader.exists("%s/impact_0.png" % folder):
		sparks(at, 4)
		return
	if not _weapon_impact_frames.has(kind):
		_weapon_impact_frames[kind] = FrameSheets.from_folder(folder, {
			"hit": [3, 18.0, "impact"],
		}, {"hit": false})
	var key := String(kind)
	if not _impact_pool.has(key):
		_impact_pool[key] = []
	var s: AnimatedSprite2D = _take(_impact_pool[key]) as AnimatedSprite2D
	if s == null:
		s = AnimatedSprite2D.new()
		s.centered = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_index = 16
		s.add_to_group("vfx_ephemeral")
		s.set_meta("pooled", key)
		if _add_mat == null:
			_add_mat = CanvasItemMaterial.new()
			_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = _add_mat
		_layer.add_child(s)
	s.sprite_frames = _weapon_impact_frames[kind]
	s.global_position = at
	s.rotation = randf() * TAU if kind == &"disintegrator" else 0.0
	s.scale = Vector2.ONE * clampf(tier, 1.0, 1.85)
	s.modulate = Color(1, 1, 1, 1)
	s.visible = true
	s.play("hit")
	var spr := s
	var tw := spr.create_tween()
	tw.tween_interval(0.22)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(spr):
			return
		spr.visible = false
		spr.stop()
		if not _impact_pool.has(key):
			_impact_pool[key] = []
		if spr not in _impact_pool[key]:
			_impact_pool[key].append(spr)
	)


func muzzle_bloom(kind: StringName, at: Vector2) -> void:
	if _layer == null:
		return
	var s := _take_splash()
	if s == null:
		return
	s.global_position = at
	s.rotation = 0.0
	s.scale = Vector2(0.22, 0.22)
	if kind == &"cryo":
		s.modulate = Color(0.75, 0.96, 1.0, 0.85)
	elif kind == &"grenade":
		s.modulate = Color(1.0, 0.38, 0.18, 0.85)
	elif kind == &"disc":
		s.modulate = Color(1.0, 0.55, 0.78, 0.85)
		s.rotation = 0.0
		s.scale = Vector2(0.28, 0.28)
	else:
		s.modulate = Color(0.45, 0.95, 0.78, 0.8)
	s.visible = true
	var tw := s.create_tween()
	if kind == &"disc":
		tw.tween_property(s, "scale", Vector2(0.7, 0.7), 0.08)
	else:
		tw.tween_property(s, "scale", Vector2(0.7, 0.7), 0.08)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func() -> void:
		_recycle_splash(s)
	)


func plasma_splash(at: Vector2, tier: float = 1.0) -> void:
	if _layer == null:
		return
	var s := _take_splash()
	if s == null:
		return
	s.global_position = at
	s.rotation = randf() * TAU
	s.scale = Vector2(0.18, 0.18) * clampf(tier, 1.0, 1.7)
	s.modulate = Color(0.5, 0.95, 0.82, 0.9)
	s.visible = true
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(0.95, 0.95) * clampf(tier, 1.0, 1.7), 0.16)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		_recycle_splash(s)
	)


func grenade_boom(at: Vector2, radius: float = 70.0) -> void:
	if _layer == null:
		return
	var s := _take_splash()
	if s:
		s.global_position = at
		s.rotation = randf() * TAU
		var sc := clampf(radius / 70.0, 0.6, 2.4)
		s.scale = Vector2(0.22, 0.22) * sc
		s.modulate = Color(1.0, 0.32, 0.12, 0.95)
		s.visible = true
		var tw := s.create_tween()
		tw.tween_property(s, "scale", Vector2(1.15, 1.15) * sc, 0.16)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.22)
		tw.tween_callback(func() -> void:
			_recycle_splash(s)
		)
	sparks(at, mini(10, PARTICLE_CAP))
	smoke(at, 4)
	impulse_shake(1.4)


func disc_spark(at: Vector2) -> void:
	if _layer == null:
		return
	var tex := PinkDisc.spark_texture()
	for i in 6:
		var s := _take_splash()
		if s == null:
			break
		s.set_meta("tex_bak", s.texture)
		s.texture = tex
		s.global_position = at
		s.rotation = TAU * float(i) / 6.0
		s.scale = Vector2(1.15, 1.15)
		s.modulate = Color(1.0, 0.82, 0.94, 1.0)
		s.visible = true
		var dest := at + Vector2.from_angle(s.rotation) * randf_range(10.0, 16.0)
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", dest, 0.16)
		tw.parallel().tween_property(s, "scale", Vector2(0.35, 0.35), 0.16)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.16)
		tw.tween_callback(func() -> void:
			_recycle_splash(s)
		)
	sparks(at, 3)


func frost_shards(at: Vector2, count: int = 5) -> void:
	ice_burst(at, count)


func frost_shatter(at: Vector2) -> void:
	ice_burst(at, mini(8, PARTICLE_CAP))
	AudioMgr.play(&"ice_shatter", 0.04, -6.0)
	plasma_splash(at, 0.85) # reuse ring, retinted below is fine as icy via ice_burst


func ice_crust(host: Node2D, seconds: float = 0.4) -> void:
	if host == null or not is_instance_valid(host):
		return
	if host.has_node("IceCrust"):
		var old := host.get_node("IceCrust") as CanvasItem
		if old:
			old.visible = true
			old.modulate.a = 0.7
		return
	var s := Sprite2D.new()
	s.name = "IceCrust"
	s.add_to_group("vfx_ephemeral")
	if ResourceLoader.exists("res://art/characters/farmer/ice_overlay.png"):
		s.texture = load("res://art/characters/farmer/ice_overlay.png") as Texture2D
	s.centered = true
	s.z_index = 6
	s.modulate = Color(0.75, 0.95, 1.0, 0.7)
	s.scale = Vector2(0.55, 0.55)
	host.add_child(s)
	var tw := s.create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(s, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func() -> void:
		if is_instance_valid(s):
			s.queue_free()
	)


func _take_splash() -> Sprite2D:
	var s := _take(_splash_pool) as Sprite2D
	if s == null:
		s = Sprite2D.new()
		s.centered = true
		s.z_index = 15
		s.add_to_group("vfx_ephemeral")
		s.set_meta("pooled", "splash")
		if _add_mat == null:
			_add_mat = CanvasItemMaterial.new()
			_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = _add_mat
		var tex := BURST_TEX
		if ResourceLoader.exists("res://art/vfx/spawn_ring.png"):
			tex = "res://art/vfx/spawn_ring.png"
		s.texture = load(tex) as Texture2D
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if _layer:
			_layer.add_child(s)
	s.visible = true
	return s


func _recycle_splash(s: Sprite2D) -> void:
	if s == null or not is_instance_valid(s):
		return
	s.visible = false
	if s.has_meta("tex_bak"):
		s.texture = s.get_meta("tex_bak")
		s.remove_meta("tex_bak")
	if s not in _splash_pool:
		_splash_pool.append(s)


func _burst(pool: Array, at: Vector2, count: int) -> void:
	if _layer == null:
		return
	var p := _take(pool) as CPUParticles2D
	if p == null:
		return
	p.global_position = at
	p.amount = clampi(count, 1, PARTICLE_CAP)
	p.restart()
	p.emitting = true
	var done := func() -> void:
		if not is_instance_valid(p):
			return
		p.emitting = false
		pool.append(p)
	var tw := p.create_tween()
	tw.tween_interval(p.lifetime + 0.05)
	tw.tween_callback(done)


func _make_particles(tex_path: String, amount: int, impulse: float, lifetime: float, col: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = load(tex_path) as Texture2D
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = impulse * 0.35
	p.initial_velocity_max = impulse
	p.gravity = Vector2(0, 40)
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.05
	p.color = col
	p.z_index = 8
	p.local_coords = false
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.damping_min = 8.0
	p.damping_max = 18.0
	if _layer:
		_layer.add_child(p)
	return p


func _make_scorch() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(SCORCH_TEX) as Texture2D
	s.visible = false
	s.z_index = -2
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.modulate.a = 0.7
	if _layer:
		_layer.add_child(s)
	return s


func _make_label(size: int) -> Node2D:
	var holder := Node2D.new()
	holder.visible = false
	holder.z_index = 20
	var lab := Label.new()
	lab.name = "Label"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.position = Vector2(-16, -10)
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = Color("F4E8D1")
	ls.outline_size = 4
	ls.outline_color = Color("25354C")
	lab.label_settings = ls
	holder.add_child(lab)
	if _layer:
		_layer.add_child(holder)
	return holder


func _make_lightning() -> Node:
	var a := LightningBolt.new()
	a.visible = false
	a.bind_done(func(n) -> void:
		if is_instance_valid(n):
			_arc_pool.append(n)
	)
	if _layer:
		_layer.add_child(a)
	return a


func _take(pool: Array) -> Node:
	if pool.is_empty():
		return null
	return pool.pop_back()


func _float_label(holder: Node2D, at: Vector2, pool: Array, dur: float = 0.45) -> void:
	holder.visible = true
	holder.modulate.a = 1.0
	holder.global_position = at
	var tw := holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "global_position", at + Vector2(0, -22), dur)
	tw.tween_property(holder, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void:
		if not is_instance_valid(holder):
			return
		holder.visible = false
		holder.modulate.a = 1.0
		pool.append(holder)
	)
