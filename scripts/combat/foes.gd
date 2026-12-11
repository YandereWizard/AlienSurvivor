class_name Foes
extends RefCounted
## Shared enemy queries and hits for weapon flags + Epics.


static func as_live(raw: Variant) -> Node2D:
	if not is_instance_valid(raw):
		return null
	return raw as Node2D


static func living() -> Array[Node2D]:
	var out: Array[Node2D] = []
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return out
	for raw in tree.get_nodes_in_group("enemies"):
		var n := as_live(raw)
		if n == null:
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		out.append(n)
	return out


static func is_boss(n: Node) -> bool:
	if not is_instance_valid(n):
		return false
	if n.is_in_group("boss"):
		return true
	return n is TractorBoss or n is ChickenBoss


static func nearest(from: Vector2, radius: float, exclude: Array = []) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	for n in living():
		if n in exclude:
			continue
		var d := from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


static func strongest(from: Vector2, radius: float, exclude: Array = []) -> Node2D:
	var best: Node2D = null
	var best_hp := -1.0
	var r2 := radius * radius
	for n in living():
		if n in exclude:
			continue
		if from.distance_squared_to(n.global_position) > r2:
			continue
		var hp := 0.0
		if "hp" in n:
			hp = float(n.hp)
		if hp > best_hp:
			best_hp = hp
			best = n
	return best


static func densest_point(from: Vector2, radius: float) -> Vector2:
	var foes := living()
	var best: Node2D = null
	var best_score := -1.0
	var r2 := radius * radius
	for n in foes:
		var d2 := from.distance_squared_to(n.global_position)
		if d2 > r2:
			continue
		var near := 1
		for o in foes:
			if o == n:
				continue
			if n.global_position.distance_squared_to(o.global_position) < 90.0 * 90.0:
				near += 1
		var score := float(near) * 10000.0 - d2
		if score > best_score:
			best_score = score
			best = n
	if best:
		return best.global_position
	return Vector2(1000000, 1000000)


static func in_radius(at: Vector2, radius: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var r2 := radius * radius
	for n in living():
		if at.distance_squared_to(n.global_position) <= r2:
			out.append(n)
	return out


static func seed_status(n: Node, status: Dictionary) -> void:
	if n == null or not is_instance_valid(n) or status.is_empty():
		return
	var dps := float(status.get("frostbite_dps", 0.0))
	if dps > 0.0:
		var left := float(status.get("frostbite_t", 3.0))
		if n.has_meta("frostbite_left"):
			left = maxf(float(n.get_meta("frostbite_left")), left)
		n.set_meta("frostbite_dps", dps)
		n.set_meta("frostbite_left", left)
		if not n.has_meta("frostbite_acc"):
			n.set_meta("frostbite_acc", 0.0)


static func tick_dots(delta: float) -> void:
	for n in living():
		if not n.has_meta("frostbite_left"):
			continue
		var left := float(n.get_meta("frostbite_left")) - delta
		if left <= 0.0:
			n.remove_meta("frostbite_left")
			continue
		n.set_meta("frostbite_left", left)
		var acc := float(n.get_meta("frostbite_acc", 0.0)) + delta
		if acc >= 0.25:
			acc -= 0.25
			var dps := float(n.get_meta("frostbite_dps", 0.0))
			if dps > 0.0 and n.has_method("take_hit"):
				n.take_hit(dps * 0.25, n.global_position, true, &"ice", {})
		n.set_meta("frostbite_acc", acc)


static func slime(n: Variant, duration: float) -> void:
	## Green slime veil on a slowed foe. No-ops on freed nodes.
	var live := as_live(n)
	if live == null:
		return
	GooSlime.cover(live, duration)


static func hit(n: Node, dmg: float, from: Vector2, effect: StringName = &"cooked", status: Dictionary = {}) -> void:
	if not is_instance_valid(n):
		return
	seed_status(n, status)
	if n.has_method("take_hit"):
		n.take_hit(dmg, from, true, effect, status)


static func splash(at: Vector2, radius: float, dmg: float, from: Vector2, effect: StringName = &"cooked", status: Dictionary = {}) -> void:
	for n in in_radius(at, radius):
		hit(n, dmg, from, effect, status)
