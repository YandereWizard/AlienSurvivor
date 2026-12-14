class_name TdTowerView
extends Node2D
## Built tower. Pebble is about 95px tall. The plinth and weapon run about
## 1.4–1.5 times that. The footprint center is this node's origin, so the
## base sits in the middle of the pad cell that was clicked. Names are not
## drawn here.

var tower_id: int = 0
var _session: TdSession
var _kind: String = ""
var _role: Color = Color("F3C75E")
var _art: Texture2D
var _art_scale: float = 1.0
var _art_pos: Vector2 = Vector2.ZERO
var _art_tint: Color = Color.WHITE
var _sheet: Texture2D
var _sheet_key: String = ""
var _sheet_scale: float = 1.0

const NAVY := Color("25354C")
const CREAM := Color("F4E8D1")
const DARK := Color("1A2636")
const MID := Color("3E5674")

# scale, mount x, seat y (top of the body), how far the art sinks into that seat.
const _MOUNT := {
	"machine_gun": [1.02, 0.0, -114.0, 30.0],
	"cannon": [1.65, 4.0, -126.0, 28.0],
	"frost": [0.92, 0.0, -108.0, 20.0],
	"tesla": [0.82, 0.0, -108.0, 10.0],
	"flamethrower": [1.35, 8.0, -138.0, 40.0],
}
# Opaque pixels of the borrowed weapon art, so the gun is seated on its
# pixels and not on the empty margin of the canvas.
const _BOX := {
	"machine_gun": Rect2(48, 23, 70, 57),
	"cannon": Rect2(7, 11, 57, 27),
	"frost": Rect2(3, 3, 48, 53),
	"tesla": Rect2(3, 3, 56, 60),
	"flamethrower": Rect2(9, 8, 54, 30),
}
const _CANVAS := {
	"machine_gun": Vector2(128, 128),
	"cannon": Vector2(64, 40),
	"frost": Vector2(54, 60),
	"tesla": Vector2(62, 66),
	"flamethrower": Vector2(64, 40),
}


func setup(id: int, session: TdSession) -> void:
	tower_id = id
	_session = session
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var st: Dictionary = session.towers[id]
	var data := TdCatalog.tower(st["def_id"])
	if data == null:
		return
	_kind = String(data.id)
	_role = _role_color(_kind)
	_art_tint = _weapon_tint(_kind)
	if data.visual_path != "" and ResourceLoader.exists(data.visual_path):
		_art = load(data.visual_path)
		_seat_art()


func _seat_art() -> void:
	var spec: Array = _MOUNT.get(_kind, _MOUNT["machine_gun"])
	var scale := float(spec[0])
	var mount_x := float(spec[1])
	var seat_y := float(spec[2])
	var sink := float(spec[3])
	var box: Rect2 = _BOX[_kind]
	var size: Vector2 = _CANVAS[_kind]
	var bottom := (box.position.y + box.size.y - size.y * 0.5) * scale
	var mid_x := (box.position.x + box.size.x * 0.5 - size.x * 0.5) * scale
	_art_scale = scale
	_art_pos = Vector2(mount_x - mid_x, seat_y + sink - bottom)


func _process(_delta: float) -> void:
	if _session == null or not _session.towers.has(tower_id):
		return
	position = _session.towers[tower_id]["pos"]
	_sync_sheet()
	var locked := _session.lock_left > 0.0
	modulate = Color(0.48, 0.5, 0.56) if locked else Color.WHITE
	queue_redraw()


func _sync_sheet() -> void:
	var st: Dictionary = _session.towers[tower_id]
	var tiers := TdProgress.paths_of(st)
	var evo := int(st.get("evo", -1))
	var key := "%s|%s|%s" % [_kind, tiers, evo]
	if key == _sheet_key:
		return
	_sheet_key = key
	_sheet = null
	var path := ""
	if evo >= 0:
		path = "res://art/td/towers/%s_evo%d.png" % [_kind, evo]
	else:
		var focus := 0
		var best := -1
		for i in 3:
			if int(tiers[i]) > best:
				best = int(tiers[i])
				focus = i
		if best > 0:
			path = "res://art/td/towers/%s_p%d_t%d.png" % [_kind, focus, best]
		else:
			path = "res://art/td/towers/%s_base.png" % _kind
	if path != "" and ResourceLoader.exists(path):
		_sheet = load(path)
		if _sheet:
			var target := 148.0
			_sheet_scale = target / maxf(_sheet.get_height(), 1.0)
			if _sheet.get_width() * _sheet_scale > 210.0:
				_sheet_scale = 210.0 / _sheet.get_width()


func _draw() -> void:
	# One shadow, centered on the footprint. The plinth bottom is y = 0,
	# the same point the pad click and the placement ghost use.
	draw_colored_polygon(_ellipse(Vector2(0, 4), 24, 7), Color(0.08, 0.1, 0.14, 0.42))
	if _sheet:
		_paint_sheet()
	else:
		match _kind:
			"cannon":
				_cannon()
			"frost":
				_frost()
			"tesla":
				_tesla()
			"flamethrower":
				_flame()
			_:
				_gun()
		_paint_art()
		match _kind:
			"cannon":
				draw_rect(Rect2(-18, -126, 36, 16), NAVY)
			"flamethrower":
				draw_circle(Vector2(6, -122), 14.0, NAVY)
				draw_circle(Vector2(10, -122), 8.0, _role)
			"machine_gun":
				draw_rect(Rect2(-16, -114, 32, 14), NAVY)
				draw_rect(Rect2(-12, -110, 24, 5), _role)
			_:
				pass
	_level_badge()
	_lock_mark()


func _level_badge() -> void:
	if _session == null or not _session.towers.has(tower_id):
		return
	var st: Dictionary = _session.towers[tower_id]
	var level := int(st.get("level", 1))
	var rank := int(st.get("rank", 0))
	# On the plinth. World units shrink with the camera, so the digit is drawn large.
	var at := Vector2(0, -36)
	var owner := int(st.get("owner", 0))
	var slot := 0
	if _session.players.has(owner):
		slot = int(_session.players[owner].get("slot", 0))
	var ring: Color = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
	if rank > 0:
		ring = Color("F3C75E")
	draw_circle(at, 20.0, NAVY)
	draw_arc(at, 18.0, 0, TAU, 24, ring, 4.0)
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var text := str(level)
	var font_size := 26
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin := at + Vector2(-size.x * 0.5, size.y * 0.32)
	draw_string(font, origin + Vector2(1.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CREAM)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CREAM)


func _lock_mark() -> void:
	if _session == null or _session.lock_left <= 0.0:
		return
	# Parent modulate greys the tower. These colors are bright enough
	# that the lock still reads gold after that tint.
	var gold := Color(2.1, 1.7, 0.7)
	var ink := Color(0.4, 0.5, 0.7)
	var top := -158.0
	draw_arc(Vector2(0, top + 8), 11.0, PI, TAU, 14, gold, 4.0)
	draw_rect(Rect2(-14, top + 6, 28, 20), gold)
	draw_rect(Rect2(-4, top + 12, 8, 8), ink)


func _paint_sheet() -> void:
	var w := _sheet.get_width() * _sheet_scale
	var h := _sheet.get_height() * _sheet_scale
	# Bottom of the plinth sits on the pad. Linear, because the sheets are painted.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	draw_set_transform(Vector2(-w * 0.5, -h), 0.0, Vector2(_sheet_scale, _sheet_scale))
	draw_texture(_sheet, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tiers := TdProgress.paths_of(_session.towers[tower_id])
	var second := -1
	var best := -1
	var focus := 0
	for i in 3:
		if int(tiers[i]) > best:
			best = int(tiers[i])
			focus = i
	for i in 3:
		if i == focus or int(tiers[i]) <= 0:
			continue
		second = i
	if second >= 0:
		var col := Color("51BFB4")
		if second == 1:
			col = Color("F3C75E")
		elif second == 2:
			col = Color("EF765E")
		draw_circle(Vector2(w * 0.28, -10), 5.0, col)
		if int(tiers[second]) >= 2:
			draw_circle(Vector2(w * 0.28 + 12, -10), 5.0, col)


func _paint_art() -> void:
	if _art == null:
		return
	draw_set_transform(_art_pos, 0.0, Vector2(_art_scale, _art_scale))
	draw_texture(_art, -_art.get_size() * 0.5, _art_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _gun() -> void:
	_plinth(22, _role)
	draw_rect(Rect2(-14, -114, 28, 98), NAVY)
	draw_rect(Rect2(-10, -108, 20, 86), MID)
	draw_rect(Rect2(-10, -108, 20, 10), _role)
	draw_rect(Rect2(-20, -52, 8, 14), NAVY)
	draw_rect(Rect2(12, -56, 8, 12), DARK)


func _cannon() -> void:
	_plinth(26, _role, 18)
	draw_rect(Rect2(-18, -126, 36, 108), NAVY)
	draw_rect(Rect2(-14, -118, 28, 66), Color("6A3A36"))
	draw_rect(Rect2(-14, -118, 28, 10), _role)


func _frost() -> void:
	_plinth(22, _role)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -118), Vector2(-18, -12), Vector2(18, -12),
	]), NAVY)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -108), Vector2(-12, -16), Vector2(12, -16),
	]), Color("7ED4CE"))
	draw_line(Vector2(0, -104), Vector2(0, -20), CREAM, 3.0)


func _tesla() -> void:
	_plinth(20, _role, 14)
	draw_rect(Rect2(-6, -108, 12, 94), NAVY)
	draw_rect(Rect2(-4, -104, 6, 86), Color("5C4E86"))
	draw_line(Vector2(-24, -52), Vector2(24, -52), _role, 5.0)
	draw_line(Vector2(-18, -74), Vector2(18, -74), Color("C9B7FF"), 5.0)
	draw_circle(Vector2(-24, -52), 4.0, CREAM)
	draw_circle(Vector2(24, -52), 4.0, CREAM)


func _flame() -> void:
	_plinth(24, _role)
	# One tank. The end caps overlap the shaft and the plinth, so it is not a stack of separate bubbles.
	draw_rect(Rect2(-16, -130, 32, 114), NAVY)
	draw_circle(Vector2(0, -130), 16.0, NAVY)
	draw_circle(Vector2(0, -22), 16.0, NAVY)
	draw_rect(Rect2(-10, -122, 20, 94), Color("8A4030"))
	draw_circle(Vector2(0, -122), 10.0, Color("8A4030"))
	draw_circle(Vector2(0, -30), 10.0, _role)


func _plinth(half: float, trim: Color, height: float = 16.0) -> void:
	draw_rect(Rect2(-half, -height, half * 2.0, height), NAVY)
	draw_rect(Rect2(-half + 4, -height + 4, half * 2.0 - 8, 5), trim)
	draw_rect(Rect2(-half + 3, -5, half * 2.0 - 6, 4), DARK)


func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _role_color(kind: String) -> Color:
	match kind:
		"cannon":
			return Color("EF765E")
		"frost":
			return Color("51BFB4")
		"tesla":
			return Color("8879C4")
		"flamethrower":
			return Color("E0703A")
		_:
			return Color("F3C75E")


func _weapon_tint(kind: String) -> Color:
	if kind == "flamethrower":
		return Color("FFD0B0")
	if kind == "tesla":
		return Color("E4D8FF")
	return Color.WHITE
