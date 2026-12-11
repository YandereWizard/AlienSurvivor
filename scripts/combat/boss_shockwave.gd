class_name BossShockwave
extends Node2D
## Expanding hop-landing ring. Hits Pebble once per ring; companions ignore it.

const THICK := 16.0
const MAX_R := 260.0
const SPEED := 210.0
const PLAYER_R := 14.0
const RING := Color(0.55, 0.95, 1.0, 0.92)
const RING_INNER := Color(0.95, 1.0, 1.0, 0.55)
const DUST := Color(0.78, 0.58, 0.32, 0.94)
const DUST_INNER := Color(0.95, 0.82, 0.52, 0.62)

var radius: float = 18.0
var max_radius: float = MAX_R
var thick: float = THICK
var speed: float = SPEED
var hit_once: bool = false
var damage: float = 1.0
var kind: StringName = &"ice"
var ring_color: Color = RING
var ring_inner: Color = RING_INNER
var glow_color: Color = Color(0.45, 0.85, 1.0, 1)


static func spawn(tree: SceneTree, at: Vector2, opts: Dictionary = {}) -> BossShockwave:
	var w := BossShockwave.new()
	var parent := tree.get_first_node_in_group("projectile_layer")
	if parent == null:
		parent = tree.get_first_node_in_group("entity_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(w)
	w.global_position = at
	w.kind = opts.get("kind", &"ice")
	if w.kind == &"dust":
		w.ring_color = DUST
		w.ring_inner = DUST_INNER
		w.glow_color = Color(0.55, 0.38, 0.16, 1)
	return w


func _ready() -> void:
	add_to_group("boss_shockwave")
	add_to_group("boss_telegraph")
	z_index = 18
	z_as_relative = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	AudioMgr.play(&"boss_shockwave", 0.04, -6.0)
	Vfx.sparks(global_position, 5)


func _process(delta: float) -> void:
	if not is_instance_valid(self):
		return
	radius += speed * delta
	try_hit()
	queue_redraw()
	if radius >= max_radius:
		visible = false
		queue_free()


func try_hit() -> bool:
	if hit_once:
		return false
	var player := Game.live_player()
	if player == null or not is_instance_valid(player):
		return false
	if player.has_method("is_alive") and not player.is_alive():
		return false
	var dist := global_position.distance_to(player.global_position)
	var band := thick * 0.5 + PLAYER_R
	if absf(dist - radius) > band:
		return false
	hit_once = true
	if player.has_method("take_damage"):
		player.take_damage(damage, global_position)
	return true


func _draw() -> void:
	var u := clampf(radius / maxf(max_radius, 1.0), 0.0, 1.0)
	var a := 0.95 * (1.0 - u * u)
	var outer := radius + thick * 0.5
	var inner := maxf(radius - thick * 0.5, 2.0)
	draw_arc(Vector2.ZERO, outer, 0.0, TAU, 64, Color(ring_color.r, ring_color.g, ring_color.b, a), 3.2, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(ring_inner.r, ring_inner.g, ring_inner.b, a * 0.85), thick, true)
	draw_arc(Vector2.ZERO, inner, 0.0, TAU, 48, Color(ring_inner.r, ring_inner.g, ring_inner.b, a * 0.55), 2.0, true)
	draw_arc(Vector2.ZERO, outer + 6.0, 0.0, TAU, 40, Color(glow_color.r, glow_color.g, glow_color.b, a * 0.28), 1.4, true)
