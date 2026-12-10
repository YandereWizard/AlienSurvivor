class_name Cow
extends CharacterBody2D
## Non-enemy farm wanderer. Pushed by enemies. Rare health drop.

enum Mood { WALK, STOP, LOOK }

const FRAMES := "res://art/characters/cow"

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow

var _mood: Mood = Mood.WALK
var _timer: float = 1.0
var _dir: Vector2 = Vector2.RIGHT
var _moo_cd: float = 3.0
var _dead: bool = false
var hp: float = 18.0


func _ready() -> void:
	add_to_group("cows")
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 16
	collision_mask = 4
	if ResourceLoader.exists("res://art/characters/cow/idle_0.png"):
		sprite.texture = load("res://art/characters/cow/idle_0.png") as Texture2D
	_timer = randf_range(0.6, 2.2)
	_dir = Vector2.RIGHT.rotated(randf() * TAU)
	_moo_cd = randf_range(2.0, 8.0)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_timer -= delta
	_moo_cd -= delta
	if _moo_cd <= 0.0:
		_moo_cd = randf_range(4.0, 10.0)
		AudioMgr.play_at(&"cow_moo", global_position, 0.08, -8.0)
	match _mood:
		Mood.WALK:
			velocity = _dir * 28.0
			if _timer <= 0.0:
				_mood = Mood.STOP
				_timer = randf_range(0.5, 1.6)
		Mood.STOP:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				_mood = Mood.LOOK if randf() < 0.5 else Mood.WALK
				_timer = randf_range(0.6, 1.8)
				_dir = Vector2.RIGHT.rotated(randf() * TAU)
		Mood.LOOK:
			velocity = Vector2.ZERO
			if ResourceLoader.exists("res://art/characters/cow/look.png"):
				sprite.texture = load("res://art/characters/cow/look.png") as Texture2D
			if _timer <= 0.0:
				_mood = Mood.WALK
				_timer = randf_range(1.0, 2.4)
				if ResourceLoader.exists("res://art/characters/cow/idle_0.png"):
					sprite.texture = load("res://art/characters/cow/idle_0.png") as Texture2D
	_push_from_enemies(delta)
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
	hp -= amount
	velocity += (global_position - from).normalized() * 40.0
	if hp <= 0.0:
		_poof()


func is_targetable() -> bool:
	return not _dead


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
	queue_free()


func _try_abduct(delta: float) -> void:
	if not Input.is_action_pressed("abduct"):
		return
	var player := Game.player
	if player == null or not player.is_alive():
		return
	if global_position.distance_to(player.global_position) > 52.0:
		return
	_abduct_hold = _abduct_hold + delta
	if Engine.get_process_frames() % 8 == 0:
		AudioMgr.play(&"beam", 0.04, -12.0)
		Vfx.chain_arc(player.global_position + Vector2(0, -18), global_position)
	if _abduct_hold >= 1.15:
		_poof()


var _abduct_hold: float = 0.0
