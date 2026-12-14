class_name TdFxLayer
extends Node2D
## Draws replicated shots. The host already applied the damage.

const BOLT := "res://art/weapons/zapper/bolt_0.png"
const ARC := "res://art/weapons/zapper/arc_0.png"
const SHELL := "res://art/weapons/held/grenade.png"
const BLAST := "res://art/vfx/explosion/explosion_0.png"
const MIST := "res://art/weapons/cryo/mist.png"
const FLAME := "res://art/vfx/explosion/explosion_2.png"

var session: TdSession
var _bolt: Texture2D
var _arc: Texture2D
var _shell: Texture2D
var _blast: Texture2D
var _mist: Texture2D
var _flame: Texture2D


func setup(host: TdSession) -> void:
	session = host
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bolt = _tex(BOLT)
	_arc = _tex(ARC)
	_shell = _tex(SHELL)
	_blast = _tex(BLAST)
	_mist = _tex(MIST)
	_flame = _tex(FLAME)


func _process(delta: float) -> void:
	if session == null:
		return
	if not session.multiplayer.is_server():
		for item in session.fx:
			var speed := float(item.get("speed", 0.0))
			if speed > 1.0:
				var pos := Vector2(float(item["x"]), float(item["y"]))
				var dest := Vector2(float(item["tx"]), float(item["ty"]))
				pos = pos.move_toward(dest, speed * delta)
				item["x"] = pos.x
				item["y"] = pos.y
			item["age"] = float(item.get("age", 0.0)) + delta
	queue_redraw()


func _draw() -> void:
	if session == null:
		return
	_draw_surges()
	for zone in session.zones:
		var at := Vector2(float(zone.get("x", 0.0)), float(zone.get("y", 0.0)))
		var radius := float(zone.get("r", 28.0))
		match int(zone.get("kind", 0)):
			2:
				draw_colored_polygon(_crack(at), Color(0.45, 0.16, 0.08, 0.8))
			4:
				draw_circle(at, radius, Color(1.0, 0.72, 0.2, 0.45))
				draw_arc(at, radius, 0, TAU, 24, Color("F3C75E"), 3.0)
			_:
				draw_circle(at, radius * 0.7, Color(0.85, 0.28, 0.1, 0.35))
	for item in session.fx:
		_paint(item)


func _draw_surges() -> void:
	for id in session.players.keys():
		var st: Dictionary = session.players[id]
		if String(st.get("weapon", "")) != "zapper":
			continue
		if float(st.get("ability_t", 0.0)) <= 0.0 or float(st.get("hp", 1.0)) <= 0.0:
			continue
		var at: Vector2 = st["pos"]
		draw_arc(at, TdFight.SURGE_RADIUS, 0, TAU, 48, Color(0.95, 0.78, 0.28, 0.95), 5.0)
		draw_arc(at, TdFight.SURGE_RADIUS - 10.0, 0, TAU, 40, Color("FFF1A8"), 2.0)
		draw_circle(at, 14.0, Color(0.95, 0.78, 0.28, 0.35))


func _crack(at: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		at + Vector2(-34, -6), at + Vector2(-8, 4), at + Vector2(6, -8),
		at + Vector2(36, 6), at + Vector2(10, 12), at + Vector2(-28, 8),
	])


func _paint(item: Dictionary) -> void:
	var kind := int(item.get("kind", 0))
	var a := Vector2(float(item["x"]), float(item["y"]))
	var b := Vector2(float(item["tx"]), float(item["ty"]))
	var age := float(item.get("age", 0.0))
	var life := maxf(float(item.get("life", 0.2)), 0.05)
	var scale := float(item.get("scale", 1.0))
	if kind == TdCombat.FX_POP:
		return
	if kind >= TdCombat.FX_HIT_ZAP and kind <= TdCombat.FX_HIT_GOLD:
		if age <= 0.08:
			_spark(a, _hit_color(kind))
		return
	match kind:
		TdCombat.FX_ZAP:
			_zap_bolt(a, b)
		TdCombat.FX_BOLT:
			_streak(a, b, Color("F3C75E"), 5.0)
			_sprite_along(_bolt, a, b, 1.8)
		TdCombat.FX_SHELL:
			_sprite_along(_shell, a, b, 1.2)
		TdCombat.FX_BLAST:
			var grow := 0.7 + (age / life) * 0.8
			var blast_r := 34.0 * maxf(scale, 0.6) * grow
			draw_circle(a, blast_r, Color(0.94, 0.45, 0.28, 0.55 * (1.0 - age / life)))
			draw_arc(a, blast_r, 0, TAU, 24, Color("F3C75E"), 3.0)
			_stamp(_blast, a, 2.2 * scale * grow, Color("F4E8D1"), 1.0 - age / life)
		TdCombat.FX_FROST:
			draw_circle(a, 36.0, Color(0.45, 0.9, 0.95, 0.45))
			draw_arc(a, 36.0, 0, TAU, 24, Color("D5FFFB"), 3.0)
			_stamp(_mist, a, 6.5, Color("D5FFFB"), 0.95)
		TdCombat.FX_ARC:
			draw_line(a, b, Color("C9B7FF"), 5.0)
			draw_line(a, b, Color("F4E8D1"), 2.0)
			_sprite_along(_arc, a, b, 0.22)
		TdCombat.FX_FLAME:
			_flame_cone(a, b)
			_stamp(_flame, b, 1.8, Color("FFB089"), 0.85)
		TdCombat.FX_BEAM:
			draw_line(a, b, Color(0.55, 1.0, 0.45, 0.35), 28.0 * scale)
			draw_line(a, b, Color("D8FFB0"), 6.0)
		TdCombat.FX_NOVA:
			draw_arc(a, 28.0 + age * 80.0, 0, TAU, 32, Color("F3C75E"), 4.0)
		TdCombat.FX_SURGE:
			draw_arc(a, 20.0 + age * 140.0, 0, TAU, 32, Color(0.95, 0.78, 0.28, 0.8 * (1.0 - age / life)), 5.0)
		TdCombat.FX_LANCE:
			draw_line(a, b, Color("7EE7FF"), 8.0)
			draw_line(a, b, Color("F4E8D1"), 3.0)
		TdCombat.FX_HEAL:
			draw_line(a, b, Color(0.2, 0.85, 0.75, 0.35), 14.0)
			draw_line(a, b, Color("A8FFF0"), 4.0)
			draw_circle(b, 16.0, Color(0.32, 0.9, 0.8, 0.45))
			draw_arc(b, 22.0, 0, TAU, 20, Color("51BFB4"), 3.0)
		TdCombat.FX_GOLD:
			_streak(a, b, Color("FFF1A8"), 7.0)
			draw_circle(a, 5.0, Color("F3C75E"))


func _hit_color(kind: int) -> Color:
	match kind:
		TdCombat.FX_HIT_ZAP:
			return Color("FFE38A")
		TdCombat.FX_HIT_LANCE:
			return Color("7EE7FF")
		TdCombat.FX_HIT_GOLD:
			return Color("FFE38A")
		_:
			return Color("F3C75E")


func _spark(at: Vector2, color: Color) -> void:
	var center := at.round()
	var rad := 5.0
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -rad),
		center + Vector2(rad, 0),
		center + Vector2(0, rad),
		center + Vector2(-rad, 0),
	]), color)


func _zap_bolt(a: Vector2, b: Vector2) -> void:
	# A real projectile from the muzzle to the bubble. The head rides the
	# shot; it is not a blob parked on Pebble.
	var dir := b - a
	if dir.length_squared() < 9.0:
		dir = Vector2.UP * 12.0
	var n := dir.normalized()
	var head := a
	var tail := a - n * minf(dir.length(), 36.0)
	draw_line(tail, head, Color("F3C75E"), 7.0)
	draw_line(tail, head, Color("FFF6D0"), 3.0)
	if _bolt:
		draw_set_transform(head, n.angle(), Vector2(2.4, 2.4))
		draw_texture(_bolt, -_bolt.get_size() * 0.5, Color("FFE7A0"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(head, 4.0, Color("FFF6D0"))


func _streak(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var dir := b - a
	if dir.length_squared() < 4.0:
		dir = Vector2.RIGHT
	var tip := a + dir.normalized() * 78.0
	var tail := a - dir.normalized() * 16.0
	draw_line(tail, tip, color, width)
	draw_line(tail, tip, Color("F4E8D1"), maxf(width - 2.0, 1.0))


func _flame_cone(a: Vector2, b: Vector2) -> void:
	var dir := b - a
	if dir.length_squared() < 4.0:
		return
	var n := Vector2(-dir.normalized().y, dir.normalized().x)
	var tip := a + dir.limit_length(dir.length())
	draw_colored_polygon(PackedVector2Array([a, tip + n * 34.0, tip - n * 34.0]), Color(0.94, 0.32, 0.12, 0.55))
	draw_colored_polygon(PackedVector2Array([a, tip + n * 16.0, tip - n * 16.0]), Color(0.98, 0.72, 0.22, 0.8))
	draw_colored_polygon(PackedVector2Array([a, tip + n * 6.0, tip - n * 6.0]), Color(0.99, 0.95, 0.7, 0.9))


func _sprite_along(tex: Texture2D, a: Vector2, b: Vector2, scale: float) -> void:
	if tex == null:
		return
	var dir := b - a
	if dir.length_squared() < 1.0:
		dir = Vector2.RIGHT
	draw_set_transform(a, dir.angle(), Vector2(scale, scale))
	draw_texture(tex, -tex.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _stamp(tex: Texture2D, at: Vector2, scale: float, tint: Color, alpha: float) -> void:
	if tex == null:
		return
	var color := tint
	color.a = alpha
	draw_set_transform(at, 0.0, Vector2(scale, scale))
	draw_texture(tex, -tex.get_size() * 0.5, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
