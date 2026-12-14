class_name TdOverlay
extends Node2D
## Range rings and the placement ghost, in world space.

var shop: TdShop


func _process(_delta: float) -> void:
	var hot := shop != null and shop.session != null and shop.session.telegraph_left > 0.0
	z_index = 6 if hot else 0
	queue_redraw()


func _draw() -> void:
	if shop == null or shop.session == null:
		return
	_telegraph()
	if shop.placing != &"":
		_ghost(shop.preview, shop.placing, shop.preview_valid)
	if shop.selected >= 0 and shop.session.towers.has(shop.selected):
		var st: Dictionary = shop.session.towers[shop.selected]
		var data := TdCatalog.tower(st["def_id"])
		if data:
			var at: Vector2 = st["pos"]
			var reach := data.range_px * shop.session.run.team_mul(&"tower_range")
			draw_arc(at, reach, 0, TAU, 48, Color(0.32, 0.75, 0.71, 0.85), 2.0)
			_los_lines(at, reach)


func _telegraph() -> void:
	var session := shop.session
	if session.telegraph_left <= 0.0:
		return
	var boss_id := -1
	var wind := 1.8
	for id in session.enemies.keys():
		var data := TdCatalog.enemy(session.enemies[id]["def_id"])
		if data and data.ability == &"boss":
			boss_id = int(id)
			wind = maxf(data.ability_b, 0.4)
			break
	if boss_id < 0:
		return
	var at := session.enemy_world_pos(boss_id)
	var t := clampf(session.telegraph_left / wind, 0.0, 1.0)
	var radius := lerpf(56.0, 220.0, t)
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.018)
	draw_arc(at, radius, 0, TAU, 72, Color(0.94, 0.46, 0.37, 0.9), 8.0)
	draw_arc(at, radius + 12.0, 0, TAU, 64, Color(0.95, 0.78, 0.37, 0.55 * pulse), 3.0)
	for i in 4:
		var ang := float(i) * TAU / 4.0 + session.telegraph_left * 2.0
		draw_circle(at + Vector2.from_angle(ang) * radius, 7.0, Color("F3C75E"))


func _ghost(at: Vector2, id: StringName, valid: bool) -> void:
	var data := TdCatalog.tower(id)
	if data == null:
		return
	var tint := Color("51BFB4") if valid else Color("EF765E")
	tint.a = 0.35
	draw_circle(at, data.footprint, tint)
	draw_arc(at, data.footprint, 0, TAU, 24, tint, 2.5)
	var ring := tint
	ring.a = 0.9
	var reach := data.range_px
	if shop.session:
		reach *= shop.session.run.team_mul(&"tower_range")
	draw_arc(at, reach, 0, TAU, 48, ring, 2.0)


func _los_lines(origin: Vector2, reach: float) -> void:
	var shown := 0
	for id in shop.session.enemies.keys():
		if shown >= 6:
			break
		var pos := shop.session.enemy_world_pos(int(id))
		if origin.distance_to(pos) > reach:
			continue
		var clear := TdRules.los_clear(shop.session.layout, origin, pos)
		draw_line(origin, pos, Color("51BFB4") if clear else Color("EF765E"), 2.0)
		shown += 1
