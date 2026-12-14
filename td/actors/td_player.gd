class_name TdPlayer
extends Node2D
## Local pawn sends input. Every pawn draws the replicated position.
## Visuals are the existing Pebble-9 body, face, glass, and zapper.

const RING := "res://art/vfx/ufo_ring.png"
const SHADOW := "res://art/vfx/shadow.png"

var peer_id: int = 0
var slot: int = 0
var use_scripted: bool = false
var scripted_input: Vector2 = Vector2.ZERO

var _session: TdSession
var _visual: Node2D
var _body: AnimatedSprite2D
var _gun: Sprite2D
var _gun_key: String = ""
var _last_pos: Vector2 = Vector2.ZERO
var _facing: float = 1.0
var _shot_range: float = 210.0


func setup(id: int, player_slot: int, session: TdSession) -> void:
	peer_id = id
	slot = player_slot
	_session = session
	z_index = 2
	_build_visual()
	_last_pos = session.player_pos(peer_id)


func _build_visual() -> void:
	var data := TdCatalog.character(&"pebble")
	if data == null:
		return
	if ResourceLoader.exists(SHADOW):
		var shadow := Sprite2D.new()
		shadow.texture = load(SHADOW)
		shadow.position = Vector2(0, 8)
		shadow.scale = Vector2(1.4, 0.7)
		shadow.modulate = Color(0.08, 0.1, 0.16, 0.55)
		shadow.z_index = -2
		shadow.show_behind_parent = true
		add_child(shadow)
	if ResourceLoader.exists(RING):
		var ring := Sprite2D.new()
		ring.texture = load(RING)
		ring.scale = Vector2(0.22, 0.12)
		ring.position = Vector2(0, 4)
		ring.modulate = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
		ring.z_index = -1
		ring.show_behind_parent = true
		add_child(ring)
	_visual = Node2D.new()
	_visual.name = "Visual"
	_visual.scale = Vector2(data.art_scale, data.art_scale)
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_visual)
	_body = AnimatedSprite2D.new()
	_body.sprite_frames = FrameSheets.from_folder(data.frames_folder, {
		"idle": [data.body_idle_frames, 6.0, data.body_idle_stem],
		"walk": [data.body_walk_frames, 12.0, data.body_walk_stem],
	})
	_body.play("idle")
	FrameSheets.apply_feet(_body, data.canvas, data.anchor)
	_visual.add_child(_body)
	if data.composite_head:
		_add_overlay(data.face_texture, data.canvas, data.anchor, 1)
		_add_overlay(data.glass_texture, data.canvas, data.anchor, 2)
	_shot_range = data.shot_range
	if data.gun_texture != "" and ResourceLoader.exists(data.gun_texture):
		_gun = Sprite2D.new()
		_gun.texture = load(data.gun_texture)
		_gun.position = Vector2(20, -30)
		_gun.scale = Vector2(data.gun_scale, data.gun_scale)
		_gun.z_index = 4
		_gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_gun)


func _draw() -> void:
	var color: Color = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
	var hp := 1.0
	var max_hp := 1.0
	if _session and _session.players.has(peer_id):
		hp = float(_session.players[peer_id].get("hp", 1.0))
		var who := TdCatalog.character(_session.players[peer_id]["char_id"])
		max_hp = who.max_hp if who else 5.0
	var ratio := clampf(hp / maxf(max_hp, 0.1), 0.0, 1.0)
	draw_rect(Rect2(Vector2(-18, -64), Vector2(36, 5)), Color(0.08, 0.1, 0.16, 0.85))
	draw_rect(Rect2(Vector2(-18, -64), Vector2(36.0 * ratio, 5)), Color("EF765E") if ratio < 0.4 else Color("51BFB4"))
	var tag := "DOWN" if hp <= 0.0 else "P%d" % [slot + 1]
	draw_string(ThemeDB.fallback_font, Vector2(-16, -72), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("EF765E") if hp <= 0.0 else color)
	_draw_drones()
	_draw_mate_ring(hp <= 0.0)


func _draw_drones() -> void:
	if _session == null or not _session.players.has(peer_id):
		return
	var st: Dictionary = _session.players[peer_id]
	if String(st.get("weapon", "")) != "probe":
		return
	var mods := TdProgress.mods_for("weapon", "probe", TdProgress.paths_of(st))
	var count := maxi(int(mods.get("drones", 1)), 1)
	for i in count:
		var ang := _session.match_time * 2.4 + float(i) * TAU / float(count)
		var at := Vector2(cos(ang), sin(ang) * 0.72) * 48.0
		draw_circle(at, 6.0, Color("5C4E86"))
		draw_circle(at, 3.0, Color("C9B6FF"))
		draw_line(Vector2(0, -20), at, Color(0.55, 0.48, 0.78, 0.45), 1.5)


func _add_overlay(path: String, canvas: Vector2, anchor: Vector2, z: int) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.z_index = z
	FrameSheets.apply_feet(spr, canvas, anchor)
	_visual.add_child(spr)


func _physics_process(_delta: float) -> void:
	if _session == null or not _session.spawned:
		return
	if not TdSession.peer_connected(self) or not is_local():
		return
	var dir := scripted_input if use_scripted else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	dir = dir.limit_length(1.0)
	if multiplayer.is_server():
		_session.set_input(peer_id, dir)
	else:
		_session.submit_input.rpc_id(1, dir.x, dir.y)


func _process(_delta: float) -> void:
	if _session == null or not _session.players.has(peer_id):
		return
	var pos: Vector2 = _session.players[peer_id]["pos"]
	var delta_pos := pos - _last_pos
	position = pos
	if delta_pos.length_squared() > 0.04:
		_facing = signf(delta_pos.x) if absf(delta_pos.x) > 0.02 else _facing
		if _body and _body.sprite_frames.has_animation("walk"):
			_body.play("walk")
	elif _body and _body.sprite_frames.has_animation("idle"):
		_body.play("idle")
	var downed := float(_session.players[peer_id].get("hp", 1.0)) <= 0.0
	if _visual:
		_visual.scale.x = absf(_visual.scale.x) * (_facing if _facing != 0.0 else 1.0)
		_visual.modulate = Color(0.45, 0.48, 0.52) if downed else Color.WHITE
	_sync_gun()
	if _gun:
		_gun.visible = not downed
	if not downed:
		_aim_gun()
	_last_pos = pos
	queue_redraw()


func _sync_gun() -> void:
	if _gun == null or _session == null or not _session.players.has(peer_id):
		return
	var st: Dictionary = _session.players[peer_id]
	var weapon := String(st.get("weapon", "zapper"))
	var tiers := TdProgress.paths_of(st)
	var key := "%s|%s" % [weapon, tiers]
	if key == _gun_key:
		return
	_gun_key = key
	var focus := 0
	var best := 0
	for i in 3:
		if int(tiers[i]) > best:
			best = int(tiers[i])
			focus = i
	var path := ""
	if best > 0:
		path = "res://art/td/weapons/%s_p%d_t%d.png" % [weapon, focus, best]
	if path == "" or not ResourceLoader.exists(path):
		match weapon:
			"disintegrator":
				path = "res://art/weapons/held/disintegrator.png"
			"probe":
				path = "res://art/weapons/probe/drone.png"
			_:
				path = "res://art/weapons/zapper/zapper.png"
	if not ResourceLoader.exists(path):
		return
	_gun.texture = load(path)
	var tex := _gun.texture
	var longest := maxf(tex.get_width(), tex.get_height())
	var target := 96.0
	if path.ends_with("zapper.png"):
		target = 150.0
	elif path.ends_with("disintegrator.png") or path.ends_with("drone.png"):
		target = 78.0
	var scale := target / maxf(longest, 1.0)
	_gun.scale = Vector2(scale, scale)
	# Grip sits toward the lower left of the painted guns. Pull that point onto the hand.
	if path.begins_with("res://art/td/"):
		_gun.offset = Vector2(tex.get_width() * 0.22, -tex.get_height() * 0.16)
	else:
		_gun.offset = Vector2.ZERO
	_gun.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if path.begins_with("res://art/td/") else CanvasItem.TEXTURE_FILTER_NEAREST


func _draw_mate_ring(downed: bool) -> void:
	if _session == null or not _session.players.has(peer_id):
		return
	var st: Dictionary = _session.players[peer_id]
	var weapon := String(st.get("weapon", "zapper"))
	var ab := TdProgress.ability(weapon)
	var mods := TdProgress.mods_for("weapon", weapon, TdProgress.paths_of(st))
	var cd_max := float(ab["cd"]) * float(mods.get("cd", 1.0))
	var cd := float(st.get("ability_cd", 0.0))
	var center := Vector2(22, -78)
	var col := Color(0.45, 0.48, 0.52) if downed else Color("F3C75E")
	draw_arc(center, 8.0, 0, TAU, 16, Color(0.08, 0.1, 0.14, 0.8), 2.0, true)
	if downed:
		return
	if cd <= 0.0:
		draw_arc(center, 8.0, 0, TAU, 16, col, 2.5, true)
	elif cd_max > 0.0:
		var span := TAU * clampf(1.0 - cd / cd_max, 0.0, 1.0)
		draw_arc(center, 8.0, -PI * 0.5, -PI * 0.5 + span, 16, col, 2.5, true)


func _aim_gun() -> void:
	if _gun == null or _session == null:
		return
	var aim: Vector2 = _session.players[peer_id].get("aim", Vector2(_facing, 0.0))
	if aim.length_squared() < 0.01:
		aim = Vector2(_facing, 0.0)
	_gun.rotation = aim.angle()
	var side := 1.0 if cos(_gun.rotation) >= 0.0 else -1.0
	_gun.flip_v = side < 0.0
	_gun.position = Vector2(20.0 * side, -30.0)


func is_local() -> bool:
	if not TdSession.peer_connected(self):
		return false
	return peer_id == multiplayer.get_unique_id()
