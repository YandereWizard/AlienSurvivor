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
var _last_pos: Vector2 = Vector2.ZERO
var _facing: float = 1.0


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
		add_child(shadow)
	if ResourceLoader.exists(RING):
		var ring := Sprite2D.new()
		ring.texture = load(RING)
		ring.scale = Vector2(0.34, 0.34)
		ring.position = Vector2(0, 6)
		ring.modulate = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
		ring.z_index = -1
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
	if data.gun_texture != "" and ResourceLoader.exists(data.gun_texture):
		var gun := Sprite2D.new()
		gun.texture = load(data.gun_texture)
		gun.position = Vector2(16, -26)
		gun.scale = Vector2(data.gun_scale, data.gun_scale)
		gun.z_index = 3
		gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(gun)


func _draw() -> void:
	var color: Color = TdSession.SLOT_COLORS[slot % TdSession.SLOT_COLORS.size()]
	draw_string(ThemeDB.fallback_font, Vector2(-12, -72), "P%d" % [slot + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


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
	if _visual:
		_visual.scale.x = absf(_visual.scale.x) * (_facing if _facing != 0.0 else 1.0)
	_last_pos = pos
	queue_redraw()


func is_local() -> bool:
	if not TdSession.peer_connected(self):
		return false
	return peer_id == multiplayer.get_unique_id()
