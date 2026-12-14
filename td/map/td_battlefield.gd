class_name TdBattlefield
extends Node2D
## One-screen farm. Paths are real Path2D nodes built from the map resource.
## Build areas and blocked polygons are drawn so placement data is visible
## before towers exist.

const GRASS := "res://art/world/grass.png"
const DIRT := "res://art/world/dirt.png"
const CHEVRON := "res://art/vfx/boss_chevron.png"
const FLOWER := "res://art/world/scatter/flower.png"
const TUFT := "res://art/world/scatter/tuft.png"
const LANE_TINTS: Array[Color] = [
	Color("C4A36A"),
	Color("D7B56A"),
	Color("E0C08A"),
]

var _paths: Array[Path2D] = []
var _layout: TdMapDef
## Menu backdrops hide the teal pads and the BUILD tags.
var show_pads: bool = true


func _ready() -> void:
	build(TdCatalog.map())


func build(layout: TdMapDef) -> void:
	_clear()
	_layout = layout
	if layout == null:
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint_grass(layout.world_size)
	for i in layout.paths.size():
		var path := Path2D.new()
		path.name = "Lane%d" % i
		path.curve = Curve2D.new()
		for point in layout.paths[i].points:
			path.curve.add_point(point)
		add_child(path)
		_paths.append(path)
		_paint_lane(path.curve, i)
	if show_pads:
		for area in layout.build_areas:
			_paint_build(area.points)
	_paint_props(layout)
	_paint_decor(layout)
	queue_redraw()


func _clear() -> void:
	for child in get_children():
		child.free()
	_paths.clear()
	_layout = null


func curves() -> Array[Curve2D]:
	var out: Array[Curve2D] = []
	for path in _paths:
		out.append(path.curve)
	return out


func _paint_grass(size: Vector2) -> void:
	var tex := load(GRASS) as Texture2D
	if tex == null:
		return
	var x := 0.0
	while x < size.x:
		var y := 0.0
		while y < size.y:
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.centered = false
			spr.position = Vector2(x, y)
			spr.z_index = -40
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(spr)
			y += tex.get_height()
		x += tex.get_width()


func _paint_lane(curve: Curve2D, index: int) -> void:
	var length := curve.get_baked_length()
	if length < 2.0:
		return
	var edge := Line2D.new()
	edge.width = 46.0
	edge.default_color = Color("6E4E2E")
	edge.joint_mode = Line2D.LINE_JOINT_ROUND
	edge.begin_cap_mode = Line2D.LINE_CAP_ROUND
	edge.end_cap_mode = Line2D.LINE_CAP_ROUND
	edge.z_index = -32
	var fill := Line2D.new()
	fill.width = 34.0
	fill.default_color = LANE_TINTS[index % LANE_TINTS.size()]
	fill.joint_mode = Line2D.LINE_JOINT_ROUND
	fill.begin_cap_mode = Line2D.LINE_CAP_ROUND
	fill.end_cap_mode = Line2D.LINE_CAP_ROUND
	fill.z_index = -31
	var dirt := load(DIRT) as Texture2D
	var dist := 0.0
	while dist <= length:
		var point := curve.sample_baked(dist)
		edge.add_point(point)
		fill.add_point(point)
		if dirt:
			var stamp := Sprite2D.new()
			stamp.texture = dirt
			stamp.position = point
			stamp.scale = Vector2(0.7, 0.55)
			stamp.rotation = _tangent_angle(curve, dist, length)
			stamp.z_index = -30
			stamp.modulate = Color(1, 1, 1, 0.92)
			stamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(stamp)
		dist += 22.0
	add_child(edge)
	add_child(fill)
	var chevron_tex := load(CHEVRON) as Texture2D
	if chevron_tex:
		var mark := Sprite2D.new()
		mark.texture = chevron_tex
		mark.position = curve.sample_baked(minf(28.0, length * 0.15))
		mark.rotation = _tangent_angle(curve, 28.0, length)
		mark.scale = Vector2(0.55, 0.55)
		mark.modulate = Color("F3C75E") if index == 0 else (Color("EF765E") if index == 1 else Color("8879C4"))
		mark.z_index = -20
		add_child(mark)


func _tangent_angle(curve: Curve2D, dist: float, length: float) -> float:
	var a := curve.sample_baked(clampf(dist, 0.0, length))
	var b := curve.sample_baked(clampf(dist + 12.0, 0.0, length))
	return (b - a).angle()


func _paint_build(points: PackedVector2Array) -> void:
	if points.size() < 3:
		return
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = Color(0.318, 0.749, 0.706, 0.40)
	poly.z_index = -18
	add_child(poly)
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color("1E6F68")
	line.closed = true
	line.z_index = -17
	for point in points:
		line.add_point(point)
	add_child(line)


func _paint_props(layout: TdMapDef) -> void:
	for prop in layout.props:
		if prop == null or prop.texture_path == "":
			continue
		if not ResourceLoader.exists(prop.texture_path):
			continue
		var spr := Sprite2D.new()
		spr.texture = load(prop.texture_path) as Texture2D
		spr.position = prop.position
		spr.scale = Vector2(prop.sprite_scale, prop.sprite_scale)
		spr.z_index = 0
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.set_meta("ysort_prop", true)
		add_child(spr)


func _paint_decor(layout: TdMapDef) -> void:
	var spots: Array[Vector2] = [
		Vector2(120, 560), Vector2(240, 600), Vector2(500, 620),
		Vector2(700, 600), Vector2(1100, 140), Vector2(160, 500),
	]
	if layout and not layout.decor.is_empty():
		spots.clear()
		for point in layout.decor:
			spots.append(point)
	var flower := load(FLOWER) as Texture2D
	var tuft := load(TUFT) as Texture2D
	for i in spots.size():
		var tex := flower if i % 2 == 0 else tuft
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.position = spots[i]
		spr.scale = Vector2(0.65, 0.65)
		spr.z_index = -16
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(spr)


func _draw() -> void:
	if _layout == null or not show_pads:
		return
	var font := ThemeDB.fallback_font
	for area in _layout.build_areas:
		if area.points.is_empty():
			continue
		var corner := area.points[0]
		for point in area.points:
			if point.y < corner.y or (point.y == corner.y and point.x < corner.x):
				corner = point
		draw_string(font, corner + Vector2(8, 16), "BUILD", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.957, 0.91, 0.82, 0.7))
