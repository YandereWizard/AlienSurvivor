class_name TractorBoss
extends CharacterBody2D
## Ol' Betsy — 568×520 2x tractor. Drive / rev / charge / skid + dent and phase frames.

enum Phase { IDLE, REV, CHARGE, SKID, TURN, SPIT, SUMMON, STAGGER, DYING }

const FRAMES := "res://art/characters/tractor_boss"
const CANVAS := Vector2(568, 520)
const ANCHOR := Vector2(284, 510)
const ART_SCALE := 0.5
const HUB := "res://art/characters/tractor_boss/hubcap.png"
const EXHAUST := "res://art/characters/tractor_boss/exhaust_pipe.png"
const DRIVER := "res://art/characters/tractor_boss/driver_ejected.png"
const WARN_HEX := "res://art/vfx/boss_warn_hex.png"
const LANE_TEX := "res://art/vfx/boss_lane.png"
const CHEVRON := "res://art/vfx/boss_chevron.png"

@onready var visual: Node2D = $Visual
@onready var body: AnimatedSprite2D = $Visual/Body
@onready var lane: Node2D = $Lane

var _glyph: Sprite2D
var _lane_fill: Sprite2D
var _lane_len: float = 720.0
var _windup: float = 1.0

var hp: float = 420.0
var hp_per_bar: float = 420.0
var bars: int = 1
var bar_index: int = 0
var phase: Phase = Phase.IDLE
var _cd: float = 0.6
var _phase_t: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _charge_speed: float = 420.0
var _rage: float = 1.0
var _double: bool = false
var _dying: bool = false
var _hub_off: bool = false
var _exhaust_off: bool = false
var _cycle: int = 0
var _flash: float = 0.0
var _look_name: StringName = &""


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	var lv := Game.current_level
	bars = lv.boss_bars if lv else 1
	hp_per_bar = Tuning.data.boss_hp_per_bar
	hp = hp_per_bar
	bar_index = 0
	visual.scale = Vector2(ART_SCALE, ART_SCALE)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.sprite_frames = FrameSheets.from_folder(FRAMES, {
		"drive": [4, 10.0],
		"rev": [3, 14.0],
		"charge": [4, 14.0],
		"skid": [2, 10.0],
		"dent1": [1, 1.0],
		"dent2": [1, 1.0],
		"angry_phase2": [1, 1.0],
		"angry_phase3": [1, 1.0],
	}, {"dent1": false, "dent2": false, "angry_phase2": false, "angry_phase3": false})
	FrameSheets.apply_feet(body, CANVAS, ANCHOR)
	body.play("drive")
	if get_node_or_null("Shadow") == null:
		var sh := Sprite2D.new()
		sh.name = "Shadow"
		if ResourceLoader.exists("res://art/vfx/shadow.png"):
			sh.texture = load("res://art/vfx/shadow.png") as Texture2D
		sh.z_index = -3
		sh.position = Vector2(0, 18)
		sh.scale = Vector2(4.2, 1.15)
		sh.modulate = Color(0.08, 0.1, 0.16, 0.5)
		add_child(sh)
		move_child(sh, 0)
	_dir = Vector2.LEFT
	_face_dir()
	_ensure_glyph()
	Game.active_boss_name = lv.boss_name if lv else "OL' BETSY"
	Game.boss_spawned.emit(self)
	_emit_hp()
	AudioMgr.play(&"tractor_rev", 0.02, -4.0)
	AudioMgr.duck(0.55, 0.6)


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
	visible = true
	body.visible = true
	hp = maxf(hp - amount, 0.0)
	_flash = 0.11
	body.modulate = Color(1.7, 1.45, 1.2)
	Vfx.damage_number(global_position + Vector2(0, -28), amount, true)
	Vfx.sparks(global_position, 4)
	Vfx.explosion(global_position + Vector2(randf_range(-12, 12), randf_range(-8, 4)), 0.7)
	_emit_hp()
	_update_damage_look()
	if hp <= 0.0:
		if bar_index + 1 < bars:
			_phase_shift()
		else:
			_defeat(from)


func _phase_shift() -> void:
	clear_telegraph()
	bar_index += 1
	hp = hp_per_bar
	_rage += 0.28
	phase = Phase.STAGGER
	_phase_t = 0.7
	AudioMgr.play(&"tractor_rev", 0.04, -2.0)
	Vfx.impulse_shake(3.0)
	Vfx.smoke(global_position, 10)
	_play_look()
	_emit_hp()
	Game.boss_phase.emit(bar_index, bars)


func _emit_hp() -> void:
	Game.boss_hp_changed.emit(hp, hp_per_bar, bar_index, bars)


func _look_anim() -> StringName:
	var frac := float(bar_index + 1) / maxf(float(bars), 1.0)
	if frac >= 0.67:
		return &"angry_phase3"
	if frac >= 0.34:
		return &"angry_phase2"
	var total := float(bars) * hp_per_bar
	var remaining := float(bars - 1 - bar_index) * hp_per_bar + hp
	var ratio := remaining / maxf(total, 1.0)
	if ratio < 0.4:
		return &"dent2"
	if ratio < 0.66:
		return &"dent1"
	return &"drive"


func _play_look() -> void:
	if _dying:
		return
	body.visible = true
	var anim := _look_anim()
	if String(body.animation) != String(anim):
		_look_name = anim
		if body.sprite_frames and body.sprite_frames.has_animation(anim):
			body.play(anim)
	elif anim == &"drive" and not body.is_playing():
		body.play("drive")
	if _flash > 0.0:
		return
	if bar_index >= 2:
		body.modulate = Color(1.18, 0.72, 0.62)
	elif bar_index >= 1:
		body.modulate = Color(1.1, 0.82, 0.74)
	else:
		body.modulate = Color.WHITE


func _update_damage_look() -> void:
	if phase == Phase.IDLE or phase == Phase.TURN or phase == Phase.STAGGER:
		_play_look()
	if not _hub_off and bar_index >= maxi(1, int(bars / 3)):
		_hub_off = true
		_fling(HUB, Vector2(-20, 10), 240.0)
	if not _exhaust_off and bar_index >= maxi(2, int((bars * 2) / 3)):
		_exhaust_off = true
		_fling(EXHAUST, Vector2(-30, -8), 200.0)
	if fmod(Time.get_ticks_msec() * 0.001, 0.4) < 0.05:
		Vfx.smoke(global_position + Vector2(-28, -10).rotated(rotation), 1)


func _fling(path: String, local: Vector2, impulse: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var p := TumbleProp.new()
	p.add_to_group("boss_debris")
	var layer := get_tree().get_first_node_in_group("prop_layer")
	if layer:
		layer.add_child(p)
	else:
		get_parent().add_child(p)
	p.kick(load(path) as Texture2D, global_position + local, Vector2.UP.rotated(randf_range(-0.8, 0.8)), impulse)


func _physics_process(delta: float) -> void:
	if _dying:
		return
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		if _flash <= 0.0:
			_play_look()
	_cd = maxf(_cd - delta, 0.0)
	_phase_t = maxf(_phase_t - delta, 0.0)
	match phase:
		Phase.IDLE:
			velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
			_play_look()
			if _cd <= 0.0:
				_begin_rev()
		Phase.REV:
			velocity = Vector2.ZERO
			if body.animation != "rev":
				body.play("rev")
			_tick_telegraph(delta)
			_rev_fx(delta)
			if _phase_t <= 0.0:
				_begin_charge()
		Phase.CHARGE:
			velocity = _dir * _charge_speed * _rage * charge_mult()
			if body.animation != "charge":
				body.play("charge")
			_plow()
			if _phase_t <= 0.0 or _near_edge():
				_begin_skid()
		Phase.SKID:
			velocity = velocity.move_toward(Vector2.ZERO, 680.0 * delta)
			if body.animation != "skid":
				body.play("skid")
			if velocity.length() < 18.0:
				if _double:
					_double = false
					_begin_rev()
				elif _cycle % 4 == 2:
					_begin_spit()
				elif _cycle % 5 == 4:
					_begin_summon()
				else:
					phase = Phase.TURN
					_phase_t = 0.35
		Phase.TURN:
			var player := Game.player
			if player:
				_dir = (player.global_position - global_position).normalized()
				if _dir == Vector2.ZERO:
					_dir = Vector2.RIGHT
			if _phase_t <= 0.0:
				phase = Phase.IDLE
				_cd = 0.45 / _rage
		Phase.SPIT:
			velocity = Vector2.ZERO
			if _phase_t <= 0.0:
				phase = Phase.IDLE
				_cd = 0.4
		Phase.SUMMON:
			velocity = Vector2.ZERO
			if _phase_t <= 0.0:
				phase = Phase.IDLE
				_cd = 0.5
		Phase.STAGGER:
			velocity = Vector2.ZERO
			visual.rotation = sin(_phase_t * 18.0) * 0.12
			if _phase_t <= 0.0:
				visual.rotation = 0.0
				phase = Phase.IDLE
				_cd = 0.25
				_double = true
	move_and_slide()
	_bounce_walls()
	_face_dir()


func _face_dir() -> void:
	# Art faces right. Flip for left; keep rotation 0 so the 3/4 read stays upright.
	body.flip_h = _dir.x < 0.0
	rotation = 0.0
	lane.rotation = _dir.angle()


func is_enraged() -> bool:
	## After the first bar is gone, Ol' Betsy stays escalated for the rest of the fight.
	return bar_index >= 1


func telegraph_time() -> float:
	## Enraged telegraph is shorter (0.65s) but still a readable lane + glyph.
	if is_enraged():
		return 0.65
	return Tuning.data.boss_telegraph if Tuning.data else 1.0


func charge_mult() -> float:
	## Enraged charges are 1.25× faster (on top of existing _rage).
	return 1.25 if is_enraged() else 1.0


func salvo_count() -> int:
	## Spit / summon: 1 before bar 1, 3 after.
	return 3 if is_enraged() else 1


func _begin_rev() -> void:
	phase = Phase.REV
	_windup = telegraph_time()
	_phase_t = _windup
	var player := Game.player
	if player:
		_dir = (player.global_position - global_position).normalized()
	if _dir == Vector2.ZERO:
		_dir = Vector2.RIGHT
	_build_lane()
	_show_glyph()
	body.play("rev")
	AudioMgr.play(&"tractor_rev", 0.04, -2.0)
	AudioMgr.play(&"boss_telegraph", 0.0, -4.0)
	AudioMgr.duck(0.5, 0.9)
	_cycle += 1
	## After bar 1: always a double charge. Before that, only when the current bar is <45%.
	if is_enraged() or hp / maxf(hp_per_bar, 1.0) < 0.45:
		_double = true


func _rev_fx(_delta: float) -> void:
	if Engine.get_process_frames() % 6 == 0:
		Vfx.smoke(global_position + Vector2(-26, -8) * (Vector2(-1, 1) if _dir.x < 0.0 else Vector2.ONE), 2)


func _aim_length() -> float:
	var arena = Game.boss_arena
	if arena and arena.has_method("is_up") and arena.is_up() and arena.has_method("clamp_point"):
		var hit: Vector2 = arena.clamp_point(global_position + _dir * 1400.0, 40.0)
		return clampf(global_position.distance_to(hit), 280.0, 1400.0)
	var half := Tuning.data.arena_size * 0.5 - 60.0
	var t := 1400.0
	if absf(_dir.x) > 0.05:
		var edge := half if _dir.x > 0.0 else -half
		t = minf(t, absf((edge - global_position.x) / _dir.x))
	if absf(_dir.y) > 0.05:
		var edge_y := half if _dir.y > 0.0 else -half
		t = minf(t, absf((edge_y - global_position.y) / _dir.y))
	return clampf(t, 280.0, 1400.0)


func _ensure_glyph() -> void:
	if _glyph != null:
		return
	_glyph = Sprite2D.new()
	_glyph.name = "WarnGlyph"
	if ResourceLoader.exists(WARN_HEX):
		_glyph.texture = load(WARN_HEX) as Texture2D
	_glyph.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glyph.centered = true
	_glyph.z_index = 24
	_glyph.position = Vector2(0, -92)
	_glyph.scale = Vector2(0.42, 0.42)
	_glyph.visible = false
	_glyph.add_to_group("boss_telegraph")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glyph.material = add
	add_child(_glyph)


func _show_glyph() -> void:
	_ensure_glyph()
	_glyph.visible = true
	_glyph.modulate = Color(0.75, 1.05, 1.15, 0.95)
	_glyph.scale = Vector2(0.28, 0.28)
	var tw := _glyph.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_property(_glyph, "scale", Vector2(0.48, 0.48), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_lane() -> void:
	for c in lane.get_children():
		c.queue_free()
	_lane_fill = null
	_lane_len = _aim_length()
	lane.modulate = Color.WHITE
	lane.rotation = _dir.angle()
	lane.visible = true
	lane.z_index = -2
	lane.add_to_group("boss_telegraph")
	var lane_tex: Texture2D = load(LANE_TEX) as Texture2D if ResourceLoader.exists(LANE_TEX) else null
	var outline := Sprite2D.new()
	outline.texture = lane_tex
	outline.centered = false
	outline.offset = Vector2(0, -32)
	outline.position = Vector2(28, 0)
	outline.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tw := _lane_len / 512.0
	outline.scale = Vector2(tw, 1.15)
	outline.modulate = Color(0.45, 0.92, 1.0, 0.32)
	lane.add_child(outline)
	_lane_fill = Sprite2D.new()
	_lane_fill.texture = lane_tex
	_lane_fill.centered = false
	_lane_fill.offset = Vector2(0, -32)
	_lane_fill.position = Vector2(28, 0)
	_lane_fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lane_fill.scale = Vector2(0.04 * tw, 1.0)
	_lane_fill.modulate = Color(0.55, 1.05, 1.15, 0.55)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lane_fill.material = add
	lane.add_child(_lane_fill)
	var chev_tex: Texture2D = load(CHEVRON) as Texture2D if ResourceLoader.exists(CHEVRON) else null
	var n := clampi(int(_lane_len / 70.0), 4, 14)
	for i in n:
		var s := Sprite2D.new()
		s.texture = chev_tex
		s.centered = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.position = Vector2(48.0 + float(i) * (_lane_len / float(n)), 0)
		s.modulate = Color(0.7, 1.0, 1.1, 0.0)
		s.z_index = -1
		s.set_meta("u", (float(i) + 1.0) / float(n))
		lane.add_child(s)


func _tick_telegraph(_delta: float) -> void:
	var u := 1.0 - clampf(_phase_t / maxf(_windup, 0.05), 0.0, 1.0)
	var tw := _lane_len / 512.0
	if _lane_fill:
		_lane_fill.scale.x = maxf(0.05, tw * u)
		_lane_fill.modulate.a = 0.28 + 0.5 * u
	for c in lane.get_children():
		if c.has_meta("u"):
			var cu := float(c.get_meta("u"))
			(c as CanvasItem).modulate.a = clampf((u - cu * 0.72) * 3.0, 0.0, 0.85)
	if _glyph:
		var pulse := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.014)
		_glyph.scale = Vector2.ONE * (0.42 * pulse)
		_glyph.modulate.a = 0.72 + 0.28 * absf(sin(Time.get_ticks_msec() * 0.01))
		_glyph.position = Vector2(0, -92 + sin(Time.get_ticks_msec() * 0.008) * 3.0)


func clear_telegraph() -> void:
	if lane:
		lane.visible = false
		for c in lane.get_children():
			c.queue_free()
	_lane_fill = null
	if _glyph:
		_glyph.visible = false


func _begin_charge() -> void:
	phase = Phase.CHARGE
	_phase_t = 0.85
	clear_telegraph()
	body.play("charge")
	AudioMgr.play(&"tractor_charge", 0.02, -2.0)
	Vfx.impulse_shake(2.2)


func _begin_skid() -> void:
	phase = Phase.SKID
	_phase_t = 0.4
	velocity *= 0.55
	body.play("skid")
	BossShockwave.spawn(get_tree(), global_position, {"kind": &"dust"})


func _begin_spit() -> void:
	phase = Phase.SPIT
	_phase_t = 0.55
	var player := Game.player
	var base := (player.global_position - global_position).normalized() if player else _dir
	var n := salvo_count()
	for i in n:
		var spread := 0.0 if n <= 1 else (float(i) - float(n - 1) * 0.5) * 0.22
		var d := base.rotated(spread)
		EnemyShot.spawn(get_tree(), global_position + d * 36.0, d, 140.0, {"kind": &"hay", "life": 1.6, "scale": 1.4})
	AudioMgr.play(&"gun_boing", 0.08, -6.0)


func _begin_summon() -> void:
	phase = Phase.SUMMON
	_phase_t = 0.6
	var spawner := get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	if spawner:
		for i in salvo_count():
			spawner.spawn_one()
	AudioMgr.play(&"farmer_grunt", 0.08, -4.0)


func _plow() -> void:
	var farm := Game.live_farm()
	if farm:
		farm.plow_at(global_position, 72.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self or n == null or not is_instance_valid(n):
			continue
		if global_position.distance_squared_to(n.global_position) < 70.0 * 70.0:
			Knock.apply(n, _dir * 320.0)
	var player := Game.player
	if player and is_instance_valid(player) and player.is_alive():
		if global_position.distance_to(player.global_position) < 52.0:
			player.take_damage(1.0, global_position)


func _near_edge() -> bool:
	var arena = Game.boss_arena
	if arena and arena.has_method("is_up") and arena.is_up():
		return arena.near_wall(global_position, 80.0)
	var half := Tuning.data.arena_size * 0.5 - 80.0
	return absf(global_position.x) > half or absf(global_position.y) > half


func _bounce_walls() -> void:
	var arena = Game.boss_arena
	var hit := false
	if arena and arena.has_method("is_up") and arena.is_up():
		var before := global_position
		global_position = arena.clamp_point(global_position, 72.0)
		if global_position.distance_squared_to(before) > 0.5:
			hit = true
			_dir = arena.bounce_dir(global_position, _dir)
	else:
		var half := Tuning.data.arena_size * 0.5 - 40.0
		if absf(global_position.x) > half:
			global_position.x = clampf(global_position.x, -half, half)
			_dir.x *= -1.0
			hit = true
		if absf(global_position.y) > half:
			global_position.y = clampf(global_position.y, -half, half)
			_dir.y *= -1.0
			hit = true
	if get_slide_collision_count() > 0:
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			if col == null:
				continue
			var n := col.get_normal()
			if absf(n.x) > absf(n.y):
				_dir.x = absf(_dir.x) if n.x > 0.0 else -absf(_dir.x)
			else:
				_dir.y = absf(_dir.y) if n.y > 0.0 else -absf(_dir.y)
			hit = true
	if hit and phase == Phase.CHARGE:
		_begin_skid()


func _defeat(_from: Vector2) -> void:
	_dying = true
	phase = Phase.DYING
	velocity = Vector2.ZERO
	set_physics_process(false)
	HitStop.freeze_kill()
	Vfx.impulse_shake(5.0)
	AudioMgr.play(&"boss_defeat", 0.0, -2.0)
	AudioMgr.duck(0.35, 1.4)
	Vfx.electric_burst(global_position, 40)
	Vfx.ash_burst(global_position, 24)
	_fling(HUB, Vector2(-18, 8), 280.0)
	_fling(EXHAUST, Vector2(-24, -6), 240.0)
	_fling(DRIVER, Vector2(10, -16), 340.0)
	Game.register_kill()
	clear_telegraph()
	visible = false
	body.visible = false
	lane.visible = false
	modulate.a = 0.0
	Game.notify_boss_defeated(self)
	queue_free()
