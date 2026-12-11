class_name Bubble
extends CharacterBody2D
## Bloons-style layered soap bubble. Outer pop shrinks to the next layer.

const TEX := {
	1: "res://art/characters/bubble/bubble_cyan.png",
	2: "res://art/characters/bubble/bubble_pink.png",
	3: "res://art/characters/bubble/bubble_gold.png",
}
const POP_TEX := "res://art/characters/bubble/bubble_pop.png"
const SHADOW := "res://art/vfx/shadow.png"

var data: EnemyData
var hp: float = 12.0
var layers_left: int = 1
var _iframes: float = 0.0
var _flash: float = 0.0
var _bob_t: float = 0.0
var _wobble: float = 0.0
var _touch_cd: float = 0.0
var _knock: Vector2 = Vector2.ZERO
var _dead: bool = false
var _abducted: bool = false
var _on_out: Callable
var _body: Sprite2D
var _inner: Sprite2D
var _core: Sprite2D
var _shine: Sprite2D
var _visual: Node2D
var _col: CollisionShape2D
var _shadow: Sprite2D
var _rim: Sprite2D
var _radius: float = 22.0
var _jiggle: Vector2 = Vector2.ZERO
var _squash: float = 0.0
var _drift: Vector2 = Vector2.ZERO
var _slow_left: float = 0.0
var _slow_remain: float = 1.0
var _vuln: float = 1.0

## Per-hit soap nudge. Old code added `_knock` to `velocity` every physics
## frame (`velocity = move_toward(walk) + _knock`), so 140/220 px/s stacked
## ~16 times while decaying at only 520/s and launched the bubble off-map.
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
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_core = _mk_spr(0)
	_inner = _mk_spr(1)
	_body = _mk_spr(2)
	_shine = _mk_spr(3)
	_shine.modulate = Color(1.2, 1.2, 1.2, 0.78)
	var hi := Image.create(18, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 18:
			var u := (float(x) - 8.0) / 7.0
			var v := (float(y) - 6.0) / 5.0
			var d2 := u * u + v * v
			if d2 < 1.0:
				hi.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d2, 0.0, 1.0) * 0.9))
	_shine.texture = ImageTexture.create_from_image(hi)
	_shine.position = Vector2(-9, -11)
	_rim = Sprite2D.new()
	_rim.centered = true
	_rim.z_index = 4
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_rim.material = add
	_rim.modulate = Color(0.75, 0.95, 1.0, 0.42)
	_visual.add_child(_rim)
	_shadow = Sprite2D.new()
	_shadow.texture = load(SHADOW) as Texture2D
	_shadow.z_index = -2
	_shadow.position = Vector2(0, 14)
	_shadow.modulate.a = 0.45
	add_child(_shadow)
	_col = CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 22.0
	_col.shape = circ
	add_child(_col)
	_bob_t = randf() * TAU
	_wobble = randf() * TAU


func _mk_spr(z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	_visual.add_child(s)
	return s


func configure(p_data: EnemyData, on_out: Callable) -> void:
	_ensure_visuals()
	data = p_data
	_on_out = on_out
	_dead = false
	visible = true
	layers_left = maxi(p_data.bubble_layers, 1) if p_data else 1
	_apply_layer(true)
	var lv := Game.current_level
	if lv and lv.test_level:
		hp *= lv.hp_mult
	set_physics_process(true)


func _size_m() -> float:
	if Tuning and Tuning.data:
		return Tuning.data.bubble_size_mult
	return 0.36


func _apply_layer(snap: bool = false) -> void:
	var d := _layer_data(layers_left)
	hp = d.max_hp if d else 12.0
	var sc := d.bubble_scale if d else 1.0
	var sm := _size_m()
	_radius = (18.0 * sc + 6.0) * sm
	if _col and _col.shape is CircleShape2D:
		(_col.shape as CircleShape2D).radius = _radius
	# Outer soap is translucent so inner colors show through (pink-in-gold, cyan-in-pink).
	_paint(_body, layers_left, 1.0, 0.78 if layers_left > 1 else 0.92)
	if layers_left >= 2:
		_paint(_inner, layers_left - 1, 0.62, 0.9)
		_inner.visible = true
	else:
		_inner.visible = false
	if layers_left >= 3:
		_paint(_core, 1, 0.36, 1.0)
		_core.visible = true
	else:
		_core.visible = false
	if _rim and _body:
		_rim.texture = _body.texture
		_rim.scale = _body.scale * 1.16
		_rim.modulate = Color(0.7, 0.95, 1.0, 0.38)
	if _shadow:
		_shadow.scale = Vector2.ONE * sm
		_shadow.position = Vector2(0, 14.0 * sm)
	var goal := Vector2.ONE * sm
	if snap:
		_visual.scale = goal
	else:
		var tw := create_tween()
		tw.tween_property(_visual, "scale", goal, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _layer_data(n: int) -> EnemyData:
	if n <= 1:
		return load("res://data/enemies/bubble_1.tres") as EnemyData
	if n == 2:
		return load("res://data/enemies/bubble_2.tres") as EnemyData
	return load("res://data/enemies/bubble_3.tres") as EnemyData


func _paint(spr: Sprite2D, layer: int, sc: float, alpha: float = 1.0) -> void:
	if spr == null:
		return
	var path: String = TEX.get(clampi(layer, 1, 3), TEX[1])
	if ResourceLoader.exists(path):
		spr.texture = load(path) as Texture2D
	spr.scale = Vector2.ONE * sc * 0.72
	# Mint-shift the cyan layer so electric-blue XP gems don't read as soap.
	if layer == 1:
		spr.modulate = Color(0.78, 1.08, 0.86, alpha)
	else:
		spr.modulate = Color(1, 1, 1, alpha)
	spr.visible = true


func is_targetable() -> bool:
	return not _dead and _iframes <= 0.0


func abduct(instant: bool = false) -> void:
	if _dead or _abducted:
		return
	_abducted = true
	_iframes = 9.0
	var xp := 0
	for n in range(1, layers_left + 1):
		var d := _layer_data(n)
		if d:
			xp += d.xp_value
	Game.add_run_xp(float(maxi(xp, 6)))
	Game.register_kill()
	set_physics_process(false)
	if instant:
		_die()
		return
	AudioMgr.play_at(&"beam", global_position, 0.08, -8.0)
	AudioMgr.play_bubble_pop(layers_left)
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
	Foes.slime(self, duration)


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
	_burst()
	AudioMgr.play_bubble_pop(layers_left)
	var xp := 6
	var d := _layer_data(layers_left)
	if d:
		xp = d.xp_value
	XpGem.spawn(get_tree(), global_position + Vector2(0, -6), float(xp))
	Game.register_kill()
	if layers_left > 1:
		layers_left -= 1
		_iframes = 0.38
		_nudge(from, KNOCK_POP)
		_apply_layer(false)
		return
	_die()


func _burst() -> void:
	var s := Sprite2D.new()
	if ResourceLoader.exists(POP_TEX):
		s.texture = load(POP_TEX) as Texture2D
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = 12
	s.global_position = global_position
	var pop_sm := _size_m()
	s.scale = Vector2.ONE * (0.55 * pop_sm)
	var parent := get_parent()
	if parent:
		parent.add_child(s)
	else:
		add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE * (1.15 * pop_sm), 0.18)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.2)
	tw.tween_callback(s.queue_free)
	Vfx.sparks(global_position, 8)
	Vfx.smoke(global_position, 2)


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
	_bob_t += delta * (2.2 + float(layers_left) * 0.4)
	_wobble += delta * 1.7
	_jiggle = _jiggle.move_toward(Vector2.ZERO, delta * 40.0)
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	var d := _layer_data(layers_left)
	var spd := d.move_speed if d else 48.0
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
	var amp := d.bubble_bob if d else 10.0
	var sm := _size_m()
	_visual.position = _jiggle + Vector2(0, sin(_bob_t) * amp * 0.35 * sm)
	_visual.rotation = sin(_wobble) * 0.08
	_visual.scale = Vector2(sm * (1.0 + _squash), sm * (1.0 - _squash * 0.8))
	if _shine:
		_shine.position = Vector2(-9, -11) * sm + Vector2(sin(_bob_t * 1.4) * 1.5, cos(_wobble) * 1.2)
	_touch_cd = maxf(_touch_cd - delta, 0.0)
	if _iframes > 0.0:
		return
	if player and is_instance_valid(player) and player.has_method("is_alive") and player.is_alive():
		if _touch_cd <= 0.0 and global_position.distance_to(player.global_position) < _radius + 8.0:
			_touch_cd = 0.7
			player.take_damage(1.0, global_position)
