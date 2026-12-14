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
var _skin_key: String = ""


func setup(id: int, player_slot: int, session: TdSession) -> void:
	peer_id = id
	slot = player_slot
	_session = session
	z_index = 0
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
		shadow.z_index = 0
		shadow.show_behind_parent = true
		add_child(shadow)
	if ResourceLoader.exists(RING):
		var ring := Sprite2D.new()
		ring.texture = load(RING)
		ring.scale = Vector2(0.22, 0.12)
		ring.position = Vector2(0, 4)
		ring.name = "SlotRing"
		ring.modulate = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
		ring.z_index = 0
		ring.show_behind_parent = true
		add_child(ring)
	_apply_skin(true)
	_shot_range = data.shot_range
	if data.gun_texture != "" and ResourceLoader.exists(data.gun_texture):
		_gun = Sprite2D.new()
		_gun.texture = load(data.gun_texture)
		_gun.position = Vector2(20, -30)
		_gun.scale = Vector2(data.gun_scale, data.gun_scale)
		_gun.z_index = 0
		_gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_gun)


func _draw() -> void:
	var color: Color = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
	var hp := 1.0
	var max_hp := 1.0
	if _session and _session.players.has(peer_id):
		hp = float(_session.players[peer_id].get("hp", 1.0))
		max_hp = TdRewards.player_max_hp(_session.players[peer_id])
	var ratio := clampf(hp / maxf(max_hp, 0.1), 0.0, 1.0)
	if hp > 0.0:
		draw_rect(Rect2(Vector2(-18, -64), Vector2(36, 5)), Color(0.08, 0.1, 0.16, 0.85))
		draw_rect(Rect2(Vector2(-18, -64), Vector2(36.0 * ratio, 5)), Color("EF765E") if ratio < 0.4 else Color("51BFB4"))
		draw_string(ThemeDB.fallback_font, Vector2(-16, -72), "P%d" % [slot + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
	_draw_drones()
	_draw_revive(hp <= 0.0)
	_draw_heal_pulse()
	_draw_mate_ring(hp <= 0.0)


func _draw_drones() -> void:
	if _session == null or not _session.players.has(peer_id):
		return
	var st: Dictionary = _session.players[peer_id]
	if String(st.get("weapon", "")) != "probe" or float(st.get("hp", 1.0)) <= 0.0:
		return
	var mods := TdProgress.mods_for("weapon", "probe", TdProgress.paths_of(st))
	var count := maxi(int(mods.get("drones", 1)), 1)
	var origin: Vector2 = st["pos"]
	for i in count:
		var at := TdFight.drone_point(origin, i, count, _session.match_time) - origin
		draw_line(Vector2(0, 8), at, Color(0.55, 0.48, 0.78, 0.35), 1.5)
		draw_circle(at, 7.0, Color("5C4E86"))
		draw_circle(at, 3.5, Color("C9B6FF"))


func _draw_revive(downed: bool) -> void:
	if not downed or _session == null or not _session.players.has(peer_id):
		return
	var st: Dictionary = _session.players[peer_id]
	var prog := 0.0
	var need := float(st.get("revive_need", 0.0))
	var at_time := float(st.get("revive_at", 0.0))
	if at_time > _session.match_time and need > 0.05:
		prog = clampf(1.0 - (at_time - _session.match_time) / need, 0.0, 1.0)
	elif float(st.get("rev_acc", 0.0)) > 0.0:
		prog = clampf(float(st["rev_acc"]) / TdFight.REVIVE_TIME, 0.0, 1.0)
	var side := _facing if _facing != 0.0 else 1.0
	var center := Vector2(36.0 * side, -6.0)
	draw_arc(center, 34.0, 0, TAU, 32, Color(0.16, 0.18, 0.22, 0.9), 4.0, true)
	if prog > 0.02:
		draw_arc(center, 34.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, Color("51BFB4"), 6.0, true)
	draw_string(ThemeDB.fallback_font, center + Vector2(-22, -42), "DOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("F4E8D1"))


func _draw_heal_pulse() -> void:
	if _session == null or not _session.players.has(peer_id):
		return
	var here: Vector2 = _session.players[peer_id]["pos"]
	var pulse := 0.0
	for id in _session.players.keys():
		var st: Dictionary = _session.players[id]
		if String(st.get("weapon", "")) != "probe" or float(st.get("ability_t", 0.0)) <= 0.0:
			continue
		if float(st.get("hp", 0.0)) <= 0.0:
			continue
		var from: Vector2 = st["pos"]
		if from.distance_to(here) > TdFight.LIFELINE_RADIUS:
			continue
		pulse = 1.0
		if int(id) != peer_id:
			draw_line(Vector2.ZERO, from - here, Color("51BFB4"), 4.0)
	if pulse <= 0.0:
		return
	var wobble := 10.0 + fmod(_session.match_time * 28.0, 16.0)
	draw_arc(Vector2(0, -10), wobble, 0, TAU, 20, Color(0.32, 0.85, 0.78, 0.85), 3.0, true)


func _apply_skin(force: bool = false) -> void:
	var id := "pebble"
	if _session and _session.players.has(peer_id):
		id = String(_session.players[peer_id].get("skin", "pebble"))
	if not force and id == _skin_key and _visual != null:
		return
	_skin_key = id
	if _visual != null:
		_visual.queue_free()
		_visual = null
		_body = null
	var skin := SkinCatalog.get_skin(StringName(id))
	if skin == null:
		return
	_visual = Node2D.new()
	_visual.name = "Visual"
	_visual.z_index = 0
	_visual.scale = Vector2(skin.art_scale, skin.art_scale)
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_visual)
	_body = AnimatedSprite2D.new()
	_body.z_index = 0
	_body.sprite_frames = FrameSheets.from_folder(skin.frames_folder, {
		"idle": [skin.body_idle_frames, 6.0, skin.body_idle_stem],
		"walk": [skin.body_walk_frames, 12.0, skin.body_walk_stem],
	})
	_body.play("idle")
	FrameSheets.apply_feet(_body, skin.canvas, skin.anchor)
	_visual.add_child(_body)
	_add_overlay(skin.face_cute, skin.canvas, skin.anchor)
	_add_overlay(skin.glass_texture, skin.canvas, skin.anchor)


func _add_overlay(path: String, canvas: Vector2, anchor: Vector2) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	# Stay in the actor y-sort. A higher z would paint the head over barns and towers.
	spr.z_index = 0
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
	_apply_skin()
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
		var face := _facing if _facing != 0.0 else 1.0
		_visual.scale.x = absf(_visual.scale.x) * face
		var ring := get_node_or_null("SlotRing")
		if ring:
			ring.visible = not downed
		if downed:
			# Feet stay on the origin, so a quarter-turn lays the body on the ground.
			# Kept light enough that the helmet and face still read.
			_visual.rotation = PI * 0.5
			_visual.position = Vector2(4.0 * face, 4.0)
			_visual.modulate = Color(0.72, 0.76, 0.82)
		else:
			_visual.rotation = 0.0
			_visual.position = Vector2.ZERO
			_visual.modulate = Color.WHITE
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
	# Grip is the lower-left of the painted guns. Keep the barrel beside the
	# chest: long enough to read, short enough that it does not cover the helmet.
	var grip_y := tex.get_height() * 0.76
	var scale := 40.0 / maxf(grip_y, 1.0)
	if tex.get_width() * scale > 84.0:
		scale = 84.0 / tex.get_width()
	if not path.begins_with("res://art/td/"):
		scale = 1.15 if path.ends_with("zapper.png") else 1.35
	_gun.scale = Vector2(scale, scale)
	if path.begins_with("res://art/td/"):
		_gun.offset = Vector2(tex.get_width() * 0.26, tex.get_height() * 0.5 - grip_y)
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
	_gun.position = Vector2(16.0 * side, -18.0)


func is_local() -> bool:
	if not TdSession.peer_connected(self):
		return false
	return peer_id == multiplayer.get_unique_id()
