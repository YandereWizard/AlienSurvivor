class_name Knock
extends Object
## Shared knockback. Never duck-type `_knockback` / `_knock` onto a node —
## `"_knockback" in body` is not a safe write gate, and a ternary still assigns.

static func apply(n: Node, impulse: Vector2, collide_dmg: float = 0.0) -> void:
	if n == null or not is_instance_valid(n):
		return
	if impulse.length_squared() < 0.0001:
		return
	if n.has_method("apply_knockback"):
		n.apply_knockback(impulse)
	if collide_dmg > 0.0 and n is Node2D:
		_collide(n as Node2D, impulse, collide_dmg)


static func _collide(src: Node2D, impulse: Vector2, dmg: float) -> void:
	var dir := impulse.normalized()
	for o in Foes.living():
		if o == null or o == src or not is_instance_valid(o):
			continue
		var rel: Vector2 = o.global_position - src.global_position
		if rel.length_squared() > 56.0 * 56.0:
			continue
		if rel.length_squared() < 0.01:
			continue
		if rel.normalized().dot(dir) < 0.12:
			continue
		Foes.hit(o, dmg, src.global_position, &"cooked")
		Vfx.sparks(o.global_position, 2)
