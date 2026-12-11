class_name FarmMap
extends Node2D
## Huge farm (~12×12 screens). Grass tiles, dirt paths, pack-2 props, corn.

const TILE := 128.0
const ART := 0.5
const GRASS := "res://art/world/grass.png"
const PATH := {
	"ns": "res://art/world/paths/path_straight_v.png",
	"ew": "res://art/world/paths/path_straight_h.png",
	"se": "res://art/world/paths/path_corner_se.png",
	"sw": "res://art/world/paths/path_corner_sw.png",
	"ne": "res://art/world/paths/path_corner_ne.png",
	"nw": "res://art/world/paths/path_corner_nw.png",
	"nse": "res://art/world/paths/path_t_nse.png",
	"nsw": "res://art/world/paths/path_t_nsw.png",
	"wes": "res://art/world/paths/path_t_wes.png",
	"wen": "res://art/world/paths/path_t_wen.png",
	"cross": "res://art/world/paths/path_cross.png",
	"n": "res://art/world/paths/path_end_n.png",
	"s": "res://art/world/paths/path_end_s.png",
	"e": "res://art/world/paths/path_end_e.png",
	"w": "res://art/world/paths/path_end_w.png",
}
const PROP := {
	"farmhouse": { "tex": "res://art/world/farmhouse.png", "size": Vector2(720, 695), "col": Vector2(648, 278), "off": Vector2(-324, -278), "plow": false },
	"barn": { "tex": "res://art/world/barn.png", "size": Vector2(800, 782), "col": Vector2(736, 328), "off": Vector2(-368, -328), "plow": false },
	"silo": { "tex": "res://art/world/silo.png", "size": Vector2(305, 560), "col": Vector2(259, 112), "off": Vector2(-130, -112), "plow": false },
	"tractor": { "tex": "res://art/world/tractor_prop.png", "size": Vector2(340, 286), "col": Vector2(289, 128), "off": Vector2(-145, -128), "plow": true },
	"hay0": { "tex": "res://art/world/hay_bale_0.png", "size": Vector2(190, 185), "col": Vector2(180, 101), "off": Vector2(-90, -101), "plow": true },
	"hay1": { "tex": "res://art/world/hay_bale_1.png", "size": Vector2(175, 176), "col": Vector2(166, 88), "off": Vector2(-83, -88), "plow": true },
	"trough": { "tex": "res://art/world/trough.png", "size": Vector2(230, 189), "col": Vector2(218, 113), "off": Vector2(-109, -113), "plow": true },
	"scarecrow": { "tex": "res://art/world/scarecrow.png", "size": Vector2(192, 260), "col": Vector2(24, 16), "off": Vector2(-12, -16), "plow": true },
	"tree0": { "tex": "res://art/world/tree_0.png", "size": Vector2(300, 380), "col": Vector2(66, 26), "off": Vector2(-33, -26), "plow": false },
	"tree1": { "tex": "res://art/world/tree_1.png", "size": Vector2(277, 420), "col": Vector2(55, 25), "off": Vector2(-28, -25), "plow": false },
	"bush0": { "tex": "res://art/world/bush_0.png", "size": Vector2(170, 145), "col": Vector2(0, 0), "off": Vector2.ZERO, "plow": true },
	"bush1": { "tex": "res://art/world/bush_1.png", "size": Vector2(210, 165), "col": Vector2(0, 0), "off": Vector2.ZERO, "plow": true },
	"fence": { "tex": "res://art/world/fence.png", "size": Vector2(256, 84), "col": Vector2(256, 24), "off": Vector2(-128, -24), "plow": true },
	"fence_v": { "tex": "res://art/world/fence_vertical.png", "size": Vector2(81, 256), "col": Vector2(36, 256), "off": Vector2(-18, -256), "plow": true },
	"post": { "tex": "res://art/world/post.png", "size": Vector2(27, 66), "col": Vector2(30, 18), "off": Vector2(-15, -18), "plow": true },
	"car": { "tex": "res://art/world/police_car.png", "size": Vector2(220, 140), "col": Vector2(180, 70), "off": Vector2(-90, -70), "plow": false },
}

var spawn_points: Array[Vector2] = []
var barn_doors: Array[Vector2] = []
var corn_fields: Array[CornField] = []
var size: float = 12000.0
var _props: Array[Node2D] = []
var _cull_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _exit_tree() -> void:
	if Game.arena == self:
		Game.arena = null


func build(p_size: float, police_cars: bool) -> void:
	size = p_size
	add_to_group("arena")
	add_to_group("farm_map")
	Game.arena = self
	y_sort_enabled = true
	_rng.seed = 9
	_paint_ground()
	_paint_paths()
	_districts()
	if barn_doors.is_empty():
		_homestead(Vector2(size * 0.18, size * 0.12), 1)
	_scatter_breakup()
	_scatter_decals()
	_big_corn()
	if police_cars:
		_police_cars()
	_edge_spawns()
	var grade := LookGrade.new()
	grade.name = "LookGrade"
	add_child(grade)
	var lid: StringName = Game.selected_level_id if Game.current_level == null else Game.current_level.id
	if Game.current_level:
		lid = Game.current_level.id
	grade.apply(lid)


func _paint_ground() -> void:
	var grass := load(GRASS) as Texture2D
	if grass == null:
		return
	var ts := TileSet.new()
	ts.tile_size = Vector2i(256, 256)
	var src0 := TileSetAtlasSource.new()
	src0.texture = grass
	src0.texture_region_size = Vector2i(256, 256)
	src0.create_tile(Vector2i(0, 0))
	ts.add_source(src0, 0)
	var extra_id := 1
	for path in ["res://art/world/farm_ground.png", "res://art/world/dirt.png"]:
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		if tex == null or tex.get_width() < 256 or tex.get_height() < 256:
			continue
		var src := TileSetAtlasSource.new()
		src.texture = tex
		src.texture_region_size = Vector2i(256, 256)
		src.create_tile(Vector2i(0, 0))
		ts.add_source(src, extra_id)
		extra_id += 1
	var layer := TileMapLayer.new()
	layer.name = "Grass"
	layer.tile_set = ts
	layer.scale = Vector2(ART, ART)
	layer.z_index = -80
	layer.z_as_relative = false
	layer.y_sort_enabled = false
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(layer)
	var n := int(ceil(size / TILE)) + 2
	for x in n:
		for y in n:
			var h := int(abs(sin(float(x * 19 + y * 47)) * 9973.0)) % 11
			var src_id := 0
			if h < 2 and ts.get_source_count() > 1:
				src_id = 1 + (h % (ts.get_source_count() - 1))
			layer.set_cell(Vector2i(x, y), src_id, Vector2i(0, 0))
	layer.position = Vector2(-size * 0.5, -size * 0.5)


func _world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(int(floor((p.x + size * 0.5) / TILE)), int(floor((p.y + size * 0.5) / TILE)))


func _cell_to_world(c: Vector2i) -> Vector2:
	return Vector2(-size * 0.5 + float(c.x) * TILE, -size * 0.5 + float(c.y) * TILE)


func _paint_paths() -> void:
	var cells: Dictionary = {}
	var add_h := func(y: float, x0: float, x1: float) -> void:
		var a := mini(_world_to_cell(Vector2(x0, y)).x, _world_to_cell(Vector2(x1, y)).x)
		var b := maxi(_world_to_cell(Vector2(x0, y)).x, _world_to_cell(Vector2(x1, y)).x)
		var cy := _world_to_cell(Vector2(0.0, y)).y
		for x in range(a, b + 1):
			cells[Vector2i(x, cy)] = true
	var add_v := func(x: float, y0: float, y1: float) -> void:
		var a := mini(_world_to_cell(Vector2(x, y0)).y, _world_to_cell(Vector2(x, y1)).y)
		var b := maxi(_world_to_cell(Vector2(x, y0)).y, _world_to_cell(Vector2(x, y1)).y)
		var cx := _world_to_cell(Vector2(x, 0.0)).x
		for y in range(a, b + 1):
			cells[Vector2i(cx, y)] = true
	# Keep the spawn clearing as grass. Roads start outside a 1000 px radius.
	var step := 2200.0
	var half := size * 0.38
	var y := -half
	while y <= half:
		if absf(y) > 1000.0:
			add_h.call(y, -half, half)
		y += step
	var x := -half
	while x <= half:
		if absf(x) > 1000.0:
			add_v.call(x, -half, half)
		x += step
	add_h.call(1400.0, -half, half)
	add_v.call(1400.0, -half, half)
	var layer := Node2D.new()
	layer.name = "Paths"
	layer.z_index = -79
	layer.z_as_relative = false
	layer.y_sort_enabled = false
	add_child(layer)
	for key in cells.keys():
		var c: Vector2i = key
		var n := cells.has(c + Vector2i(0, -1))
		var s := cells.has(c + Vector2i(0, 1))
		var e := cells.has(c + Vector2i(1, 0))
		var w := cells.has(c + Vector2i(-1, 0))
		var stem := _path_stem(n, s, e, w)
		var path: String = PATH.get(stem, PATH["cross"])
		if not ResourceLoader.exists(path):
			continue
		var spr := Sprite2D.new()
		spr.texture = load(path) as Texture2D
		spr.centered = false
		spr.scale = Vector2(ART, ART)
		spr.position = _cell_to_world(c)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.add_child(spr)


func _path_stem(n: bool, s: bool, e: bool, w: bool) -> String:
	var bits := (1 if n else 0) | (2 if s else 0) | (4 if e else 0) | (8 if w else 0)
	match bits:
		15:
			return "cross"
		1 | 2 | 4:
			return "nse"
		1 | 2 | 8:
			return "nsw"
		8 | 4 | 2:
			return "wes"
		8 | 4 | 1:
			return "wen"
		2 | 4:
			return "se"
		2 | 8:
			return "sw"
		1 | 4:
			return "ne"
		1 | 8:
			return "nw"
		1 | 2:
			return "ns"
		4 | 8:
			return "ew"
		1:
			return "n"
		2:
			return "s"
		4:
			return "e"
		8:
			return "w"
		_:
			return "cross"


func _districts() -> void:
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
			_homestead(Vector2(x, y), i % 5)
			i += 1
			x += step
		y += step
	for k in 28:
		var t := float(k) / 28.0 * TAU
		var r := size * 0.44
		_prop("tree0" if k % 2 == 0 else "tree1", Vector2(cos(t), sin(t)) * r)
		_prop("bush0" if k % 3 == 0 else "bush1", Vector2(cos(t + 0.08), sin(t + 0.08)) * (r - 80.0))


func _homestead(origin: Vector2, kind: int) -> void:
	match kind:
		0:
			_prop("farmhouse", origin + Vector2(-40, -30))
			_prop("trough", origin + Vector2(90, 40))
			_prop("scarecrow", origin + Vector2(-120, 80))
			_hay_clump(origin + Vector2(60, 90))
		1:
			_prop("barn", origin)
			barn_doors.append(origin + Vector2(0, 70))
			barn_doors.append(origin + Vector2(-40, 80))
			_prop("silo", origin + Vector2(160, -80))
			_fence_run(origin + Vector2(-90, 120), Vector2.RIGHT, 6)
		2:
			_prop("tractor", origin)
			_hay_clump(origin + Vector2(80, 20))
			_hay_clump(origin + Vector2(-70, 50))
			_fence_run(origin + Vector2(-40, -80), Vector2.RIGHT, 5)
		3:
			_prop("silo", origin)
			_prop("tree0", origin + Vector2(-90, 40))
			_prop("tree1", origin + Vector2(70, -30))
			_prop("bush1", origin + Vector2(40, 70))
		_:
			_prop("scarecrow", origin)
			_prop("tree1", origin + Vector2(110, -40))
			_hay_clump(origin + Vector2(-50, 60))


func _hay_clump(origin: Vector2) -> void:
	for k in 3:
		_prop("hay0" if (k + int(origin.x)) % 2 == 0 else "hay1", origin + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-20, 20)))


func _scatter_decals() -> void:
	var kinds := [
		"res://art/world/scatter/tuft.png",
		"res://art/world/scatter/flower.png",
		"res://art/world/scatter/pebble.png",
		"res://art/world/scatter/dirt_patch.png",
	]
	var half := size * 0.42
	for i in 160:
		var p := Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half))
		if p.length() < 90.0:
			continue
		var path: String = kinds[i % kinds.size()]
		if not ResourceLoader.exists(path):
			continue
		var s := Sprite2D.new()
		s.texture = load(path) as Texture2D
		s.centered = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_index = -74
		s.z_as_relative = false
		s.position = p
		s.rotation = _rng.randf_range(-0.4, 0.4)
		s.modulate.a = 0.9
		add_child(s)
		_props.append(s)


func _scatter_breakup() -> void:
	var half := size * 0.42
	for i in 48:
		var p := Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half))
		if p.length() < 380.0:
			continue
		match i % 5:
			0:
				_prop("bush0", p)
			1:
				_prop("bush1", p)
			2:
				_prop("hay0" if i % 2 == 0 else "hay1", p)
			3:
				_prop("tree0" if i % 2 == 0 else "tree1", p)
			_:
				_prop("post", p)


func _big_corn() -> void:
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
		field.setup(r, _rng)
		corn_fields.append(field)


func _fence_run(origin: Vector2, dir: Vector2, n: int) -> void:
	for k in n:
		_prop("fence" if k % 2 == 0 else "post", origin + dir.normalized() * (128.0 * k))


func _police_cars() -> void:
	var half := size * 0.46
	for p in [Vector2(-half, 80), Vector2(half, -40), Vector2(120, half), Vector2(-80, -half), Vector2(half * 0.6, half * 0.6), Vector2(-half * 0.7, half * 0.4)]:
		_prop("car", p)


func _edge_spawns() -> void:
	var half := size * 0.47
	for i in 16:
		var t := float(i) / 16.0 * TAU
		spawn_points.append(Vector2(cos(t), sin(t)) * half)
	spawn_points.append_array(barn_doors)


func _prop(key: String, pos: Vector2) -> void:
	var spec: Dictionary = PROP.get(key, {})
	if spec.is_empty():
		return
	var path: String = spec.get("tex", "")
	var canvas: Vector2 = spec.get("size", Vector2(64, 64))
	var col: Vector2 = spec.get("col", Vector2.ZERO)
	var off: Vector2 = spec.get("off", Vector2.ZERO)
	var plowable: bool = bool(spec.get("plow", false))
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 4
	body.collision_mask = 0
	body.add_to_group("farm_prop")
	if plowable:
		body.add_to_group("plowable")
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	if path != "" and ResourceLoader.exists(path):
		spr.texture = load(path) as Texture2D
	spr.centered = true
	spr.offset = Vector2(0.0, -canvas.y * 0.5)
	spr.scale = Vector2(ART, ART)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.add_child(spr)
	if col.x > 1.0 and col.y > 1.0:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = col * ART
		cs.shape = sh
		cs.position = (off + col * 0.5) * ART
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


func clear_corn_in_rect(area: Rect2) -> void:
	for f in corn_fields:
		if f:
			f.clear_in_rect(area)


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
		var tex: Texture2D = spr.texture if spr else (load("res://art/world/hay_bale_0.png") as Texture2D)
		var p := TumbleProp.new()
		var layer := get_tree().get_first_node_in_group("prop_layer")
		if layer:
			layer.add_child(p)
		else:
			add_child(p)
		p.kick(tex, n.global_position, Vector2.RIGHT.rotated(randf() * TAU), 260.0)
