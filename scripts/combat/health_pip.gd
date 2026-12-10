class_name HealthPip
extends Node2D
## +1 helmet pip, capped at max. Rare cow drop.

const TEX := "res://art/fx/health_pickup.png"

var _vel: Vector2 = Vector2.ZERO
var _life: float = 14.0


static func spawn(tree: SceneTree, origin: Vector2) -> void:
	var g := HealthPip.new()
	var spr := Sprite2D.new()
	if ResourceLoader.exists(TEX):
		spr.texture = load(TEX) as Texture2D
	spr.centered = true
	spr.scale = Vector2(0.5, 0.5)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.add_child(spr)
	var parent := tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(g)
	g.global_position = origin
	g._vel = Vector2.UP.rotated(randf_range(-0.5, 0.5)) * 70.0
	g.z_index = 8


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var player := Game.player
	if player and is_instance_valid(player) and player.is_alive():
		var to_p: Vector2 = player.global_position - global_position
		var dist := to_p.length()
		if dist <= 16.0:
			player.heal(1.0)
			AudioMgr.play(&"xp_pickup", 0.05, -6.0)
			queue_free()
			return
		if dist <= Tuning.data.pickup_radius * Meta.pickup_mult():
			_vel = to_p.normalized() * 280.0
	global_position += _vel * delta
	_vel = _vel.move_toward(Vector2.ZERO, 40.0 * delta)
	var bob := sin(Time.get_ticks_msec() * 0.006) * 3.0
	if get_child_count() > 0:
		(get_child(0) as Node2D).position.y = bob
