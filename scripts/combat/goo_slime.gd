class_name GooSlime
extends Node2D
## Shared slime veil + drips on a slowed enemy. Freed-safe via Foes.as_live().

const OVERLAY := "res://art/weapons/goo/slime_overlay.png"
const DRIP := "res://art/weapons/goo/drip.png"
const TINT := Color(0.42, 0.90, 0.34, 1.0)

var _host: Node2D
var _left: float = 0.0
var _max: float = 0.45
var _veil: Sprite2D
var _drips: CPUParticles2D
var _own_tint: bool = false


static func cover(host: Variant, duration: float) -> void:
	var n := Foes.as_live(host)
	if n == null:
		return
	var dur := maxf(duration, 0.12)
	var existing := n.get_node_or_null("GooSlime")
	if existing is GooSlime and is_instance_valid(existing):
		(existing as GooSlime).refresh(dur)
		return
	var s := GooSlime.new()
	s.name = "GooSlime"
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	n.add_child(s)
	s.setup(n, dur)


static func strip(host: Variant) -> void:
	var n := Foes.as_live(host)
	if n == null:
		return
	var existing := n.get_node_or_null("GooSlime")
	if is_instance_valid(existing):
		existing.queue_free()


func setup(host: Node2D, duration: float) -> void:
	_host = host
	refresh(duration)
	z_index = 8
	z_as_relative = true
	position = Vector2(0, -10)
	_veil = Sprite2D.new()
	_veil.centered = true
	_veil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(OVERLAY):
		_veil.texture = load(OVERLAY) as Texture2D
	_veil.modulate = Color(1, 1, 1, 0.72)
	_veil.scale = _fit_scale(host)
	add_child(_veil)
	_drips = CPUParticles2D.new()
	_drips.emitting = true
	_drips.amount = 7
	_drips.lifetime = 0.48
	_drips.one_shot = false
	_drips.explosiveness = 0.05
	_drips.local_coords = false
	_drips.direction = Vector2(0, 1)
	_drips.spread = 18.0
	_drips.gravity = Vector2(0, 140)
	_drips.initial_velocity_min = 12.0
	_drips.initial_velocity_max = 28.0
	_drips.scale_amount_min = 0.55
	_drips.scale_amount_max = 0.9
	if ResourceLoader.exists(DRIP):
		_drips.texture = load(DRIP) as Texture2D
	_drips.color = Color(0.62, 0.92, 0.38, 0.9)
	add_child(_drips)
	_apply_tint(1.0)
	if not host.tree_exiting.is_connected(_on_host_exit):
		host.tree_exiting.connect(_on_host_exit)


func refresh(duration: float) -> void:
	_left = maxf(_left, duration)
	_max = maxf(_max, duration)
	visible = true
	if _drips:
		_drips.emitting = true


func _fit_scale(host: Node2D) -> Vector2:
	if Foes.is_boss(host):
		return Vector2(2.3, 2.3)
	if host is Bubble:
		return Vector2(0.72, 0.72)
	if host is Chick:
		return Vector2(0.55, 0.55)
	return Vector2(0.82, 0.9)


func _process(delta: float) -> void:
	var host := Foes.as_live(_host)
	if host == null:
		_die()
		return
	_left = maxf(_left - delta, 0.0)
	var fade := 1.0
	if _max > 0.001:
		fade = clampf(_left / minf(_max, 0.35) if _left < 0.35 else 1.0, 0.0, 1.0)
	if is_instance_valid(_veil):
		_veil.modulate.a = 0.72 * fade
		_veil.position.y = sin(Time.get_ticks_msec() * 0.008) * 1.2
	if is_instance_valid(_drips):
		_drips.modulate.a = fade
		_drips.emitting = fade > 0.12
	_apply_tint(fade)
	if _left <= 0.0:
		_clear_tint()
		_die()


func _apply_tint(fade: float) -> void:
	var host := Foes.as_live(_host)
	if host == null:
		return
	if host.get("_frozen") == true:
		return
	var mat: Variant = host.get("_fx_mat")
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("tint_color", TINT)
		(mat as ShaderMaterial).set_shader_parameter("tint_amount", 0.42 * fade)
		_own_tint = true


func _clear_tint() -> void:
	var host := Foes.as_live(_host)
	if host == null:
		return
	if host.get("_frozen") == true:
		return
	var mat: Variant = host.get("_fx_mat")
	if _own_tint and mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("tint_amount", 0.0)
	_own_tint = false


func _on_host_exit() -> void:
	_host = null
	_die()


func _die() -> void:
	set_process(false)
	if is_inside_tree():
		queue_free()
