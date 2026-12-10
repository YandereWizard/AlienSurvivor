class_name TumbleProp
extends Node2D
## Cartoon top-down tumble: slides, spins, fake-height bounce, then rests.

var velocity: Vector2 = Vector2.ZERO
var spin: float = 0.0
var height: float = 0.0
var height_vel: float = 0.0
var rest_time: float = 8.0
var _sprite: Sprite2D
var _alive: bool = false
var _ground_y_scale: float = 1.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	add_child(_sprite)
	z_index = 5
	set_physics_process(false)


func kick(tex: Texture2D, origin: Vector2, dir: Vector2, impulse: float = 180.0) -> void:
	if tex:
		_sprite.texture = tex
		_sprite.scale = Vector2(0.5, 0.5)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_position = origin
	velocity = dir.normalized() * impulse * randf_range(0.8, 1.2) + Vector2(randf_range(-40, 40), randf_range(-20, 20))
	spin = randf_range(-12.0, 12.0)
	height = 10.0
	height_vel = randf_range(90.0, 140.0)
	rest_time = randf_range(6.0, 10.0)
	_alive = true
	modulate.a = 1.0
	visible = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	velocity = velocity.move_toward(Vector2.ZERO, 220.0 * delta)
	global_position += velocity * delta
	rotation += spin * delta
	spin = move_toward(spin, 0.0, 8.0 * delta)
	height_vel -= 520.0 * delta
	height += height_vel * delta
	if height <= 0.0:
		height = 0.0
		if absf(height_vel) > 40.0:
			height_vel = -height_vel * 0.35
			velocity *= 0.7
			spin *= 0.7
		else:
			height_vel = 0.0
			velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
	_sprite.position.y = -height * 0.35
	var s := 0.5 * (1.0 + height * 0.008)
	_sprite.scale = Vector2(s, s)
	rest_time -= delta
	if rest_time <= 0.0:
		modulate.a -= delta * 1.5
		if modulate.a <= 0.0:
			_alive = false
			visible = false
			set_physics_process(false)
			queue_free()
