class_name CornField
extends Node2D
## Corn tiles (128 px at 1x) plus a south-edge stalk row. Walk-through.

const TILE := 128.0
const ART := 0.5
const ROW := "res://art/world/corn/corn_row_tile.png"
const EDGE := {
	"n": "res://art/world/corn/corn_edge_n.png",
	"s": "res://art/world/corn/corn_edge_s.png",
	"e": "res://art/world/corn/corn_edge_e.png",
	"w": "res://art/world/corn/corn_edge_w.png",
	"ne": "res://art/world/corn/corn_edge_ne.png",
	"nw": "res://art/world/corn/corn_edge_nw.png",
	"se": "res://art/world/corn/corn_edge_se.png",
	"sw": "res://art/world/corn/corn_edge_sw.png",
}
const STALK := [
	"res://art/world/corn/stalk_0.png",
	"res://art/world/corn/stalk_1.png",
	"res://art/world/corn/stalk_2.png",
]

var rect: Rect2
var _stalks: Array[Sprite2D] = []
var _phases: PackedFloat32Array = PackedFloat32Array()
var _rustle_cd: float = 0.0
var _t: float = 0.0
var _enemy_breeze: float = 1.0


func setup(p_rect: Rect2, rng: RandomNumberGenerator) -> void:
	rect = p_rect
	position = Vector2.ZERO
	z_index = 0
	y_sort_enabled = true
	add_to_group("corn")
	var cols := maxi(int(rect.size.x / TILE), 1)
	var rows := maxi(int(rect.size.y / TILE), 1)
	rect.size = Vector2(float(cols) * TILE, float(rows) * TILE)
	for r in rows:
		for c in cols:
			var key := "row"
			if r == 0 and c == 0:
				key = "nw"
			elif r == 0 and c == cols - 1:
				key = "ne"
			elif r == rows - 1 and c == 0:
				key = "sw"
			elif r == rows - 1 and c == cols - 1:
				key = "se"
			elif r == 0:
				key = "n"
			elif r == rows - 1:
				key = "s"
			elif c == 0:
				key = "w"
			elif c == cols - 1:
				key = "e"
			var path: String = EDGE.get(key, ROW) if key != "row" else ROW
			if not ResourceLoader.exists(path):
				path = ROW
			var s := Sprite2D.new()
			s.texture = load(path) as Texture2D
			s.centered = false
			s.scale = Vector2(ART, ART)
			s.position = rect.position + Vector2(float(c) * TILE, float(r) * TILE)
			s.z_index = -2
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(s)
	# Front row of tall stalks along the south edge.
	var nstalk := mini(cols * 2, 36)
	for i in nstalk:
		var s := Sprite2D.new()
		var path: String = STALK[rng.randi_range(0, STALK.size() - 1)]
		if ResourceLoader.exists(path):
			s.texture = load(path) as Texture2D
		s.centered = true
		s.scale = Vector2(ART, ART)
		s.offset = Vector2(0, -152.5)
		s.position = Vector2(
			rect.position.x + 16.0 + float(i) * (rect.size.x / float(nstalk)),
			rect.end.y - 8.0 + rng.randf_range(-6, 6)
		)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		_stalks.append(s)
		_phases.append(rng.randf() * TAU)


func contains_point(p: Vector2) -> bool:
	return rect.has_point(p)


func clear_in_rect(area: Rect2) -> void:
	if area.encloses(rect) or (area.intersects(rect) and area.intersection(rect).get_area() > rect.get_area() * 0.55):
		visible = false
		return
	if not area.intersects(rect):
		return
	for c in get_children():
		if c is Node2D and area.has_point((c as Node2D).global_position):
			(c as CanvasItem).visible = false


func random_point(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(
		rng.randf_range(rect.position.x + 16.0, rect.end.x - 16.0),
		rng.randf_range(rect.position.y + 16.0, rect.end.y - 16.0),
	)


func _process(delta: float) -> void:
	var player := Game.player
	if player == null:
		return
	var cam := get_viewport().get_camera_2d()
	var cpos := cam.global_position if cam else player.global_position
	var zoom := cam.zoom.x if cam else 1.35
	var cull := 1500.0 / maxf(zoom, 0.12)
	if rect.get_center().distance_squared_to(cpos) > cull * cull:
		if visible:
			visible = false
		return
	if not visible:
		visible = true
	_t += delta
	var ppos := player.global_position
	var near := rect.grow(120.0).has_point(ppos)
	_rustle_cd = maxf(_rustle_cd - delta, 0.0)
	var in_corn := rect.has_point(ppos)
	var rustled := false
	if near and (Engine.get_physics_frames() % 10 == 0):
		_enemy_breeze = 1.0
		for n in get_tree().get_nodes_in_group("enemies"):
			if n is Node2D and rect.has_point((n as Node2D).global_position):
				_enemy_breeze = 1.7
				break
	for i in _stalks.size():
		var s := _stalks[i]
		if s == null:
			continue
		var phase := _phases[i]
		var idle := sin(_t * 1.6 + phase) * 0.05 * _enemy_breeze
		if not near:
			s.rotation = idle
			continue
		var d: float = s.position.distance_squared_to(ppos)
		var target_a := 0.42 if (in_corn and d < 52.0 * 52.0) else 1.0
		s.modulate.a = lerpf(s.modulate.a, target_a, clampf(delta * 5.0, 0.0, 1.0))
		var extra := 0.0
		if d < 40.0 * 40.0:
			extra = sin(_t * 9.0 + phase) * 0.14
			rustled = true
		s.rotation = idle + extra
	if rustled and _rustle_cd <= 0.0 and in_corn:
		_rustle_cd = 0.4
		AudioMgr.play(&"corn_rustle", 0.12, -14.0)
