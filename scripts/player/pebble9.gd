class_name Pebble9
extends CharacterBody2D

signal died

const CANVAS := Vector2(192, 192)
const ANCHOR := Vector2(96, 190)
const ART_SCALE := 0.5
const EpicHostScript := preload("res://scripts/combat/epic_host.gd")
const FlagHostScript := preload("res://scripts/combat/flag_host.gd")
const CompanionHostScript := preload("res://scripts/player/companion_host.gd")
const ZAPPER_HOLD := Vector2(18, -40) ## (114,150) - (96,190) on the 192 canvas
## Per-frame 2x-pixel offsets so face/glass/crack ride the walk torso (SPRITES.md).
const WALK_HEAD := [
	Vector2(1, -1), Vector2(1, -2), Vector2(1, -1),
	Vector2(-1, -1), Vector2(-1, -2), Vector2(-1, -1),
]
const WALK_BOB := [0.0, 0.7, 0.0, 0.0, 0.7, 0.0]

@onready var visual: Node2D = $Visual
@onready var body: AnimatedSprite2D = $Visual/Body
@onready var head_root: Node2D = $Visual/HeadRoot
@onready var head: Sprite2D = $Visual/HeadRoot/Head
@onready var face: Sprite2D = $Visual/HeadRoot/Face
@onready var helmet_glass: Sprite2D = $Visual/HeadRoot/HelmetGlass
@onready var helmet_crack: Sprite2D = $Visual/HeadRoot/HelmetCrack
@onready var aura: Sprite2D = $Visual/Aura
@onready var leak: CPUParticles2D = $Visual/Leak
@onready var zapper: Zapper = $Zapper
@onready var arsenal: Arsenal = $Arsenal
@onready var shadow: Sprite2D = $Shadow

var hp: float
var max_hp: float
var _iframes: float = 0.0
var _hurt_flash: float = 0.0
var _alive: bool = true
var _mood: StringName = &"cute"
var _aura_t: float = 0.0
var _in_corn: bool = false
var _outline: Sprite2D
var _flip: bool = false
var _was_moving: bool = false
var _bob_t: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _step_frame: int = -1
var _gait: float = 0.0
var _lean: float = 0.0
var gun_arm: Node2D
var _skin: AlienSkin


func _ready() -> void:
	add_to_group("player")
	Game.player = self
	sync_class_vitals(true)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 4
	visual.scale = Vector2(ART_SCALE, ART_SCALE)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_skin = SkinCatalog.selected()
	var folder := _skin.frames_folder if _skin else "res://art/characters/pebble9"
	var idle_n := _skin.body_idle_frames if _skin else 4
	var walk_n := _skin.body_walk_frames if _skin else 6
	var idle_stem := _skin.body_idle_stem if _skin else "body_idle"
	var walk_stem := _skin.body_walk_stem if _skin else "body_walk"
	body.sprite_frames = FrameSheets.from_folder(folder, {
		"idle": [idle_n, 6.0, idle_stem],
		"walk": [walk_n, 14.0, walk_stem],
	})
	FrameSheets.with_inbetweens(body.sprite_frames, &"walk")
	body.play("idle")
	FrameSheets.apply_feet(body, CANVAS, ANCHOR)
	_setup_gun_arm()
	# Faces are full heads on the same 192 canvas. Hide the old separate-head layer.
	head.visible = false
	FrameSheets.apply_feet(face, CANVAS, ANCHOR)
	FrameSheets.apply_feet(helmet_glass, CANVAS, ANCHOR)
	FrameSheets.apply_feet(helmet_crack, CANVAS, ANCHOR)
	var glass_path := _skin.glass_texture if _skin else "res://art/characters/pebble9/helmet_glass.png"
	if glass_path != "" and ResourceLoader.exists(glass_path):
		helmet_glass.texture = load(glass_path) as Texture2D
	var cute := _skin.face_path(&"cute") if _skin else "res://art/characters/pebble9/face_cute.png"
	face.texture = load(cute) as Texture2D
	if _skin and _skin.aura_texture != "" and ResourceLoader.exists(_skin.aura_texture) and aura:
		aura.texture = load(_skin.aura_texture) as Texture2D
	face.z_index = 1
	helmet_glass.z_index = 2
	helmet_crack.z_index = 3
	_place_gun_arm()
	# Held 2x gun is scaled ~0.69 so it reads ~48px (SPRITES.md). Don't use ART_SCALE 0.5.
	if leak:
		leak.position = Vector2(8, -62)
	_update_helmet()
	_sync_mood()
	rebuild_arsenal()
	_outline = Sprite2D.new()
	_outline.z_index = -1
	_outline.modulate = Color(0.9, 1.0, 0.85, 0.9)
	if ResourceLoader.exists("res://art/vfx/pop_bubble.png"):
		_outline.texture = load("res://art/vfx/pop_bubble.png") as Texture2D
	_outline.scale = Vector2(2.2, 2.6)
	_outline.visible = false
	visual.add_child(_outline)
	visual.move_child(_outline, 0)
	if shadow:
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.58)
		shadow.scale = Vector2(1.2, 0.5)
	var chest := Sprite2D.new()
	chest.name = "ChestLight"
	if ResourceLoader.exists("res://art/vfx/chest_glow.png"):
		chest.texture = load("res://art/vfx/chest_glow.png") as Texture2D
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	chest.material = add
	chest.position = Vector2(0, -18)
	chest.z_index = 5
	var glow := _skin.accent if _skin else Color(0.7, 0.95, 1.0)
	chest.modulate = Color(glow.r, glow.g, glow.b, 0.55)
	visual.add_child(chest)
	Game.notify_hp(hp, max_hp)
	if not Game.kill_registered.is_connected(_on_combo):
		Game.kill_registered.connect(_on_combo)
	if not Game.run_stats_changed.is_connected(_sync_mood):
		Game.run_stats_changed.connect(_sync_mood)


func rebuild_arsenal() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if arsenal and is_instance_valid(arsenal) and arsenal.has_method("rebuild"):
		arsenal.rebuild()
	if get_node_or_null("EpicHost") == null:
		var eh: Node2D = EpicHostScript.new() as Node2D
		eh.name = "EpicHost"
		add_child(eh)
	if get_node_or_null("FlagHost") == null:
		var fh: Node2D = FlagHostScript.new() as Node2D
		fh.name = "FlagHost"
		add_child(fh)
	if get_node_or_null("CompanionHost") == null:
		var ch: Node2D = CompanionHostScript.new() as Node2D
		ch.name = "CompanionHost"
		add_child(ch)
	var host := get_node_or_null("CompanionHost")
	if host and host.has_method("rebuild"):
		host.rebuild()


func companion_origin(id: StringName) -> Vector2:
	var host := get_node_or_null("CompanionHost")
	if host and host.has_method("origin_of"):
		return host.origin_of(id)
	return Vector2(1000000, 1000000)


func companion_play_use(id: StringName) -> void:
	var host := get_node_or_null("CompanionHost")
	if host and host.has_method("play_use"):
		host.play_use(id)


func _physics_process(delta: float) -> void:
	if not _alive:
		velocity = Vector2.ZERO
		return
	var t := Tuning.data
	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var max_speed := t.player_speed * Game.buff_speed_mult()
	if Game.ufo_active:
		max_speed *= t.ufo_speed_mult
	var want := input_vec.length_squared() > 0.04
	if want:
		var wish := input_vec.normalized() * max_speed
		var accel := t.player_turn_accel if velocity.dot(wish) < 0.0 else t.player_accel
		velocity = velocity.move_toward(wish, accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, t.player_friction * delta)
		if velocity.length() < 12.0:
			velocity = Vector2.ZERO
	move_and_slide()
	_clamp_to_arena()
	var farm := Game.live_farm()
	set_in_corn(farm != null and farm.player_in_corn(global_position))

	_aura_t += delta
	var walking := want
	var want_gait := 1.0 if want else 0.0
	if not want and velocity.length() > 28.0:
		want_gait = clampf(velocity.length() / maxf(max_speed, 1.0), 0.0, 0.7)
	_gait = lerpf(_gait, want_gait, 1.0 - exp(-delta * 7.0))
	if walking and not _was_moving:
		_squash = Vector2(1.06, 0.96)
		Vfx.dust(global_position + Vector2(0, 10), 3)
	elif not walking and _was_moving:
		_squash = Vector2(0.97, 1.04)
		Vfx.dust(global_position + Vector2(0, 10), 2)
	_was_moving = walking
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	var want_lean := clampf(velocity.x / maxf(max_speed, 1.0), -1.0, 1.0) * 0.12
	if velocity.length() < 18.0:
		want_lean = 0.0
	_lean = lerpf(_lean, want_lean, 1.0 - exp(-delta * 8.0))
	visual.scale = Vector2(ART_SCALE * _squash.x, ART_SCALE * _squash.y)
	visual.rotation = _lean

	if _gait > 0.18:
		_bob_t += delta * lerpf(6.0, 16.0, _gait)
	else:
		_bob_t += delta * 5.0
	var bob_y := sin(_bob_t) * 0.35
	var head_off := Vector2.ZERO
	if body.animation == "walk" and _gait > 0.18:
		var sample := _walk_sample()
		var i0 := int(sample.x)
		var i1 := int(sample.y)
		var frac := sample.z
		bob_y = lerpf(WALK_BOB[i0], WALK_BOB[i1], frac)
		head_off = WALK_HEAD[i0].lerp(WALK_HEAD[i1], frac)
		if _flip:
			head_off.x = -head_off.x
		var fi := i0
		if fi != _step_frame and (fi == 1 or fi == 4):
			var behind := Vector2(6 if _flip else -6, 10)
			Vfx.dust(global_position + behind, 1)
		_step_frame = fi
	else:
		_step_frame = -1
	visual.position = Vector2(0, bob_y)
	head_root.position = head_off
	head_root.rotation = -_lean * 0.4
	_place_gun_arm(head_off, bob_y)
	_update_facing(input_vec)

	if _gait > 0.28:
		if body.animation != "walk":
			body.play("walk")
		var spd := clampf(velocity.length() / maxf(max_speed, 1.0), 0.0, 1.0)
		body.speed_scale = lerpf(0.55, 1.15, spd)
	elif _gait < 0.16:
		if body.animation != "idle":
			body.play("idle")
		body.speed_scale = 1.0
	else:
		body.speed_scale = lerpf(body.speed_scale, 0.7, 1.0 - exp(-delta * 8.0))

	if _iframes > 0.0:
		_iframes -= delta
		var blink := fmod(_iframes, 0.1) < 0.05
		visual.modulate.a = 0.4 if blink else 1.0
		if _iframes <= 0.0:
			visual.modulate.a = 1.0
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		visual.modulate = Color(1.0, 0.82, 0.82, visual.modulate.a)
		if _hurt_flash <= 0.0:
			visual.modulate = Color(1, 1, 1, visual.modulate.a)

	var chest := visual.get_node_or_null("ChestLight") as Sprite2D
	if chest:
		chest.modulate.a = 0.38 + 0.22 * (0.5 + 0.5 * sin(_aura_t * 3.4))
		chest.scale = Vector2.ONE * (0.85 + 0.12 * sin(_aura_t * 2.6))
	if Game.has_buff(&"shield"):
		aura.visible = true
		aura.modulate = Color(0.7, 0.55, 1.0, 0.55)
	if aura.visible:
		var pulse := 1.0 + sin(_aura_t * 6.0) * 0.08
		aura.scale = Vector2(pulse, pulse)
		if not Game.has_buff(&"shield"):
			aura.modulate.a = 0.45 + sin(_aura_t * 4.0) * 0.12


func _setup_gun_arm() -> void:
	gun_arm = get_node_or_null("GunArm") as Node2D
	if gun_arm == null:
		gun_arm = Node2D.new()
		gun_arm.name = "GunArm"
		add_child(gun_arm)
	if is_instance_valid(zapper) and zapper.get_parent() != gun_arm:
		zapper.reparent(gun_arm)
	if is_instance_valid(zapper):
		zapper.position = Vector2(8, 0)


func _place_gun_arm(head_off: Vector2 = Vector2.ZERO, bob_y: float = 0.0) -> void:
	if gun_arm == null or not is_instance_valid(gun_arm):
		return
	var side := -1.0 if _flip else 1.0
	gun_arm.position = Vector2(side * 7.0, ZAPPER_HOLD.y * ART_SCALE + bob_y + head_off.y * ART_SCALE)
	if is_instance_valid(zapper) and zapper.get_parent() == gun_arm:
		zapper.position = Vector2(8, 0)


func _walk_sample() -> Vector3:
	var n := 6
	if body.sprite_frames and body.sprite_frames.has_animation(&"walk"):
		n = maxi(body.sprite_frames.get_frame_count(&"walk"), 1)
	var u := (float(body.frame) + body.frame_progress) / float(n)
	var orig := u * float(WALK_BOB.size())
	var i0 := clampi(int(orig), 0, WALK_BOB.size() - 1)
	var i1 := (i0 + 1) % WALK_BOB.size()
	return Vector3(float(i0), float(i1), orig - floorf(orig))


func _update_facing(input_vec: Vector2) -> void:
	var want := _flip
	if is_instance_valid(zapper) and zapper.visible:
		var tgt := Foes.as_live(zapper._target)
		if tgt:
			var dx := tgt.global_position.x - global_position.x
			if absf(dx) > 10.0:
				want = dx < 0.0
		elif absf(input_vec.x) > 0.12:
			want = input_vec.x < 0.0
	elif absf(input_vec.x) > 0.12:
		want = input_vec.x < 0.0
	if want == _flip:
		return
	_flip = want
	_apply_flip()


func _apply_flip() -> void:
	body.flip_h = _flip
	face.flip_h = _flip
	helmet_glass.flip_h = _flip
	helmet_crack.flip_h = _flip
	_place_gun_arm(head_root.position if head_root else Vector2.ZERO, visual.position.y if visual else 0.0)


func _clamp_to_arena() -> void:
	var half := Tuning.data.arena_size * 0.5 - 24.0
	global_position.x = clampf(global_position.x, -half, half)
	global_position.y = clampf(global_position.y, -half, half)


func take_damage(amount: float, from: Vector2) -> void:
	if not _alive or _iframes > 0.0:
		return
	if Game.ufo_active:
		return
	if Game.god_mode:
		return
	if Game.has_buff(&"shield"):
		_iframes = 0.2
		AudioMgr.play(&"buff_shield", 0.04, -8.0)
		Vfx.sparks(global_position, 3)
		return
	var ch := get_node_or_null("CompanionHost")
	if ch and ch.has_method("try_mind_shield") and ch.try_mind_shield():
		_iframes = 0.25
		AudioMgr.play(&"buff_shield", 0.04, -8.0)
		Vfx.sparks(global_position, 5)
		return
	var hits := maxi(1, int(round(amount)))
	hp = maxf(hp - float(hits), 0.0)
	_iframes = Tuning.data.player_iframes
	_hurt_flash = 0.2
	var dir := (global_position - from).normalized()
	global_position += dir * 18.0
	AudioMgr.play(&"player_hurt", 0.05)
	AudioMgr.play(&"glass_crack", 0.04, -2.0)
	Vfx.impulse_shake(2.4)
	Vfx.sparks(global_position, 4)
	_update_helmet()
	Game.notify_hp(hp, max_hp)
	Game.notify_hurt()
	if hp <= 0.0:
		_die()


func set_in_corn(v: bool) -> void:
	_in_corn = v
	if _outline:
		_outline.visible = v


func sync_class_vitals(fill: bool = false) -> void:
	var extra := Game.plating_bonus() if Game.has_method("plating_bonus") else 0
	var want := float(Meta.helmet_pips() + extra)
	if fill or max_hp <= 0.0:
		max_hp = want
		hp = want
		return
	var delta := want - max_hp
	max_hp = want
	if delta > 0.0:
		hp += delta
	hp = clampf(hp, 0.0, max_hp)
	_update_helmet()
	Game.notify_hp(hp, max_hp)


func heal(amount: float) -> void:
	if not _alive:
		return
	hp = minf(hp + amount, max_hp)
	_update_helmet()
	Game.notify_hp(hp, max_hp)


func _update_helmet() -> void:
	var pips := clampi(int(round(hp)), 0, int(round(max_hp)))
	helmet_glass.visible = true
	# Pack: helmet_crack_5 is empty (full HP). Remaining 5+ shows no crack.
	if pips >= 5 or pips >= int(round(max_hp)):
		helmet_crack.visible = false
	else:
		var key := clampi(pips, 1, 4)
		var path := _skin.crack_path(key) if _skin else "res://art/characters/pebble9/helmet_crack_%d.png" % key
		if ResourceLoader.exists(path):
			helmet_crack.texture = load(path) as Texture2D
			helmet_crack.visible = true
		else:
			helmet_crack.visible = false
	if leak:
		leak.emitting = _alive and pips == 1


func _on_combo(_c: int) -> void:
	_sync_mood()


func _sync_mood() -> void:
	var next := Game.combo_mood()
	if next != _mood:
		_mood = next
		var path := _skin.face_path(next) if _skin else ""
		if path != "" and ResourceLoader.exists(path):
			face.texture = load(path) as Texture2D
	aura.visible = _mood == &"evil"


func _die() -> void:
	_alive = false
	if leak:
		leak.emitting = false
	zapper.set_process(false)
	if arsenal:
		arsenal.set_physics_process(false)
	AudioMgr.play(&"glass_crack", 0.02, 0.0)
	died.emit()
	Game.notify_death()


func is_alive() -> bool:
	return _alive


func grant_iframes(seconds: float) -> void:
	if not _alive:
		return
	_iframes = maxf(_iframes, seconds)


func _exit_tree() -> void:
	if Game.kill_registered.is_connected(_on_combo):
		Game.kill_registered.disconnect(_on_combo)
	if Game.run_stats_changed.is_connected(_sync_mood):
		Game.run_stats_changed.disconnect(_sync_mood)
	if Game.player == self:
		Game.player = null
