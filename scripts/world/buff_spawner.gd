class_name BuffSpawner
extends Node2D
## Drops timed buffs around the farm and pings a soft edge orb when they are off-screen.

var _spawn_cd: float = 6.0
var _hint_cd: float = 8.0
var _hint: Sprite2D
var _glow: Sprite2D
var _rng := RandomNumberGenerator.new()
var _hint_t: float = 0.0
var _layer: CanvasLayer


func _ready() -> void:
	_rng.randomize()
	_layer = CanvasLayer.new()
	_layer.layer = 18
	_layer.follow_viewport_enabled = false
	add_child(_layer)
	var tex: Texture2D = null
	if ResourceLoader.exists("res://art/vfx/buffs/hint_orb.png"):
		tex = load("res://art/vfx/buffs/hint_orb.png") as Texture2D
	_glow = Sprite2D.new()
	_glow.texture = tex
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.modulate = Color(1, 0.92, 0.45, 0.0)
	_glow.scale = Vector2(1.7, 1.7)
	_layer.add_child(_glow)
	_hint = Sprite2D.new()
	_hint.texture = tex
	_hint.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hint.modulate.a = 0.0
	_layer.add_child(_hint)


func _process(delta: float) -> void:
	if not Game.is_run_active or Game.is_dead or Game.run_cleared:
		_hint.modulate.a = 0.0
		_glow.modulate.a = 0.0
		return
	if get_tree().paused:
		return
	_spawn_cd -= delta
	_hint_cd -= delta
	_hint_t += delta
	if _spawn_cd <= 0.0:
		_spawn_cd = _rng.randf_range(11.0, 16.0)
		_try_spawn()
	if _hint_cd <= 0.0:
		_hint_cd = _rng.randf_range(20.0, 30.0)
		_flash_hint()
	else:
		_hint.modulate.a = move_toward(_hint.modulate.a, 0.0, delta * 0.9)
		_glow.modulate.a = _hint.modulate.a * 0.45
		var bob := sin(_hint_t * 3.0) * 1.5
		_hint.position.y += bob * 0.04
		_glow.position = _hint.position
		_glow.scale = Vector2.ONE * (1.55 + sin(_hint_t * 4.0) * 0.08)


func _try_spawn() -> void:
	var live := get_tree().get_nodes_in_group("buff_pickups")
	if live.size() >= 4:
		return
	var player := Game.player
	if player == null:
		return
	var half := Tuning.data.arena_size * 0.46
	var dir := Vector2.RIGHT.rotated(_rng.randf() * TAU)
	var dist := _rng.randf_range(420.0, 1600.0)
	var p: Vector2 = player.global_position + dir * dist
	p.x = clampf(p.x, -half, half)
	p.y = clampf(p.y, -half, half)
	var kind: StringName = BuffPickup.KINDS[_rng.randi_range(0, BuffPickup.KINDS.size() - 1)]
	BuffPickup.spawn(get_tree(), p, kind)


func _flash_hint() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var best: Node2D = null
	var best_d := INF
	var vis := get_viewport().get_visible_rect().size / cam.zoom
	var margin := vis * 0.52
	var groups: Array = ["ufo_pad", "buff_pickups"]
	for gname in groups:
		for n in get_tree().get_nodes_in_group(gname):
			if n == null or not is_instance_valid(n):
				continue
			var d: Vector2 = n.global_position - cam.global_position
			if absf(d.x) < margin.x and absf(d.y) < margin.y:
				continue
			var ds := d.length_squared()
			if ds < best_d:
				best = n
				best_d = ds
	if best == null:
		return
	var to: Vector2 = best.global_position - cam.global_position
	if to.length() < 8.0:
		return
	var screen := get_viewport().get_visible_rect().size
	var u := to.normalized()
	# Keep the ping on the top band so tall farmer packs cannot cover it.
	if u.y > -0.25:
		u.y = -0.62
		u = u.normalized()
	var t := minf((screen.x * 0.36) / maxf(absf(u.x), 0.08), (screen.y * 0.28) / maxf(absf(u.y), 0.08))
	var pos := screen * 0.5 + u * t
	# Stay in the playfield: below the HUD / boss bar, above the farmer pack.
	pos.y = clampf(pos.y, 110.0, screen.y * 0.32)
	pos.x = clampf(pos.x, 72.0, screen.x - 72.0)
	_hint.position = pos
	_glow.position = pos
	if best.is_in_group("ufo_pad"):
		_hint.modulate = Color(0.55, 0.95, 1.0, 1.0)
		_glow.modulate = Color(0.4, 0.9, 1.0, 0.55)
	else:
		_hint.modulate = Color(1.0, 0.94, 0.55, 1.0)
		_glow.modulate = Color(1.0, 0.9, 0.4, 0.55)
	_hint.scale = Vector2(1.85, 1.85)
	_glow.scale = Vector2(2.6, 2.6)
	var tw := create_tween()
	tw.tween_property(_hint, "position", pos + u * -24.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_glow, "position", pos + u * -24.0, 0.45).set_trans(Tween.TRANS_SINE)
