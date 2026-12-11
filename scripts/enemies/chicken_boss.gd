class_name ChickenBoss
extends CharacterBody2D
## Big Cluck — hops with a teal landing telegraph, then lays incubating eggs.
## Uses the same stacked-bar HP as Ol' Betsy (`bars` / `hp_per_bar` / HUD pips).
## Defeat goes through Game.notify_boss_defeated so a mid-level Cluck does not clear the run.

enum Phase { IDLE, TELE, HOP, LAND, LAY, STAGGER, DYING }

const IDLE := "res://art/characters/chicken/idle.png"
const HOP := "res://art/characters/chicken/hop.png"
const LAND := "res://art/characters/chicken/land.png"
const ANGRY := "res://art/characters/chicken/angry.png"
const SHADOW := "res://art/vfx/hop_shadow.png"
const WARN_HEX := "res://art/vfx/boss_warn_hex.png"

var hp: float = 420.0
var hp_per_bar: float = 420.0
var bars: int = 2
var bar_index: int = 0
var phase: Phase = Phase.IDLE
var _cd: float = 0.4
var _phase_t: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _body: Sprite2D
var _shadow: Sprite2D
var _land_mark: Sprite2D
var _arc: Line2D
var _glyph: Sprite2D
var _glyph_fading: bool = false
var _flash: float = 0.0
var _dying: bool = false
var _lay_cd: float = 2.0
var boss_title: String = "BIG CLUCK"


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	z_index = 8
	var lv := Game.current_level
	bars = 2
	if lv and lv.boss_id == &"chicken":
		bars = lv.boss_bars
	hp_per_bar = Tuning.data.boss_hp_per_bar
	hp = hp_per_bar
	bar_index = 0
	Game.active_boss_name = boss_title
	_shadow = Sprite2D.new()
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		_shadow.texture = load("res://art/vfx/shadow.png") as Texture2D
	_shadow.z_index = -3
	_shadow.position = Vector2(0, 28)
	_shadow.scale = Vector2(2.4, 0.7)
	_shadow.modulate = Color(0.08, 0.1, 0.16, 0.5)
	add_child(_shadow)
	_body = Sprite2D.new()
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.centered = true
	_body.position = Vector2(0, -18)
	_body.scale = Vector2(0.78, 0.78)
	_set_pose(IDLE)
	add_child(_body)
	_land_mark = Sprite2D.new()
	if ResourceLoader.exists(SHADOW):
		_land_mark.texture = load(SHADOW) as Texture2D
	_land_mark.z_index = -4
	_land_mark.z_as_relative = false
	_land_mark.visible = false
	_land_mark.modulate = Color(0.55, 0.95, 1.0, 0.7)
	add_child(_land_mark)
	_arc = Line2D.new()
	_arc.width = 4.0
	_arc.default_color = Color(0.5, 0.92, 1.0, 0.55)
	_arc.antialiased = true
	_arc.z_index = -1
	_arc.visible = false
	add_child(_arc)
	_glyph = Sprite2D.new()
	if ResourceLoader.exists(WARN_HEX):
		_glyph.texture = load(WARN_HEX) as Texture2D
	_glyph.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glyph.z_index = 24
	_glyph.position = Vector2(0, -92)
	_glyph.scale = Vector2(0.38, 0.38)
	_glyph.visible = false
	_glyph.add_to_group("boss_telegraph")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glyph.material = add
	add_child(_glyph)
	Game.boss_spawned.emit(self)
	_emit_hp()
	AudioMgr.play(&"chicken_cluck", 0.04, -4.0)
	AudioMgr.duck(0.5, 0.55)


func is_targetable() -> bool:
	return not _dying


func is_elite() -> bool:
	return true


func is_stunned() -> bool:
	return false


func apply_slow(_remain: float, _duration: float, _vuln: float = 1.0) -> void:
	pass


func take_hit(amount: float, from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
	if _dying:
		return
	amount = Game.outgoing_hit(self, amount, _status)
	hp = maxf(hp - amount, 0.0)
	_flash = 0.1
	_body.modulate = Color(1.7, 1.4, 1.2)
	Vfx.damage_number(global_position + Vector2(0, -36), amount, true)
	Vfx.sparks(global_position, 4)
	_emit_hp()
	if hp <= 0.0:
		if bar_index + 1 < bars:
			_phase_shift()
		else:
			_defeat(from)


func _phase_shift() -> void:
	clear_telegraph()
	bar_index += 1
	hp = hp_per_bar
	phase = Phase.STAGGER
	_phase_t = 0.55
	_set_pose(ANGRY)
	AudioMgr.play(&"chicken_cluck", 0.04, -2.0)
	Vfx.impulse_shake(2.6)
	Vfx.smoke(global_position, 8)
	_emit_hp()
	Game.boss_phase.emit(bar_index, bars)


func _emit_hp() -> void:
	Game.boss_hp_changed.emit(hp, hp_per_bar, bar_index, bars)


func _set_pose(path: String) -> void:
	if ResourceLoader.exists(path):
		_body.texture = load(path) as Texture2D


func _physics_process(delta: float) -> void:
	if _dying:
		return
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		if _flash <= 0.0:
			_body.modulate = Color.WHITE
	_cd = maxf(_cd - delta, 0.0)
	_lay_cd = maxf(_lay_cd - delta, 0.0)
	_phase_t = maxf(_phase_t - delta, 0.0)
	match phase:
		Phase.IDLE:
			velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
			_face_player()
			if bar_index >= 1:
				_set_pose(ANGRY)
			else:
				_set_pose(IDLE)
			if _cd <= 0.0:
				if _lay_cd <= 0.0 and _can_lay() and randf() < 0.68:
					_begin_lay()
				else:
					_begin_tele()
		Phase.TELE:
			velocity = Vector2.ZERO
			_tick_telegraph()
			if _phase_t <= 0.0:
				_begin_hop()
		Phase.HOP:
			_tick_hop()
		Phase.LAND:
			velocity = Vector2.ZERO
			if _phase_t <= 0.0:
				phase = Phase.IDLE
				_cd = 0.28 if bar_index == 0 else 0.16
		Phase.LAY:
			velocity = Vector2.ZERO
			if _phase_t <= 0.0:
				_drop_egg()
				phase = Phase.IDLE
				_cd = 0.35
		Phase.STAGGER:
			velocity = Vector2.ZERO
			_body.rotation = sin(_phase_t * 22.0) * 0.1
			if _phase_t <= 0.0:
				_body.rotation = 0.0
				phase = Phase.IDLE
				_cd = 0.12
	if phase != Phase.HOP:
		move_and_slide()
	_clamp_arena()


func _face_player() -> void:
	var player := Game.player
	if player == null:
		return
	_dir = (player.global_position - global_position)
	if _dir == Vector2.ZERO:
		_dir = Vector2.RIGHT
	else:
		_dir = _dir.normalized()
	_body.flip_h = _dir.x < 0.0


func _begin_tele() -> void:
	phase = Phase.TELE
	_phase_t = Tuning.data.chicken_hop_windup if Tuning.data else 0.9
	_from = global_position
	_to = _pick_land()
	_build_arc()
	_land_mark.visible = true
	_land_mark.global_position = _to + Vector2(0, 18)
	_land_mark.scale = Vector2(0.35, 0.35)
	_stow_glyph()
	_glyph.visible = true
	_glyph.modulate = Color(0.75, 1.05, 1.15, 0.95)
	AudioMgr.play(&"boss_telegraph", 0.0, -8.0)
	AudioMgr.play(&"chicken_cluck", 0.06, -6.0)


func _pick_land() -> Vector2:
	var player := Game.player
	var aim := player.global_position if player else global_position + _dir * 220.0
	var dist := clampf(global_position.distance_to(aim), 140.0, 340.0)
	var jitter := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(12.0, 70.0)
	var p: Vector2 = global_position + (aim - global_position).normalized() * dist + jitter
	return _clamp_point(p)


func _build_arc() -> void:
	_arc.clear_points()
	_arc.visible = true
	_arc.add_to_group("boss_telegraph")
	for i in 10:
		var u := float(i) / 9.0
		_arc.add_point(_arc_point(u) - global_position)


func _arc_point(u: float) -> Vector2:
	var p := _from.lerp(_to, u)
	p.y -= sin(u * PI) * 90.0
	return p


func _tick_telegraph() -> void:
	var wind := Tuning.data.chicken_hop_windup if Tuning.data else 0.9
	var u := 1.0 - clampf(_phase_t / maxf(wind, 0.05), 0.0, 1.0)
	if _land_mark:
		_land_mark.scale = Vector2.ONE * lerpf(0.35, 1.15, u)
		_land_mark.modulate.a = 0.35 + 0.5 * u
	if _glyph:
		var pulse := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.014)
		_glyph.scale = Vector2.ONE * (0.38 * pulse)
		_glyph.modulate.a = 0.7 + 0.3 * absf(sin(Time.get_ticks_msec() * 0.01))
	if _arc:
		_arc.default_color.a = 0.25 + 0.5 * u
		_arc.width = 3.0 + 3.0 * u


func _begin_hop() -> void:
	phase = Phase.HOP
	_phase_t = Tuning.data.chicken_hop_air if Tuning.data else 0.42
	_set_pose(HOP)
	AudioMgr.play(&"chicken_hop", 0.04, -4.0)
	if _arc:
		_arc.visible = false
	_fade_glyph()


func _tick_hop() -> void:
	var air := Tuning.data.chicken_hop_air if Tuning.data else 0.42
	var u := 1.0 - clampf(_phase_t / maxf(air, 0.05), 0.0, 1.0)
	global_position = _arc_point(u)
	_body.scale = Vector2(0.78 * (1.0 - 0.08 * sin(u * PI)), 0.78 * (1.0 + 0.12 * sin(u * PI)))
	if _land_mark and _land_mark.visible:
		_land_mark.global_position = _to + Vector2(0, 18)
	if _phase_t <= 0.0:
		_begin_land()


func _begin_land() -> void:
	phase = Phase.LAND
	_phase_t = 0.22
	global_position = _to
	_set_pose(LAND)
	_body.scale = Vector2(0.86, 0.68)
	clear_telegraph()
	Vfx.impulse_shake(2.0)
	Vfx.smoke(global_position, 5)
	Vfx.sparks(global_position, 4)
	AudioMgr.play(&"fence_thunk", 0.04, -8.0)
	BossShockwave.spawn(get_tree(), global_position)
	_land_hit()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_property(_body, "scale", Vector2(0.78, 0.78), 0.16).set_trans(Tween.TRANS_BACK)


func _land_hit() -> void:
	var player := Game.player
	if player and is_instance_valid(player) and player.has_method("is_alive") and player.is_alive():
		if global_position.distance_to(player.global_position) < 58.0:
			player.take_damage(1.0, global_position)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self or n == null or not is_instance_valid(n) or n.is_in_group("boss"):
			continue
		var d: Vector2 = n.global_position - global_position
		if d.length_squared() > 90.0 * 90.0:
			continue
		var push := d.normalized() * 220.0
		Knock.apply(n, push)


func _begin_lay() -> void:
	phase = Phase.LAY
	_phase_t = 0.35
	_set_pose(IDLE)
	AudioMgr.play(&"chicken_cluck", 0.05, -4.0)


func _can_lay() -> bool:
	var eggs := get_tree().get_nodes_in_group("chicken_egg").size()
	var babies := get_tree().get_nodes_in_group("chicks").size()
	var ecap := Tuning.data.chicken_egg_cap if Tuning.data else 6
	var bcap := Tuning.data.chicken_baby_cap if Tuning.data else 10
	return eggs < ecap and babies < bcap


func eggs_this_lay() -> int:
	return 3 if bar_index >= 1 else 1


func _drop_egg() -> void:
	_lay_cd = Tuning.data.chicken_lay_cd if Tuning.data else 2.2
	var n := eggs_this_lay()
	for i in n:
		if not _can_lay():
			break
		ChickenEgg.spawn(get_tree(), _egg_pos(i, n))


func _egg_pos(i: int, n: int) -> Vector2:
	if n <= 1:
		return global_position + Vector2(-_dir.x * 36.0, 18.0)
	var ang := TAU * float(i) / float(n) + _dir.angle() + 0.35
	return _clamp_point(global_position + Vector2.from_angle(ang) * 54.0)


func _clamp_point(p: Vector2) -> Vector2:
	var arena = Game.boss_arena
	if arena and arena.has_method("is_up") and arena.is_up() and arena.has_method("clamp_point"):
		return arena.clamp_point(p, 70.0)
	var half := Tuning.data.arena_size * 0.5 - 80.0
	p.x = clampf(p.x, -half, half)
	p.y = clampf(p.y, -half, half)
	return p


func _clamp_arena() -> void:
	global_position = _clamp_point(global_position)


func _fade_glyph() -> void:
	if _glyph == null or _glyph_fading:
		return
	_glyph_fading = true
	var pos := _glyph.global_position
	var world := get_parent()
	if world and _glyph.get_parent() == self:
		remove_child(_glyph)
		world.add_child(_glyph)
		_glyph.global_position = pos
	var tw := _glyph.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_glyph, "modulate:a", 0.0, 0.08)


func _stow_glyph() -> void:
	if _glyph == null:
		return
	_glyph.visible = false
	_glyph_fading = false
	if _glyph.get_parent() != self:
		var p := _glyph.get_parent()
		if p:
			p.remove_child(_glyph)
		add_child(_glyph)
	_glyph.position = Vector2(0, -92)
	_glyph.modulate = Color(0.75, 1.05, 1.15, 0.95)


func clear_telegraph() -> void:
	if _land_mark:
		_land_mark.visible = false
	if _arc:
		_arc.visible = false
		_arc.clear_points()
	_stow_glyph()


func _defeat(_from: Vector2) -> void:
	_dying = true
	phase = Phase.DYING
	velocity = Vector2.ZERO
	set_physics_process(false)
	clear_telegraph()
	HitStop.freeze_kill()
	Vfx.impulse_shake(5.0)
	AudioMgr.play(&"boss_defeat", 0.0, -2.0)
	AudioMgr.play(&"chicken_cluck", 0.04, -2.0)
	AudioMgr.duck(0.35, 1.4)
	Vfx.electric_burst(global_position, 28)
	Vfx.ash_burst(global_position, 18)
	Game.register_kill()
	visible = false
	modulate.a = 0.0
	var lv := Game.current_level
	var wait := lv != null and lv.boss_id == &"chicken"
	GoldenEgg.drop(get_tree(), global_position, wait)
	if not wait:
		Game.notify_boss_defeated(self)
	queue_free()
