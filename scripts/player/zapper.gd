class_name Zapper
extends Node2D
## Handheld gun. Default: nearest farmer plus 1 chain hop (hits 2).

@onready var sprite: Sprite2D = $Sprite
@onready var muzzle: Marker2D = $Muzzle
@onready var flash: Sprite2D = $Muzzle/Flash

var _cooldown: float = 0.0
var _target: Node2D


func _ready() -> void:
	flash.visible = false
	var gun := "res://art/characters/pebble9/zapper.png"
	if not ResourceLoader.exists(gun):
		gun = "res://art/weapons/zapper/zapper.png"
	sprite.texture = load(gun)
	sprite.centered = true
	# 128x128, pivot (64,64) = center. Muzzle tip (100, 49) → (36, -15).
	muzzle.position = Vector2(36, -15)


func _physics_process(delta: float) -> void:
	if not Game.owns_weapon(&"zapper"):
		visible = false
		return
	visible = true
	var st := WeaponCatalog.resolve(&"zapper")
	_target = _find_nearest(global_position, st.attack_range)
	if _target and is_instance_valid(_target):
		var aim := _target.global_position - global_position
		rotation = lerp_angle(rotation, aim.angle(), 0.35)
	else:
		rotation = lerp_angle(rotation, 0.0 if get_parent().scale.x >= 0.0 else PI, 0.15)

	# 2x art is scaled on the node; flip_v for left aim so we don't undo that scale.
	sprite.flip_v = absf(wrapf(rotation, -PI, PI)) >= PI * 0.5

	_cooldown = maxf(_cooldown - delta, 0.0)
	if _target and _cooldown <= 0.0:
		_fire(st)


func _fire(st: WeaponRuntime) -> void:
	_cooldown = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	AudioMgr.play(&"zap_shot", 0.1, -4.0)
	flash.visible = true
	flash.modulate.a = 1.0
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.06)
	var hide_flash := func() -> void:
		flash.visible = false
	tw.tween_callback(hide_flash)

	var origin := muzzle.global_position
	var first := _target
	_spawn_bolt(origin, first, st)

	if st.chain_hops > 0 and first:
		_chain_from(first, st)


func _chain_from(first: Node2D, st: WeaponRuntime) -> void:
	var used: Array[Node2D] = [first]
	var current := first
	var dmg := st.damage
	for i in st.chain_hops:
		var nxt := _find_nearest(current.global_position, Tuning.data.zapper_chain_range, used)
		if nxt == null:
			break
		dmg *= Tuning.data.zapper_chain_falloff
		var from_pos := current.global_position
		var to := nxt
		used.append(nxt)
		current = nxt
		var hop := func() -> void:
			if is_instance_valid(to):
				Vfx.chain_arc(from_pos, to.global_position)
				AudioMgr.play(&"zap_chain", 0.08, -8.0)
				if to.has_method("take_hit"):
					to.take_hit(dmg, from_pos, true, &"cooked", _status(st))
		get_tree().create_timer(0.04 * float(i + 1), true, false, true).timeout.connect(hop, CONNECT_ONE_SHOT)


func _spawn_bolt(origin: Vector2, target: Node2D, st: WeaponRuntime) -> void:
	var bolt := Bolt.spawn(get_tree(), origin, target, st.damage * Game.buff_damage_mult(), st.projectile_speed, {
		"kind": &"zapper",
		"effect": &"cooked",
		"status": _status(st),
	})
	if bolt:
		bolt.z_index = 6


func _status(st: WeaponRuntime) -> Dictionary:
	return {
		"stun": randf() < st.stun_chance,
	}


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
