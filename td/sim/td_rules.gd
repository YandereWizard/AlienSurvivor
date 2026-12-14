class_name TdRules
extends RefCounted
## Placement, line of sight, and targeting. Pure checks the host runs
## before it spends gold or deals damage. Clients use the same checks
## so the placement ghost matches what the host will accept.

const LANE_HALF := 23.0
const PRIORITY_FIRST := 0
const PRIORITY_LAST := 1
const PRIORITY_STRONGEST := 2
const PRIORITY_CLOSEST := 3
const PRIORITY_NAMES: PackedStringArray = ["FIRST", "LAST", "STRONGEST", "CLOSEST"]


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


static func _dist_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom < 0.001:
		return point.distance_to(a)
	var t := clampf((point - a).dot(ab) / denom, 0.0, 1.0)
	return point.distance_to(a + ab * t)
