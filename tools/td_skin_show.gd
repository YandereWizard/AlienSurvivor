extends Node
## Puts Pebble and Quill on open ground and saves both windows.
## Host drives the poses. Each peer saves when the replicated phase changes.

const PEBBLE := Vector2(460, 180)
const QUILL := Vector2(700, 180)
const PHASE_RIGHT := 21
const PHASE_LEFT := 22
const PHASE_ABILITY := 23

var _match: TdMatch
var _step := 0
var _age := 0.0
var _saved: Dictionary = {}
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_match = get_parent() as TdMatch


func _process(delta: float) -> void:
	if _busy or _match == null or _match.session == null or not _match.session.spawned:
		return
	var session := _match.session
	if not _has_both(session):
		return
	_frame_camera()
	var layer := _match.get_node_or_null("PauseLayer") as CanvasLayer
	if layer:
		layer.visible = false
	if multiplayer.is_server():
		_drive(session, delta)
	else:
		_watch(session)


func _drive(session: TdSession, delta: float) -> void:
	_age += delta
	if _step == 0:
		_stage(session, -16.0)
		session.paused = true
		_step = 1
		_age = 0.0
		return
	if _step == 1 and _age >= 0.35:
		_settle(session, 1.0, true)
		session.announce_kind = PHASE_RIGHT
		_step = 2
		_age = 0.0
		return
	if _step == 2 and _age >= 0.55:
		_busy = true
		await _save("right")
		_busy = false
		_stage(session, 16.0)
		session.announce_kind = 0
		_step = 3
		_age = 0.0
		return
	if _step == 3 and _age >= 0.35:
		_settle(session, -1.0, true)
		session.announce_kind = PHASE_LEFT
		_step = 4
		_age = 0.0
		return
	if _step == 4 and _age >= 0.55:
		_busy = true
		await _save("left")
		_busy = false
		_stage_mixed(session)
		session.announce_kind = 0
		_step = 5
		_age = 0.0
		return
	if _step == 5 and _age >= 0.35:
		_settle_mixed(session)
		session.announce_kind = PHASE_ABILITY
		_step = 6
		_age = 0.0
		return
	if _step == 6 and _age >= 0.55:
		_busy = true
		await _save("ability")
		_busy = false
		_step = 7
		_age = 0.0
		return
	if _step == 7 and _age >= 0.9:
		print("TD_SKIN_SHOW host done")
		get_tree().quit(0)


func _watch(session: TdSession) -> void:
	var phase := session.announce_kind
	if phase != PHASE_RIGHT and phase != PHASE_LEFT and phase != PHASE_ABILITY:
		return
	if _saved.has(phase):
		return
	_saved[phase] = true
	_busy = true
	var tag := "right" if phase == PHASE_RIGHT else ("left" if phase == PHASE_LEFT else "ability")
	await _save(tag)
	_busy = false
	if _saved.size() >= 3:
		print("TD_SKIN_SHOW client done")
		get_tree().quit(0)


func _has_both(session: TdSession) -> bool:
	var seen := {}
	for id in session.players.keys():
		seen[String(session.players[id].get("skin", ""))] = true
	return seen.has("pebble") and seen.has("quill")


func _ids(session: TdSession) -> Dictionary:
	var out := {"pebble": 0, "quill": 0}
	for id in session.players.keys():
		var skin := String(session.players[id].get("skin", "pebble"))
		if out.has(skin):
			out[skin] = int(id)
	return out


func _stage(session: TdSession, dx: float) -> void:
	var who := _ids(session)
	session.enemies.clear()
	session.fx.clear()
	for skin in ["pebble", "quill"]:
		var id: int = who[skin]
		var at: Vector2 = PEBBLE if skin == "pebble" else QUILL
		var st: Dictionary = session.players[id]
		st["pos"] = at + Vector2(dx, 0)
		st["input"] = Vector2.ZERO
		st["aim"] = Vector2(signf(-dx) if dx != 0.0 else 1.0, 0)
		st["ability_t"] = 0.0
		st["hp"] = 1.0


func _settle(session: TdSession, face: float, firing: bool) -> void:
	var who := _ids(session)
	session.fx.clear()
	for skin in ["pebble", "quill"]:
		var id: int = who[skin]
		var at: Vector2 = PEBBLE if skin == "pebble" else QUILL
		var st: Dictionary = session.players[id]
		st["pos"] = at
		st["aim"] = Vector2(face, 0)
		st["ability_t"] = 0.0
		st["hp"] = 1.0
		if firing:
			_bolt(session, at, face)
	session.paused = true


func _stage_mixed(session: TdSession) -> void:
	var who := _ids(session)
	session.fx.clear()
	session.players[who["pebble"]]["pos"] = PEBBLE + Vector2(-16, 0)
	session.players[who["quill"]]["pos"] = QUILL + Vector2(16, 0)
	session.players[who["pebble"]]["ability_t"] = 0.0
	session.players[who["quill"]]["ability_t"] = 0.0


func _settle_mixed(session: TdSession) -> void:
	var who := _ids(session)
	session.fx.clear()
	session.players[who["pebble"]]["pos"] = PEBBLE
	session.players[who["pebble"]]["aim"] = Vector2.RIGHT
	session.players[who["quill"]]["pos"] = QUILL
	session.players[who["quill"]]["aim"] = Vector2.LEFT
	for skin in ["pebble", "quill"]:
		var id: int = who[skin]
		var st: Dictionary = session.players[id]
		st["ability_t"] = 2.4
		st["hp"] = 1.0
		st["input"] = Vector2.ZERO
		_bolt(session, st["pos"], float(st["aim"].x))
	session.paused = true


func _bolt(session: TdSession, origin: Vector2, face: float) -> void:
	var side := 1.0 if face >= 0.0 else -1.0
	var muzzle := origin + Vector2(18.0 * side, -28.0)
	var head := muzzle + Vector2(56.0 * side, 0)
	session.fx.append({
		"kind": TdCombat.FX_ZAP,
		"x": head.x,
		"y": head.y,
		"tx": head.x + 40.0 * side,
		"ty": head.y,
		"age": 0.02,
		"life": 0.8,
		"speed": 0.0,
		"scale": 1.0,
	})


func _frame_camera() -> void:
	var cam := _match.get_node_or_null("World/Camera") as Camera2D
	if cam == null:
		return
	var zoom := 1.8
	cam.zoom = Vector2(zoom, zoom)
	# Same shop offset the match uses, so the pair sits in the open part of the screen.
	var shift := 248.0 / (2.0 * zoom)
	cam.position = Vector2(580, 200) + Vector2(shift, 0)


func _save(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var who := "host" if multiplayer.is_server() else "client"
	var path := "%s/%s_%s.png" % [TdNet.skin_show, who, tag]
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("TD_SKIN_FRAME %s" % path)
