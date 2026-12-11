class_name JuicePopFx
extends Node2D
## One-shot per-layer pop burst. Lives on the world layer, never on the enemy,
## so a mid-pop free cannot take the particles with it.

const DROP := {
	1: "res://art/vfx/juice/drop_red.png",
	2: "res://art/vfx/juice/drop_blue.png",
	3: "res://art/vfx/juice/drop_green.png",
	4: "res://art/vfx/juice/drop_yellow.png",
	5: "res://art/vfx/juice/drop_purple.png",
}
const LEAF := "res://art/vfx/juice/leaf.png"
const BERRY := "res://art/vfx/juice/berry.png"
const ZEST_LIME := "res://art/vfx/juice/zest_lime.png"
const ZEST_LEMON := "res://art/vfx/juice/zest_lemon.png"
const SPARK := "res://art/vfx/juice/spark.png"
const GRAPE := "res://art/vfx/juice/grape.png"
const PUDDLE := "res://art/vfx/juice/puddle.png"

var layer: int = 1
var _beads: Array[Dictionary] = []


static func burst(host: Node, at: Vector2, p_layer: int) -> JuicePopFx:
	var parent := _world_parent(host)
	if parent == null:
		return null
	var fx := JuicePopFx.new()
	fx.layer = clampi(p_layer, 1, 5)
	fx.z_index = 12
	parent.add_child(fx)
	if fx is Node2D:
		fx.global_position = at
	fx._play()
	return fx


static func _world_parent(host: Node) -> Node:
	var live := Foes.as_live(host)
	if live != null:
		var p := live.get_parent()
		if p != null:
			return p
	if host != null and is_instance_valid(host):
		return host
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		return tree.current_scene
	return null


func _play() -> void:
	match layer:
		1:
			_juice(DROP[1], 16, 90.0, Color(0.92, 0.22, 0.32), 0.45)
			_bits(LEAF, 6, 70.0, Color(0.35, 0.72, 0.32), 0.55)
		2:
			_juice(DROP[2], 18, 100.0, Color(0.18, 0.28, 0.78), 0.42)
			_bits(BERRY, 8, 60.0, Color(0.2, 0.32, 0.7), 0.5)
		3:
			_juice(DROP[3], 16, 110.0, Color(0.4, 0.82, 0.28), 0.4)
			_bits(ZEST_LIME, 10, 80.0, Color(0.7, 0.9, 0.28), 0.48)
		4:
			_juice(DROP[4], 18, 120.0, Color(0.98, 0.86, 0.2), 0.4)
			_bits(SPARK, 12, 90.0, Color(1.0, 0.95, 0.55), 0.38)
		_:
			_juice(DROP[5], 18, 120.0, Color(0.42, 0.12, 0.52), 0.5)
			_grape_beads(10)
			_puddle()
	var life := 0.7 if layer < 5 else 1.05
	var tw := create_tween()
	tw.tween_interval(life)
	tw.tween_callback(_safe_free)


func _juice(tex: String, amount: int, speed: float, col: Color, life: float) -> void:
	var p := _particles(tex, amount, speed, col, life)
	p.gravity = Vector2(0, 140)
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.15
	p.spread = 180.0
	add_child(p)
	p.emitting = true


func _bits(tex: String, amount: int, speed: float, col: Color, life: float) -> void:
	var p := _particles(tex, amount, speed, col, life)
	p.gravity = Vector2(0, 80)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.9
	p.spread = 160.0
	add_child(p)
	p.emitting = true


func _grape_beads(count: int) -> void:
	set_process(true)
	for i in count:
		var s := Sprite2D.new()
		if ResourceLoader.exists(GRAPE):
			s.texture = load(GRAPE) as Texture2D
		s.centered = true
		s.z_index = 13
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.scale = Vector2.ONE * randf_range(0.7, 1.15)
		s.modulate = Color(0.72, 0.28, 0.82, 1.0)
		add_child(s)
		var ang := randf() * TAU
		var spd := randf_range(70.0, 160.0)
		_beads.append({
			"n": s,
			"vel": Vector2(cos(ang), sin(ang) - 0.55) * spd,
			"life": randf_range(0.55, 0.85),
			"max": 0.85,
		})


func _process(delta: float) -> void:
	if _beads.is_empty():
		set_process(false)
		return
	var keep: Array[Dictionary] = []
	for rec in _beads:
		var s := rec["n"] as Sprite2D
		if s == null or not is_instance_valid(s):
			continue
		var vel := rec["vel"] as Vector2
		var life := float(rec["life"])
		vel.y += 420.0 * delta
		s.position += vel * delta
		if s.position.y > 12.0 and vel.y > 0.0:
			vel.y *= -0.48
			vel.x *= 0.78
			s.position.y = 12.0
		s.rotation += vel.x * delta * 0.04
		life -= delta
		var fade := clampf(life / 0.28, 0.0, 1.0)
		s.modulate.a = fade
		if life > 0.0:
			rec["vel"] = vel
			rec["life"] = life
			keep.append(rec)
		else:
			s.queue_free()
	_beads = keep


func _puddle() -> void:
	var s := Sprite2D.new()
	if ResourceLoader.exists(PUDDLE):
		s.texture = load(PUDDLE) as Texture2D
	s.centered = true
	s.z_index = -2
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.modulate = Color(0.7, 0.28, 0.78, 0.72)
	s.scale = Vector2(0.7, 0.55)
	add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(1.15, 0.72), 0.12)
	tw.tween_property(s, "modulate:a", 0.0, 0.7)


func _particles(tex: String, amount: int, speed: float, col: Color, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	if ResourceLoader.exists(tex):
		p.texture = load(tex) as Texture2D
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.94
	p.amount = clampi(amount, 1, 28)
	p.lifetime = life
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 110)
	p.color = col
	p.z_index = 12
	p.local_coords = false
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.damping_min = 10.0
	p.damping_max = 22.0
	return p


func _safe_free() -> void:
	if not is_instance_valid(self):
		return
	queue_free()
