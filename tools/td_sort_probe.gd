extends Node
## Places Pebble behind a tower, then in front, and saves both frames.
## His feet are the sort key: a smaller Y draws behind the tower.

var _match: TdMatch
var _phase := 0
var _age := 0.0
var _busy := false
var _tower := Vector2(425, 253)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_match = get_parent() as TdMatch


func _process(delta: float) -> void:
	if _busy or _match == null or _match.session == null:
		return
	var session := _match.session
	if not session.spawned or not multiplayer.is_server():
		return
	_age += delta
	if _phase == 0:
		if _age < 0.2:
			return
		session.gold = 9000
		session.ask_build(&"machine_gun", _tower)
		_place(session, _tower + Vector2(0, -70))
		_phase = 1
		_age = 0.0
		return
	if _phase == 1:
		if _age < 0.15:
			return
		_busy = true
		await _save("%s/behind.png" % TdNet.sort_probe)
		_busy = false
		_place(session, _tower + Vector2(0, 80))
		_phase = 2
		_age = 0.0
		return
	if _phase == 2:
		if _age < 0.15:
			return
		_busy = true
		await _save("%s/front.png" % TdNet.sort_probe)
		_busy = false
		_phase = 3
		print("TD_SORT_PROBE %s tower=%d" % [TdNet.sort_probe, session.towers.size()])
		get_tree().quit(0)


func _place(session: TdSession, pos: Vector2) -> void:
	var id := multiplayer.get_unique_id()
	if not session.players.has(id):
		return
	session.players[id]["pos"] = pos
	session.players[id]["input"] = Vector2.ZERO


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("TD_SORT_FRAME %s" % path)
