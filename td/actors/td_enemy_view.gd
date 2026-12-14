class_name TdEnemyView
extends Node2D
## Draws a host-simulated path enemy. Position comes from path progress,
## so both peers share the same curve and the same replicated progress.

var enemy_id: int = 0
var _session: TdSession
var _body: AnimatedSprite2D
var _visual: Node2D
var _bars: Node2D
var _facing: float = 1.0
var _crown_h: float = 48.0
var _art_scale: float = 1.0
var _boss: bool = false


func setup(id: int, session: TdSession) -> void:
	enemy_id = id
	_session = session
	z_index = 0
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null:
		return
	_visual = Node2D.new()
	_visual.scale = Vector2(data.art_scale, data.art_scale)
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_visual)
	_body = AnimatedSprite2D.new()
	_body.sprite_frames = FrameSheets.from_folder(data.frames_folder, {
		"run": [data.frame_count, data.frame_fps, data.frame_stem],
	})
	if _body.sprite_frames.has_animation("run"):
		_body.play("run")
	FrameSheets.apply_feet(_body, data.canvas, data.anchor)
	_visual.add_child(_body)
	_art_scale = data.art_scale
	_boss = data.ability == &"boss"
	_crown_h = _opaque_rise(data)
	# Same z as everyone else so the actor list sorts by feet.
	z_index = 0
	var layer := BarLayer.new()
	layer.view = self
	layer.z_index = 4
	_bars = layer
	add_child(_bars)
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		var shadow := Sprite2D.new()
		shadow.texture = load("res://art/vfx/shadow.png")
		shadow.position = Vector2(0, 4)
		var wide := 3.4 if _boss else 1.7
		shadow.scale = Vector2(wide, wide * 0.34)
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.5)
		shadow.z_index = -1
		add_child(shadow)
		move_child(shadow, 0)


func _process(_delta: float) -> void:
	if _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var path_index := int(st["path"])
	var progress := float(st["progress"])
	position = _session.enemy_world_pos(enemy_id)
	var dir := _session.heading(path_index, progress)
	if absf(dir.x) > 0.02:
		_facing = signf(dir.x)
	if _visual:
		var data := TdCatalog.enemy(st["def_id"])
		var pulse := 1.0
		_visual.position = Vector2.ZERO
		if data and data.ability == &"boss":
			var t := Time.get_ticks_msec() * 0.001
			_visual.position.y = sin(t * 2.6) * 5.0
			pulse = 1.0 + sin(t * 1.8) * 0.02
		var scale := _art_scale * pulse
		_visual.scale = Vector2(_facing * scale, scale)
		var slowed := bool(st.get("slowed", false)) or float(st.get("slow_until", 0.0)) > _session.match_time
		var burning := bool(st.get("burning", false)) or float(st.get("burn_until", 0.0)) > _session.match_time
		var frozen := bool(st.get("frozen", false)) or float(st.get("freeze_until", 0.0)) > _session.match_time
		if frozen:
			_visual.modulate = Color(0.72, 0.94, 1.0)
		elif burning:
			_visual.modulate = Color("FFB089")
		elif slowed:
			_visual.modulate = Color("B7F3FF")
		else:
			_visual.modulate = Color.WHITE
	if _bars:
		_bars.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var data := TdCatalog.enemy(st["def_id"])
	var ability := data.ability if data else &""
	if data and data.elite and ability != &"boss":
		var glow := _marker_color(ability)
		glow.a = 0.35
		draw_colored_polygon(_ellipse(Vector2(0, 3), 22, 7), glow)
	if ability == &"aura" and data:
		var ring := Color("51BFB4")
		ring.a = 0.55
		draw_arc(Vector2.ZERO, data.ability_a, 0, TAU, 40, ring, 3.0)
	var bursting := bool(st.get("bursting", false)) or float(st.get("burst_until", 0.0)) > _session.match_time
	if bursting:
		for i in 3:
			var y := -18.0 - float(i) * 8.0
			draw_line(Vector2(-_facing * 18.0, y), Vector2(-_facing * (36.0 + float(i) * 12.0), y), Color("F3C75E"), 3.0)


func _paint_bars(layer: Node2D) -> void:
	if _boss or _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null:
		return
	var ability := data.ability
	var max_hp := data.max_hp
	var ratio := clampf(float(st.get("hp", max_hp)) / maxf(max_hp, 1.0), 0.0, 1.0)
	var w := 44.0
	var bar_h := 5.0
	# Bottom of the health bar sits a fixed gap above the crown.
	var origin := Vector2(-w * 0.5, -_crown_h - 12.0 - bar_h)
	layer.draw_rect(Rect2(origin, Vector2(w, bar_h)), Color(0.08, 0.1, 0.16, 0.9))
	layer.draw_rect(Rect2(origin, Vector2(w * ratio, bar_h)), Color("EF765E") if ratio < 0.35 else Color("51BFB4"))
	if ability == &"shield" and data.ability_a > 0.0:
		var sratio := clampf(float(st.get("shield", 0.0)) / data.ability_a, 0.0, 1.0)
		var so := origin + Vector2(0, -7)
		layer.draw_rect(Rect2(so, Vector2(w, 4)), Color(0.08, 0.1, 0.16, 0.9))
		layer.draw_rect(Rect2(so, Vector2(w * sratio, 4)), Color("F3C75E"))


class BarLayer extends Node2D:
	var view: TdEnemyView

	func _draw() -> void:
		if view:
			view._paint_bars(self)


func _opaque_rise(data: TdEnemyDef) -> float:
	var numbered := "%s/%s_0.png" % [data.frames_folder, data.frame_stem]
	var single := "%s/%s.png" % [data.frames_folder, data.frame_stem]
	var path := numbered if ResourceLoader.exists(numbered) else single
	if not ResourceLoader.exists(path):
		return data.art_scale * data.anchor.y * 0.7
	var tex := load(path) as Texture2D
	if tex == null:
		return data.art_scale * data.anchor.y * 0.7
	var img := tex.get_image()
	if img == null:
		return data.art_scale * data.anchor.y * 0.7
	var top := int(data.anchor.y)
	for y in img.get_height():
		var hit := false
		var x := 0
		while x < img.get_width():
			if img.get_pixel(x, y).a > 0.2:
				hit = true
				break
			x += 2
		if hit:
			top = y
			break
	return data.art_scale * float(int(data.anchor.y) - top)


func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 12:
		var a := float(i) / 12.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _marker_color(ability: StringName) -> Color:
	match ability:
		&"shield":
			return Color("F3C75E")
		&"burst":
			return Color("EF765E")
		&"aura":
			return Color("51BFB4")
		&"boss":
			return Color("8879C4")
		_:
			return Color("F3C75E")
