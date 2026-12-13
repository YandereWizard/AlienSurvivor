class_name TdSession
extends Node
## Host-authoritative match state. Clients send input and pause requests.
## The host simulates movement, path enemies, and core HP, then replicates
## a full snapshot. Clients do not simulate enemies or core damage.

static func peer_connected(node: Node) -> bool:
	var peer: MultiplayerPeer = node.multiplayer.multiplayer_peer
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


const SLOT_COLORS: Array[Color] = [
	Color("51BFB4"),
	Color("F3C75E"),
	Color("EF765E"),
	Color("8879C4"),
]

var balance: TdBalance
var layout: TdMapDef
var battlefield: Node2D
var paused: bool = false
var paused_by: int = 0
var defeated: bool = false
var shot_ready: bool = false
var core_hp: float = 100.0
var core_max_hp: float = 100.0
var players: Dictionary = {}
var enemies: Dictionary = {}
var spawned: bool = false
var match_time: float = 0.0

var _curves: Array[Curve2D] = []
var _ready_peers: Dictionary = {}
var _spawn_wait: float = 0.0
var _next_enemy: int = 1
var _spawn_queue: Array[Dictionary] = []
var _snap_acc: float = 0.0
var _announced: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(field: Node2D) -> void:
	battlefield = field
	balance = TdCatalog.balance()
	layout = TdCatalog.map()
	core_max_hp = balance.core_max_hp if balance else 100.0
	core_hp = core_max_hp
	_curves.clear()
	if battlefield and battlefield.has_method("curves"):
		for curve in battlefield.curves():
			_curves.append(curve)
	if not multiplayer.has_multiplayer_peer():
		return
	if not multiplayer.server_disconnected.is_connected(_on_server_lost):
		multiplayer.server_disconnected.connect(_on_server_lost)
	if multiplayer.is_server():
		_ready_peers[multiplayer.get_unique_id()] = true
		_arm_wave()
	else:
		multiplayer.connected_to_server.connect(_announce_ready)
		var peer := multiplayer.multiplayer_peer
		if peer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_announce_ready()


func _on_server_lost() -> void:
	TdNet.leave_to_title()


func _announce_ready() -> void:
	if _announced or multiplayer.is_server():
		return
	_announced = true
	announce_ready.rpc_id(1)


func _physics_process(delta: float) -> void:
	if not peer_connected(self) or not multiplayer.is_server():
		return
	if not spawned:
		_consider_spawn(delta)
		return
	if not paused and not defeated:
		match_time += delta
		_sim_players(delta)
		_drain_spawns()
		_sim_enemies(delta)
	var hz := balance.snapshot_hz if balance else 20.0
	_snap_acc += delta
	if _snap_acc >= 1.0 / maxf(hz, 1.0):
		_snap_acc = 0.0
		_send_snapshot()


func _consider_spawn(delta: float) -> void:
	_spawn_wait += delta
	var ids: Array[int] = [multiplayer.get_unique_id()]
	for peer_id in multiplayer.get_peers():
		ids.append(int(peer_id))
	var all_ready := true
	for id in ids:
		if not _ready_peers.has(id):
			all_ready = false
			break
	if not all_ready:
		if _spawn_wait > 3.0:
			_do_spawn(ids)
		return
	if ids.size() >= 2 or _spawn_wait >= 0.75:
		_do_spawn(ids)


func _do_spawn(ids: Array[int]) -> void:
	if spawned:
		return
	ids.sort()
	var cap := balance.max_players if balance else 4
	while ids.size() > cap:
		ids.pop_back()
	var payload: Array = []
	for id in ids:
		payload.append(id)
	spawn_players.rpc(payload)


func _arm_wave() -> void:
	_spawn_queue.clear()
	var march := TdCatalog.wave()
	if march == null:
		return
	for entry in march.entries:
		if entry == null:
			continue
		for i in entry.count:
			_spawn_queue.append({
				"t": entry.delay + float(i) * entry.spacing,
				"enemy_id": entry.enemy_id,
				"path": entry.path_index,
			})
	_spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["t"]) < float(b["t"])
	)


func _drain_spawns() -> void:
	while not _spawn_queue.is_empty() and float(_spawn_queue[0]["t"]) <= match_time:
		var job: Dictionary = _spawn_queue.pop_front()
		spawn_enemy(job["enemy_id"], int(job["path"]), 0.0, -1.0)


func _sim_players(delta: float) -> void:
	var speed := 168.0
	var pebble := TdCatalog.character(&"pebble")
	if pebble:
		speed = pebble.speed
	var radius := balance.player_radius if balance else 14.0
	for id in players.keys():
		var st: Dictionary = players[id]
		var inp := st["input"] as Vector2
		var pos := st["pos"] as Vector2
		if inp.length_squared() > 0.0001:
			pos = _slide(pos, inp.normalized() * speed * delta, radius)
		st["pos"] = pos


func _slide(pos: Vector2, step: Vector2, radius: float) -> Vector2:
	var size := layout.world_size if layout else Vector2(1280, 720)
	var nxt := pos + step
	nxt.x = clampf(nxt.x, radius, size.x - radius)
	nxt.y = clampf(nxt.y, radius, size.y - radius)
	if not _blocked(nxt, radius):
		return nxt
	var x_only := Vector2(nxt.x, pos.y)
	if not _blocked(x_only, radius):
		return x_only
	var y_only := Vector2(pos.x, nxt.y)
	if not _blocked(y_only, radius):
		return y_only
	return pos


func _blocked(point: Vector2, radius: float) -> bool:
	if layout == null:
		return false
	var offsets: Array[Vector2] = [Vector2.ZERO]
	if radius > 1.0:
		offsets.append(Vector2(radius, 0))
		offsets.append(Vector2(-radius, 0))
		offsets.append(Vector2(0, radius))
		offsets.append(Vector2(0, -radius))
	for poly in layout.blocked_shapes():
		for off in offsets:
			if Geometry2D.is_point_in_polygon(point + off, poly):
				return true
	return false


func _sim_enemies(delta: float) -> void:
	var dead: Array[int] = []
	for id in enemies.keys():
		var st: Dictionary = enemies[id]
		var path_index := int(st["path"])
		if path_index < 0 or path_index >= _curves.size():
			dead.append(int(id))
			continue
		var length := maxf(_curves[path_index].get_baked_length(), 1.0)
		st["progress"] = float(st["progress"]) + float(st["speed"]) * delta / length
		if float(st["progress"]) >= 1.0:
			st["progress"] = 1.0
			var data := TdCatalog.enemy(st["def_id"])
			var dmg := data.core_damage if data else 8.0
			core_hp = maxf(core_hp - dmg, 0.0)
			dead.append(int(id))
			if core_hp <= 0.0:
				defeated = true
	for id in dead:
		enemies.erase(id)


func spawn_enemy(def_id: StringName, path_index: int, progress: float, speed_override: float) -> int:
	if not multiplayer.is_server():
		return -1
	var data := TdCatalog.enemy(def_id)
	if data == null or path_index < 0 or path_index >= _curves.size():
		return -1
	var id := _next_enemy
	_next_enemy += 1
	var speed := data.speed if speed_override < 0.0 else speed_override
	enemies[id] = {
		"path": path_index,
		"progress": clampf(progress, 0.0, 0.98),
		"def_id": def_id,
		"speed": speed,
	}
	return id


func player_pos(peer_id: int) -> Vector2:
	if not players.has(peer_id):
		return Vector2.ZERO
	return players[peer_id]["pos"]


func set_input(peer_id: int, dir: Vector2) -> void:
	if not players.has(peer_id):
		return
	players[peer_id]["input"] = dir.limit_length(1.0)


func local_set_pause(want: bool) -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.is_server():
		_apply_pause(want, multiplayer.get_unique_id())
	else:
		request_pause.rpc_id(1, want)


func sample(path_index: int, progress: float) -> Vector2:
	if path_index < 0 or path_index >= _curves.size():
		return layout.core_position if layout else Vector2.ZERO
	var curve := _curves[path_index]
	var length := curve.get_baked_length()
	return curve.sample_baked(clampf(progress, 0.0, 1.0) * length)


func heading(path_index: int, progress: float) -> Vector2:
	var a := sample(path_index, progress)
	var b := sample(path_index, minf(progress + 0.03, 1.0))
	if a.distance_squared_to(b) < 0.01:
		return Vector2.RIGHT
	return (b - a).normalized()


func _apply_pause(want: bool, by_peer: int) -> void:
	paused = want
	paused_by = by_peer if want else 0
	if multiplayer.is_server():
		sync_pause.rpc(paused, paused_by)


func _send_snapshot() -> void:
	net_snapshot.rpc(_pack_snapshot())


func _pack_snapshot() -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = true
	buf.put_float(core_hp)
	buf.put_u8(1 if paused else 0)
	buf.put_64(paused_by)
	buf.put_u8(1 if defeated else 0)
	buf.put_u8(1 if shot_ready else 0)
	buf.put_u16(players.size())
	var ids: Array = players.keys()
	ids.sort()
	for id in ids:
		buf.put_64(int(id))
		var pos: Vector2 = players[id]["pos"]
		buf.put_float(pos.x)
		buf.put_float(pos.y)
	buf.put_u16(enemies.size())
	var eids: Array = enemies.keys()
	eids.sort()
	for id in eids:
		var st: Dictionary = enemies[id]
		buf.put_u32(int(id))
		buf.put_u8(int(st["path"]))
		buf.put_float(float(st["progress"]))
		buf.put_u8(TdCatalog.enemy_index(st["def_id"]))
	return buf.data_array


func _unpack_snapshot(blob: PackedByteArray) -> void:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = true
	buf.data_array = blob
	if buf.get_available_bytes() < 16:
		return
	core_hp = buf.get_float()
	paused = buf.get_u8() != 0
	paused_by = int(buf.get_64())
	defeated = buf.get_u8() != 0
	shot_ready = buf.get_u8() != 0
	var pcount := buf.get_u16()
	for _i in pcount:
		var id := int(buf.get_64())
		var pos := Vector2(buf.get_float(), buf.get_float())
		if players.has(id):
			players[id]["pos"] = pos
	var ecount := buf.get_u16()
	var next: Dictionary = {}
	for _i in ecount:
		var id := int(buf.get_u32())
		var path_index := int(buf.get_u8())
		var progress := buf.get_float()
		var def_index := int(buf.get_u8())
		var def := TdCatalog.enemy_by_index(def_index)
		next[id] = {
			"path": path_index,
			"progress": progress,
			"def_id": def.id if def else &"farmer",
			"speed": 0.0,
		}
	enemies = next


@rpc("any_peer", "reliable")
func announce_ready() -> void:
	if not multiplayer.is_server():
		return
	_ready_peers[multiplayer.get_remote_sender_id()] = true


@rpc("authority", "call_local", "reliable")
func spawn_players(ids: Array) -> void:
	players.clear()
	var points := layout.spawn_points if layout else PackedVector2Array()
	var pebble := TdCatalog.character(&"pebble")
	var char_id: StringName = pebble.id if pebble else &"pebble"
	for i in ids.size():
		var id := int(ids[i])
		var pos := points[i % maxi(points.size(), 1)] if points.size() else Vector2(200, 200)
		players[id] = {
			"pos": pos,
			"input": Vector2.ZERO,
			"char_id": char_id,
			"slot": i,
		}
	spawned = true


@rpc("any_peer", "unreliable")
func submit_input(x: float, y: float) -> void:
	if not multiplayer.is_server():
		return
	set_input(multiplayer.get_remote_sender_id(), Vector2(x, y))


@rpc("any_peer", "reliable")
func request_pause(want: bool) -> void:
	if not multiplayer.is_server():
		return
	_apply_pause(want, multiplayer.get_remote_sender_id())


@rpc("authority", "reliable")
func sync_pause(want: bool, by_peer: int) -> void:
	if multiplayer.is_server():
		return
	paused = want
	paused_by = by_peer if want else 0


@rpc("authority", "unreliable")
func net_snapshot(data: PackedByteArray) -> void:
	if multiplayer.is_server() or not spawned:
		return
	_unpack_snapshot(data)
