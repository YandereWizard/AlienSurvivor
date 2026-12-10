class_name FarmMap
extends Node2D
## Designed ~4×4-screen farm. Buildings have feet collision; corn is walk-through.

const TEX := {
	"farmhouse": "res://art/world/farmhouse.png",
	"barn": "res://art/world/barn.png",
	"silo": "res://art/world/silo.png",
	"tractor": "res://art/world/tractor_prop.png",
	"hay": "res://art/world/hay_bale.png",
	"fence": "res://art/world/fence.png",
	"post": "res://art/world/post.png",
	"tree": "res://art/world/tree.png",
	"bush": "res://art/world/bush.png",
	"trough": "res://art/world/trough.png",
	"scarecrow": "res://art/world/scarecrow.png",
	"car": "res://art/world/police_car.png",
}

var spawn_points: Array[Vector2] = []
var barn_doors: Array[Vector2] = []
var corn_fields: Array[CornField] = []
var size: float = 3840.0


func build(p_size: float, police_cars: bool) -> void:
	size = p_size
	add_to_group("arena")
	add_to_group("farm_map")
	Game.arena = self
	y_sort_enabled = true
	_paint_ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_buildings()
	_corn(rng)
	_hay_and_fences(rng)
	_trees(rng)
	if police_cars:
		_police_cars()
	_edge_spawns()


func _paint_ground() -> void:
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = load("res://art/world/farm_ground.png") as Texture2D
	ground.centered = true
	ground.position = Vector2.ZERO
	ground.z_index = -80
	ground.z_as_relative = false
	if ground.texture:
		var tex_sz: Vector2 = ground.texture.get_size()
		ground.scale = Vector2(size / tex_sz.x, size / tex_sz.y)
	ground.y_sort_enabled = false
	add_child(ground)


func _buildings() -> void:
	# Open combat in the center. Buildings around the ring.
	_prop("farmhouse", Vector2(-1100, -900), 36.0, false)
	_prop("barn", Vector2(980, -220), 42.0, false)
	barn_doors.append(Vector2(980, 40))
	barn_doors.append(Vector2(920, 50))
	_prop("silo", Vector2(1240, -520), 22.0, false)
	_prop("tractor", Vector2(-420, 720), 20.0, true)
	_prop("trough", Vector2(720, 80), 14.0, true)
	_prop("scarecrow", Vector2(-980, 80), 10.0, true)


func _corn(rng: RandomNumberGenerator) -> void:
	var patches := [
		Rect2(-1600, -400, 720, 980),
		Rect2(220, 780, 860, 620),
		Rect2(-900, 420, 520, 520),
		Rect2(1280, 200, 480, 420),
	]
	for r in patches:
		var field := CornField.new()
		add_child(field)
		field.setup(r, rng)
		corn_fields.append(field)


func _hay_and_fences(rng: RandomNumberGenerator) -> void:
	var hays := [
		Vector2(-240, -480), Vector2(-180, -440), Vector2(160, 360),
		Vector2(420, -700), Vector2(-620, 980), Vector2(700, 640),
		Vector2(-1400, 800), Vector2(1400, -900),
	]
	for p in hays:
		_prop("hay", p, 12.0, true)
	# Fence runs that do not wall the arena — leave combat lanes.
	_fence_run(Vector2(-700, -1100), Vector2.RIGHT, 8)
	_fence_run(Vector2(400, -200), Vector2.DOWN, 5)
	_fence_run(Vector2(-200, 1100), Vector2.RIGHT, 7)
	_fence_run(Vector2(1500, 600), Vector2.DOWN, 4)


func _fence_run(origin: Vector2, dir: Vector2, n: int) -> void:
	for k in n:
		var tex := "fence" if k % 2 == 0 else "post"
		_prop(tex, origin + dir.normalized() * (30.0 * k), 8.0, true)


func _trees(rng: RandomNumberGenerator) -> void:
	var spots := [
		Vector2(-1280, -980), Vector2(-980, -1100), Vector2(-1500, -700),
		Vector2(1500, -1100), Vector2(1680, -400), Vector2(-1600, 1100),
		Vector2(1600, 1200), Vector2(200, -1200),
	]
	for p in spots:
		_prop("tree", p, 16.0, false)
		_prop("bush", p + Vector2(rng.randf_range(30, 70), rng.randf_range(10, 40)), 8.0, true)


func _police_cars() -> void:
	var half := size * 0.46
	for p in [Vector2(-half, 80), Vector2(half, -40), Vector2(120, half), Vector2(-80, -half)]:
		_prop("car", p, 18.0, false)


func _edge_spawns() -> void:
	var half := size * 0.47
	for i in 12:
		var t := float(i) / 12.0 * TAU
		spawn_points.append(Vector2(cos(t), sin(t)) * half)
	spawn_points.append_array(barn_doors)


func _prop(key: String, pos: Vector2, radius: float, plowable: bool) -> void:
	var path: String = TEX.get(key, "")
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 4
	body.collision_mask = 0
	body.add_to_group("farm_prop")
	if plowable:
		body.add_to_group("plowable")
	var spr := Sprite2D.new()
	if path != "" and ResourceLoader.exists(path):
		spr.texture = load(path) as Texture2D
	spr.centered = true
	spr.offset = Vector2(0, -8)
	body.add_child(spr)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = radius
	cs.shape = sh
	cs.position = Vector2(0, 6)
	body.add_child(cs)
	add_child(body)


func player_in_corn(p: Vector2) -> bool:
	for f in corn_fields:
		if f.contains_point(p):
			return true
	return false


func corn_spawn(rng: RandomNumberGenerator) -> Vector2:
	if corn_fields.is_empty():
		return Vector2.ZERO
	return corn_fields[rng.randi_range(0, corn_fields.size() - 1)].random_point(rng)


func plow_at(at: Vector2, radius: float) -> void:
	var r2 := radius * radius
	for n in get_tree().get_nodes_in_group("plowable"):
		if n == null or not is_instance_valid(n):
			continue
		if at.distance_squared_to(n.global_position) > r2:
			continue
		if n is CollisionObject2D:
			(n as CollisionObject2D).collision_layer = 0
		n.visible = false
		var spr := n.get_node_or_null("Sprite2D") as Sprite2D
		var tex: Texture2D = spr.texture if spr else (load(TEX["hay"]) as Texture2D)
		var p := TumbleProp.new()
		var layer := get_tree().get_first_node_in_group("prop_layer")
		if layer:
			layer.add_child(p)
		else:
			add_child(p)
		p.kick(tex, n.global_position, Vector2.RIGHT.rotated(randf() * TAU), 260.0)
