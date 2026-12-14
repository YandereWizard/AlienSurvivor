class_name TdEnemyView
extends Node2D
## Draws a host-simulated path enemy. Position comes from path progress,
## so both peers share the same curve and the same replicated progress.

var enemy_id: int = 0
var _session: TdSession
var _body: AnimatedSprite2D
var _visual: Node2D
var _bars: Node2D
var _marks: Node2D
var _facing: float = 1.0
var _crown_h: float = 48.0
var _art_scale: float = 1.0
var _boss: bool = false
var _flash_frames: int = 0
var _prev_hp: float = -1.0
var _flash_mat: ShaderMaterial

static var _rise_cache: Dictionary = {}


func setup(id: int, session: TdSession) -> void:
	enemy_id = id
	_session = session
	z_index = 0
	var st: Dictionary = session.enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null:
		return
	_visual = Node2D.new()
	_art_scale = data.art_scale
	_visual.scale = Vector2(_art_scale, _art_scale)
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_visual)
	_body = AnimatedSprite2D.new()
	_body.sprite_frames = FrameSheets.from_folder(data.frames_folder, {
		"run": [data.frame_count, data.frame_fps, data.frame_stem],
	})
	if _body.sprite_frames.has_animation("run"):
		_body.play("run")
	var sh: Shader = load("res://shaders/td_hit_flash.gdshader")
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = sh
	_body.material = _flash_mat
	FrameSheets.apply_feet(_body, data.canvas, data.anchor)
	_visual.add_child(_body)
	_art_scale = data.art_scale
	_boss = data.ability == &"boss"
	_crown_h = sprite_rise(data)
	# Same z as everyone else so the actor list sorts by feet.
	z_index = 0
	var marks := MarkLayer.new()
	marks.view = self
	marks.z_index = 3
	_marks = marks
	add_child(_marks)
	var layer := BarLayer.new()
	layer.view = self
	layer.z_index = 5
	_bars = layer
	add_child(_bars)
	if ResourceLoader.exists("res://art/vfx/shadow.png"):
		var shadow := Sprite2D.new()
		shadow.texture = load("res://art/vfx/shadow.png")
		shadow.position = Vector2(0, 4)
		var wide := 3.4 if _boss else 1.7
		shadow.scale = Vector2(wide, wide * 0.34)
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.5)
		shadow.z_index = 0
		shadow.show_behind_parent = true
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
		var hp := float(st.get("hp", 0.0))
		if _prev_hp >= 0.0 and hp < _prev_hp - 0.2:
			_flash_frames = 2
		_prev_hp = hp
		var flashing := _flash_frames > 0
		if _flash_mat:
			_flash_mat.set_shader_parameter("flash", 1.0 if flashing else 0.0)
		if flashing:
			_flash_frames -= 1
		var data := TdCatalog.enemy(st["def_id"])
		var pulse := 1.0
		var bob := 0.0
		if data and data.ability == &"boss":
			var t := Time.get_ticks_msec() * 0.001
			bob = sin(t * 2.6) * 5.0
			pulse = 1.0 + sin(t * 1.8) * 0.02
		# A small nudge keeps the crown under the bar. A tall overlap is the
		# walk-in from off-screen, and the telegraph waits that out.
		var push := 0.0
		if _boss:
			var top := position.y + bob - _crown_h * pulse
			push = _session.hud_floor_y() - top
			if push < 0.0 or push > 28.0:
				push = 0.0
		_visual.position = Vector2(0.0, bob + push)
		# Hit flash stays on the shader. A scale punch would read as a blob.
		var scale := _art_scale * pulse
		_visual.scale = Vector2(_facing * scale, scale)
		if flashing:
			_visual.modulate = Color.WHITE
		else:
			var slowed := bool(st.get("slowed", false)) or float(st.get("slow_until", 0.0)) > _session.match_time
			var burning := bool(st.get("burning", false)) or float(st.get("burn_until", 0.0)) > _session.match_time
			var frozen := bool(st.get("frozen", false)) or float(st.get("freeze_until", 0.0)) > _session.match_time
			var tint := Color.WHITE
			if frozen:
				tint = Color(0.72, 0.94, 1.0)
			elif burning:
				tint = Color("FFB089")
			elif slowed:
				tint = Color("B7F3FF")
			_visual.modulate = tint
	if _bars:
		_bars.queue_redraw()
	if _marks:
		_marks.queue_redraw()
	queue_redraw()


func flash_left() -> float:
	return float(_flash_frames)


func _draw() -> void:
	if _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var data := TdCatalog.enemy(st["def_id"])
	var ability := data.ability if data else &""
	if data and data.elite and ability != &"boss":
		var glow := _marker_color(ability)
		glow.a = 0.4
		draw_colored_polygon(_ellipse(Vector2(0, 3), 26, 8), glow)
		_paint_halo(ability, data, st)


func _paint_bars(layer: Node2D) -> void:
	if _boss or _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null or not data.elite:
		return
	var ability := data.ability
	var max_hp := _session.enemy_hp_cap(st) if _session else data.max_hp
	var ratio := clampf(float(st.get("hp", max_hp)) / maxf(max_hp, 1.0), 0.0, 1.0)
	var w := 44.0
	var bar_h := 5.0
	# Bottom of the health bar clears the tallest crown frame, bob included.
	var origin := Vector2(-w * 0.5, -_crown_h - 18.0 - bar_h)
	layer.draw_rect(Rect2(origin, Vector2(w, bar_h)), Color(0.08, 0.1, 0.16, 0.9))
	layer.draw_rect(Rect2(origin, Vector2(w * ratio, bar_h)), Color("EF765E") if ratio < 0.35 else Color("51BFB4"))
	if ability == &"shield" and data.ability_a > 0.0:
		var scap := float(st.get("shield_max", data.ability_a))
		var sratio := clampf(float(st.get("shield", 0.0)) / maxf(scap, 1.0), 0.0, 1.0)
		var so := origin + Vector2(0, -8)
		layer.draw_rect(Rect2(so, Vector2(w, 4)), Color(0.08, 0.1, 0.16, 0.9))
		layer.draw_rect(Rect2(so, Vector2(w * sratio, 4)), Color("F3C75E"))


class BarLayer extends Node2D:
	var view: TdEnemyView

	func _draw() -> void:
		if view:
			view._paint_bars(self)


class MarkLayer extends Node2D:
	var view: TdEnemyView

	func _draw() -> void:
		if view:
			view._paint_marks(self)


func _paint_halo(ability: StringName, data: TdEnemyDef, st: Dictionary) -> void:
	if ability == &"shield":
		draw_arc(Vector2(0, -64), 74.0, 0, TAU, 40, Color("F3C75E"), 5.0)
	elif ability == &"burst":
		var bursting := bool(st.get("bursting", false)) or float(st.get("burst_until", 0.0)) > _session.match_time
		var reach := 92.0 if bursting else 64.0
		for i in 4:
			var y := -22.0 - float(i) * 16.0
			draw_line(Vector2(-_facing * 24.0, y), Vector2(-_facing * reach, y), Color("F3C75E"), 4.0)
	elif ability == &"aura":
		var ring := Color("51BFB4")
		ring.a = 0.9
		draw_arc(Vector2(0, -60), 72.0, 0, TAU, 40, ring, 5.0)
		var field := Color("51BFB4")
		field.a = 0.7
		draw_arc(Vector2.ZERO, data.ability_a, 0, TAU, 48, field, 3.0)


func _paint_marks(layer: Node2D) -> void:
	if _session == null or not _session.enemies.has(enemy_id):
		return
	var st: Dictionary = _session.enemies[enemy_id]
	var data := TdCatalog.enemy(st["def_id"])
	if data == null or data.ability != &"split":
		return
	var side := -_facing
	var spots: Array[Vector2] = [
		Vector2(side * 62.0, -96.0),
		Vector2(side * 76.0, -80.0),
		Vector2(side * 62.0, -64.0),
		Vector2(side * 48.0, -80.0),
	]
	for spot in spots:
		layer.draw_circle(spot, 6.0, Color("8879C4"))
		layer.draw_arc(spot, 6.0, 0, TAU, 12, Color("F3C75E"), 2.0)


## Tallest crown across every run frame, in world pixels. The run cycle bobs
## the crown while the feet stay put, so one frame is not enough.
static func sprite_rise(data: TdEnemyDef) -> float:
	if data == null:
		return 48.0
	var key := String(data.id)
	if _rise_cache.has(key):
		return float(_rise_cache[key])
	var top := int(data.anchor.y)
	var any := false
	for i in maxi(data.frame_count, 1):
		var path := "%s/%s_%d.png" % [data.frames_folder, data.frame_stem, i]
		if not FileAccess.file_exists(path):
			path = "%s/%s.png" % [data.frames_folder, data.frame_stem] if i == 0 else ""
		if path == "" or not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var img := Image.new()
		if img.load_png_from_buffer(file.get_buffer(file.get_length())) != OK:
			continue
		any = true
		for y in img.get_height():
			var hit := false
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.15:
					hit = true
					break
			if hit:
				top = mini(top, y)
				break
	var rise := data.art_scale * float(int(data.anchor.y) - top) if any else data.art_scale * data.anchor.y * 0.72
	_rise_cache[key] = rise
	return rise


## World y of the crown tip. Bosses include the idle bob and the size pulse.
static func crown_world_y(data: TdEnemyDef, feet_y: float) -> float:
	var rise := sprite_rise(data)
	if data != null and data.ability == &"boss":
		return feet_y - rise * 1.02 - 5.0
	return feet_y - rise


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
