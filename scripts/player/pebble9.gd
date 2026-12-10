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


func _ready() -> void:
	add_to_group("player")
	Game.player = self
	max_hp = float(Meta.helmet_pips())
	hp = max_hp
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 4
	body.sprite_frames = FrameSheets.from_folder(FRAMES_DIR, {
		"idle": [4, 6.0],
		"walk": [6, 12.0],
		"hurt": [2, 10.0],
	})
	body.play("idle")
	if ResourceLoader.exists("res://art/characters/pebble9/head.png"):
		head.texture = load("res://art/characters/pebble9/head.png") as Texture2D
	if ResourceLoader.exists("res://art/characters/pebble9/helmet_glass.png"):
		helmet_glass.texture = load("res://art/characters/pebble9/helmet_glass.png") as Texture2D
	face.texture = load(FACE[&"cute"]) as Texture2D
	_update_helmet()
	_sync_mood()
	rebuild_arsenal()
	Game.notify_hp(hp, max_hp)
	if not Game.kill_registered.is_connected(_on_combo):
		Game.kill_registered.connect(_on_combo)
	if not Game.run_stats_changed.is_connected(_sync_mood):
		Game.run_stats_changed.connect(_sync_mood)


func rebuild_arsenal() -> void:
	if arsenal and arsenal.has_method("rebuild"):
		arsenal.rebuild()


func _physics_process(delta: float) -> void:
	if not _alive:
		velocity = Vector2.ZERO
		return
	var t := Tuning.data
	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_vec * t.player_speed
	move_and_slide()
	_clamp_to_arena()

	_aura_t += delta
	var bob := sin(_aura_t * 6.0) * (2.2 if input_vec.length_squared() > 0.04 else 1.4)
	head_root.position.y = bob

	if input_vec.length_squared() > 0.04:
		if body.animation != "walk":
			body.play("walk")
		if absf(input_vec.x) > 0.1:
			var flip := input_vec.x < 0.0
			body.flip_h = flip
			head.flip_h = flip
			face.flip_h = flip
			helmet_glass.flip_h = flip
			helmet_crack.flip_h = flip
			zapper.position.x = -10.0 if flip else 10.0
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

	if aura.visible:
		var pulse := 1.0 + sin(_aura_t * 6.0) * 0.08
		aura.scale = Vector2(pulse, pulse)
		aura.modulate.a = 0.45 + sin(_aura_t * 4.0) * 0.12


func _clamp_to_arena() -> void:
	var half := Tuning.data.arena_size * 0.5 - 24.0
	global_position.x = clampf(global_position.x, -half, half)
	global_position.y = clampf(global_position.y, -half, half)


func take_damage(amount: float, from: Vector2) -> void:
	if not _alive or _iframes > 0.0:
		return
	if Game.god_mode:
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


func heal(amount: float) -> void:
	if not _alive:
		return
	hp = minf(hp + amount, max_hp)
	_update_helmet()
	Game.notify_hp(hp, max_hp)


func _update_helmet() -> void:
	var pips := clampi(int(round(hp)), 0, int(round(max_hp)))
	helmet_glass.visible = true
	# Cracks sit on the glass, never on the face. Hide when undamaged.
	if pips >= int(round(max_hp)):
		helmet_crack.visible = false
	else:
		var key := clampi(pips, 1, 7)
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
