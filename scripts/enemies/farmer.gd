class_name Farmer
extends CharacterBody2D
## Pickaxe farmer — the one enemy this prototype exists to kill satisfyingly.

enum Phase { CHASE, WINDUP, SWING, STAGGER, DYING }

const FRAMES_DIR := "res://art/characters/farmer"
const HAT_TEX := "res://art/characters/farmer/hat.png"
const HAT_CROOKED := "res://art/characters/farmer/hat_crooked.png"
const PICK_TEX := "res://art/characters/farmer/pickaxe.png"

@onready var visual: Node2D = $Visual
@onready var body: AnimatedSprite2D = $Visual/Body
@onready var hat: Sprite2D = $Visual/Hat
@onready var pickaxe: Sprite2D = $Visual/Pickaxe
@onready var lightning: AnimatedSprite2D = $Visual/Lightning
@onready var skeleton: AnimatedSprite2D = $Visual/Skeleton
@onready var shadow: Sprite2D = $Shadow
@onready var hurtbox: Area2D = $Hurtbox

var _skel_zap: SpriteFrames
var _skel_green: SpriteFrames
var hp: float
var max_hp: float
var data: EnemyData
var phase: Phase = Phase.CHASE
var _stage: int = 1
var _stagger_left: float = 0.0
var _windup_left: float = 0.0
var _swing_left: float = 0.0
var _cooldown: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _wobble_t: float = 0.0
var _squash: float = 0.0
var _flash: float = 0.0
var _hat_on: bool = true
var _hat_popping: bool = false
var _pick_on: bool = true
var _hit_this_swing: bool = false
var _fx_mat: ShaderMaterial
var _dying: bool = false
var _targetable: bool = true
var _rest_callback: Callable
var _panic_flick: float = 0.0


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
		"swing": [4, 14.0],
		"stagger": [3, 10.0],
		"twitch": [4, 16.0],
	}, {"windup": false, "swing": false, "stagger": false})
	lightning.sprite_frames = FrameSheets.from_folder(FRAMES_DIR, {"lightning": [4, 18.0]})
	_skel_zap = FrameSheets.from_folder(FRAMES_DIR, {"skeleton": [4, 14.0]})
	_skel_green = FrameSheets.from_folder(FRAMES_DIR, {"skeleton_green": [4, 16.0]})
	skeleton.sprite_frames = _skel_zap
	hat.texture = load(HAT_TEX)
	pickaxe.texture = load(PICK_TEX)
	lightning.visible = false
	skeleton.visible = false
	lightning.z_index = 3
	skeleton.z_index = 4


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
	_swing_left = 0.0
	_cooldown = randf_range(0.1, 0.4)
	_knockback = Vector2.ZERO
	_wobble_t = randf() * TAU
	_squash = 0.0
	_flash = 0.0
	_hat_on = true
	_hat_popping = false
	_pick_on = true
	_dying = false
	_targetable = true
	_panic_flick = 0.0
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
	pickaxe.visible = true
	pickaxe.position = Vector2(14, -4)
	pickaxe.rotation = -0.6
	lightning.visible = false
	skeleton.visible = false
	body.visible = true
	visual.position = Vector2.ZERO
	if _skel_zap:
		skeleton.sprite_frames = _skel_zap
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


func take_hit(amount: float, from: Vector2, chained: bool = false) -> void:
	if _dying or not _targetable:
		return
	var t := Tuning.data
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
	if _hat_on:
		_pop_hat()
	if Tuning.data.kill_finisher == "disintegrate":
		_begin_disintegrate()
	else:
		_begin_electric()


func _begin_electric() -> void:
	lightning.visible = true
	lightning.play("lightning")
	skeleton.sprite_frames = _skel_zap
	skeleton.visible = true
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


func _finish_kill(kind: StringName = &"electric") -> void:
	if not is_inside_tree():
		return
	body.visible = true
	skeleton.visible = false
	lightning.visible = false
	visual.position = Vector2.ZERO
	if kind == &"disintegrate":
		Vfx.green_crumble(global_position, Tuning.data.stage3_burst_particles + 8)
		AudioMgr.play(&"disintegrate", 0.04)
		modulate = Color(0.55, 1.0, 0.78, 1)
	else:
		Vfx.electric_burst(global_position, Tuning.data.stage3_burst_particles)
		AudioMgr.play(&"electric_burst", 0.05)
	if _pick_on:
		_pick_on = false
		pickaxe.visible = false
		_spawn_prop(load(PICK_TEX) as Texture2D, pickaxe.global_position, _knockback.normalized() if _knockback.length() > 0.1 else Vector2.RIGHT, 240.0)
	Game.register_kill()
	Vfx.kill_pop(global_position + Vector2(0, -24), Game.combo)
	var tw := create_tween()
	if kind == &"disintegrate":
		tw.tween_property(self, "scale", Vector2(0.35, 0.15), 0.22)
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
	if _dying:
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
			_aim_pickaxe(-2.1)
			if _windup_left <= 0.0:
				phase = Phase.SWING
				_swing_left = t.farmer_swing
				_hit_this_swing = false
				body.play("swing")
				AudioMgr.play(&"pickaxe_swing", 0.08, -3.0)
		Phase.SWING:
			_swing_left -= delta
			velocity = Vector2.ZERO
			var u := 1.0 - clampf(_swing_left / maxf(t.farmer_swing, 0.01), 0.0, 1.0)
			_aim_pickaxe(lerp(-2.1, 1.4, u))
			if not _hit_this_swing and u > 0.35:
				_try_melee()
			if _swing_left <= 0.0:
				phase = Phase.CHASE
				_cooldown = t.farmer_attack_cooldown
				body.play("limp" if _stage >= 2 else "run")
				pickaxe.rotation = -0.6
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
	# limp hitch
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


func _aim_pickaxe(angle: float) -> void:
	pickaxe.rotation = angle
	pickaxe.position = Vector2(12, -6).rotated(angle * 0.15)


func _try_melee() -> void:
	var player := Game.player
	if player == null or not is_instance_valid(player):
		return
	if global_position.distance_to(player.global_position) <= Tuning.data.farmer_attack_range + 10.0:
		_hit_this_swing = true
		player.take_damage(Tuning.data.farmer_damage, global_position)


func _rest() -> void:
	scale = Vector2.ONE
	modulate = Color.WHITE
	set_physics_process(false)
	visible = false
	if _rest_callback.is_valid():
		_rest_callback.call(self)
	else:
		queue_free()
