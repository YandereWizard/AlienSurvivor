class_name Farmer
extends CharacterBody2D
## Pitchfork farmer — wind-up then a forward jab. Cartoon deaths only.

enum Phase { CHASE, WINDUP, JAB, STAGGER, DYING }

const FRAMES_DIR := "res://art/characters/farmer"
const HAT_TEX := "res://art/characters/farmer/hat.png"
const HAT_CROOKED := "res://art/characters/farmer/hat_crooked.png"
const HAT_FRAZZLED := "res://art/characters/farmer/hat_frazzled.png"
const FORK_TEX := "res://art/characters/farmer/pitchfork.png"
const ICE_TEX := "res://art/characters/farmer/ice_overlay.png"

@onready var visual: Node2D = $Visual
@onready var body: AnimatedSprite2D = $Visual/Body
@onready var hat: Sprite2D = $Visual/Hat
@onready var pitchfork: Sprite2D = $Visual/Pitchfork
@onready var lightning: AnimatedSprite2D = $Visual/Lightning
@onready var skeleton: AnimatedSprite2D = $Visual/Skeleton
@onready var ice: Sprite2D = $Visual/Ice
@onready var stun_fx: Sprite2D = $Visual/Stun
@onready var mark_fx: Sprite2D = $Visual/Mark
@onready var shadow: Sprite2D = $Shadow
@onready var hurtbox: Area2D = $Hurtbox

var _skel_zap: SpriteFrames
var _skel_green: SpriteFrames
var _skel_blue: SpriteFrames
var hp: float
var max_hp: float
var data: EnemyData
var phase: Phase = Phase.CHASE
var _stage: int = 1
var _stagger_left: float = 0.0
var _windup_left: float = 0.0
var _jab_left: float = 0.0
var _cooldown: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _wobble_t: float = 0.0
var _squash: float = 0.0
var _flash: float = 0.0
var _hat_on: bool = true
var _hat_popping: bool = false
var _fork_on: bool = true
var _hit_this_jab: bool = false
var _fx_mat: ShaderMaterial
var _dying: bool = false
var _targetable: bool = true
var _rest_callback: Callable
var _panic_flick: float = 0.0
var _pending_effect: StringName = &"cooked"
var _frozen: bool = false
var _slow_left: float = 0.0
var _cooked: bool = false
var _xp_dropped: bool = false
var _stun_left: float = 0.0
var _marked: bool = false


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	_setup_frames()
	_setup_shader()
	if data == null:
		data = load("res://data/enemies/farmer.tres") as EnemyData
	reset_farmer()


func _setup_frames() -> void:
	body.sprite_frames = FrameSheets.from_folder(FRAMES_DIR, {
		"idle": [4, 5.0],
		"run": [6, 12.0],
		"limp": [6, 9.0],
		"windup": [4, 10.0],
		"jab": [4, 16.0],
		"swing": [4, 14.0],
		"stagger": [3, 10.0],
		"twitch": [4, 16.0],
	}, {"windup": false, "jab": false, "swing": false, "stagger": false})
	lightning.sprite_frames = FrameSheets.from_folder(FRAMES_DIR, {"lightning": [4, 18.0]})
	_skel_zap = FrameSheets.from_folder(FRAMES_DIR, {"skeleton": [4, 14.0]})
	_skel_green = FrameSheets.from_folder(FRAMES_DIR, {"skeleton_green": [4, 16.0]})
	if ResourceLoader.exists("res://art/characters/farmer/skeleton_blue_0.png"):
		_skel_blue = FrameSheets.from_folder(FRAMES_DIR, {"skeleton_blue": [4, 16.0]})
	else:
		_skel_blue = _skel_zap
	skeleton.sprite_frames = _skel_blue
	hat.texture = load(HAT_TEX)
	pitchfork.texture = load(FORK_TEX)
	if ResourceLoader.exists(ICE_TEX):
		ice.texture = load(ICE_TEX) as Texture2D
	lightning.visible = false
	skeleton.visible = false
	ice.visible = false
	if stun_fx:
		stun_fx.visible = false
		if ResourceLoader.exists("res://art/vfx/stun_star.png"):
			stun_fx.texture = load("res://art/vfx/stun_star.png") as Texture2D
	if mark_fx:
		mark_fx.visible = false
		if ResourceLoader.exists("res://art/vfx/mark.png"):
			mark_fx.texture = load("res://art/vfx/mark.png") as Texture2D
	lightning.z_index = 3
	skeleton.z_index = 4
	ice.z_index = 5


func _setup_shader() -> void:
	var sh: Shader = load("res://shaders/hit_flash.gdshader")
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = sh
	body.material = _fx_mat
	skeleton.material = _fx_mat


func configure(p_data: EnemyData, on_rest: Callable) -> void:
	data = p_data
	_rest_callback = on_rest


func reset_farmer() -> void:
	var t := Tuning.data
	max_hp = t.farmer_max_hp
	hp = max_hp
	phase = Phase.CHASE
	_stage = 1
	_stagger_left = 0.0
	_windup_left = 0.0
	_jab_left = 0.0
	_cooldown = randf_range(0.1, 0.4)
	_knockback = Vector2.ZERO
	_wobble_t = randf() * TAU
	_squash = 0.0
	_flash = 0.0
	_hat_on = true
	_hat_popping = false
	_fork_on = true
	_dying = false
	_targetable = true
	_panic_flick = 0.0
	_pending_effect = &"cooked"
	_frozen = false
	_slow_left = 0.0
	_cooked = false
	_xp_dropped = false
	_stun_left = 0.0
	_marked = false
	visible = true
	modulate = Color.WHITE
	scale = Vector2.ONE
	visual.modulate = Color.WHITE
	visual.rotation = 0.0
	visual.scale = Vector2.ONE
	hat.visible = true
	hat.texture = load(HAT_TEX)
	hat.rotation = 0.0
	hat.position = Vector2(0, -22)
	pitchfork.visible = true
	pitchfork.position = Vector2(14, -4)
	pitchfork.rotation = -0.35
	lightning.visible = false
	skeleton.visible = false
	ice.visible = false
	if stun_fx:
		stun_fx.visible = false
	if mark_fx:
		mark_fx.visible = false
	body.visible = true
	visual.position = Vector2.ZERO
	if _skel_blue:
		skeleton.sprite_frames = _skel_blue
	if _fx_mat:
		_fx_mat.set_shader_parameter("flash", 0.0)
		_fx_mat.set_shader_parameter("tint_amount", 0.0)
		_fx_mat.set_shader_parameter("lightning", 0.0)
	body.play("run")
	set_physics_process(true)


func is_targetable() -> bool:
	return _targetable and not _dying and visible


func damage_stage() -> int:
	return 3 if _dying else _stage


func is_dying() -> bool:
	return _dying


func is_stunned() -> bool:
	return _stun_left > 0.0


func is_elite() -> bool:
	return false


func apply_stun(seconds: float = -1.0) -> void:
	var dur := seconds if seconds > 0.0 else Tuning.data.stun_time
	_stun_left = maxf(_stun_left, dur)
	if stun_fx:
		stun_fx.visible = true
	AudioMgr.play(&"hit", 0.04, -4.0)


func take_hit(amount: float, from: Vector2, chained: bool = false, effect: StringName = &"cooked", status: Dictionary = {}) -> void:
	if _dying or not _targetable:
		return
	var t := Tuning.data
	_pending_effect = effect
	if bool(status.get("stun", false)):
		apply_stun()
	if bool(status.get("mark", false)):
		_marked = true
		if mark_fx:
			mark_fx.visible = true
	if bool(status.get("disintegrate", false)) and not is_elite():
		hp = 0.0
		_pending_effect = &"disintegrate"
		var dir_x := (global_position - from).normalized()
		if dir_x == Vector2.ZERO:
			dir_x = Vector2.RIGHT
		_begin_stage3(dir_x)
		return
	var applying_freeze := bool(status.get("freeze", false))
	if _frozen:
		hp = 0.0
		var dir_f := (global_position - from).normalized()
		if dir_f == Vector2.ZERO:
			dir_f = Vector2.RIGHT.rotated(randf() * TAU)
		_pending_effect = &"ice"
		_begin_stage3(dir_f)
		return
	if applying_freeze:
		_frozen = true
		ice.visible = true
		AudioMgr.play(&"freeze", 0.06, -4.0)
	var slow_for := float(status.get("slow", 0.0))
	if slow_for > 0.0 and not applying_freeze:
		_slow_left = maxf(_slow_left, slow_for)
		if _fx_mat:
			_fx_mat.set_shader_parameter("tint_amount", 0.35)
			_fx_mat.set_shader_parameter("tint_color", Color(0.55, 0.88, 1.0, 1))

	if _marked:
		amount *= 1.25
	hp = maxf(hp - amount, 0.0)
	var dir := (global_position - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
	var kb := t.knockback_kill if hp <= 0.0 else t.knockback_hit
	if chained:
		kb *= 0.7
	_knockback = dir * kb
	Vfx.damage_number(global_position + Vector2(0, -18), amount, hp <= 0.0 or _stage >= 2)

	if hp <= 0.0:
		_begin_stage3(dir)
		return

	var ratio := hp / maxf(max_hp, 1.0)
	if _stage == 1 and ratio <= t.stage2_hp_ratio:
		_enter_stage2(dir)
	else:
		_play_stage1()


func _play_stage1() -> void:
	var t := Tuning.data
	_flash = t.stage1_flash_duration
	_squash = t.stage1_squash
	_stagger_left = t.stage1_stagger
	phase = Phase.STAGGER
	body.play("stagger")
	AudioMgr.play(&"hit", 0.12, -2.0)
	Vfx.sparks(global_position + Vector2(0, -8), t.stage1_sparks)
	if _fx_mat:
		_fx_mat.set_shader_parameter("flash", 1.0)


func _enter_stage2(_dir: Vector2) -> void:
	_stage = 2
	_play_stage1()
	HitStop.freeze_big_hit()
	Vfx.impulse_shake(Tuning.data.shake_hit)
	Vfx.smoke(global_position + Vector2(0, -6), Tuning.data.stage2_smoke)
	AudioMgr.play(&"farmer_yelp", 0.1)
	_hat_popping = true
	hat.texture = load(HAT_CROOKED)
	hat.rotation = -0.45
	var delay := Tuning.data.stage2_hat_pop_delay
	get_tree().create_timer(delay, true, false, true).timeout.connect(_pop_hat, CONNECT_ONE_SHOT)
	if _fx_mat:
		_fx_mat.set_shader_parameter("tint_amount", 0.55)
		_fx_mat.set_shader_parameter("tint_color", Color(0.95, 0.72, 0.78, 1))


func _pop_hat() -> void:
	if not _hat_on or _dying:
		return
	_hat_on = false
	hat.visible = false
	_hat_popping = false
	AudioMgr.play(&"hat_pop", 0.06)
	_spawn_prop(load(HAT_TEX) as Texture2D, hat.global_position, Vector2.UP.rotated(randf_range(-0.6, 0.6)), 210.0)
	Vfx.smoke(hat.global_position, 3)


func _resolve_effect() -> StringName:
	var ov := Tuning.data.kill_finisher
	if ov != "weapon" and ov != "":
		return StringName(ov)
	if _pending_effect != &"":
		return _pending_effect
	return &"cooked"


func _begin_stage3(dir: Vector2) -> void:
	_dying = true
	_targetable = false
	phase = Phase.DYING
	velocity = Vector2.ZERO
	_knockback = dir * Tuning.data.knockback_kill
	HitStop.freeze_kill()
	Vfx.impulse_shake(Tuning.data.shake_kill)
	AudioMgr.play(&"farmer_yelp", 0.08, -1.0)
	body.play("twitch")
	_drop_xp()
	var kind := _resolve_effect()
	if kind == &"ice":
		_begin_ice()
	elif kind == &"disintegrate":
		if _hat_on:
			_pop_hat()
		_begin_disintegrate()
	elif kind == &"electric":
		if _hat_on:
			_pop_hat()
		_begin_electric()
	else:
		_begin_cooked()


func _drop_xp() -> void:
	if _xp_dropped:
		return
	_xp_dropped = true
	var v := Tuning.data.farmer_xp
	if data and data.xp_value > 0:
		v = float(data.xp_value)
	XpGem.spawn(get_tree(), global_position + Vector2(0, -8), v)


func _begin_cooked() -> void:
	lightning.visible = true
	lightning.play("lightning")
	skeleton.sprite_frames = _skel_blue
	skeleton.visible = true
	if skeleton.sprite_frames and skeleton.sprite_frames.has_animation("skeleton_blue"):
		skeleton.play("skeleton_blue")
	elif skeleton.sprite_frames and skeleton.sprite_frames.has_animation("skeleton"):
		skeleton.play("skeleton")
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 1.0)
		_fx_mat.set_shader_parameter("flash", 0.4)
		_fx_mat.set_shader_parameter("flash_color", Color(0.55, 0.85, 1.0, 1))
	var skel := Tuning.data.stage3_skeleton_time
	_twitch_loop(skel)
	get_tree().create_timer(skel, true, false, true).timeout.connect(_begin_cooked_char, CONNECT_ONE_SHOT)


func _begin_cooked_char() -> void:
	if not is_inside_tree() or not _dying:
		return
	_cooked = true
	lightning.visible = false
	skeleton.visible = false
	body.visible = true
	visual.position = Vector2.ZERO
	# Soot-dark, frazzled hat, dazed wobble.
	visual.modulate = Color(0.28, 0.26, 0.24, 1)
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 0.0)
		_fx_mat.set_shader_parameter("flash", 0.0)
		_fx_mat.set_shader_parameter("tint_amount", 0.7)
		_fx_mat.set_shader_parameter("tint_color", Color(0.18, 0.16, 0.16, 1))
	if _hat_on:
		hat.visible = true
		if ResourceLoader.exists(HAT_FRAZZLED):
			hat.texture = load(HAT_FRAZZLED) as Texture2D
		hat.rotation = 0.5
	Vfx.smoke(global_position + Vector2(0, -10), 6)
	AudioMgr.play(&"cooked", 0.05, -2.0)
	var cooked_t := Tuning.data.cooked_time
	_cooked_wobble(cooked_t)
	get_tree().create_timer(cooked_t, true, false, true).timeout.connect(_finish_kill.bind(&"cooked"), CONNECT_ONE_SHOT)


func _cooked_wobble(remaining: float) -> void:
	if remaining <= 0.0 or not is_inside_tree():
		return
	visual.rotation = sin(Time.get_ticks_msec() * 0.02) * 0.35
	visual.position = Vector2(sin(remaining * 18.0) * 3.0, 0)
	if fmod(remaining, 0.12) < 0.04:
		Vfx.smoke(global_position + Vector2(randf_range(-6, 6), -8), 1)
	var again := func() -> void:
		_cooked_wobble(remaining - 0.05)
	get_tree().create_timer(0.05, true, false, true).timeout.connect(again, CONNECT_ONE_SHOT)


func _begin_electric() -> void:
	lightning.visible = true
	lightning.play("lightning")
	skeleton.sprite_frames = _skel_blue
	skeleton.visible = true
	if skeleton.sprite_frames and skeleton.sprite_frames.has_animation("skeleton_blue"):
		skeleton.play("skeleton_blue")
	else:
		skeleton.play("skeleton")
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 1.0)
		_fx_mat.set_shader_parameter("flash", 0.35)
		_fx_mat.set_shader_parameter("flash_color", Color(1, 1, 1, 1))
	var skel := Tuning.data.stage3_skeleton_time
	_twitch_loop(skel)
	get_tree().create_timer(skel, true, false, true).timeout.connect(_finish_kill.bind(&"electric"), CONNECT_ONE_SHOT)


func _begin_disintegrate() -> void:
	lightning.visible = false
	skeleton.sprite_frames = _skel_green
	skeleton.visible = true
	skeleton.play("skeleton_green")
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 0.0)
		_fx_mat.set_shader_parameter("flash", 0.55)
		_fx_mat.set_shader_parameter("flash_color", Color(0.36, 0.88, 0.66, 1))
	var n := Tuning.data.disintegrate_flickers * 2
	_xray_flicker(n, Tuning.data.disintegrate_flicker_s)


func _begin_ice() -> void:
	ice.visible = true
	body.visible = true
	skeleton.visible = false
	lightning.visible = false
	if _fx_mat:
		_fx_mat.set_shader_parameter("flash", 0.4)
		_fx_mat.set_shader_parameter("flash_color", Color(0.7, 0.95, 1.0, 1))
		_fx_mat.set_shader_parameter("tint_amount", 0.65)
		_fx_mat.set_shader_parameter("tint_color", Color(0.55, 0.88, 1.0, 1))
	AudioMgr.play(&"freeze", 0.04, -2.0)
	get_tree().create_timer(0.12, true, false, true).timeout.connect(_finish_kill.bind(&"ice"), CONNECT_ONE_SHOT)


func _twitch_loop(remaining: float) -> void:
	if remaining <= 0.0 or not is_inside_tree():
		return
	visual.position = Vector2(randf_range(-3, 3), randf_range(-2, 2))
	skeleton.visible = not skeleton.visible
	body.visible = not skeleton.visible
	var again := func() -> void:
		_twitch_loop(remaining - 0.04)
	get_tree().create_timer(0.04, true, false, true).timeout.connect(again, CONNECT_ONE_SHOT)


func _xray_flicker(left: int, step: float) -> void:
	if not is_inside_tree():
		return
	if left <= 0:
		_finish_kill(&"disintegrate")
		return
	var show_bones := left % 2 == 0
	skeleton.visible = show_bones
	body.visible = not show_bones
	visual.position = Vector2(randf_range(-3, 3), randf_range(-2, 2))
	var nxt := _xray_flicker.bind(left - 1, step)
	get_tree().create_timer(step, true, false, true).timeout.connect(nxt, CONNECT_ONE_SHOT)


func _finish_kill(kind: StringName = &"cooked") -> void:
	if not is_inside_tree():
		return
	body.visible = true
	skeleton.visible = false
	lightning.visible = false
	visual.position = Vector2.ZERO
	if _fork_on:
		_fork_on = false
		pitchfork.visible = false
		_spawn_prop(load(FORK_TEX) as Texture2D, pitchfork.global_position, _knockback.normalized() if _knockback.length() > 0.1 else Vector2.RIGHT, 240.0)
	if kind == &"disintegrate":
		Vfx.green_crumble(global_position, Tuning.data.stage3_burst_particles + 8)
		AudioMgr.play(&"disintegrate", 0.04)
		modulate = Color(0.55, 1.0, 0.78, 1)
	elif kind == &"ice":
		Vfx.ice_burst(global_position, Tuning.data.stage3_burst_particles + 6)
		AudioMgr.play(&"ice_shatter", 0.04)
		ice.visible = false
		if _hat_on:
			_hat_on = false
			hat.visible = false
			_spawn_prop(load(HAT_TEX) as Texture2D, hat.global_position, Vector2.UP, 160.0)
	elif kind == &"cooked":
		Vfx.ash_burst(global_position, Tuning.data.stage3_burst_particles)
		Vfx.electric_burst(global_position, int(Tuning.data.stage3_burst_particles * 0.45))
		AudioMgr.play(&"electric_burst", 0.05)
		if _hat_on:
			_hat_on = false
			hat.visible = false
			var hat_tex := load(HAT_FRAZZLED) as Texture2D if ResourceLoader.exists(HAT_FRAZZLED) else load(HAT_TEX) as Texture2D
			_spawn_prop(hat_tex, hat.global_position, Vector2.UP.rotated(0.3), 180.0)
	else:
		Vfx.electric_burst(global_position, Tuning.data.stage3_burst_particles)
		AudioMgr.play(&"electric_burst", 0.05)
	Game.register_kill()
	Vfx.kill_pop(global_position + Vector2(0, -24), Game.combo)
	var tw := create_tween()
	if kind == &"disintegrate":
		tw.tween_property(self, "scale", Vector2(0.35, 0.15), 0.22)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.22)
	elif kind == &"ice":
		tw.tween_property(self, "scale", Vector2(1.15, 0.4), 0.08)
		tw.tween_property(self, "scale", Vector2(0.2, 0.2), 0.16)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	elif kind == &"cooked":
		tw.tween_property(self, "rotation", 1.2, 0.16)
		tw.parallel().tween_property(self, "scale", Vector2(0.4, 0.2), 0.22)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.22)
	else:
		tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(_rest)


func _spawn_prop(tex: Texture2D, origin: Vector2, dir: Vector2, impulse: float) -> void:
	var layer := get_tree().get_first_node_in_group("prop_layer")
	if layer == null:
		layer = get_parent()
	var p := TumbleProp.new()
	layer.add_child(p)
	p.kick(tex, origin, dir, impulse)


func _physics_process(delta: float) -> void:
	var t := Tuning.data
	_wobble_t += delta * (10.0 if _stage >= 2 else 8.0)
	if _flash > 0.0:
		_flash -= delta
		if _fx_mat:
			_fx_mat.set_shader_parameter("flash", clampf(_flash / maxf(t.stage1_flash_duration, 0.01), 0.0, 1.0))
	_squash = move_toward(_squash, 0.0, delta * 3.5)
	var sx := 1.0 + _squash
	var sy := 1.0 - _squash * 0.85
	_slow_left = maxf(_slow_left - delta, 0.0)

	if _dying:
		_apply_knockback(delta)
		move_and_slide()
		return

	if _frozen:
		velocity = Vector2.ZERO
		ice.visible = true
		visual.scale = Vector2(sx, sy)
		move_and_slide()
		return

	if _stun_left > 0.0:
		_stun_left -= delta
		velocity = Vector2.ZERO
		if stun_fx:
			stun_fx.visible = true
			stun_fx.rotation += delta * 6.0
			stun_fx.position = Vector2(0, -28)
		if _stun_left <= 0.0 and stun_fx:
			stun_fx.visible = false
		_apply_knockback(delta)
		move_and_slide()
		return

	var wob := 0.0
	if _stage >= 2:
		wob = sin(_wobble_t * 1.6) * t.stage2_wobble
		_panic_flick -= delta
		if _panic_flick <= 0.0:
			_panic_flick = randf_range(0.18, 0.4)
			visual.rotation = randf_range(-0.2, 0.2)
		if fmod(_wobble_t, 0.55) < delta:
			Vfx.smoke(global_position + Vector2(randf_range(-6, 6), 4), 1)
	else:
		wob = sin(_wobble_t) * t.farmer_wobble
		visual.rotation = move_toward(visual.rotation, 0.0, delta * 4.0)

	visual.scale = Vector2(sx, sy)
	visual.rotation = lerp(visual.rotation, wob, 0.4)

	if _hat_on and _stage >= 2 and not _hat_popping:
		hat.rotation = sin(_wobble_t * 2.0) * 0.5

	_apply_knockback(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)

	match phase:
		Phase.STAGGER:
			_stagger_left -= delta
			velocity = _knockback
			if _stagger_left <= 0.0:
				phase = Phase.CHASE
				body.play("limp" if _stage >= 2 else "run")
		Phase.WINDUP:
			_windup_left -= delta
			velocity = Vector2.ZERO
			var wu := 1.0 - clampf(_windup_left / maxf(t.farmer_windup, 0.01), 0.0, 1.0)
			_pose_fork(wu, 0.0)
			if _windup_left <= 0.0:
				phase = Phase.JAB
				_jab_left = t.farmer_jab
				_hit_this_jab = false
				if body.sprite_frames and body.sprite_frames.has_animation("jab"):
					body.play("jab")
				else:
					body.play("swing")
				AudioMgr.play(&"pitchfork_jab", 0.08, -3.0)
		Phase.JAB:
			_jab_left -= delta
			var u := 1.0 - clampf(_jab_left / maxf(t.farmer_jab, 0.01), 0.0, 1.0)
			_pose_fork(1.0, u)
			# Lunge a few pixels with the thrust.
			var player := Game.player
			if player and is_instance_valid(player):
				var jab_dir := (player.global_position - global_position).normalized()
				velocity = jab_dir * (t.farmer_jab_reach * 8.0) * (1.0 if u < 0.55 else 0.15)
			if not _hit_this_jab and u > 0.28:
				_try_melee()
			if _jab_left <= 0.0:
				phase = Phase.CHASE
				_cooldown = t.farmer_attack_cooldown
				body.play("limp" if _stage >= 2 else "run")
				pitchfork.rotation = -0.35
				pitchfork.position = Vector2(14, -4)
		Phase.CHASE:
			_chase(delta, t)

	_separate(delta, t)
	move_and_slide()
	var half := t.arena_size * 0.5 - 8.0
	global_position.x = clampf(global_position.x, -half, half)
	global_position.y = clampf(global_position.y, -half, half)
	_face_player()


func _chase(_delta: float, t: GameTuning) -> void:
	var player := Game.player
	if player == null or not is_instance_valid(player) or not player.is_alive():
		velocity = Vector2.ZERO
		return
	var to_p: Vector2 = player.global_position - global_position
	var dist := to_p.length()
	var speed := t.farmer_limp_speed if _stage >= 2 else t.farmer_speed
	if _slow_left > 0.0:
		speed *= 0.42
	if dist < t.farmer_attack_range and _cooldown <= 0.0:
		phase = Phase.WINDUP
		_windup_left = t.farmer_windup
		body.play("windup")
		AudioMgr.play(&"farmer_grunt", 0.12, -6.0)
		velocity = Vector2.ZERO
		return
	if dist > 1.0:
		velocity = to_p.normalized() * speed + _knockback
	else:
		velocity = _knockback
	if _stage >= 2 and fmod(_wobble_t, 0.7) < 0.12:
		velocity *= 0.35


func _separate(_delta: float, t: GameTuning) -> void:
	var push := Vector2.ZERO
	var r := t.farmer_separation
	var r2 := r * r
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self or n == null or not is_instance_valid(n):
			continue
		var d: Vector2 = global_position - n.global_position
		var ds := d.length_squared()
		if ds < r2 and ds > 0.001:
			push += d.normalized() * (1.0 - sqrt(ds) / r)
	velocity += push * t.farmer_separation_force


func _apply_knockback(delta: float) -> void:
	velocity += _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, Tuning.data.knockback_decay * 60.0 * delta)


func _face_player() -> void:
	var player := Game.player
	if player == null:
		return
	var dx: float = player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		visual.scale.x = absf(visual.scale.x) * (1.0 if dx >= 0.0 else -1.0)


func _pose_fork(wind: float, thrust: float) -> void:
	# Wind-up pulls the fork back; jab thrusts it forward past the farmer.
	var reach := Tuning.data.farmer_jab_reach
	pitchfork.rotation = lerp(-0.35, -2.2, wind) + thrust * 2.0
	pitchfork.position = Vector2(12.0 - wind * 16.0 + thrust * (18.0 + reach), -6.0 + wind * 4.0)


func _try_melee() -> void:
	var player := Game.player
	if player == null or not is_instance_valid(player):
		return
	var reach := Tuning.data.farmer_attack_range + Tuning.data.farmer_jab_reach
	if global_position.distance_to(player.global_position) <= reach + 8.0:
		_hit_this_jab = true
		player.take_damage(Tuning.data.farmer_damage, global_position)


func _rest() -> void:
	scale = Vector2.ONE
	rotation = 0.0
	modulate = Color.WHITE
	set_physics_process(false)
	visible = false
	if _rest_callback.is_valid():
		_rest_callback.call(self)
	else:
		queue_free()
