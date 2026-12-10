class_name BuffPickup
extends Area2D
## Timed power-up. Stand in the ring 2.5s to claim; leaving decays progress.

const KINDS: Array[StringName] = [&"speed", &"damage", &"rapid", &"shield", &"double_xp", &"magnet"]
const TEX := {
	&"speed": "res://art/vfx/buffs/speed.png",
	&"damage": "res://art/vfx/buffs/damage.png",
	&"rapid": "res://art/vfx/buffs/rapid.png",
	&"shield": "res://art/vfx/buffs/shield.png",
	&"double_xp": "res://art/vfx/buffs/double_xp.png",
	&"magnet": "res://art/vfx/buffs/magnet.png",
}
const SFX := {
	&"speed": &"buff_speed",
	&"damage": &"buff_damage",
	&"rapid": &"buff_rapid",
	&"shield": &"buff_shield",
	&"double_xp": &"buff_double_xp",
	&"magnet": &"buff_magnet",
}
const DUR := {
	&"speed": 10.0,
	&"damage": 10.0,
	&"rapid": 8.0,
	&"shield": 6.0,
	&"double_xp": 12.0,
	&"magnet": 6.0,
}
const COLOR := {
	&"speed": Color("50C8FF"),
	&"damage": Color("FF5A46"),
	&"rapid": Color("FFD246"),
	&"shield": Color("B48CFF"),
	&"double_xp": Color("46E6C8"),
	&"magnet": Color("FFA028"),
}

var kind: StringName = &"speed"
var progress: float = 0.0
var _need: float = 2.5
var _t: float = 0.0
var _on: bool = false
var _spent: bool = false
var _hum_cd: float = 0.0
var _spr: Sprite2D
var _glow: Sprite2D
var _ring: TextureProgressBar
const CHANNEL_R := 30.0


static func spawn(tree: SceneTree, origin: Vector2, p_kind: StringName) -> BuffPickup:
	var b := BuffPickup.new()
	b.kind = p_kind
	var parent := tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(b)
	b.global_position = origin
	return b


func _ready() -> void:
	add_to_group("buff_pickups")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	z_index = 24
	z_as_relative = false
	_need = Tuning.data.buff_channel if Tuning.data else 2.5
	var sh := CircleShape2D.new()
	sh.radius = CHANNEL_R
	var cs := CollisionShape2D.new()
	cs.shape = sh
	add_child(cs)
	var path: String = TEX.get(kind, TEX[&"speed"])
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_glow = Sprite2D.new()
	_glow.texture = tex
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.modulate = Color(1, 1, 1, 0.35)
	_glow.scale = Vector2(1.55, 1.55)
	_glow.z_index = -1
	add_child(_glow)
	_ring = TextureProgressBar.new()
	_ring.min_value = 0
	_ring.max_value = 1
	_ring.value = 0
	_ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	if ResourceLoader.exists("res://art/ui/buff_ring.png"):
		var rtex := load("res://art/ui/buff_ring.png") as Texture2D
		_ring.texture_progress = rtex
		_ring.texture_under = rtex
	_ring.tint_under = Color(0.12, 0.2, 0.3, 0.45)
	_ring.modulate = Color("8CE8FF")
	_ring.size = Vector2(80, 80)
	_ring.position = Vector2(-40, -40)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	var blob := Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		blob.texture = load("res://art/vfx/shadow.png") as Texture2D
	blob.position = Vector2(0, 12)
	blob.scale = Vector2(0.7, 0.35)
	blob.modulate = Color(0.08, 0.1, 0.16, 0.4)
	blob.z_index = -3
	add_child(blob)
	_spr = Sprite2D.new()
	_spr.name = "Sprite"
	_spr.texture = tex
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_spr.scale = Vector2(1.25, 1.25)
	add_child(_spr)
	body_entered.connect(func(n: Node) -> void:
		if n and n.is_in_group("player"):
			_on = true
	)
	body_exited.connect(func(n: Node) -> void:
		if n and n.is_in_group("player"):
			_on = false
	)
	_t = randf() * TAU


func _process(delta: float) -> void:
	if _spent or not Game.is_run_active or Game.is_dead:
		return
	if get_tree().paused:
		return
	_t += delta
	var bob := sin(_t * 2.2) * 2.2
	if _spr:
		_spr.position.y = bob
		_spr.scale = Vector2.ONE * (1.0 + sin(_t * 3.1) * 0.04)
	if _glow:
		_glow.position.y = bob
		_glow.modulate.a = 0.28 + 0.12 * sin(_t * 2.6)
		_glow.scale = Vector2.ONE * (1.45 + sin(_t * 2.6) * 0.08)
	var player := Game.player
	if player and is_instance_valid(player) and player.global_position.distance_to(global_position) < CHANNEL_R:
		_on = true
	elif player == null or not is_instance_valid(player) or player.global_position.distance_to(global_position) > CHANNEL_R + 6.0:
		_on = false
	if _on and player and player.has_method("is_alive") and player.is_alive():
		progress = minf(progress + delta, _need)
		_hum_cd -= delta
		if _hum_cd <= 0.0:
			_hum_cd = 0.32
			AudioMgr.play(&"buff_channel", 0.0, -10.0)
		if Engine.get_process_frames() % 10 == 0:
			Vfx.sparks(global_position + Vector2(randf_range(-8, 8), randf_range(-6, 4)), 1)
		if progress >= _need:
			_grant()
			return
	else:
		progress = maxf(progress - delta * 0.7, 0.0)
	if _ring:
		_ring.value = progress / maxf(_need, 0.01)
		_ring.modulate = Color("8CE8FF") if _on else Color(0.55, 0.78, 0.9, 0.85)
	queue_redraw()


func _draw() -> void:
	var u := progress / maxf(_need, 0.01)
	draw_circle(Vector2.ZERO, 18.0, Color(0.12, 0.22, 0.32, 0.55))
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 40, Color(0.32, 0.48, 0.58, 0.7), 3.5, true)
	if u > 0.01:
		draw_arc(Vector2.ZERO, 30.0, -PI * 0.5, -PI * 0.5 + TAU * u, 40, Color(0.55, 0.91, 1.0, 1.0), 5.0, true)


func _grant() -> void:
	if _spent:
		return
	_spent = true
	Game.apply_buff(kind, float(DUR.get(kind, 8.0)))
	AudioMgr.play(&"buff_complete", 0.02, -2.0)
	AudioMgr.play(SFX.get(kind, &"buff_speed"), 0.04, -2.0)
	Vfx.buff_burst(global_position, COLOR.get(kind, Color.WHITE))
	if kind == &"magnet":
		XpGem.vacuum_all()
	queue_free()
