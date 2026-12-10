class_name Zapper
extends Node2D
## Auto-aims the nearest in-range enemy and fires teal bolts. Optional chain.

@onready var sprite: Sprite2D = $Sprite
@onready var muzzle: Marker2D = $Muzzle
@onready var flash: Sprite2D = $Muzzle/Flash

var _cooldown: float = 0.0
var _target: Node2D


func _ready() -> void:
	flash.visible = false
	sprite.texture = load("res://art/weapons/zapper/zapper.png")


func _physics_process(delta: float) -> void:
	var t := Tuning.data
	_target = _find_nearest(global_position, t.zapper_range)
	if _target and is_instance_valid(_target):
		var aim := _target.global_position - global_position
		rotation = lerp_angle(rotation, aim.angle(), 0.35)
	else:
		rotation = lerp_angle(rotation, 0.0 if get_parent().scale.x >= 0.0 else PI, 0.15)

	# Keep the gun visually on the correct side when the body is flipped.
	scale.y = 1.0 if absf(wrapf(rotation, -PI, PI)) < PI * 0.5 else -1.0

	_cooldown = maxf(_cooldown - delta, 0.0)
	if _target and _cooldown <= 0.0:
		_fire(t)


func _fire(t: GameTuning) -> void:
	_cooldown = 1.0 / maxf(t.zapper_fire_rate, 0.1)
	AudioMgr.play(&"zap_shot", 0.1, -4.0)
	flash.visible = true
	flash.modulate.a = 1.0
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.06)
	tw.tween_callback(func() -> void: flash.visible = false)

	var origin := muzzle.global_position
	var first := _target
	_spawn_bolt(origin, first, t.zapper_damage, t)

	if t.zapper_chain_enabled and first:
		_chain_from(first, t)


func _chain_from(first: Node2D, t: GameTuning) -> void:
	var used: Array[Node2D] = [first]
	var current := first
	var dmg := t.zapper_damage
	for i in t.zapper_chain_targets:
		var nxt := _find_nearest(current.global_position, t.zapper_chain_range, used)
		if nxt == null:
			break
		dmg *= t.zapper_chain_falloff
		var from_pos := current.global_position
		var to := nxt
		used.append(nxt)
		current = nxt
		var hop := func() -> void:
			if is_instance_valid(to):
				Vfx.chain_arc(from_pos, to.global_position)
				if to.has_method("take_hit"):
					to.take_hit(dmg, from_pos, true)
		get_tree().create_timer(0.04 * float(i + 1), true, false, true).timeout.connect(hop, CONNECT_ONE_SHOT)


func _spawn_bolt(origin: Vector2, target: Node2D, damage: float, t: GameTuning) -> void:
	var bolt := Bolt.spawn(get_tree(), origin, target, damage, t.zapper_bolt_speed)
	if bolt:
		bolt.z_index = 6


func _find_nearest(from: Vector2, radius: float, exclude: Array[Node2D] = []) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n in exclude:
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d: float = from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best
