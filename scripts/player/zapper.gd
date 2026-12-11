class_name Zapper
extends Node2D
## Tesla-bulb zapper. Pivot at the grip; visuals from the weapon pack / WeaponData.

const FOLDER := "res://art/weapons/zapper"
const IDLE_MUZZLE := Vector2(53.6, -16.5)
const FIRE_MUZZLE := [
	Vector2(55.1, -15.2),
	Vector2(49.1, -18.8),
	Vector2(46.3, -20.3),
	Vector2(50.2, -18.4),
	Vector2(52.7, -17.0),
]
const BULB := Vector2(12.0, -22.0)
const HOLD_SCALE := 0.69

@onready var sprite: Sprite2D = $Sprite
@onready var muzzle: Marker2D = $Muzzle
@onready var flash: Sprite2D = $Muzzle/Flash

var _cooldown: float = 0.0
var _target: Node2D
var _data: WeaponData
var _hold_anim: AnimatedSprite2D
var _flash_anim: AnimatedSprite2D
var _bulb: Sprite2D
var _light: PointLight2D
var _firing: bool = false
var _shot_done: bool = false
var _pending: WeaponRuntime
var _kick: float = 0.0
var _flip: bool = false
var _add_mat: CanvasItemMaterial
var _idle_t: float = 0.0
var _charging: bool = false
var _charge_left: float = 0.0
var _charge_need: float = 0.0
var _charge_fx: Node2D
var _charge_sfx: AudioStreamPlayer
var _shots: int = 0


func _ready() -> void:
	flash.visible = false
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_apply_visuals()


func _apply_visuals() -> void:
	_data = WeaponCatalog.get_data(&"zapper")
	var gun := "%s/zapper.png" % FOLDER
	if _data and _data.hold_sprite != "" and ResourceLoader.exists(_data.hold_sprite):
		gun = _data.hold_sprite
	elif not ResourceLoader.exists(gun):
		gun = "res://art/characters/pebble9/zapper.png"
	sprite.texture = load(gun)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	muzzle.position = _muzzle_for("idle", 0)
	scale = Vector2(HOLD_SCALE, HOLD_SCALE)
	if _data and _data.hold_scale > 0.1:
		scale = Vector2(_data.hold_scale, _data.hold_scale)
	_build_hold_anim()
	_build_flash_anim()
	_build_bulb()
	_build_charge_fx()


func _build_hold_anim() -> void:
	var folder := FOLDER
	if _data and _data.idle_frames_folder != "":
		folder = _data.idle_frames_folder
	if not ResourceLoader.exists("%s/idle_0.png" % folder):
		return
	_hold_anim = AnimatedSprite2D.new()
	_hold_anim.name = "HoldAnim"
	_hold_anim.centered = true
	_hold_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var idle_n := _data.idle_count if _data and _data.idle_count > 0 else 4
	var fire_n := _data.fire_count if _data and _data.fire_count > 0 else 5
	var idle_fps := _data.idle_fps if _data else 8.0
	var fire_fps := _data.fire_fps if _data else 20.0
	_hold_anim.sprite_frames = FrameSheets.from_folder(folder, {
		"idle": [idle_n, idle_fps, "idle"],
		"fire": [fire_n, fire_fps, "fire"],
	}, {"fire": false})
	add_child(_hold_anim)
	sprite.visible = false
	_hold_anim.play("idle")
	if not _hold_anim.frame_changed.is_connected(_on_hold_frame):
		_hold_anim.frame_changed.connect(_on_hold_frame)
	if not _hold_anim.animation_finished.is_connected(_on_hold_finished):
		_hold_anim.animation_finished.connect(_on_hold_finished)


func _build_flash_anim() -> void:
	var n := _data.muzzle_flash_count if _data else 4
	if not ResourceLoader.exists("%s/muzzle_flash_0.png" % FOLDER):
		if _data and _data.muzzle_flash != "" and ResourceLoader.exists(_data.muzzle_flash):
			flash.texture = load(_data.muzzle_flash) as Texture2D
			flash.material = _add_mat
		return
	_flash_anim = AnimatedSprite2D.new()
	_flash_anim.name = "FlashAnim"
	_flash_anim.centered = true
	_flash_anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_flash_anim.material = _add_mat
	_flash_anim.sprite_frames = FrameSheets.from_folder(FOLDER, {
		"flash": [n, _data.muzzle_flash_fps if _data else 24.0, "muzzle_flash"],
	}, {"flash": false})
	_flash_anim.visible = false
	muzzle.add_child(_flash_anim)
	flash.visible = false
	if not _flash_anim.animation_finished.is_connected(_on_flash_finished):
		_flash_anim.animation_finished.connect(_on_flash_finished)


func _build_bulb() -> void:
	_bulb = Sprite2D.new()
	_bulb.name = "BulbBloom"
	if ResourceLoader.exists("%s/muzzle_flash_0.png" % FOLDER):
		_bulb.texture = load("%s/muzzle_flash_0.png" % FOLDER) as Texture2D
	elif flash.texture:
		_bulb.texture = flash.texture
	_bulb.centered = true
	_bulb.position = BULB
	_bulb.scale = Vector2(0.28, 0.28)
	_bulb.modulate = Color(0.55, 0.95, 1.0, 0.45)
	_bulb.material = _add_mat
	_bulb.z_index = 2
	add_child(_bulb)
	_light = PointLight2D.new()
	_light.position = BULB
	_light.color = Color(0.45, 0.9, 1.0)
	_light.energy = 0.55
	_light.texture_scale = 0.32
	add_child(_light)


func _physics_process(delta: float) -> void:
	if Game.ufo_active:
		return
	if not Game.owns_weapon(&"zapper"):
		visible = false
		return
	visible = true
	var st := WeaponCatalog.resolve(&"zapper")
	_target = Foes.as_live(_find_nearest(global_position, st.attack_range))
	var want := fire_angle()
	var node := _aim_node()
	var k := 12.0 if is_instance_valid(_target) else 8.0
	if node == self:
		rotation = lerp_angle(rotation, want + _kick, 1.0 - exp(-delta * k))
	else:
		node.rotation = lerp_angle(node.rotation, want, 1.0 - exp(-delta * k))
		rotation = _kick
	_kick = move_toward(_kick, 0.0, delta * 7.5)

	var wrapped := wrapf(node.rotation if node != self else rotation, -PI, PI)
	if absf(absf(wrapped) - PI * 0.5) > 0.14:
		_flip = absf(wrapped) > PI * 0.5
	sprite.flip_v = _flip
	if _hold_anim:
		_hold_anim.flip_v = _flip
		if not _firing and _hold_anim.animation != "idle":
			_hold_anim.play("idle")
	_sync_muzzle()
	_pulse_bulb(delta)
	_tick_charge_fx(delta)

	_cooldown = maxf(_cooldown - delta, 0.0)
	if _charging:
		_charge_left = maxf(_charge_left - delta, 0.0)
		if _charge_left <= 0.0:
			_finish_charge(st)
		return
	if is_instance_valid(_target) and _cooldown <= 0.0 and not _firing:
		_try_fire(st)


func fire_angle() -> float:
	if is_instance_valid(_target):
		return (_target.global_position - global_position).angle()
	return _rest_angle()


func _aim_node() -> Node2D:
	var p := get_parent()
	if is_instance_valid(p) and p.name == "GunArm":
		return p as Node2D
	return self


func _rest_angle() -> float:
	var p := get_parent()
	if is_instance_valid(p) and p.name == "GunArm":
		p = p.get_parent()
	if p is Pebble9:
		return PI if (p as Pebble9)._flip else 0.0
	if p is CompanionAlien:
		return PI if (p as CompanionAlien)._flip else 0.0
	return 0.0


func hush() -> void:
	if _charge_sfx and _charge_sfx.playing:
		_charge_sfx.stop()
	if _charge_fx:
		_charge_fx.visible = false
		_charge_fx.queue_redraw()


func _try_fire(st: WeaponRuntime) -> void:
	var p := Game.live_player()
	if p and p.has_method("companion_play_use"):
		p.companion_play_use(&"zapper")
	var charge := _charge_duration(st)
	_pending = st
	# Cooldown starts with the charge so 2.15 rps is preserved — charge overlaps
	# the cycle instead of adding to it.
	_cooldown = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	if charge <= 0.001:
		_begin_fire(st, true)
		return
	_charging = true
	_charge_left = charge
	_charge_need = charge
	_play_charge_sfx(st, charge)
	if _charge_fx:
		_charge_fx.visible = true


func _charge_duration(st: WeaponRuntime) -> float:
	var c := st.charge_time
	if c <= 0.001:
		return 0.0
	var rps := maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	var cycle := 1.0 / rps
	var base_rps := 2.15
	if rps > base_rps:
		c *= base_rps / rps
	return minf(c, cycle * 0.42)


func _finish_charge(st: WeaponRuntime) -> void:
	_charging = false
	if _charge_sfx and _charge_sfx.playing:
		_charge_sfx.stop()
	if _charge_fx:
		_charge_fx.visible = false
	_begin_fire(st, true)


func _begin_fire(st: WeaponRuntime, cd_started: bool = false) -> void:
	if not cd_started:
		_cooldown = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	_pending = st
	_shot_done = false
	_firing = true
	if _hold_anim and _hold_anim.sprite_frames and _hold_anim.sprite_frames.has_animation("fire"):
		_hold_anim.play("fire")
		_hold_anim.frame = 0
		# fire_0 is the anticipation beat; the shot commits on fire_1.
		var fire_tw := create_tween()
		fire_tw.tween_interval(0.3)
		fire_tw.tween_callback(_end_hold_fire)
	else:
		_commit_shot()
		_firing = false


func _end_hold_fire() -> void:
	if _firing:
		if not _shot_done:
			_commit_shot()
		_firing = false
		if is_instance_valid(_hold_anim):
			_hold_anim.play("idle")


func _on_hold_frame() -> void:
	if not _firing or _hold_anim == null:
		return
	_sync_muzzle()
	if _hold_anim.animation == "fire" and _hold_anim.frame == 1 and not _shot_done:
		_commit_shot()


func _on_hold_finished() -> void:
	if _hold_anim and _hold_anim.animation == "fire":
		if not _shot_done:
			_commit_shot()
		_firing = false
		_hold_anim.play("idle")


func _commit_shot() -> void:
	if _shot_done:
		return
	_shot_done = true
	var st := _pending if _pending else WeaponCatalog.resolve(&"zapper")
	_shots += 1
	st.shot_index = _shots
	var volt := Game.path_rank(&"zapper", &"b")
	var pitch := clampf(1.0 - 0.055 * float(volt), 0.72, 1.0)
	AudioMgr.play(&"zap_shot", 0.08, -4.0 - float(volt) * 0.35, pitch)
	_kick = 0.22 if not _flip else -0.22
	_play_muzzle_flash()
	_flare_bulb()
	var origin := muzzle.global_position
	var first: Node2D = _target if is_instance_valid(_target) else null
	var big := false
	var every := int(st.param("big_every", 0.0))
	if every <= 0:
		every = int(st.params.get("big_every_set", 0.0))
	if st.has_flag(&"zapper.big") or st.has_flag(&"zapper.thunder"):
		var n := every if every > 0 else 4
		big = n > 0 and (st.shot_index % n) == 0
	var dmg := st.damage * Game.buff_damage_mult()
	if big:
		dmg *= st.param("big_mult", 2.5)
	if st.has_flag(&"zapper.lane") and first:
		for n in Foes.in_radius(origin.lerp(first.global_position, 0.5), st.param("lane_px", 40.0)):
			if n != first:
				_hit_foe(n, dmg * 0.7, origin, st, true)
	if first:
		Vfx.chain_arc(origin, first.global_position, _arc_opts(st, 0.14))
	_spawn_bolt(origin, first, st)
	if first:
		_hit_foe(first, dmg, origin, st, false)
	if big and first:
		var shock := st.param("shock_px", 70.0)
		Foes.splash(first.global_position, shock, dmg * 0.45, origin, &"cooked", _status(st))
		if st.has_flag(&"zapper.skyfall"):
			Foes.splash(first.global_position, st.param("sky_px", 80.0), dmg * st.param("sky_pct", 1.5), origin, &"cooked")
			Vfx.impulse_shake(3.2)
	if st.chain_hops > 0 and first:
		_chain_from(first, st, dmg)


func _build_charge_fx() -> void:
	_charge_fx = ChargeOrb.new()
	_charge_fx.name = "ChargeOrb"
	_charge_fx.visible = false
	_charge_fx.z_index = 8
	muzzle.add_child(_charge_fx)
	_charge_sfx = AudioStreamPlayer.new()
	_charge_sfx.bus = "SFX"
	_charge_sfx.max_polyphony = 1
	if ResourceLoader.exists("res://audio/sfx/zap_charge.wav"):
		_charge_sfx.stream = load("res://audio/sfx/zap_charge.wav")
	add_child(_charge_sfx)


func _play_charge_sfx(st: WeaponRuntime, charge: float) -> void:
	if _charge_sfx == null or _charge_sfx.stream == null:
		return
	var rps := maxf(st.fire_rate * Game.buff_fire_mult(), 0.1)
	# Mute/thin at high fire rate so the whine doesn't drone.
	if rps >= 4.4 or charge < 0.05:
		return
	if _charge_sfx.playing:
		_charge_sfx.stop()
	_charge_sfx.pitch_scale = clampf(0.92 + (0.18 - charge) * 0.8, 0.85, 1.15)
	var vol := -22.0
	if rps >= 3.2:
		vol = -28.0
	_charge_sfx.volume_db = vol
	_charge_sfx.play()


func _tick_charge_fx(_delta: float) -> void:
	if _charge_fx == null:
		return
	if not _charging:
		if _charge_fx.visible:
			_charge_fx.visible = false
		return
	var u := 1.0 - clampf(_charge_left / maxf(_charge_need, 0.001), 0.0, 1.0)
	(_charge_fx as ChargeOrb).set_charge(u)
	_charge_fx.visible = true
	if _bulb:
		_bulb.modulate.a = lerpf(0.4, 0.95, u)
		_bulb.scale = Vector2.ONE * lerpf(0.26, 0.48, u * u)
	if _light:
		_light.energy = lerpf(0.5, 1.15, u)


class ChargeOrb extends Node2D:
	var u: float = 0.0

	func set_charge(p_u: float) -> void:
		u = clampf(p_u, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var r := lerpf(3.5, 9.5, u)
		var core := Color(0.72, 0.95, 1.0, 0.35 + 0.55 * u)
		draw_circle(Vector2.ZERO, r, core)
		draw_arc(Vector2.ZERO, r + 2.0, 0.0, TAU, 20, Color(0.55, 0.9, 1.0, 0.25 + 0.5 * u), 1.4, true)
		# Converging sparks.
		var n := 5
		for i in n:
			var ang := TAU * float(i) / float(n) + u * 2.2
			var outer := Vector2.from_angle(ang) * lerpf(16.0, 7.0, u)
			var inner := Vector2.from_angle(ang) * (r + 1.0)
			draw_line(outer, inner, Color(0.7, 0.95, 1.0, 0.25 + 0.55 * u), 1.1, true)
		if u > 0.72:
			draw_circle(Vector2.ZERO, r * 0.45, Color(1, 1, 1, (u - 0.72) / 0.28))


func _play_muzzle_flash() -> void:
	if _flash_anim:
		_flash_anim.visible = true
		_flash_anim.modulate = Color(1, 1, 1, 1)
		_flash_anim.scale = Vector2(1.15, 1.15)
		_flash_anim.play("flash")
		var tw := _flash_anim.create_tween()
		tw.tween_property(_flash_anim, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	flash.visible = true
	flash.material = _add_mat
	flash.modulate.a = 1.0
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.08)
	tw.tween_callback(func() -> void:
		flash.visible = false
	)


func _on_flash_finished() -> void:
	if _flash_anim:
		_flash_anim.visible = false


func _flare_bulb() -> void:
	if _bulb:
		_bulb.modulate.a = 1.0
		_bulb.scale = Vector2(0.55, 0.55)
		var tw := _bulb.create_tween()
		tw.tween_property(_bulb, "scale", Vector2(0.28, 0.28), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_bulb, "modulate:a", 0.45, 0.18)
	if _light:
		_light.energy = 1.35
		var ltw := _light.create_tween()
		ltw.tween_property(_light, "energy", 0.55, 0.2)


func _pulse_bulb(delta: float) -> void:
	if _firing or _charging or _bulb == null:
		return
	_idle_t += delta
	var u := 0.5 + 0.5 * sin(_idle_t * TAU * 2.0)
	_bulb.modulate.a = lerpf(0.28, 0.55, u)
	_bulb.scale = Vector2.ONE * lerpf(0.24, 0.32, u)
	if _light:
		_light.energy = lerpf(0.4, 0.7, u)


func _sync_muzzle() -> void:
	var anim := "idle"
	var frame := 0
	if _hold_anim:
		anim = _hold_anim.animation
		frame = _hold_anim.frame
	var local := _muzzle_for(anim, frame)
	if _flip:
		local.y *= -1.0
	muzzle.position = local
	if _bulb:
		var b := BULB
		if _flip:
			b.y *= -1.0
		_bulb.position = b
		if _light:
			_light.position = b


func _muzzle_for(anim: String, frame: int) -> Vector2:
	if anim == "fire" and frame >= 0 and frame < FIRE_MUZZLE.size():
		return FIRE_MUZZLE[frame]
	if _data:
		return _data.muzzle_offset
	return IDLE_MUZZLE


func _arc_tex() -> Texture2D:
	if _data and _data.arc_texture != "" and ResourceLoader.exists(_data.arc_texture):
		return load(_data.arc_texture) as Texture2D
	if ResourceLoader.exists("%s/arc_strip.png" % FOLDER):
		return load("%s/arc_strip.png" % FOLDER) as Texture2D
	return null


func _arc_frames() -> Array:
	var out: Array = []
	var n := _data.arc_count if _data else 4
	for i in n:
		var p := "%s/arc_%d.png" % [FOLDER, i]
		if ResourceLoader.exists(p):
			out.append(load(p) as Texture2D)
	return out


func _arc_opts(st: WeaponRuntime, life: float) -> Dictionary:
	return {
		"texture": _arc_tex(),
		"arc_frames": _arc_frames(),
		"life": life + 0.04 * maxf(st.arc_width - 1.0, 0.0),
		"width": st.arc_width,
		"crackle": st.crackling,
	}


func _chain_from(first: Node2D, st: WeaponRuntime, start_dmg: float = -1.0) -> void:
	first = Foes.as_live(first)
	if first == null:
		return
	var used: Array[Node2D] = [first]
	var current := first
	var dmg := start_dmg if start_dmg > 0.0 else st.damage * Game.buff_damage_mult()
	var fall := st.param("hop_falloff", Tuning.data.zapper_chain_falloff)
	var hops := st.chain_hops
	var range_m := 1.0 + st.param("hop_range_pct", 0.0)
	var hop_r := Tuning.data.zapper_chain_range * range_m
	var forks_left := int(st.param("fork_cap", 3.0))
	var looped := false
	for i in hops:
		if not is_instance_valid(current):
			break
		var nxt := _find_nearest(current.global_position, hop_r, used)
		if nxt == null and st.has_flag(&"zapper.loop") and not looped:
			nxt = first if is_instance_valid(first) else null
			looped = true
			dmg *= st.param("loop_dmg_pct", 0.5)
		if nxt == null:
			break
		dmg *= fall
		var from_pos := current.global_position
		var to := nxt
		if nxt != first:
			used.append(nxt)
		current = nxt
		var fork: Node2D = null
		var do_fork := st.fork_arcs or st.has_flag(&"zapper.fork")
		if do_fork and forks_left > 0 and randf() <= maxf(st.param("fork_chance", 0.35), 0.01 if st.fork_arcs else 0.0):
			fork = _find_nearest(from_pos, hop_r, used)
			if fork:
				used.append(fork)
				forks_left -= 1
		var hop_tw := create_tween()
		hop_tw.tween_interval(0.045 * float(i + 1))
		hop_tw.tween_callback(_fire_hop_pair.bind(from_pos, to, dmg, st, fork))


func _fire_hop_pair(from_pos: Vector2, to: Node2D, dmg: float, st: WeaponRuntime, fork: Node2D) -> void:
	_fire_hop(from_pos, to, dmg, st)
	if fork and is_instance_valid(fork):
		_fire_hop(from_pos, fork, dmg * st.param("fork_dmg_pct", 0.6), st)


func _fire_hop(from_pos: Vector2, to: Node2D, dmg: float, st: WeaponRuntime) -> void:
	if not is_instance_valid(to):
		return
	Vfx.chain_arc(from_pos, to.global_position, _arc_opts(st, 0.12))
	Vfx.chain_fork(from_pos, to.global_position)
	var volt := Game.path_rank(&"zapper", &"b")
	AudioMgr.play(&"zap_chain", 0.08, -8.0 - float(volt) * 0.3, clampf(1.0 - 0.04 * float(volt), 0.75, 1.0))
	Vfx.zap_impact(to.global_position)
	_hit_foe(to, dmg, from_pos, st, true)
	var host := get_parent().get_node_or_null("FlagHost")
	if host and host.has_method("add_wire"):
		host.add_wire(from_pos, to.global_position, st)


func _hit_foe(node: Node2D, dmg: float, from: Vector2, st: WeaponRuntime, chained: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_method("take_hit"):
		node.take_hit(dmg, from, chained, &"cooked", _status(st))
	if st.hit_shake > 0.0:
		Vfx.impulse_shake(st.hit_shake * (0.55 if chained else 1.0))
	_maybe_overload(node, st, chained)


func _spawn_bolt(origin: Vector2, target: Node2D, st: WeaponRuntime) -> void:
	var bolt := Bolt.spawn(get_tree(), origin, target, st.damage * Game.buff_damage_mult(), st.projectile_speed, {
		"kind": &"zapper",
		"effect": &"cooked",
		"status": _status(st),
		"scale": st.bolt_scale,
		"visual_only": true,
	})
	if bolt:
		bolt.z_index = 6
	if target:
		Vfx.zap_impact(target.global_position)


func _maybe_overload(node: Node2D, st: WeaponRuntime, chained: bool) -> void:
	if st.has_flag(&"zapper.pop") and node.has_method("is_stunned") and node.is_stunned() and node.has_method("is_dying") and node.is_dying():
		Foes.splash(node.global_position, st.param("pop_px", 40.0), st.damage * st.param("pop_pct", 0.5) * Game.buff_damage_mult(), node.global_position, &"cooked")
	if not st.overload_pop and not st.chain_explode:
		return
	if randf() > maxf(st.stun_chance, 0.18):
		return
	_explode_at(node.global_position, st, [node], 0 if not st.chain_explode else 2, chained)


func _explode_at(at: Vector2, st: WeaponRuntime, skip: Array, hops_left: int, chained: bool) -> void:
	Vfx.explosion(at, 0.72 if not chained else 0.55, Color(0.55, 0.95, 1.0))
	Vfx.sparks(at, 8)
	AudioMgr.play(&"electric_burst", 0.08, -6.0)
	var r := 78.0 if st.chain_explode else 58.0
	var r2 := r * r
	var next_skip: Array = skip.duplicate()
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n in skip:
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		if at.distance_squared_to(n.global_position) > r2:
			continue
		next_skip.append(n)
		if n.has_method("take_hit"):
			n.take_hit(st.damage * 0.45 * Game.buff_damage_mult(), at, true, &"cooked", {})
		if hops_left > 0:
			var nxt: Node = n
			var left := hops_left - 1
			var hop_tw := create_tween()
			hop_tw.tween_interval(0.07)
			hop_tw.tween_callback(_chain_hop.bind(nxt, st, next_skip, left))
			hops_left = 0


func _chain_hop(nxt: Node, st: WeaponRuntime, skip: Array, left: int) -> void:
	if is_instance_valid(nxt):
		_explode_at(nxt.global_position, st, skip, left, true)


func _status(st: WeaponRuntime) -> Dictionary:
	var chance := st.stun_chance
	return WeaponCatalog.class_status(&"zapper", st, {
		"stun": randf() < chance,
		"stun_resist_boss": st.has_flag(&"zapper.hair"),
	})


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
			best = Foes.as_live(n)
	return best
