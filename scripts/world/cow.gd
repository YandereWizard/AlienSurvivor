class_name Cow
extends CharacterBody2D
## Non-enemy farm wanderer. Pushed by enemies. Rare health drop. Cool abduct beam.

enum Mood { WALK, STOP, LOOK, MOO }

const FRAMES := "res://art/characters/cow"
const CANVAS := Vector2(320, 344)
const ANCHOR := Vector2(160, 334)
const ART_SCALE := 0.5

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow

var _mood: Mood = Mood.WALK
var _timer: float = 1.0
var _dir: Vector2 = Vector2.RIGHT
var _moo_cd: float = 3.0
var _dead: bool = false
var hp: float = 64.0
var _abduct_hold: float = 0.0
var _beam: Line2D
var _lift: float = 0.0
var _flash: float = 0.0
var _knock: Vector2 = Vector2.ZERO
const KNOCK_MAX := 180.0
const KNOCK_DECAY := 720.0


func _ready() -> void:
	add_to_group("cows")
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 16
	collision_mask = 4
	sprite.sprite_frames = FrameSheets.from_folder(FRAMES, {
		"walk": [6, 8.0],
		"idle": [4, 4.0],
		"look": [3, 3.0],
		"moo": [3, 8.0],
		"abducted": [1, 1.0],
	}, {"moo": false, "abducted": false})
	sprite.scale = Vector2(ART_SCALE, ART_SCALE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FrameSheets.apply_feet(sprite, CANVAS, ANCHOR)
	sprite.play("idle")
	sprite.speed_scale = 0.88 + randf() * 0.28
	if shadow:
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.5)
		shadow.scale = Vector2(1.2, 0.5)
	hp = Tuning.data.cow_max_hp
	_timer = randf_range(0.6, 2.2)
	_dir = Vector2.RIGHT.rotated(randf() * TAU)
	_moo_cd = randf_range(2.0, 8.0)
	_beam = Line2D.new()
	_beam.width = 22.0
	_beam.default_color = Color(0.45, 0.9, 1.0, 1.0)
	_beam.antialiased = true
	_beam.z_index = 80
	_beam.z_as_relative = false
	_beam.modulate.a = 0.0
	add_child(_beam)
	var glow := Line2D.new()
	glow.name = "BeamGlow"
	glow.width = 56.0
	glow.default_color = Color(0.35, 0.75, 1.0, 1.0)
	glow.antialiased = true
	glow.z_index = 79
	glow.z_as_relative = false
	glow.modulate.a = 0.0
	add_child(glow)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		var u := _flash / 0.12
		sprite.modulate = Color(1.0 + 0.7 * u, 1.0 + 0.35 * u, 1.0 + 0.15 * u, 1.0)
	_timer -= delta
	_moo_cd -= delta
	if _moo_cd <= 0.0:
		_moo_cd = randf_range(4.0, 10.0)
		AudioMgr.play_at(&"cow_moo", global_position, 0.08, -8.0)
		_mood = Mood.MOO
		_timer = 0.45
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("moo"):
			sprite.play("moo")
	match _mood:
		Mood.WALK:
			velocity = _dir * 28.0
			if sprite.animation != "walk":
				sprite.play("walk")
			if _timer <= 0.0:
				_mood = Mood.STOP
				_timer = randf_range(0.5, 1.6)
		Mood.STOP:
			velocity = Vector2.ZERO
			if sprite.animation != "idle":
				sprite.play("idle")
			if _timer <= 0.0:
				_mood = Mood.LOOK if randf() < 0.5 else Mood.WALK
				_timer = randf_range(0.6, 1.8)
				_dir = Vector2.RIGHT.rotated(randf() * TAU)
		Mood.LOOK:
			velocity = Vector2.ZERO
			if sprite.animation != "look":
				sprite.play("look")
			if _timer <= 0.0:
				_mood = Mood.WALK
				_timer = randf_range(1.0, 2.4)
		Mood.MOO:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				_mood = Mood.WALK
				_timer = randf_range(1.0, 2.0)
	_push_from_enemies(delta)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_DECAY * delta)
	if _knock.length() > KNOCK_MAX:
		_knock = _knock.limit_length(KNOCK_MAX)
	velocity += _knock
	move_and_slide()
	var half := Tuning.data.arena_size * 0.5 - 24.0
	global_position.x = clampf(global_position.x, -half, half)
	global_position.y = clampf(global_position.y, -half, half)
	if absf(_dir.x) > 0.1:
		sprite.flip_h = _dir.x < 0.0
	_try_abduct(delta)


func _push_from_enemies(_delta: float) -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		var d: Vector2 = global_position - n.global_position
		var ds := d.length_squared()
		if ds < 36.0 * 36.0 and ds > 0.01:
			velocity += d.normalized() * 90.0


func take_hit(amount: float, from: Vector2, _chained: bool = false, _effect: StringName = &"", _status: Dictionary = {}) -> void:
	if _dead:
		return
	# Cows ignore execute/cooked one-shots; they just take the numeric damage.
	hp -= amount
	_flash = 0.12
	sprite.modulate = Color(1.75, 1.4, 1.15, 1.0)
	Vfx.damage_number(global_position + Vector2(0, -22), amount, false)
	Vfx.sparks(global_position + Vector2(0, -10), 3)
	velocity += (global_position - from).normalized() * 40.0
	if hp <= 0.0:
		_poof()


func is_targetable() -> bool:
	return not _dead


func apply_knockback(impulse: Vector2) -> void:
	if _dead:
		return
	_knock = (_knock + impulse).limit_length(KNOCK_MAX)


func _poof() -> void:
	_dead = true
	AudioMgr.play_at(&"cow_moo_sad", global_position, 0.04, -4.0)
	Vfx.smoke(global_position, 6)
	if ResourceLoader.exists("res://art/vfx/cow_poof.png"):
		Vfx.sparks(global_position, 8)
	var chance := 0.10
	if Game.current_level:
		chance = Game.current_level.cow_health_drop_chance
	if randf() < chance:
		HealthPip.spawn(get_tree(), global_position)
	sprite.modulate = Color(1, 1, 1, 0.7)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.16)
	tw.tween_callback(queue_free)


func _try_abduct(delta: float) -> void:
	var player := Game.player
	var holding: bool = Input.is_action_pressed("abduct") and player != null and is_instance_valid(player) and player.is_alive() and global_position.distance_to(player.global_position) <= 96.0
	if not holding:
		_abduct_hold = 0.0
		_lift = move_toward(_lift, 0.0, delta * 80.0)
		sprite.position.y = -_lift
		if _beam:
			_beam.modulate.a = move_toward(_beam.modulate.a, 0.0, delta * 4.0)
		var glow_off := get_node_or_null("BeamGlow") as Line2D
		if glow_off:
			glow_off.modulate.a = move_toward(glow_off.modulate.a, 0.0, delta * 4.0)
		return
	_abduct_hold += delta
	_lift = minf(_lift + delta * 40.0, 48.0)
	sprite.position.y = -_lift
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("abducted"):
		sprite.play("abducted")
	if _beam and player:
		var from := to_local(player.global_position + Vector2(0, -36))
		var tip := Vector2(0, -_lift - 28.0)
		_beam.points = PackedVector2Array([from, tip])
		_beam.modulate = Color(0.55, 0.92, 1.0, 0.78 + 0.18 * sin(Time.get_ticks_msec() * 0.02))
		_beam.width = 28.0 + sin(Time.get_ticks_msec() * 0.03) * 6.0
		var glow := get_node_or_null("BeamGlow") as Line2D
		if glow:
			glow.points = _beam.points
			glow.modulate = Color(0.4, 0.82, 1.0, 0.28 + 0.12 * sin(Time.get_ticks_msec() * 0.025))
			glow.width = _beam.width * 2.1
	if Engine.get_process_frames() % 8 == 0:
		AudioMgr.play(&"beam", 0.04, -12.0)
		Vfx.sparks(global_position + Vector2(0, -_lift), 2)
	if _abduct_hold >= 1.15:
		_poof()
