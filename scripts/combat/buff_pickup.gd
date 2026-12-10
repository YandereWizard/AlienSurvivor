class_name BuffPickup
extends Area2D
## Timed power-up. Soft glow orb, gentle bob; HUD timer lives on Game.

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
var _t: float = 0.0
var _spr: Sprite2D
var _glow: Sprite2D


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
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	z_index = 8
	var sh := CircleShape2D.new()
	sh.radius = 16.0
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
	_spr = Sprite2D.new()
	_spr.name = "Sprite"
	_spr.texture = tex
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_spr)
	body_entered.connect(_on_body)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	var bob := sin(_t * 2.2) * 2.2
	if _spr:
		_spr.position.y = bob
		_spr.scale = Vector2.ONE * (1.0 + sin(_t * 3.1) * 0.04)
	if _glow:
		_glow.position.y = bob
		_glow.modulate.a = 0.28 + 0.12 * sin(_t * 2.6)
		_glow.scale = Vector2.ONE * (1.45 + sin(_t * 2.6) * 0.08)


func _on_body(body: Node) -> void:
	if body == null or not body.is_in_group("player"):
		return
	Game.apply_buff(kind, float(DUR.get(kind, 8.0)))
	AudioMgr.play(SFX.get(kind, &"buff_speed"), 0.04, -2.0)
	Vfx.buff_burst(global_position, COLOR.get(kind, Color.WHITE))
	if kind == &"magnet":
		XpGem.vacuum_all()
	queue_free()
