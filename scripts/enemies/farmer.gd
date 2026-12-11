class_name Farmer
extends CharacterBody2D
## Pitchfork farmer — wind-up then a forward jab. Cartoon deaths only.

enum Phase { CHASE, WINDUP, JAB, AIM, FIRE, STRAFE, STAGGER, DYING }

const FRAMES_DIR := "res://art/characters/farmer"
const HAT_TEX := "res://art/characters/farmer/hat.png"
const HAT_CROOKED := "res://art/characters/farmer/hat_crooked.png"
const HAT_FRAZZLED := "res://art/characters/farmer/hat_frazzled.png"
const FORK_TEX := "res://art/characters/farmer/pitchfork.png"
const ICE_TEX := "res://art/characters/farmer/ice_overlay.png"
const ART_SCALE := 0.5
const CANVAS := Vector2(234, 316)
const ANCHOR := Vector2(117, 273)
const ARMED_CANVAS := Vector2(336, 296)
const ARMED_ANCHOR := Vector2(168, 286)
const POLICE_CANVAS := Vector2(296, 280)
const POLICE_ANCHOR := Vector2(148, 270)
const GUN_TEX := {
	&"blunderbuss": "res://art/characters/farmer/blunderbuss.png",
	&"rifle": "res://art/characters/farmer/rifle.png",
	&"shotgun": "res://art/characters/farmer/shotgun.png",
	&"pistol": "res://art/characters/police/pistol.png",
}

@onready var visual: Node2D = $Visual
@onready var body: AnimatedSprite2D = $Visual/Body
@onready var hat: Sprite2D = $Visual/Hat
@onready var pitchfork: Sprite2D = $Visual/Pitchfork
@onready var lightning: AnimatedSprite2D = $Visual/Lightning
@onready var skeleton: AnimatedSprite2D = $Visual/Skeleton
@onready var ice: Sprite2D = $Visual/Ice
@onready var stun_fx: Sprite2D = $Visual/Stun
@onready var mark_fx: Sprite2D = $Visual/Mark
@onready var shades: Sprite2D = get_node_or_null("Visual/Sunglasses")
@onready var aim_line: Line2D = get_node_or_null("AimLine")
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
var _jiggle: Vector2 = Vector2.ZERO
var _idle_phase: float = 0.0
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
var _slow_remain: float = 1.0
var _vuln: float = 1.0
var _cooked: bool = false
var _xp_dropped: bool = false
var _stun_left: float = 0.0
var _marked: bool = false
var _role: StringName = &"melee"
var _gun_kind: StringName = &""
var _aim_left: float = 0.0
var _burst_left: int = 0
var _flank: Vector2 = Vector2.ZERO
var _shades_on: bool = false
var _flip: bool = false
var _kit_dir: String = FRAMES_DIR
var _canvas: Vector2 = CANVAS
var _anchor: Vector2 = ANCHOR


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 4
	_setup_frames()
	_setup_shader()
	if data == null:
		data = load("res://data/enemies/farmer.tres") as EnemyData
	if aim_line:
		aim_line.visible = false
		aim_line.width = 2.0
		aim_line.default_color = Color(0.95, 0.48, 0.22, 0.9)
	if shadow:
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.55)
		shadow.scale = Vector2(1.15, 0.55)
	reset_farmer()


func _folder_for_kit() -> String:
	if _role == &"police":
		var letter := "a"
		match clampi(data.body_variant if data else 0, 0, 2):
			1:
				letter = "b"
			2:
				letter = "c"
		return "res://art/characters/police/%s" % letter
	if _role == &"gun" or _role == &"ranged":
		match _gun_kind:
			&"rifle":
				return "res://art/characters/farmer_armed/b"
			&"shotgun":
				return "res://art/characters/farmer_armed/c"
			_:
				return "res://art/characters/farmer_armed/a"
	return FRAMES_DIR


func _setup_frames() -> void:
	_kit_dir = _folder_for_kit()
	if _role == &"police":
		_canvas = POLICE_CANVAS
		_anchor = POLICE_ANCHOR
	elif _role == &"melee":
		_canvas = CANVAS
		_anchor = ANCHOR
	else:
		_canvas = ARMED_CANVAS
		_anchor = ARMED_ANCHOR
	var specs := {
		"idle": [6, 6.0, "run"],
		"run": [6, 12.0],
		"limp": [6, 9.0 if _role == &"melee" else 12.0, "stage2_run"],
		"stagger": [2, 12.0, "hit"],
		"twitch": [2, 12.0, "hit"],
		"cooked": [3, 6.0 if _role == &"melee" else 8.0],
	}
	var loops := {"stagger": false, "cooked": false}
	if _role == &"melee":
		specs["windup"] = [3, 10.0]
		specs["jab"] = [3, 14.0]
		specs["swing"] = [3, 14.0, "jab"]
		loops["windup"] = false
		loops["jab"] = false
		loops["swing"] = false
	else:
		specs["aim"] = [2, 6.0]
		specs["fire"] = [3, 14.0]
		specs["windup"] = [2, 6.0, "aim"]
		loops["aim"] = true
		loops["fire"] = false
		loops["windup"] = true
	body.sprite_frames = FrameSheets.from_folder(_kit_dir, specs, loops)
	visual.scale = Vector2(ART_SCALE, ART_SCALE)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FrameSheets.apply_feet(body, _canvas, _anchor)
	FrameSheets.apply_feet(skeleton, CANVAS, ANCHOR)
	FrameSheets.apply_feet(lightning, CANVAS, ANCHOR)
	lightning.sprite_frames = FrameSheets.from_folder(FRAMES_DIR, {"lightning": [4, 18.0]})
	_skel_blue = FrameSheets.from_folder(FRAMES_DIR, {"skeleton_blue": [1, 12.0]})
	_skel_green = FrameSheets.from_folder(FRAMES_DIR, {"skeleton_green": [1, 12.0]})
	_skel_zap = _skel_blue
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
	if data:
		_role = data.role
		_gun_kind = data.gun_kind
		if _role != &"melee":
			max_hp = data.max_hp
		max_hp *= data.hp_scale
	_setup_frames()
	var lv := Game.current_level
	if lv:
		max_hp *= lv.hp_mult
	hp = max_hp
	phase = Phase.CHASE
	_apply_kit()
	_stage = 1
	_stagger_left = 0.0
	_windup_left = 0.0
	_jab_left = 0.0
	_cooldown = randf_range(0.1, 0.4)
	_knockback = Vector2.ZERO
	_wobble_t = randf() * TAU
	_squash = 0.0
	_jiggle = Vector2.ZERO
	_idle_phase = randf() * TAU
	if body:
		body.speed_scale = 0.88 + randf() * 0.28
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
	_slow_remain = 1.0
	GooSlime.strip(self)
	_vuln = 1.0
	_cooked = false
	_xp_dropped = false
	_stun_left = 0.0
	_marked = false
	_aim_left = 0.0
	_burst_left = 0
	_shades_on = false
	_flank = Vector2.RIGHT.rotated(float(get_instance_id() % 7) * 0.9) * randf_range(70.0, 120.0)
	visible = true
	modulate = Color.WHITE
	scale = Vector2.ONE
	visual.modulate = Color.WHITE
	visual.rotation = 0.0
	visual.scale = Vector2(ART_SCALE, ART_SCALE)
	_flip = false
	_apply_flip()
	hat.texture = load(HAT_TEX)
	hat.rotation = 0.0
	hat.position = Vector2(0, -88)
	hat.visible = false
	pitchfork.position = Vector2(28, -8)
	pitchfork.rotation = -0.35
	_sync_prop_overlays()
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


func abduct(instant: bool = false) -> void:
	if _dying:
		return
	_dying = true
	_targetable = false
	set_physics_process(false)
	if not _xp_dropped:
		_xp_dropped = true
		var v := Tuning.data.farmer_xp
		if data and data.xp_value > 0:
			v = float(data.xp_value)
		Game.add_run_xp(v)
	Game.register_kill()
	if instant:
		_rest()
		return
	AudioMgr.play_at(&"beam", global_position, 0.08, -8.0)
	AudioMgr.play_at(&"cow_moo", global_position, 0.12, -10.0)
	Vfx.sparks(global_position, 5)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_property(self, "global_position", global_position + Vector2(0, -78), 0.28).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.28)
	tw.parallel().tween_property(self, "scale", Vector2(0.35, 1.2), 0.28)
	tw.tween_callback(_rest)


func is_stunned() -> bool:
	return _stun_left > 0.0


func is_elite() -> bool:
	return data != null and data.elite


func apply_stun(seconds: float = -1.0) -> void:
	var dur := seconds if seconds > 0.0 else Tuning.data.stun_time
	_stun_left = maxf(_stun_left, dur)
	if stun_fx:
		stun_fx.visible = true
	AudioMgr.play(&"stun", 0.04, -4.0)


func apply_slow(remain: float, duration: float, vuln: float = 1.0) -> void:
	_slow_left = maxf(_slow_left, duration)
	_slow_remain = minf(_slow_remain, clampf(remain, 0.5, 1.0))
	_vuln = maxf(_vuln, vuln)
	Foes.slime(self, duration)


func take_hit(amount: float, from: Vector2, chained: bool = false, effect: StringName = &"cooked", status: Dictionary = {}) -> void:
	if _dying or not _targetable:
		return
	Foes.seed_status(self, status)
	amount = Game.outgoing_hit(self, amount, status)
	var t := Tuning.data
	_pending_effect = effect
	if bool(status.get("stun", false)):
		if is_in_group("boss") and bool(status.get("stun_resist_boss", false)) and randf() < 0.7:
			pass
		else:
			var stun_s := float(status.get("stun_time", -1.0))
			if is_in_group("boss"):
				stun_s = maxf(stun_s, Tuning.data.stun_time) * 0.4
			apply_stun(stun_s)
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
		Vfx.frost_shatter(global_position)
		_begin_stage3(dir_f)
		return
	if applying_freeze:
		_frozen = true
		ice.visible = true
		AudioMgr.play(&"freeze", 0.06, -4.0)
		Vfx.ice_crust(self, 0.8)
	amount *= _vuln
	if _frozen and Game.owns_weapon(&"cryo") and WeaponCatalog.resolve(&"cryo").has_flag(&"cryo.brittle"):
		amount *= 1.0 + WeaponCatalog.resolve(&"cryo").param("brittle_pct", 0.5)
	if is_stunned() and Game.owns_weapon(&"zapper") and WeaponCatalog.resolve(&"zapper").has_flag(&"zapper.pop"):
		amount *= 1.0 + WeaponCatalog.resolve(&"zapper").param("stun_vuln", 0.25)
	if _slow_left > 0.0:
		if Game.owns_weapon(&"cryo") and WeaponCatalog.resolve(&"cryo").has_flag(&"cryo.snap"):
			amount *= 1.0 + WeaponCatalog.resolve(&"cryo").param("slow_vuln", 0.10)
		if Game.owns_weapon(&"goo") and WeaponCatalog.resolve(&"goo").has_flag(&"goo.pulse"):
			amount *= 1.0 + WeaponCatalog.resolve(&"goo").param("slow_vuln", 0.20)
	var slow_for := float(status.get("slow", 0.0))
	if slow_for > 0.0 and not applying_freeze:
		apply_slow(float(status.get("slow_remain", 0.42)), slow_for, 1.0)
		Vfx.ice_crust(self, slow_for)
		if _fx_mat:
			_fx_mat.set_shader_parameter("tint_amount", 0.35)
			_fx_mat.set_shader_parameter("tint_color", Color(0.55, 0.88, 1.0, 1))

	if _marked:
		var mark_pct := 0.20
		if Game.owns_weapon(&"probe"):
			mark_pct = WeaponCatalog.resolve(&"probe").param("mark_pct", 0.20)
			if WeaponCatalog.resolve(&"probe").params.has("mark_pct_set"):
				mark_pct = WeaponCatalog.resolve(&"probe").param("mark_pct_set", 0.35)
		amount *= 1.0 + mark_pct
	_flash = 0.04
	if _fx_mat:
		_fx_mat.set_shader_parameter("flash", 1.0)
		_fx_mat.set_shader_parameter("flash_color", Color(1, 1, 1, 1))
	hp = maxf(hp - amount, 0.0)
	var dir := (global_position - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
	_jiggle = dir * 6.0
	_squash = 0.18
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
	_flash = 0.04
	_squash = t.stage1_squash
	_stagger_left = t.stage1_stagger
	phase = Phase.STAGGER
	body.play("stagger")
	AudioMgr.play(&"hit", 0.12, -2.0)
	Vfx.sparks(global_position + Vector2(0, -8), t.stage1_sparks)
	if _fx_mat:
		_fx_mat.set_shader_parameter("flash", 1.0)
		_fx_mat.set_shader_parameter("flash_color", Color(1, 1, 1, 1))


func _enter_stage2(_dir: Vector2) -> void:
	_stage = 2
	_play_stage1()
	HitStop.freeze_big_hit()
	Vfx.impulse_shake(Tuning.data.shake_hit)
	Vfx.smoke(global_position + Vector2(0, -6), Tuning.data.stage2_smoke)
	AudioMgr.play(&"farmer_yelp", 0.1)
	_hat_popping = true
	if _shades_on and shades:
		var delay_s := Tuning.data.stage2_hat_pop_delay
		var sh_tw := create_tween()
		sh_tw.tween_interval(delay_s)
		sh_tw.tween_callback(_pop_shades)
	else:
		var delay := Tuning.data.stage2_hat_pop_delay
		var hat_tw := create_tween()
		hat_tw.tween_interval(delay)
		hat_tw.tween_callback(_pop_hat)
		body.play("limp")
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
	var hat_pos := global_position + Vector2(0, -48)
	_spawn_prop(load(HAT_TEX) as Texture2D, hat_pos, Vector2.UP.rotated(randf_range(-0.6, 0.6)), 210.0)
	Vfx.smoke(hat_pos, 3)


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
	_on_death_flags()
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


func _on_death_flags() -> void:
	if _marked and Game.owns_weapon(&"probe") and WeaponCatalog.resolve(&"probe").has_flag(&"probe.contagion"):
		var st := WeaponCatalog.resolve(&"probe")
		var n := int(st.param("contagion_n", 3.0))
		var used: Array = [self]
		for i in n:
			var nxt := Foes.as_live(Foes.nearest(global_position, st.param("contagion_px", 120.0), used))
			if nxt == null:
				break
			used.append(nxt)
			if nxt.has_method("take_hit"):
				nxt.take_hit(0.0, global_position, false, &"electric", {"mark": true})
	if is_stunned() and Game.owns_weapon(&"zapper") and WeaponCatalog.resolve(&"zapper").has_flag(&"zapper.pop"):
		var zs := WeaponCatalog.resolve(&"zapper")
		Foes.splash(global_position, zs.param("pop_px", 40.0), zs.damage * zs.param("pop_pct", 0.5) * Game.buff_damage_mult(), global_position, &"cooked")
	if _frozen and Game.owns_weapon(&"cryo"):
		var cs := WeaponCatalog.resolve(&"cryo")
		if cs.has_flag(&"cryo.burst"):
			Foes.splash(global_position, cs.param("burst_px", 60.0), cs.damage * Game.buff_damage_mult(), global_position, &"ice")
		if cs.has_flag(&"cryo.globe"):
			for foe in Foes.in_radius(global_position, cs.param("globe_px", 70.0)):
				if foe.has_method("apply_slow"):
					foe.apply_slow(cs.param("globe_slow", 0.6), cs.param("globe_t", 3.0))


func _drop_xp() -> void:
	if _xp_dropped:
		return
	_xp_dropped = true
	var v := Tuning.data.farmer_xp
	if data and data.xp_value > 0:
		v = float(data.xp_value)
	XpGem.spawn(get_tree(), global_position + Vector2(0, -8), v)


func _begin_cooked() -> void:
	lightning.visible = false
	_pose_hit()
	skeleton.sprite_frames = _skel_blue
	skeleton.visible = true
	if skeleton.sprite_frames and skeleton.sprite_frames.has_animation("skeleton_blue"):
		skeleton.play("skeleton_blue")
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 1.0)
		_fx_mat.set_shader_parameter("flash", 0.4)
		_fx_mat.set_shader_parameter("flash_color", Color(0.55, 0.85, 1.0, 1))
	var skel := Tuning.data.stage3_skeleton_time
	_twitch_loop(skel)
	var skel_tw := create_tween()
	skel_tw.tween_interval(skel)
	skel_tw.tween_callback(_begin_cooked_char)


func _begin_cooked_char() -> void:
	if not is_inside_tree() or not _dying:
		return
	_cooked = true
	lightning.visible = false
	skeleton.visible = false
	body.visible = true
	visual.position = Vector2.ZERO
	visual.modulate = Color.WHITE
	hat.visible = false
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 0.0)
		_fx_mat.set_shader_parameter("flash", 0.0)
		_fx_mat.set_shader_parameter("tint_amount", 0.0)
	if body.sprite_frames and body.sprite_frames.has_animation("cooked"):
		body.play("cooked")
	Vfx.smoke(global_position + Vector2(0, -10), 6)
	AudioMgr.play(&"cooked", 0.05, -2.0)
	AudioMgr.play(&"zap_shock", 0.04, -6.0)
	var cooked_t := Tuning.data.cooked_time
	_cooked_wobble(cooked_t)
	var cook_tw := create_tween()
	cook_tw.tween_interval(cooked_t)
	cook_tw.tween_callback(_finish_kill.bind(&"cooked"))


func _cooked_wobble(remaining: float) -> void:
	if remaining <= 0.0 or not is_inside_tree():
		return
	visual.rotation = sin(remaining * 7.0) * 0.18
	visual.position = Vector2(sin(remaining * 9.0) * 1.6, 0)
	if fmod(remaining, 0.18) < 0.03:
		Vfx.smoke(global_position + Vector2(randf_range(-6, 6), -8), 1)
	var wob_tw := create_tween()
	wob_tw.tween_interval(0.05)
	wob_tw.tween_callback(_cooked_wobble.bind(remaining - 0.05))


func _begin_electric() -> void:
	lightning.visible = false
	_pose_hit()
	skeleton.sprite_frames = _skel_blue
	skeleton.visible = true
	if skeleton.sprite_frames and skeleton.sprite_frames.has_animation("skeleton_blue"):
		skeleton.play("skeleton_blue")
	if _fx_mat:
		_fx_mat.set_shader_parameter("lightning", 1.0)
		_fx_mat.set_shader_parameter("flash", 0.35)
		_fx_mat.set_shader_parameter("flash_color", Color(1, 1, 1, 1))
	var skel := Tuning.data.stage3_skeleton_time
	_twitch_loop(skel)
	var el_tw := create_tween()
	el_tw.tween_interval(skel)
	el_tw.tween_callback(_finish_kill.bind(&"electric"))


func _begin_disintegrate() -> void:
	lightning.visible = false
	_pose_hit()
	skeleton.sprite_frames = _skel_green
	skeleton.visible = true
	if skeleton.sprite_frames and skeleton.sprite_frames.has_animation("skeleton_green"):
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
	var ice_tw := create_tween()
	ice_tw.tween_interval(0.12)
	ice_tw.tween_callback(_finish_kill.bind(&"ice"))


func _twitch_loop(remaining: float) -> void:
	if remaining <= 0.0 or not is_inside_tree():
		return
	# ~2 frames at 12 fps per swap — readable x-ray, not strobe.
	skeleton.visible = not skeleton.visible
	body.visible = not skeleton.visible
	var tw_tw := create_tween()
	tw_tw.tween_interval(0.16)
	tw_tw.tween_callback(_twitch_loop.bind(remaining - 0.16))


func _xray_flicker(left: int, step: float) -> void:
	if not is_inside_tree():
		return
	if left <= 0:
		skeleton.visible = true
		body.visible = false
		var hold := Tuning.data.disintegrate_hold_s
		var hold_tw := create_tween()
		hold_tw.tween_interval(hold)
		hold_tw.tween_callback(_finish_kill.bind(&"disintegrate"))
		return
	var show_bones := left % 2 == 0
	skeleton.visible = show_bones
	body.visible = not show_bones
	var nxt_tw := create_tween()
	nxt_tw.tween_interval(step)
	nxt_tw.tween_callback(_xray_flicker.bind(left - 1, step))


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
		var fork_pos := global_position + Vector2(18 if not _flip else -18, -16)
		_spawn_prop(load(FORK_TEX) as Texture2D, fork_pos, _knockback.normalized() if _knockback.length() > 0.1 else Vector2.RIGHT, 240.0)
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
			_spawn_prop(load(HAT_TEX) as Texture2D, global_position + Vector2(0, -48), Vector2.UP, 160.0)
	elif kind == &"cooked":
		Vfx.ash_burst(global_position, Tuning.data.stage3_burst_particles)
		Vfx.electric_burst(global_position, int(Tuning.data.stage3_burst_particles * 0.45))
		AudioMgr.play(&"electric_burst", 0.05)
		if _hat_on:
			_hat_on = false
			hat.visible = false
			_spawn_prop(load(HAT_TEX) as Texture2D, global_position + Vector2(0, -48), Vector2.UP.rotated(0.3), 180.0)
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
			_fx_mat.set_shader_parameter("flash", clampf(_flash / 0.04, 0.0, 1.0))
	_squash = move_toward(_squash, 0.0, delta * 3.5)
	_jiggle = _jiggle.move_toward(Vector2.ZERO, delta * 36.0)
	if visual:
		visual.position = _jiggle + Vector2(0, sin(_wobble_t * 0.35 + _idle_phase) * 1.2)
	var sx := 1.0 + _squash
	var sy := 1.0 - _squash * 0.85
	_slow_left = maxf(_slow_left - delta, 0.0)
	if _slow_left <= 0.0:
		_slow_remain = 1.0
		_vuln = 1.0

	if _dying:
		_apply_knockback(delta)
		move_and_slide()
		return

	if _frozen:
		velocity = Vector2.ZERO
		ice.visible = true
		_set_visual_scale(sx, sy)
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
		wob = sin(_wobble_t * 1.6) * t.stage2_wobble + sin(_wobble_t * 5.5) * 0.06
		if fmod(_wobble_t, 0.55) < delta:
			Vfx.smoke(global_position + Vector2(randf_range(-6, 6), 4), 1)
	else:
		wob = sin(_wobble_t) * t.farmer_wobble
		visual.rotation = move_toward(visual.rotation, 0.0, delta * 4.0)

	_set_visual_scale(sx, sy)
	visual.rotation = lerp(visual.rotation, wob, 0.4)
	if not _dying:
		visual.position.y = 0.0

	if _hat_on and _stage >= 2 and not _hat_popping and hat.visible:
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
			if _role == &"melee":
				_chase(delta, t)
			else:
				_ranged_chase(delta, t)
		Phase.STRAFE:
			_ranged_chase(delta, t)
		Phase.AIM:
			_aim_tick(delta, t)
		Phase.FIRE:
			velocity = Vector2.ZERO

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
	var lv := Game.current_level
	if lv:
		speed *= lv.speed_mult
	if _slow_left > 0.0:
		speed *= _slow_remain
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
	var player := Game.player
	if player and global_position.distance_squared_to(player.global_position) > 900.0 * 900.0:
		return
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


func _apply_kit() -> void:
	if data == null:
		return
	body.scale = Vector2.ONE
	modulate = Color.WHITE
	if shades:
		shades.visible = false
	_shades_on = false
	_sync_prop_overlays()


func _ranged_chase(_delta: float, t: GameTuning) -> void:
	var player := Game.player
	if player == null or not is_instance_valid(player) or not player.is_alive():
		velocity = Vector2.ZERO
		return
	var keep := data.keep_range if data else 160.0
	var lv := Game.current_level
	var speed := (data.move_speed if data else t.farmer_speed)
	if _stage >= 2:
		speed = data.limp_speed if data else t.farmer_limp_speed
	if lv:
		speed *= lv.speed_mult
	if _slow_left > 0.0:
		speed *= _slow_remain
	var to_p: Vector2 = player.global_position - global_position
	if _role == &"police":
		to_p = (player.global_position + _flank) - global_position
	var dist := to_p.length()
	if _cooldown <= 0.0 and global_position.distance_to(player.global_position) <= (data.attack_range if data else 240.0):
		_begin_aim()
		return
	if dist < keep * 0.62:
		velocity = -to_p.normalized() * speed * 0.85 + _knockback
	elif dist > keep * 1.25:
		velocity = to_p.normalized() * speed + _knockback
	else:
		var side := Vector2(-to_p.y, to_p.x).normalized()
		if _role != &"police":
			side *= 0.35
		velocity = side * speed * 0.9 + _knockback
		phase = Phase.STRAFE
	if _stage >= 2 and fmod(_wobble_t, 0.7) < 0.12:
		velocity *= 0.4


func _begin_aim() -> void:
	phase = Phase.AIM
	_aim_left = data.aim_time if data else 0.5
	velocity = Vector2.ZERO
	if body.sprite_frames and body.sprite_frames.has_animation("aim"):
		body.play("aim")
	else:
		body.play("windup")
	if _role == &"police" and randf() < 0.25:
		AudioMgr.play(&"police_whistle" if randf() < 0.5 else &"police_radio", 0.08, -8.0)
	_draw_aim(true)


func _aim_tick(delta: float, _t: GameTuning) -> void:
	_aim_left -= delta
	velocity = Vector2.ZERO
	_draw_aim(true)
	# Flash the line near the end of the telegraph.
	if aim_line:
		aim_line.default_color.a = 0.45 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	if _aim_left <= 0.0:
		_fire_gun()


func _draw_aim(on: bool) -> void:
	if aim_line == null:
		return
	var player := Game.player
	if not on or player == null:
		aim_line.visible = false
		return
	aim_line.visible = true
	aim_line.points = PackedVector2Array([Vector2.ZERO, to_local(player.global_position)])
	aim_line.default_color = Color(0.95, 0.55, 0.22, 0.85) if _role != &"police" else Color(0.95, 0.85, 0.3, 0.85)


func _rest_pitchfork() -> void:
	if pitchfork == null:
		return
	pitchfork.position = Vector2(16, -2)
	pitchfork.rotation = 0.1


func _fire_gun() -> void:
	if _dying or not is_inside_tree():
		return
	_draw_aim(false)
	phase = Phase.FIRE
	var player := Game.player
	if player == null:
		phase = Phase.CHASE
		return
	var toward := (player.global_position - global_position).normalized()
	var n := data.pellet_count if data else 1
	var spread := data.projectile_spread if data else 0.1
	var spd := data.projectile_speed if data else 200.0
	var kind: StringName = &"pellet"
	if _role == &"police":
		kind = &"tracer"
	for i in n:
		var u := 0.0 if n <= 1 else (float(i) / float(n - 1) - 0.5)
		var d := toward.rotated(u * spread * 2.0)
		EnemyShot.spawn(get_tree(), global_position + d * 18.0, d, spd, {"kind": kind, "life": 1.25 if kind == &"pellet" else 0.9})
	if body.sprite_frames and body.sprite_frames.has_animation("fire"):
		body.play("fire")
	_knockback = -toward * (data.gun_recoil if data else 16.0) * 8.0
	pitchfork.position = Vector2(8, -2)
	pitchfork.rotation = -0.5
	AudioMgr.play(&"gun_pop", 0.1, -6.0)
	if n > 1:
		AudioMgr.play(&"gun_boing", 0.08, -8.0)
	if _burst_left <= 0:
		_burst_left = data.burst if data else 1
	_burst_left -= 1
	_cooldown = data.attack_cooldown if data else 1.2
	if _burst_left > 0:
		_cooldown = 0.12
		var burst_tw := create_tween()
		burst_tw.tween_interval(0.11)
		burst_tw.tween_callback(_fire_gun)
	else:
		phase = Phase.CHASE
		body.play("limp" if _stage >= 2 else "run")
		var rest_tw := create_tween()
		rest_tw.tween_interval(0.08)
		rest_tw.tween_callback(_rest_pitchfork)


func _pop_shades() -> void:
	if not _shades_on or _dying:
		return
	_shades_on = false
	if shades:
		shades.visible = false
	_hat_popping = false
	AudioMgr.play(&"hat_pop", 0.06)
	if ResourceLoader.exists("res://art/characters/police/sunglasses.png"):
		_spawn_prop(load("res://art/characters/police/sunglasses.png") as Texture2D, global_position + Vector2(0, -18), Vector2.UP.rotated(randf_range(-0.6, 0.6)), 200.0)


func apply_knockback(impulse: Vector2) -> void:
	_knockback += impulse


func _apply_knockback(delta: float) -> void:
	velocity += _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, Tuning.data.knockback_decay * 60.0 * delta)


func _face_player() -> void:
	var player := Game.player
	if player == null:
		return
	var dx: float = player.global_position.x - global_position.x
	if _role == &"melee":
		var squared_up := phase == Phase.WINDUP or phase == Phase.JAB
		if squared_up:
			_flip = false
		elif absf(dx) > 4.0:
			_flip = dx < 0.0
	elif absf(dx) > 4.0:
		_flip = dx < 0.0
	_apply_flip()


func _apply_flip() -> void:
	body.flip_h = _flip
	skeleton.flip_h = _flip
	lightning.flip_h = _flip
	ice.flip_h = _flip
	hat.flip_h = _flip
	pitchfork.flip_h = _flip
	if shades:
		shades.flip_h = _flip


func _set_visual_scale(sx: float, sy: float) -> void:
	visual.scale = Vector2(ART_SCALE * sx, ART_SCALE * sy)


func _pose_hit() -> void:
	if body.sprite_frames and body.sprite_frames.has_animation("stagger"):
		body.play("stagger")
		body.frame = mini(1, body.sprite_frames.get_frame_count("stagger") - 1)
		body.pause()


func _sync_prop_overlays() -> void:
	## Production frames bake hats, forks and guns. Overlays are knock-off props only.
	hat.visible = false
	pitchfork.visible = false
	if shades:
		shades.visible = false
	if GUN_TEX.has(_gun_kind) and ResourceLoader.exists(GUN_TEX[_gun_kind]):
		pitchfork.texture = load(GUN_TEX[_gun_kind]) as Texture2D
	else:
		pitchfork.texture = load(FORK_TEX)


func _pose_fork(wind: float, thrust: float) -> void:
	if not pitchfork.visible:
		return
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
