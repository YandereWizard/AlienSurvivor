class_name Knock
extends Object
## Shared knockback. Never duck-type `_knockback` / `_knock` onto a node —
## `"_knockback" in body` is not a safe write gate, and a ternary still assigns.

static func apply(n: Node, impulse: Vector2) -> void:
	if n == null or not is_instance_valid(n):
		return
	if impulse.length_squared() < 0.0001:
		return
	if n.has_method("apply_knockback"):
		n.apply_knockback(impulse)
