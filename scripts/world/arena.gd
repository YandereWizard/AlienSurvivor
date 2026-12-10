class_name Arena
extends Node2D
## Farm field: painted ground, dirt already in the texture, non-blocking decor.

const HAY := "res://art/world/hay_bale.png"
const FENCE := "res://art/world/fence.png"
const POST := "res://art/world/post.png"

@onready var ground: Sprite2D = $Ground


func _ready() -> void:
	add_to_group("arena")
	Game.arena = self
	var size := Tuning.data.arena_size
	ground.texture = load("res://art/world/farm_ground.png")
	ground.centered = true
	ground.position = Vector2.ZERO
	if ground.texture:
		var tex_sz: Vector2 = ground.texture.get_size()
		ground.scale = Vector2(size / tex_sz.x, size / tex_sz.y)
	ground.z_index = -20
	_scatter_decor(size)


func _scatter_decor(size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var hay_tex: Texture2D = load(HAY)
	var fence_tex: Texture2D = load(FENCE)
	var post_tex: Texture2D = load(POST)
	var half := size * 0.42
	for i in 14:
		_sprite(hay_tex, Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half)), rng.randf_range(-0.2, 0.2), -4)
	# A few fence runs that do not wall the player in.
	for run in 5:
		var origin := Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
		var dir := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
		var n := rng.randi_range(3, 6)
		for k in n:
			_sprite(fence_tex if k % 2 == 0 else post_tex, origin + dir * (28.0 * k), dir.angle(), -3)


func _sprite(tex: Texture2D, pos: Vector2, rot: float, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.rotation = rot
	s.z_index = z
	s.centered = true
	add_child(s)
