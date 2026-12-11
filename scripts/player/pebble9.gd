class_name Pebble9
extends CharacterBody2D

signal died

const FRAMES_DIR := "res://art/characters/pebble9"
const FACE := {
	&"cute": "res://art/characters/pebble9/face_cute.png",
	&"mischief": "res://art/characters/pebble9/face_mischief.png",
	&"smug": "res://art/characters/pebble9/face_smug.png",
	&"evil": "res://art/characters/pebble9/face_evil.png",
}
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


func _ready() -> void:
	add_to_group("player")
	Game.player = self
	max_hp = float(Meta.helmet_pips())
	hp = max_hp
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 4
	visual.scale = Vector2(ART_SCALE, ART_SCALE)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.sprite_frames = FrameSheets.from_folder(FRAMES_DIR, {
		"idle": [4, 6.0, "body_idle"],
		"walk": [6, 14.0, "body_walk"],
	})
	body.play("idle")
	FrameSheets.apply_feet(body, CANVAS, ANCHOR)
	# Faces are full heads on the same 192 canvas. Hide the old separate-head layer.
	head.visible = false
	FrameSheets.apply_feet(face, CANVAS, ANCHOR)
	FrameSheets.apply_feet(helmet_glass, CANVAS, ANCHOR)
	FrameSheets.apply_feet(helmet_crack, CANVAS, ANCHOR)
	if ResourceLoader.exists("res://art/characters/pebble9/helmet_glass.png"):
		helmet_glass.texture = load("res://art/characters/pebble9/helmet_glass.png") as Texture2D
	face.texture = load(FACE[&"cute"]) as Texture2D
	face.z_index = 1
	helmet_glass.z_index = 2
	helmet_crack.z_index = 3
	zapper.position = ZAPPER_HOLD * ART_SCALE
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
	chest.modulate = Color(0.7, 0.95, 1.0, 0.55)
	visual.add_child(chest)
	Game.notify_hp(hp, max_hp)
	if not Game.kill_registered.is_connected(_on_combo):
		Game.kill_registered.connect(_on_combo)
	if not Game.run_stats_changed.is_connected(_sync_mood):
		Game.run_stats_changed.connect(_sync_mood)


func rebuild_arsenal() -> void:
	if arsenal and arsenal.has_method("rebuild"):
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
	var farm := Game.arena as FarmMap
	set_in_corn(farm != null and farm.player_in_corn(global_position))

	_aura_t += delta
	var walking := want
	if walking and not _was_moving:
		_squash = Vector2(1.10, 0.92)
		Vfx.dust(global_position + Vector2(0, 10), 3)
	elif not walking and _was_moving:
		_squash = Vector2(0.94, 1.08)
		Vfx.dust(global_position + Vector2(0, 10), 2)
	_was_moving = walking
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-22.0 * delta))
	visual.scale = Vector2(ART_SCALE * _squash.x, ART_SCALE * _squash.y)

	if walking:
		_bob_t += delta * 16.0
	else:
		_bob_t += delta * 5.0
	var bob_y := 0.0
	if walking and body.animation == "walk":
		var fi := clampi(body.frame, 0, WALK_BOB.size() - 1)
		bob_y = WALK_BOB[fi]
	else:
		bob_y = sin(_bob_t) * 0.35
	visual.position = Vector2(0, bob_y)
	var head_off := Vector2.ZERO
	if walking and body.animation == "walk":
		var fi := clampi(body.frame, 0, WALK_HEAD.size() - 1)
		head_off = WALK_HEAD[fi]
		if _flip:
			head_off.x = -head_off.x
		if fi != _step_frame and (fi == 1 or fi == 4):
			var behind := Vector2(6 if _flip else -6, 10)
			Vfx.dust(global_position + behind, 1)
		_step_frame = fi
	else:
		_step_frame = -1
	head_root.position = head_off
	zapper.position.y = (ZAPPER_HOLD.y + head_off.y) * ART_SCALE + bob_y
	zapper.position.x = (-ZAPPER_HOLD.x if _flip else ZAPPER_HOLD.x) * ART_SCALE

	if walking:
		if body.animation != "walk":
			body.play("walk")
		if absf(input_vec.x) > 0.1:
			_flip = input_vec.x < 0.0
			_apply_flip()
	else:
		if body.animation != "idle":
			body.play("idle")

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


func _apply_flip() -> void:
	body.flip_h = _flip
	face.flip_h = _flip
	helmet_glass.flip_h = _flip
	helmet_crack.flip_h = _flip
	zapper.position.x = -ZAPPER_HOLD.x * ART_SCALE if _flip else ZAPPER_HOLD.x * ART_SCALE
	zapper.position.y = ZAPPER_HOLD.y * ART_SCALE + visual.position.y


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
		var path := "res://art/characters/pebble9/helmet_crack_%d.png" % key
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
		if FACE.has(next):
			face.texture = load(FACE[next]) as Texture2D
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
