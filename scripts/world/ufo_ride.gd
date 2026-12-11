class_name UfoRide
extends Node2D
## 6s abduction flight. Invulnerable. Beam lifts fodder (cap 6); chips the boss.

enum Stage { LIFT, FLY, LAND, DONE }

const SAUCER := "res://art/vfx/ufo_saucer.png"
const GLOW := "res://art/vfx/ufo_glow.png"
const FOOT_RX := 56.0
const FOOT_RY := 26.0
const BEAM_LEN := 20.0
const BEAM_VIS := 58.0
const ABDUCT_CAP := 6
const BOSS_PULL := 36.0

var stage: Stage = Stage.LIFT
var _left: float = 6.0
var _stage_t: float = 0.35
var _craft: Sprite2D
var _glow: Sprite2D
var _chip_cd: float = 0.0
var _hud: HUD
var _beam_t: float = 0.0
var _beam_on: bool = true
var _beam_u: float = 0.0
var _lifting: Array[Node] = []
var _sparks: Array[Sprite2D] = []
var _add: CanvasItemMaterial


func _ready() -> void:
	add_to_group("ufo_ride")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 20
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


func begin(from: Vector2) -> void:
	Game.ufo_active = true
	_left = Tuning.data.ufo_flight if Tuning.data else 6.0
	stage = Stage.LIFT
	_stage_t = 0.38
	_beam_on = true
	_beam_u = 0.0
	var player := Game.player
	if player:
		global_position = player.global_position
		player.global_position = from
	_craft = Sprite2D.new()
	if ResourceLoader.exists(SAUCER):
		_craft.texture = load(SAUCER) as Texture2D
	_craft.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_craft.scale = Vector2(0.22, 0.22)
	_craft.position = Vector2(0, 12)
	add_child(_craft)
	_glow = Sprite2D.new()
	if ResourceLoader.exists(GLOW):
		_glow.texture = load(GLOW) as Texture2D
	_glow.material = _add
	_glow.modulate = Color(0.6, 1.0, 1.15, 0.7)
	_glow.z_index = -1
	add_child(_glow)
	_hud = get_tree().get_first_node_in_group("hud") as HUD
	if _hud == null:
		_hud = get_tree().root.find_child("HUD", true, false) as HUD
	if _hud and _hud.has_method("show_ufo_timer"):
		_hud.show_ufo_timer(_left, _left)
	_spawn_sparks()
	_hide_pebble(true)
	AudioMgr.play(&"beam", 0.02, -4.0)
	AudioMgr.duck(0.4, 0.5)
	queue_redraw()


func _spawn_sparks() -> void:
	for i in 7:
		var s := Sprite2D.new()
		s.centered = true
		s.z_index = 4
		s.material = _add
		s.modulate = Color(0.85, 0.96, 1.0, 0.0)
		var im := Image.create(5, 5, false, Image.FORMAT_RGBA8)
		im.set_pixel(2, 2, Color(1, 1, 1, 1))
		im.set_pixel(1, 2, Color(0.8, 0.95, 1, 0.7))
		im.set_pixel(3, 2, Color(0.8, 0.95, 1, 0.7))
		im.set_pixel(2, 1, Color(0.8, 0.95, 1, 0.7))
		im.set_pixel(2, 3, Color(0.8, 0.95, 1, 0.7))
		s.texture = ImageTexture.create_from_image(im)
		add_child(s)
		_sparks.append(s)


func _process(delta: float) -> void:
	if stage == Stage.DONE:
		return
	if get_tree().paused:
		return
	var player := Game.player
	if player == null or not is_instance_valid(player) or Game.is_dead:
		abort()
		return
	global_position = player.global_position
	_chip_cd = maxf(_chip_cd - delta, 0.0)
	_beam_t += delta
	if _hud and _hud.has_method("show_ufo_timer"):
		_hud.show_ufo_timer(_left, Tuning.data.ufo_flight)
	match stage:
		Stage.LIFT:
			_stage_t -= delta
			var u := 1.0 - clampf(_stage_t / 0.38, 0.0, 1.0)
			_beam_u = u
			if _craft:
				_craft.scale = Vector2.ONE * lerpf(0.22, 0.55, u)
				_craft.position.y = lerpf(18, -22, u)
			if _stage_t <= 0.0:
				stage = Stage.FLY
				_beam_u = 1.0
		Stage.FLY:
			_left -= delta
			_beam_u = 1.0
			if _glow:
				_glow.scale = Vector2.ONE * (1.2 + 0.15 * sin(Time.get_ticks_msec() * 0.01))
			_abduct_near(delta)
			if _left <= 0.0:
				_start_land()
		Stage.LAND:
			_stage_t -= delta
			var u := 1.0 - clampf(_stage_t / 0.4, 0.0, 1.0)
			_beam_u = 1.0 - u
			if _craft:
				_craft.scale = Vector2.ONE * lerpf(0.55, 0.2, u)
				_craft.position.y = lerpf(-22, 10, u)
			if _stage_t <= 0.0:
				_finish_land()
	_place_sparks()
	queue_redraw()


func _draw() -> void:
	if not _beam_on or _beam_u <= 0.02 or stage == Stage.DONE:
		return
	var top_y := (_craft.position.y + 14.0) if _craft else -8.0
	var bot := BEAM_VIS * _beam_u
	var ht := 9.0
	var hb := FOOT_RX * 1.05 * _beam_u
	var col := Color(0.72, 0.90, 1.0, 0.28 * _beam_u)
	var inner := Color(0.90, 0.98, 1.0, 0.18 * _beam_u)
	var pts := PackedVector2Array([
		Vector2(-ht, top_y), Vector2(ht, top_y),
		Vector2(hb, bot), Vector2(-hb, bot),
	])
	draw_colored_polygon(pts, col)
	var ipts := PackedVector2Array([
		Vector2(-ht * 0.45, top_y), Vector2(ht * 0.45, top_y),
		Vector2(hb * 0.32, bot), Vector2(-hb * 0.32, bot),
	])
	draw_colored_polygon(ipts, inner)
	var scroll := fposmod(_beam_t * 0.38, 1.0)
	for i in 6:
		var u := fposmod(scroll + float(i) * 0.16, 1.0)
		var y := lerpf(top_y, bot, u)
		var w := lerpf(ht, hb, u)
		var a := 0.28 * (1.0 - u) * _beam_u
		draw_line(Vector2(-w, y), Vector2(w, y), Color(0.92, 0.98, 1.0, a), 2.2, true)
	var gcol := Color(0.80, 0.95, 1.0, 0.55 * _beam_u)
	var gfill := Color(0.70, 0.92, 1.0, 0.20 * _beam_u)
	var erx := FOOT_RX * _beam_u
	var ery := FOOT_RY * _beam_u
	var epts := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		epts.append(Vector2(cos(a) * erx, bot + sin(a) * ery))
	draw_colored_polygon(epts, gfill)
	epts.append(epts[0])
	draw_polyline(epts, gcol, 2.0, true)


func _place_sparks() -> void:
	var top_y := (_craft.position.y + 14.0) if _craft else -8.0
	var bot := BEAM_VIS * _beam_u
	for i in _sparks.size():
		var s := _sparks[i]
		if not is_instance_valid(s):
			continue
		if not _beam_on or _beam_u < 0.2:
			s.modulate.a = 0.0
			continue
		var u := fposmod(_beam_t * 0.55 + float(i) * 0.14, 1.0)
		u = 1.0 - u
		var y := lerpf(bot, top_y, u)
		var w := lerpf(FOOT_RX * _beam_u, 7.0, u)
		s.position = Vector2(sin(_beam_t * 2.1 + float(i)) * w * 0.45, y)
		s.modulate.a = 0.35 * _beam_u * (0.4 + 0.6 * u)
		s.scale = Vector2(0.7 + u * 0.5, 0.7 + u * 0.5)


func _abduct_near(delta: float = 0.016) -> void:
	var player := Game.live_player()
	if player == null:
		return
	_prune_lifting()
	var center := global_position + Vector2(0, BEAM_LEN)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n in _lifting:
			continue
		if n.is_in_group("chicken_egg"):
			continue
		if not _in_footprint(n.global_position):
			continue
		if n.is_in_group("boss"):
			_pull_boss(n, center, delta)
			if _chip_cd <= 0.0 and n.has_method("take_hit") and n.has_method("is_targetable") and n.is_targetable():
				n.take_hit(Tuning.data.ufo_boss_chip, player.global_position)
				_chip_cd = 0.4
				Vfx.sparks(n.global_position, 4)
			continue
		if _lifting.size() >= ABDUCT_CAP:
			continue
		_start_lift(n)


func _in_footprint(at: Vector2) -> bool:
	var d := at - (global_position + Vector2(0.0, BEAM_LEN))
	var u := d.x / FOOT_RX
	var v := d.y / FOOT_RY
	return u * u + v * v <= 1.2


func _pull_boss(n: Node, center: Vector2, delta: float) -> void:
	if not is_instance_valid(n):
		return
	if n is Node2D:
		var node := n as Node2D
		var to_c: Vector2 = Vector2(center.x, node.global_position.y) - node.global_position
		if to_c.length_squared() > 4.0:
			node.global_position += to_c.normalized() * BOSS_PULL * delta


func _start_lift(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	if n.has_method("is_targetable") and not n.is_targetable():
		return
	_lifting.append(n)
	if n is CollisionObject2D:
		(n as CollisionObject2D).set_physics_process(false)
	var craft_at := global_position + Vector2(0, (_craft.position.y if _craft else -22.0))
	var start: Vector2 = (n as Node2D).global_position if n is Node2D else global_position
	var mid := Vector2(global_position.x, lerpf(start.y, craft_at.y, 0.35))
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	if n is Node2D:
		var node := n as Node2D
		tw.tween_property(node, "global_position", mid, 0.12).set_trans(Tween.TRANS_SINE)
		tw.tween_property(node, "global_position", craft_at, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "scale", Vector2(0.18, 0.18), 0.34)
		tw.parallel().tween_property(node, "modulate:a", 0.0, 0.34)
		tw.parallel().tween_property(node, "rotation", randf_range(-2.2, 2.2), 0.34)
	tw.tween_callback(_finish_lift.bind(n))


func _finish_lift(n: Node) -> void:
	_lifting.erase(n)
	if n == null or not is_instance_valid(n):
		return
	Vfx.sparks(global_position + Vector2(0, (_craft.position.y if _craft else -22.0)), 4)
	AudioMgr.play_bubble_pop(1)
	if n.has_method("abduct"):
		n.abduct(true)
	elif n.has_method("take_hit"):
		n.take_hit(9999.0, global_position, false, &"electric")


func _prune_lifting() -> void:
	var keep: Array[Node] = []
	for n in _lifting:
		if n != null and is_instance_valid(n):
			keep.append(n)
	_lifting = keep


func _start_land() -> void:
	stage = Stage.LAND
	_stage_t = 0.4
	_beam_on = true
	AudioMgr.play(&"ufo_hum", 0.0, -6.0)


func _finish_land() -> void:
	stage = Stage.DONE
	var player := Game.live_player()
	_shockwave()
	_hide_pebble(false)
	Game.ufo_active = false
	if player and player.has_method("grant_iframes"):
		player.grant_iframes(Tuning.data.ufo_land_iframes)
	if _hud and _hud.has_method("hide_ufo_timer"):
		_hud.hide_ufo_timer()
	queue_free()


func _shockwave() -> void:
	var player := Game.live_player()
	if player == null:
		return
	Vfx.impulse_shake(3.0)
	Vfx.smoke(player.global_position, 8)
	Vfx.sparks(player.global_position, 8)
	AudioMgr.play(&"fence_thunk", 0.04, -4.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n) or n is TractorBoss:
			continue
		var d: Vector2 = n.global_position - player.global_position
		if d.length_squared() > 160.0 * 160.0:
			continue
		var push := d.normalized() * 280.0
		Knock.apply(n, push)


func _hide_pebble(hide: bool) -> void:
	var player := Game.player
	if player == null:
		return
	if "visual" in player and player.visual:
		player.visual.visible = not hide
	if "shadow" in player and player.shadow:
		player.shadow.visible = not hide
	if "zapper" in player and player.zapper:
		player.zapper.visible = not hide
	if "arsenal" in player and player.arsenal:
		player.arsenal.visible = not hide


func abort() -> void:
	if stage == Stage.DONE:
		return
	stage = Stage.DONE
	Game.ufo_active = false
	_hide_pebble(false)
	if _hud and _hud.has_method("hide_ufo_timer"):
		_hud.hide_ufo_timer()
	var player := Game.player
	if player and player.has_method("grant_iframes"):
		player.grant_iframes(0.4)
	queue_free()
