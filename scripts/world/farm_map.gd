class_name FarmMap
extends Node2D
## Huge farm (~12×12 screens). Varied districts, big corn, feet collision.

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
var size: float = 12000.0
var _props: Array[Node2D] = []
var _cull_t: float = 0.0


func build(p_size: float, police_cars: bool) -> void:
	size = p_size
	add_to_group("arena")
	add_to_group("farm_map")
	Game.arena = self
	y_sort_enabled = true
	_paint_ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_districts(rng)
	if barn_doors.is_empty():
		_homestead(Vector2(size * 0.18, size * 0.12), 1, rng)
	_big_corn(rng)
	if police_cars:
		_police_cars()
	_edge_spawns()


func _paint_ground() -> void:
	var tex := load("res://art/world/farm_ground.png") as Texture2D
	var cell := 1024.0
	if tex:
		cell = float(tex.get_width())
	var n := int(ceil(size / cell)) + 1
	var origin := -size * 0.5
	for x in n:
		for y in n:
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.position = Vector2(origin + float(x) * cell, origin + float(y) * cell)
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var checker := (x + y) % 3
			if checker == 1:
				s.modulate = Color(0.97, 1.02, 0.96, 1)
			elif checker == 2:
				s.modulate = Color(1.02, 1.0, 0.95, 1)
			s.z_index = -80
			s.z_as_relative = false
			s.y_sort_enabled = false
			add_child(s)


func _districts(rng: RandomNumberGenerator) -> void:
	# Open combat in the very center. Homesteads on a coarse grid.
	var step := 2200.0
	var half := size * 0.38
	var i := 0
	var y := -half
	while y <= half:
		var x := -half
		while x <= half:
			if Vector2(x, y).length() < 700.0:
				x += step
				continue
			var kind := i % 5
			_homestead(Vector2(x, y), kind, rng)
			i += 1
			x += step
		y += step
	# Extra trees along the rim.
	for k in 28:
		var t := float(k) / 28.0 * TAU
		var r := size * 0.44
		_prop("tree", Vector2(cos(t), sin(t)) * r, 16.0, false)
		_prop("bush", Vector2(cos(t + 0.08), sin(t + 0.08)) * (r - 80.0), 8.0, true)


func _homestead(origin: Vector2, kind: int, rng: RandomNumberGenerator) -> void:
	match kind:
		0:
			_prop("farmhouse", origin + Vector2(-40, -30), 36.0, false)
			_prop("trough", origin + Vector2(90, 40), 14.0, true)
			_prop("scarecrow", origin + Vector2(-120, 80), 10.0, true)
			_hay_clump(origin + Vector2(60, 90), rng)
		1:
			_prop("barn", origin, 42.0, false)
			barn_doors.append(origin + Vector2(0, 70))
			barn_doors.append(origin + Vector2(-40, 80))
			_prop("silo", origin + Vector2(160, -80), 22.0, false)
			_fence_run(origin + Vector2(-90, 120), Vector2.RIGHT, 6)
		2:
			_prop("tractor", origin, 20.0, true)
			_hay_clump(origin + Vector2(80, 20), rng)
			_hay_clump(origin + Vector2(-70, 50), rng)
			_fence_run(origin + Vector2(-40, -80), Vector2.RIGHT, 5)
		3:
			_prop("silo", origin, 22.0, false)
			_prop("tree", origin + Vector2(-90, 40), 16.0, false)
			_prop("tree", origin + Vector2(70, -30), 16.0, false)
			_prop("bush", origin + Vector2(40, 70), 8.0, true)
		_:
			_prop("scarecrow", origin, 10.0, true)
			_prop("tree", origin + Vector2(110, -40), 16.0, false)
			_hay_clump(origin + Vector2(-50, 60), rng)


func _hay_clump(origin: Vector2, rng: RandomNumberGenerator) -> void:
	for k in 3:
		_prop("hay", origin + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20)), 12.0, true)


func _big_corn(rng: RandomNumberGenerator) -> void:
	var patches := [
		Rect2(-4200, -2800, 1100, 900),
		Rect2(-900, -3800, 1400, 1000),
		Rect2(2400, -3200, 1200, 860),
		Rect2(3800, -400, 980, 1200),
		Rect2(2200, 2600, 1400, 1100),
		Rect2(-600, 3000, 1600, 900),
		Rect2(-3600, 1800, 1200, 1000),
		Rect2(-4000, -200, 900, 1400),
		Rect2(800, 800, 720, 720),
		Rect2(-1600, 200, 640, 880),
		Rect2(180, 120, 420, 300),
	]
	if size < 4000.0:
		patches = patches.slice(0, 4)
	for r in patches:
		var field := CornField.new()
		add_child(field)
		field.setup(r, rng)
		corn_fields.append(field)


func _fence_run(origin: Vector2, dir: Vector2, n: int) -> void:
	for k in n:
		var tex := "fence" if k % 2 == 0 else "post"
		_prop(tex, origin + dir.normalized() * (30.0 * k), 8.0, true)


func _police_cars() -> void:
	var half := size * 0.46
	for p in [Vector2(-half, 80), Vector2(half, -40), Vector2(120, half), Vector2(-80, -half), Vector2(half * 0.6, half * 0.6), Vector2(-half * 0.7, half * 0.4)]:
		_prop("car", p, 18.0, false)


func _edge_spawns() -> void:
	var half := size * 0.47
	for i in 16:
		var t := float(i) / 16.0 * TAU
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
	_props.append(body)


func _process(delta: float) -> void:
	_cull_t -= delta
	if _cull_t > 0.0:
		return
	_cull_t = 0.2
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var cpos := cam.global_position
	var zoom := cam.zoom.x
	var cull := 1600.0 / maxf(zoom, 0.12)
	var r2 := cull * cull
	for p in _props:
		if p == null or not is_instance_valid(p):
			continue
		p.visible = p.position.distance_squared_to(cpos) < r2


func player_in_corn(p: Vector2) -> bool:
	for f in corn_fields:
		if f.visible and f.contains_point(p):
			return true
	return false


func corn_spawn(rng: RandomNumberGenerator) -> Vector2:
	if corn_fields.is_empty():
		return Vector2.ZERO
	var player := Game.player
	if player:
		var near: Array[CornField] = []
		for f in corn_fields:
			if f.rect.get_center().distance_squared_to(player.global_position) < 1800.0 * 1800.0:
				near.append(f)
		if not near.is_empty():
			return near[rng.randi_range(0, near.size() - 1)].random_point(rng)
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
