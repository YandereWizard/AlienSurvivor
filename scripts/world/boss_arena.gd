class_name BossArena
extends Node2D
## One-tile-thick fence ring that locks the player in with Ol' Betsy (any boss).

const TILE := 128.0
const HALF_TILES := 7 ## inner half-extent in tiles → 1792×1792 playable
const ART := 0.5
const FENCE_H := "res://art/world/fence.png"
const FENCE_V := "res://art/world/fence_vertical.png"
const FENCE_C := "res://art/world/fence_corner.png"
const HAY0 := "res://art/world/hay_bale_0.png"
const HAY1 := "res://art/world/hay_bale_1.png"

var center: Vector2 = Vector2.ZERO
var half: float = float(HALF_TILES) * TILE
var _up: bool = false
var _pieces: Array[Node2D] = []
var _dropping: bool = false


func is_up() -> bool:
	return _up and not _dropping


func inner_half() -> float:
	return half - 28.0


func raise_around(p_center: Vector2) -> void:
	if _up:
		return
	center = p_center
	half = float(HALF_TILES) * TILE
	_up = true
	_dropping = false
	add_to_group("boss_arena")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	y_sort_enabled = true
	_build_ring()
	_clear_interior()
	_herd_inside()
	AudioMgr.play(&"fence_thunk", 0.02, -2.0)
	Vfx.impulse_shake(2.4)


func drop() -> void:
	if not _up or _dropping:
		return
	_dropping = true
	_up = false
	for p in _pieces:
		if p == null or not is_instance_valid(p):
			continue
		if p is CollisionObject2D:
			(p as CollisionObject2D).collision_layer = 0
		var tw := p.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(p, "scale:y", 0.08, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(p, "modulate:a", 0.0, 0.28)
	AudioMgr.play(&"fence_thunk", 0.04, -6.0)
	var done_tw := create_tween()
	done_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	done_tw.tween_interval(0.35)
	done_tw.tween_callback(_finish_drop)


func _finish_drop() -> void:
	if Game.boss_arena == self:
		Game.boss_arena = null
	queue_free()


func contains(p: Vector2, margin: float = 0.0) -> bool:
	var h := inner_half() - margin
	return absf(p.x - center.x) <= h and absf(p.y - center.y) <= h


func clamp_point(p: Vector2, margin: float = 24.0) -> Vector2:
	var h := inner_half() - margin
	return Vector2(
		clampf(p.x, center.x - h, center.x + h),
		clampf(p.y, center.y - h, center.y + h)
	)


func bounce_dir(p: Vector2, dir: Vector2) -> Vector2:
	var h := inner_half() - 36.0
	var d := dir
	if p.x <= center.x - h:
		d.x = absf(d.x)
	elif p.x >= center.x + h:
		d.x = -absf(d.x)
	if p.y <= center.y - h:
		d.y = absf(d.y)
	elif p.y >= center.y + h:
		d.y = -absf(d.y)
	if d == Vector2.ZERO:
		d = (center - p).normalized()
	return d.normalized()


func near_wall(p: Vector2, margin: float = 56.0) -> bool:
	var h := inner_half()
	return absf(p.x - center.x) > h - margin or absf(p.y - center.y) > h - margin


func inner_point(rng: RandomNumberGenerator) -> Vector2:
	var h := inner_half() - 80.0
	return Vector2(center.x + rng.randf_range(-h, h), center.y + rng.randf_range(-h, h))


func edge_spawn(side: int) -> Vector2:
	var h := inner_half() - 160.0
	match side:
		0:
			return Vector2(center.x - h, center.y + randf_range(-h * 0.8, h * 0.8))
		1:
			return Vector2(center.x + h, center.y + randf_range(-h * 0.8, h * 0.8))
		2:
			return Vector2(center.x + randf_range(-h * 0.8, h * 0.8), center.y - h)
		_:
			return Vector2(center.x + randf_range(-h * 0.8, h * 0.8), center.y + h)


func _build_ring() -> void:
	var n := HALF_TILES * 2
	# Top and bottom horizontal fences. Skip the far corners (corner pieces go there).
	for i in range(1, n):
		var x := center.x - half + float(i) * TILE
		_piece(FENCE_H, Vector2(x, center.y - half), Vector2(128, 12), false)
		_piece(FENCE_H, Vector2(x, center.y + half), Vector2(128, 12), false)
	for i in range(1, n):
		var y := center.y - half + float(i) * TILE
		_piece(FENCE_V, Vector2(center.x - half, y), Vector2(18, 128), true)
		_piece(FENCE_V, Vector2(center.x + half, y), Vector2(18, 128), true)
	var corners := [
		Vector2(center.x - half, center.y - half),
		Vector2(center.x + half, center.y - half),
		Vector2(center.x - half, center.y + half),
		Vector2(center.x + half, center.y + half),
	]
	for i in corners.size():
		var c: Vector2 = corners[i]
		var body := _piece(FENCE_C if ResourceLoader.exists(FENCE_C) else FENCE_H, c, Vector2(36, 24), false)
		var spr := body.get_node_or_null("Sprite2D") as Sprite2D
		if spr:
			spr.flip_h = i == 1 or i == 3
			spr.flip_v = i >= 2
		var hay := HAY0 if i % 2 == 0 else HAY1
		_piece(hay, c + Vector2(28 if i % 2 == 0 else -28, 18), Vector2(90, 50), false)


func _piece(tex_path: String, pos: Vector2, col: Vector2, vertical: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 4
	body.collision_mask = 0
	body.add_to_group("boss_wall")
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	if ResourceLoader.exists(tex_path):
		spr.texture = load(tex_path) as Texture2D
	spr.centered = true
	spr.scale = Vector2(ART, ART)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if vertical:
		spr.offset = Vector2(0, 0)
	else:
		spr.offset = Vector2(0, -24)
	body.add_child(spr)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = col
	cs.shape = sh
	cs.position = Vector2(0, -col.y * 0.25)
	body.add_child(cs)
	add_child(body)
	_pieces.append(body)
	_pop_in(body, pos)
	return body


func _pop_in(body: Node2D, pos: Vector2) -> void:
	body.scale = Vector2(1.0, 0.12)
	body.position = pos + Vector2(0, 28)
	body.modulate.a = 0.2
	var tw := body.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(body, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "position", pos, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "modulate:a", 1.0, 0.16)
	if Engine.get_process_frames() % 3 == 0:
		Vfx.smoke(pos, 2)


func _clear_interior() -> void:
	var inner := Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0)).grow(20.0)
	var farm := Game.arena as FarmMap
	if farm:
		farm.plow_at(center, half * 1.15)
		farm.clear_corn_in_rect(inner)
	var tree := get_tree()
	if tree == null:
		return
	for n in tree.get_nodes_in_group("farm_prop"):
		if n == null or not is_instance_valid(n):
			continue
		if not inner.has_point(n.global_position):
			continue
		if n is CollisionObject2D:
			(n as CollisionObject2D).collision_layer = 0
		n.visible = false


func _herd_inside() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var player := Game.player
	if player and is_instance_valid(player):
		player.global_position = clamp_point(player.global_position, 36.0)
	for n in tree.get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n is Node2D:
			var p := (n as Node2D).global_position
			if not contains(p, -80.0):
				# Far stragglers stay out; anyone overlapping the ring is shoved in.
				if near_wall(p, 90.0) or contains(p, 0.0):
					(n as Node2D).global_position = clamp_point(p, 48.0)
	for n in tree.get_nodes_in_group("cows"):
		if n == null or not is_instance_valid(n):
			continue
		if n is Node2D:
			(n as Node2D).global_position = clamp_point((n as Node2D).global_position, 40.0)
