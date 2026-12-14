class_name TdOverlay
extends Node2D
## Range rings and the placement ghost, in world space.

var shop: TdShop


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if shop == null or shop.session == null:
		return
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
