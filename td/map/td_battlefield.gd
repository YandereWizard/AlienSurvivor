class_name TdBattlefield
extends Node2D
## One-screen farm. Paths are real Path2D nodes built from the map resource.
## Build areas and blocked polygons are drawn so placement data is visible
## before towers exist.

const GRASS := "res://art/world/grass.png"
const FLOWER := "res://art/world/scatter/flower.png"
const TUFT := "res://art/world/scatter/tuft.png"
const LANE_TINTS: Array[Color] = [
	Color("C4A36A"),
	Color("D7B56A"),
	Color("E0C08A"),
]
const LANE_HALF_DRAW := 34.0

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
		path.curve = TdRules.smooth_curve(layout.paths[i].points)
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
			spr.modulate = _grass_tint(x + tex.get_width() * 0.5, y + tex.get_height() * 0.5)
			add_child(spr)
			y += tex.get_height()
		x += tex.get_width()
	var wash := GroundWash.new()
	wash.world_size = size
	wash.z_index = -39
	add_child(wash)


func _grass_tint(x: float, y: float) -> Color:
	var broad := sin(x * 0.0031 + 0.6) * 0.5 + sin(y * 0.0027 + 1.3) * 0.5
	var cross := sin((x + y) * 0.0015 + 0.4)
	var gain := clampf(1.0 + broad * 0.08 + cross * 0.045, 0.86, 1.12)
	return Color(gain * 0.97, gain, gain * 0.9)


func _paint_lane(curve: Curve2D, index: int) -> void:
	var length := curve.get_baked_length()
	if length < 2.0:
		return
	var tint: Color = LANE_TINTS[index % LANE_TINTS.size()]
	var line := Line2D.new()
	line.width = LANE_HALF_DRAW * 2.0
	line.texture = _lane_strip(tint)
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = true
	line.z_index = -32
	var dist := 0.0
	while dist < length:
		line.add_point(curve.sample_baked(dist))
		dist += 4.0
	line.add_point(curve.sample_baked(length))
	add_child(line)


func _lane_strip(tint: Color) -> Texture2D:
	var h := 96
	var img := Image.create(2, h, false, Image.FORMAT_RGBA8)
	var light := tint.lightened(0.14)
	var dark := tint.darkened(0.28).lerp(Color("4A3420"), 0.28)
	for y in h:
		var d := absf((float(y) + 0.5) / float(h) - 0.5) * 2.0
		var col := light.lerp(tint, smoothstep(0.1, 0.55, d))
		col = col.lerp(dark, smoothstep(0.58, 0.9, d))
		col.a = (1.0 - smoothstep(0.52, 1.0, d)) * 0.94
		img.set_pixel(0, y, col)
		img.set_pixel(1, y, col)
	return ImageTexture.create_from_image(img)


func _paint_build(points: PackedVector2Array) -> void:
	if points.size() < 3:
		return
	var rect := _bounds(points)
	var radius := minf(14.0, minf(rect.size.x, rect.size.y) * 0.32)
	var outline := _rounded_rect(rect, radius, 7)
	var fill := Polygon2D.new()
	fill.polygon = outline
	fill.color = Color(0.30, 0.70, 0.66, 0.30)
	fill.z_index = -18
	add_child(fill)
	var inset := rect.grow(-7.0)
	if inset.size.x > 12.0 and inset.size.y > 12.0:
		var inner := Polygon2D.new()
		inner.polygon = _rounded_rect(inset, maxf(radius - 6.0, 4.0), 6)
		inner.color = Color(0.78, 0.94, 0.91, 0.16)
		inner.z_index = -17
		add_child(inner)
	var glow := _pad_line(outline, 9.0, Color(0.40, 0.78, 0.74, 0.16), -17)
	add_child(glow)
	add_child(_pad_line(outline, 2.0, Color(0.62, 0.88, 0.84, 0.82), -16))


func _pad_line(points: PackedVector2Array, width: float, color: Color, z: int) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.closed = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = true
	line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	line.z_index = z
	line.points = points
	return line


func _bounds(points: PackedVector2Array) -> Rect2:
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		rect = rect.expand(point)
	return rect


func _rounded_rect(rect: Rect2, radius: float, segments: int) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5 - 0.5)
	var pts := PackedVector2Array()
	if r < 1.0:
		pts.append(rect.position)
		pts.append(Vector2(rect.end.x, rect.position.y))
		pts.append(rect.end)
		pts.append(Vector2(rect.position.x, rect.end.y))
		return pts
	var centers: Array[Vector2] = [
		rect.position + Vector2(rect.size.x - r, r),
		rect.position + Vector2(rect.size.x - r, rect.size.y - r),
		rect.position + Vector2(r, rect.size.y - r),
		rect.position + Vector2(r, r),
	]
	var start: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for c in centers.size():
		for s in segments:
			var angle := start[c] + (PI * 0.5) * float(s) / float(segments)
			pts.append(centers[c] + Vector2(cos(angle), sin(angle)) * r)
	return pts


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


class GroundWash extends Node2D:
	var world_size := Vector2(1280, 720)


	func _draw() -> void:
		var size := world_size
		var patches: Array = [
			[Vector2(size.x * 0.16, size.y * 0.74), Vector2(240, 150), Color(0.72, 0.82, 0.38)],
			[Vector2(size.x * 0.70, size.y * 0.20), Vector2(280, 170), Color(0.34, 0.46, 0.18)],
			[Vector2(size.x * 0.46, size.y * 0.52), Vector2(320, 140), Color(0.55, 0.64, 0.28)],
			[Vector2(size.x * 0.86, size.y * 0.68), Vector2(200, 130), Color(0.40, 0.52, 0.20)],
			[Vector2(size.x * 0.28, size.y * 0.24), Vector2(220, 160), Color(0.48, 0.58, 0.22)],
		]
		for patch in patches:
			_blob(patch[0], patch[1], patch[2])


	func _blob(center: Vector2, radii: Vector2, tint: Color) -> void:
		# Many faint rings. Each ring's own alpha stays tiny so the edge
		# does not draw a contour, and the center darkens by stacking.
		var rings := 42
		for i in rings:
			var t := float(i) / float(rings - 1)
			var scale := radii * lerpf(1.0, 0.1, t)
			var alpha := lerpf(0.004, 0.016, t * t)
			draw_set_transform(center, 0.0, scale)
			draw_circle(Vector2.ZERO, 1.0, Color(tint.r, tint.g, tint.b, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
