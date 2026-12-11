class_name JuiceBubble
extends CharacterBody2D
## One juice bubble with five nested fruit layers. Spawns as its outer layer;
## each pop reveals the next smaller/weaker fruit inside (Bloons-style).

## 1 strawberry (core) … 5 grapes (outer).
const LAYER_HP: Array[float] = [0.0, 7.0, 9.0, 11.0, 13.0, 16.0]
const LAYER_SPEED: Array[float] = [0.0, 82.0, 70.0, 58.0, 48.0, 40.0]
## Strawberry-core XP by original spawn layers (1 strawberry … 5 grapes).
## Outer pops grant 0; only the core drop uses this table.
const CORE_XP: Array[int] = [0, 5, 11, 18, 26, 35]
const LAYER_SCALE: Array[float] = [0.0, 0.72, 0.828, 0.952, 1.095, 1.259]
const LAYER_BOB: Array[float] = [0.0, 7.0, 8.5, 10.0, 11.5, 13.0]
const LAYER_NAME: Array[String] = ["", "strawberry", "blueberry", "lime", "lemon", "grapes"]
const TEX := {
	1: "res://art/characters/juice_bubble/strawberry.png",
	2: "res://art/characters/juice_bubble/blueberry.png",
	3: "res://art/characters/juice_bubble/lime.png",
	4: "res://art/characters/juice_bubble/lemon.png",
	5: "res://art/characters/juice_bubble/grapes.png",
}
const SHADOW := "res://art/vfx/shadow.png"

var data: EnemyData
var hp: float = 7.0
var layers_left: int = 1
var spawn_layers: int = 1
var _iframes: float = 0.0
var _flash: float = 0.0
var _bob_t: float = 0.0
var _wobble: float = 0.0
var _bob_freq: float = 2.2
var _touch_cd: float = 0.0
var _knock: Vector2 = Vector2.ZERO
var _dead: bool = false
var _abducted: bool = false
var _on_out: Callable
var _body: JuiceFx
var _visual: Node2D
var _col: CollisionShape2D
var _shadow: Sprite2D
var _radius: float = 16.0
var _jiggle: Vector2 = Vector2.ZERO
var _squash: float = 0.0
var _drift: Vector2 = Vector2.ZERO
var _slow_left: float = 0.0
var _slow_remain: float = 1.0
var _vuln: float = 1.0
var last_pop_layer: int = 0
var last_pop_xp: int = 0
var last_pop_fx: Node = null

const KNOCK_HIT := 200.0
const KNOCK_POP := 240.0
const KNOCK_MAX := 260.0
const KNOCK_DECAY := 900.0


func _ready() -> void:
	_ensure_visuals()


func _ensure_visuals() -> void:
	if _visual != null:
		return
	add_to_group("enemies")
	add_to_group("bubbles")
	add_to_group("juice_bubbles")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_body = JuiceFx.new()
	_body.z_index = 2
	_visual.add_child(_body)
	_shadow = Sprite2D.new()
	if ResourceLoader.exists(SHADOW):
		_shadow.texture = load(SHADOW) as Texture2D
	_shadow.z_index = -2
	_shadow.position = Vector2(0, 14)
	_shadow.modulate.a = 0.45
	add_child(_shadow)
	_col = CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 16.0
	_col.shape = circ
	add_child(_col)
	_bob_t = randf() * TAU
	_wobble = randf() * TAU
	_bob_freq = 1.9 + randf() * 0.7


func configure(p_data: EnemyData, on_out: Callable) -> void:
	_ensure_visuals()
	data = p_data
	_on_out = on_out
	_dead = false
	visible = true
	modulate = Color.WHITE
	layers_left = maxi(p_data.bubble_layers, 1) if p_data else 1
	layers_left = clampi(layers_left, 1, 5)
	spawn_layers = layers_left
	_apply_layer(true)
	var lv := Game.current_level
	if lv and lv.test_level:
		hp *= lv.hp_mult
	set_physics_process(true)


func _size_m() -> float:
	if Tuning and Tuning.data:
		return Tuning.data.bubble_size_mult
	return 0.36


func layer_id() -> int:
	return clampi(layers_left, 1, 5)


func layer_key() -> String:
	return LAYER_NAME[layer_id()]


static func hp_for(n: int) -> float:
	return LAYER_HP[clampi(n, 1, 5)]


static func speed_for(n: int) -> float:
	return LAYER_SPEED[clampi(n, 1, 5)]


static func scale_for(n: int) -> float:
	return LAYER_SCALE[clampi(n, 1, 5)]


static func xp_for_origin(n: int) -> int:
	return CORE_XP[clampi(n, 1, 5)]


func core_xp() -> int:
	return xp_for_origin(spawn_layers)


func _apply_layer(snap: bool = false) -> void:
	var n := layer_id()
	hp = LAYER_HP[n]
	var sc := LAYER_SCALE[n]
	var sm := _size_m()
	_radius = (18.0 * sc + 6.0) * sm
	if _col and _col.shape is CircleShape2D:
		(_col.shape as CircleShape2D).radius = _radius
	_paint(_body, n, 1.0)
	if _body:
		_body.bind_motion(Vector2.ZERO)
	if _shadow:
		_shadow.scale = Vector2.ONE * sm * sc
		_shadow.position = Vector2(0, 14.0 * sm * sc)
	var goal := Vector2.ONE * sm * sc
	if snap or _visual == null:
		if _visual:
			_visual.scale = goal
	else:
		var tw := create_tween()
		tw.tween_property(_visual, "scale", goal, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _paint(spr: Sprite2D, layer: int, sc: float) -> void:
	if spr == null:
		return
	var path: String = TEX.get(clampi(layer, 1, 5), TEX[1])
	if ResourceLoader.exists(path):
		spr.texture = load(path) as Texture2D
	spr.scale = Vector2.ONE * sc
	spr.modulate = Color(1, 1, 1, 1)
	spr.visible = true
	if spr is JuiceFx:
		var fx := spr as JuiceFx
		fx.cluster_jiggle = 1.0 if clampi(layer, 1, 5) == 5 else 0.0
		fx.bind_motion(Vector2.ZERO)


func is_targetable() -> bool:
	return not _dead and _iframes <= 0.0


func abduct(instant: bool = false) -> void:
	if _dead or _abducted:
		return
	_abducted = true
	_iframes = 9.0
	# Beam-up never popped the core, so pay the origin-tier strawberry value.
	Game.add_run_xp(float(core_xp()))
	Game.register_kill()
	set_physics_process(false)
	if instant:
		_die()
		return
	AudioMgr.play_at(&"beam", global_position, 0.08, -8.0)
	AudioMgr.play_juice_pop(layers_left)
	Vfx.sparks(global_position, 4)
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector2(0, -70), 0.24)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.24)
	tw.parallel().tween_property(_visual, "scale", Vector2(0.3, 1.15), 0.24)
	tw.tween_callback(_die)


func is_elite() -> bool:
	return false


func apply_slow(remain: float, duration: float, vuln: float = 1.0) -> void:
	_slow_left = maxf(_slow_left, duration)
	_slow_remain = minf(_slow_remain, clampf(remain, 0.2, 1.0))
	_vuln = maxf(_vuln, vuln)


func take_hit(amount: float, from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
	if _dead or _iframes > 0.0:
		return
	amount = Game.outgoing_hit(self, amount, _status)
	hp = maxf(hp - amount * _vuln, 0.0)
	_flash = 0.04
	_nudge(from, KNOCK_HIT)
	var jdir := _knock.normalized()
	if jdir == Vector2.ZERO:
		jdir = Vector2.RIGHT.rotated(randf() * TAU)
	_jiggle = jdir * 5.0
	_squash = 0.16
	Vfx.damage_number(global_position + Vector2(0, -16), amount, false)
	Vfx.sparks(global_position, 3)
	if hp > 0.0:
		return
	_pop(from)


func _pop(from: Vector2) -> void:
	last_pop_layer = layers_left
	var parent := get_parent()
	var at := global_position
	last_pop_fx = JuicePopFx.burst(parent, at, layers_left)
	AudioMgr.play_juice_pop(layers_left)
	last_pop_xp = 0
	if layers_left <= 1:
		last_pop_xp = core_xp()
		XpGem.spawn(get_tree(), global_position + Vector2(0, -6), float(last_pop_xp))
	Game.register_kill()
	if layers_left > 1:
		layers_left -= 1
		_iframes = 0.38
		_nudge(from, KNOCK_POP)
		_apply_layer(false)
		return
	_die()


func apply_knockback(impulse: Vector2) -> void:
	if impulse.length_squared() < 0.0001:
		return
	_knock = (_knock + impulse).limit_length(KNOCK_MAX)


func _nudge(from: Vector2, impulse: float) -> void:
	var dir := global_position - from
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
	else:
		dir = dir.normalized()
	_knock = dir * minf(impulse, KNOCK_MAX)


func _die() -> void:
	if _dead:
		return
	_dead = true
	visible = false
	set_physics_process(false)
	if _on_out.is_valid():
		_on_out.call(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _iframes > 0.0:
		_iframes = maxf(_iframes - delta, 0.0)
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		_visual.modulate = Color(1.55, 1.55, 1.55)
	elif _iframes > 0.0:
		_visual.modulate = Color(1.5, 1.5, 1.5) if fmod(_iframes, 0.08) < 0.04 else Color.WHITE
	else:
		_visual.modulate = Color.WHITE
	_bob_t += delta * _bob_freq
	_wobble += delta * (1.55 + float(6 - layers_left) * 0.12)
	_jiggle = _jiggle.move_toward(Vector2.ZERO, delta * 40.0)
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	var n := layer_id()
	var spd := LAYER_SPEED[n]
	if Tuning and Tuning.data:
		spd *= Tuning.data.bubble_speed_mult
	var lv := Game.current_level
	if lv:
		spd *= lv.speed_mult
	_slow_left = maxf(_slow_left - delta, 0.0)
	if _slow_left <= 0.0:
		_slow_remain = 1.0
		_vuln = 1.0
	else:
		spd *= _slow_remain
	var player := Game.player
	var wish := Vector2.ZERO
	if player and is_instance_valid(player):
		wish = (player.global_position - global_position)
		if wish.length_squared() > 4.0:
			wish = wish.normalized()
		wish = wish.rotated(sin(_wobble) * 0.35)
	_drift = _drift.move_toward(wish * spd, 180.0 * delta)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_DECAY * delta)
	if _knock.length() > KNOCK_MAX:
		_knock = _knock.limit_length(KNOCK_MAX)
	velocity = _drift + _knock
	move_and_slide()
	var amp := LAYER_BOB[n]
	var sm := _size_m()
	# Visual-only bob/sway — hitbox stays on this CharacterBody2D.
	_visual.position = _jiggle + Vector2(sin(_bob_t * 0.85) * 1.6 * sm, sin(_bob_t) * amp * 0.35 * sm)
	_visual.rotation = sin(_wobble) * 0.08
	_visual.scale = Vector2(sm * LAYER_SCALE[n] * (1.0 + _squash), sm * LAYER_SCALE[n] * (1.0 - _squash * 0.8))
	if _body:
		_body.bind_motion(_drift + _knock)
	_touch_cd = maxf(_touch_cd - delta, 0.0)
	if _iframes > 0.0:
		return
	if player and is_instance_valid(player) and player.has_method("is_alive") and player.is_alive():
		if _touch_cd <= 0.0 and global_position.distance_to(player.global_position) < _radius + 8.0:
			_touch_cd = 0.45
			player.take_damage(1.0, global_position)
