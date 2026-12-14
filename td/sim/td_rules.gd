class_name TdRules
extends RefCounted
## Placement, line of sight, and targeting. Pure checks the host runs
## before it spends gold or deals damage. Clients use the same checks
## so the placement ghost matches what the host will accept.

const LANE_HALF := 23.0
## The gun sits about this far above its footprint. A pad cell whose body
## would enter the top bar, or cover the core, is not a build.
const TOWER_RISE := 150.0
const CORE_CLEAR := 172.0
const PRIORITY_FIRST := 0
const PRIORITY_LAST := 1
const PRIORITY_STRONGEST := 2
const PRIORITY_CLOSEST := 3
const PRIORITY_NAMES: PackedStringArray = ["FIRST", "LAST", "STRONGEST", "CLOSEST"]


## Level 1 is the base stat. Each level above that adds tower_level_damage (default 3%).
static func level_damage_mul(level: int) -> float:
	var per := 0.03
	var balance := TdCatalog.balance()
	if balance:
		per = balance.tower_level_damage
	return 1.0 + per * float(maxi(level, 1) - 1)


static func level_rate_mul(level: int) -> float:
	var per := 0.0
	var balance := TdCatalog.balance()
	if balance:
		per = balance.tower_level_rate
	return 1.0 + per * float(maxi(level, 1) - 1)


static func damage_of(data: TdTowerDef, rank: int) -> float:
	if data == null:
		return 0.0
	var mul := 1.35
	var balance := TdCatalog.balance()
	if balance:
		mul = balance.upgrade_damage_mul
	return data.damage * pow(mul, float(maxi(rank, 0)))


static func upgrade_cost(data: TdTowerDef, rank: int) -> int:
	if data == null:
		return 0
	var base := data.upgrade_cost
	if base <= 0:
		base = int(round(float(data.cost) * 0.55))
	return base * (rank + 1)


static func sell_refund(invested: int) -> int:
	var frac := 0.7
	var balance := TdCatalog.balance()
	if balance:
		frac = balance.sell_gold_refund
	return int(floor(float(invested) * frac))


static func placement_error(layout: TdMapDef, curves: Array[Curve2D], towers: Dictionary, point: Vector2, radius: float) -> String:
	if layout == null:
		return "map"
	if _under_hud(layout, point):
		return "hud"
	if _on_core(layout, point):
		return "core"
	if not _inside_build(layout, point, radius):
		return "build"
	if _hits_blocker(layout, point, radius):
		return "blocked"
	if _hits_lane(curves, point, radius):
		return "lane"
	for id in towers.keys():
		var other: Vector2 = towers[id]["pos"]
		var other_r := float(towers[id]["radius"])
		if point.distance_to(other) < radius + other_r - 1.0:
			return "tower"
	return ""


static func los_clear(layout: TdMapDef, a: Vector2, b: Vector2) -> bool:
	if layout == null:
		return true
	for poly in layout.blocked_shapes():
		if poly.size() < 3:
			continue
		if Geometry2D.is_point_in_polygon(a, poly) or Geometry2D.is_point_in_polygon(b, poly):
			return false
		var n := poly.size()
		for i in n:
			var c: Vector2 = poly[i]
			var d: Vector2 = poly[(i + 1) % n]
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
				return false
	return true


static func _under_hud(layout: TdMapDef, point: Vector2) -> bool:
	var world := layout.world_size
	if world.y < 32.0:
		world = Vector2(1280, 720)
	var floor_y := hud_floor_y(world, Vector2(1280, 720))
	return point.y - TOWER_RISE < floor_y


static func _on_core(layout: TdMapDef, point: Vector2) -> bool:
	return point.distance_to(layout.core_position) < CORE_CLEAR


static func _inside_build(layout: TdMapDef, point: Vector2, radius: float) -> bool:
	var samples := _ring(point, radius)
	for area in layout.build_areas:
		if area == null or area.points.size() < 3:
			continue
		var ok := true
		for sample in samples:
			if not Geometry2D.is_point_in_polygon(sample, area.points):
				ok = false
				break
		if ok:
			return true
	return false


static func _hits_blocker(layout: TdMapDef, point: Vector2, radius: float) -> bool:
	for poly in layout.blocked_shapes():
		if poly.size() < 3:
			continue
		if Geometry2D.is_point_in_polygon(point, poly):
			return true
		var n := poly.size()
		for i in n:
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % n]
			if _dist_to_segment(point, a, b) <= radius:
				return true
	return false


static func _hits_lane(curves: Array[Curve2D], point: Vector2, radius: float) -> bool:
	var limit := radius + LANE_HALF
	for curve in curves:
		if curve == null:
			continue
		var length := curve.get_baked_length()
		var dist := 0.0
		while dist <= length:
			if curve.sample_baked(dist).distance_to(point) <= limit:
				return true
			dist += 10.0
	return false


static func _ring(point: Vector2, radius: float) -> Array[Vector2]:
	var out: Array[Vector2] = [point]
	if radius <= 1.0:
		return out
	out.append(point + Vector2(radius, 0))
	out.append(point + Vector2(-radius, 0))
	out.append(point + Vector2(0, radius))
	out.append(point + Vector2(0, -radius))
	return out


static func layout_curves(layout: TdMapDef) -> Array[Curve2D]:
	var out: Array[Curve2D] = []
	if layout == null:
		return out
	for path in layout.paths:
		var points := path.points if path else PackedVector2Array()
		out.append(smooth_curve(points))
	return out


## Catmull-Rom through the map's control points. The battlefield draws this
## curve and the session walks it, so host and client share one path.
static func smooth_curve(points: PackedVector2Array) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 2.0
	var n := points.size()
	for i in n:
		var prev: Vector2 = points[i] if i == 0 else points[i - 1]
		var next: Vector2 = points[i] if i == n - 1 else points[i + 1]
		var out_h := (next - prev) / 6.0
		var in_h := (prev - next) / 6.0
		curve.add_point(points[i], in_h, out_h)
	return curve


static func shortest_tower_range() -> float:
	var best := 100000.0
	for data in TdCatalog.towers():
		if data:
			best = minf(best, data.range_px)
	return best


static func distance_to_lanes(curves: Array[Curve2D], point: Vector2) -> float:
	var best := 100000.0
	for curve in curves:
		if curve == null:
			continue
		var length := curve.get_baked_length()
		var dist := 0.0
		while dist <= length:
			best = minf(best, curve.sample_baked(dist).distance_to(point))
			dist += 4.0
		best = minf(best, curve.sample_baked(length).distance_to(point))
	return best


## Every corner of a pad is inside the shortest tower range, and a tower
## actually fits on the pad's center, clear of the lane.
static func pad_range_errors(layout: TdMapDef) -> PackedStringArray:
	var errors: PackedStringArray = []
	if layout == null:
		errors.append("no map")
		return errors
	var curves := layout_curves(layout)
	var reach := shortest_tower_range()
	var radius := 20.0
	for data in TdCatalog.towers():
		if data:
			radius = maxf(radius, data.footprint)
	var index := 0
	for area in layout.build_areas:
		if area == null or area.points.size() < 3:
			errors.append("pad %d empty" % index)
			index += 1
			continue
		var far := 0.0
		var center := Vector2.ZERO
		for point in area.points:
			center += point
			far = maxf(far, distance_to_lanes(curves, point))
		center /= float(area.points.size())
		if far > reach + 0.01:
			errors.append("pad %d is %.0fpx from the lane, past %.0f" % [index, far, reach])
		var placed := placement_error(layout, curves, {}, center, radius)
		if placed != "":
			errors.append("pad %d center %s" % [index, placed])
		index += 1
	return errors


## World y just under the top letterbox. The shop panel is 248px, matching TdShop.
static func hud_floor_y(world: Vector2, screen: Vector2, air: float = 18.0) -> float:
	var avail_x := maxf(screen.x - 248.0, 320.0)
	var zoom := minf(avail_x / maxf(world.x, 1.0), screen.y / maxf(world.y, 1.0))
	return air / maxf(zoom, 0.05)


static func _dist_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom < 0.001:
		return point.distance_to(a)
	var t := clampf((point - a).dot(ab) / denom, 0.0, 1.0)
	return point.distance_to(a + ab * t)
