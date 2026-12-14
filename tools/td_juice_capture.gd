extends Node
## Records a real match while towers shoot a wave. Used by tools/td_juice_shot.gd.
## Normal play never sets TdNet.juice_capture, so this node is not created.

const KINDS: Array[StringName] = [
	&"machine_gun", &"cannon", &"frost", &"tesla", &"flamethrower",
]
const FRAMES := 48

var _match: TdMatch
var _phase := 0
var _age := 0.0
var _frame := 0
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_match = get_parent() as TdMatch


func _process(delta: float) -> void:
	if _busy or _match == null or _match.session == null:
		return
	var session := _match.session
	if not session.spawned:
		return
	if _phase == 0:
		if multiplayer.is_server():
			_arrange(session)
		_phase = 1
		_age = 0.0
		return
	if _phase == 1:
		_age += delta
		if session.towers.is_empty() or session.enemies.is_empty() or _age < 0.2:
			if _age > 8.0:
				printerr("TD_JUICE_SHOT no combat")
				get_tree().quit(1)
			return
		_phase = 2
		_frame = 0
	if _phase != 2:
		return
	if _frame >= FRAMES:
		_phase = 3
		print("TD_JUICE_SHOT %s frames=%d towers=%d foes=%d" % [TdNet.juice_capture, FRAMES, session.towers.size(), session.enemies.size()])
		get_tree().quit(0)
		return
	_busy = true
	var path := "%s/pop_%02d.png" % [TdNet.juice_capture, _frame]
	await _save(path)
	_busy = false
	_frame += 1


func _arrange(session: TdSession) -> void:
	session.gold = maxi(session.gold, 9000)
	var layout := session.layout
	var areas: Array = layout.build_areas if layout else []
	var map_name := String(layout.id) if layout else ""
	if map_name == "one_lane":
		_build_pads(session, areas, [0, 2, 4, 5, 7])
		_seed(session, 0)
		_stand(session, Vector2(250, 170))
	else:
		_build_at(session, [
			Vector2(180, 450),
			Vector2(520, 520),
			Vector2(700, 540),
			Vector2(1000, 180),
			Vector2(760, 560),
		])
		var paths := mini(session.lane_curves().size(), 3)
		for path in paths:
			_seed(session, path)
		_stand(session, Vector2(200, 150))
	print("TD_JUICE_ARRANGE map=%s towers=%d foes=%d" % [map_name, session.towers.size(), session.enemies.size()])


func _build_pads(session: TdSession, areas: Array, indexes: Array) -> void:
	var placed := 0
	for pad in indexes:
		if int(pad) >= areas.size():
			continue
		var area := areas[int(pad)] as TdPointList
		if area == null:
			continue
		var points: PackedVector2Array = area.points
		if points.is_empty():
			continue
		var center := Vector2.ZERO
		for point in points:
			center += point
		center /= float(points.size())
		session.ask_build(KINDS[placed % KINDS.size()], center)
		placed += 1
	_aim_close(session)


func _build_at(session: TdSession, points: Array) -> void:
	for i in points.size():
		session.ask_build(KINDS[i % KINDS.size()], points[i])
	_aim_close(session)


func _aim_close(session: TdSession) -> void:
	for id in session.towers.keys():
		session.ask_priority(int(id), TdRules.PRIORITY_CLOSEST)


func _seed(session: TdSession, path: int) -> void:
	var specs: Array = [
		[&"juice_strawberry", 0.50],
		[&"juice_strawberry", 0.58],
		[&"juice_strawberry", 0.66],
		[&"juice_blueberry", 0.54],
		[&"juice_lemon", 0.46],
		[&"juice_grape", 0.34],
		[&"juice_grape", 0.42],
	]
	for spec in specs:
		session.spawn_enemy(StringName(spec[0]), path, float(spec[1]), 22.0)


func _stand(session: TdSession, pos: Vector2) -> void:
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
