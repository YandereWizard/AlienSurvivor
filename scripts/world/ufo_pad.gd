class_name UfoPad
extends Area2D
## Landed saucer. Channel 2.5s while standing on it, then lift off.

const SAUCER := "res://art/vfx/ufo_saucer.png"
const GLOW := "res://art/vfx/ufo_glow.png"
const BEACON := "res://art/vfx/ufo_beacon.png"
const RING := "res://art/vfx/ufo_ring.png"

var progress: float = 0.0
var _need: float = 2.5
var _body: Sprite2D
var _glow: Sprite2D
var _beacon: Sprite2D
var _ring: TextureProgressBar
var _on: bool = false
var _t: float = 0.0
var _spent: bool = false


static func spawn(tree: SceneTree, at: Vector2) -> UfoPad:
	var pad := UfoPad.new()
	var parent := tree.get_first_node_in_group("prop_layer")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(pad)
	pad.global_position = at
	return pad


func _ready() -> void:
	add_to_group("ufo_pad")
	add_to_group("buff_pickups")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 6
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	var sh := CircleShape2D.new()
	sh.radius = 34.0
	var cs := CollisionShape2D.new()
	cs.shape = sh
	add_child(cs)
	_need = Tuning.data.ufo_channel if Tuning.data else 2.5
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	if ResourceLoader.exists(GLOW):
		_glow.texture = load(GLOW) as Texture2D
	_glow.material = add
	_glow.modulate = Color(0.55, 1.0, 1.1, 0.55)
	_glow.z_index = -1
	add_child(_glow)
	_body = Sprite2D.new()
	if ResourceLoader.exists(SAUCER):
		_body.texture = load(SAUCER) as Texture2D
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_body.scale = Vector2(0.42, 0.42)
	_body.position = Vector2(0, -8)
	add_child(_body)
	_beacon = Sprite2D.new()
	if ResourceLoader.exists(BEACON):
		_beacon.texture = load(BEACON) as Texture2D
	_beacon.material = add
	_beacon.position = Vector2(0, -46)
	_beacon.scale = Vector2(0.7, 0.7)
	add_child(_beacon)
	_ring = TextureProgressBar.new()
	_ring.min_value = 0
	_ring.max_value = 1
	_ring.value = 0
	_ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	if ResourceLoader.exists("res://art/ui/buff_ring.png"):
		var rtex := load("res://art/ui/buff_ring.png") as Texture2D
		_ring.texture_progress = rtex
		_ring.texture_under = rtex
	elif ResourceLoader.exists(RING):
		var rtex2 := load(RING) as Texture2D
		_ring.texture_progress = rtex2
		_ring.texture_under = rtex2
	_ring.tint_under = Color(0.15, 0.22, 0.3, 0.45)
	_ring.modulate = Color("8CE8FF")
	_ring.size = Vector2(92, 92)
	_ring.position = Vector2(-46, -46)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	body_entered.connect(func(n: Node) -> void:
		if n and n.is_in_group("player"):
			_on = true
	)
	body_exited.connect(func(n: Node) -> void:
		if n and n.is_in_group("player"):
			_on = false
	)


func _process(delta: float) -> void:
	if _spent or not Game.is_run_active or Game.is_dead:
		return
	if get_tree().paused:
		return
	if Game.ufo_active:
		return
	_t += delta
	_glow.scale = Vector2.ONE * (1.15 + 0.12 * sin(_t * 3.2))
	_glow.modulate.a = 0.4 + 0.18 * sin(_t * 4.0)
	_beacon.modulate.a = 0.55 + 0.45 * absf(sin(_t * 5.0))
	_body.position.y = -8 + sin(_t * 2.4) * 2.0
	var player := Game.player
	if player and is_instance_valid(player) and player.global_position.distance_to(global_position) < 38.0:
		_on = true
	if _on and player and player.has_method("is_alive") and player.is_alive():
		progress = minf(progress + delta, _need)
		_pull_gems(delta)
		if Engine.get_process_frames() % 8 == 0:
			Vfx.sparks(global_position + Vector2(randf_range(-12, 12), randf_range(-8, 4)), 1)
		if progress >= _need:
			_launch()
			return
	else:
		progress = maxf(progress - delta * 0.55, 0.0)
	if _ring:
		_ring.value = progress / maxf(_need, 0.01)
	queue_redraw()


func _draw() -> void:
	var u := progress / maxf(_need, 0.01)
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 48, Color(0.2, 0.38, 0.48, 0.5), 3.5, true)
	if u > 0.01:
		draw_arc(Vector2.ZERO, 34.0, -PI * 0.5, -PI * 0.5 + TAU * u, 48, Color(0.55, 0.95, 1.0, 0.95), 5.0, true)


func _pull_gems(_delta: float) -> void:
	for g in XpGem.live:
		if g == null or not is_instance_valid(g):
			continue
		if global_position.distance_to(g.global_position) < 220.0:
			g._vacuum = true


func _launch() -> void:
	if _spent:
		return
	_spent = true
	_ring.visible = false
	AudioMgr.play(&"beam", 0.02, -6.0)
	AudioMgr.play(&"ufo_hum", 0.0, -4.0)
	var ride := UfoRide.new()
	var world := get_parent()
	if world:
		world.add_child(ride)
	else:
		get_tree().current_scene.add_child(ride)
	ride.begin(global_position)
	visible = false
	set_process(false)
	queue_free()


func sweep_away() -> void:
	if is_queued_for_deletion():
		return
	visible = false
	queue_free()
