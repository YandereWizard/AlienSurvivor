class_name TdSession
extends Node
## Host-authoritative match state. Clients send input and pause requests.
## The host simulates movement, path enemies, and core HP, then replicates
## a full snapshot. Clients do not simulate enemies or core damage.

static func peer_connected(node: Node) -> bool:
	var peer: MultiplayerPeer = node.multiplayer.multiplayer_peer
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


const PHASE_COMBAT := 0
const PHASE_PREP := 1
const PHASE_REWARD := 2
const REWARD_TEAM := 0
const REWARD_SELF := 1
const REWARD_DONE := 2
const REWARD_REVEAL := 1.4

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
var towers: Dictionary = {}
var gold: int = 0
var wave_index: int = 0
var phase: int = PHASE_COMBAT
var wipe_count: int = 0
var fx: Array = []
var bolts: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var team_xp: int = 0
var spawned: bool = false
var match_time: float = 0.0
var run_seed: int = 0
var prep_left: float = 0.0
var lock_left: float = 0.0
var telegraph_left: float = 0.0
var announce_left: float = 0.0
var announce_kind: int = 0
var run := TdRun.new()
var reward_open: bool = false
var reward_step: int = REWARD_TEAM
var reward_left: float = 0.0
var team_offer: PackedStringArray = PackedStringArray()
var self_offer: Dictionary = {}
var reward_votes: Dictionary = {}
var reward_picks: Dictionary = {}
var reward_winner: String = ""
var build_note: String = ""
var build_note_peer: int = 0
var build_note_until: float = 0.0

const PREP_WAIT := 5.0

var _curves: Array[Curve2D] = []
var _ready_peers: Dictionary = {}
var _spawn_wait: float = 0.0
var _next_enemy: int = 1
var _next_tower: int = 1
var _spawn_queue: Array[Dictionary] = []
var _snap_acc: float = 0.0
var _announced: bool = false
var _march: TdWaveDef
var _wave_committed: bool = false
var _in_prep: bool = false
var _reward_seq: int = 0
var _reward_applied: int = -1
var _team_resolved: bool = false
var _self_resolved: bool = false
var _reward_hold: bool = false
var _wave_spawned: int = 0
var _wave_released: bool = false
var _victory_done: bool = false
## Damage actually dealt, keyed by tower id or "players". The balance harness reads this.
var damage_by: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(field: Node2D) -> void:
	battlefield = field
	balance = TdCatalog.balance()
	layout = TdCatalog.map()
	core_max_hp = balance.core_max_hp if balance else 100.0
	core_hp = core_max_hp
	gold = int(balance.starting_gold) if balance else 450
	if layout and layout.start_gold >= 0:
		gold = layout.start_gold
	_march = TdCatalog.wave_for(layout)
	wave_index = 0
	_curves.clear()
	if battlefield and battlefield.has_method("curves"):
		for curve in battlefield.curves():
			_curves.append(curve)
	if not multiplayer.has_multiplayer_peer():
		return
	if not multiplayer.server_disconnected.is_connected(_on_server_lost):
		multiplayer.server_disconnected.connect(_on_server_lost)
	if multiplayer.is_server():
		run_seed = randi() % 1000000000
		if run_seed == 0:
			run_seed = 1
		TdNet.skin_picks[multiplayer.get_unique_id()] = String(TdNet.local_skin())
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
	submit_skin.rpc_id(1, String(TdNet.local_skin()))
	announce_ready.rpc_id(1)


func _physics_process(delta: float) -> void:
	if not peer_connected(self) or not multiplayer.is_server():
		return
	if not spawned:
		_consider_spawn(delta)
		return
	if reward_open:
		_tick_reward(delta)
	elif not paused and not defeated:
		match_time += delta
		if build_note != "" and match_time >= build_note_until:
			build_note = ""
			build_note_peer = 0
		_sim_players(delta)
		_drain_spawns()
		_sim_enemies(delta)
		TdCombat.tick(self, delta)
		_update_phase(delta)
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
	if _march == null:
		_march = TdCatalog.wave_for(layout)
	if _march == null:
		_wave_committed = false
		return
	var lanes := _curves.size()
	if _march.seeded and lanes > 0:
		for job in TdWaveRoll.compose(_march, run_seed, wave_index, lanes):
			var count := int(job["count"])
			for i in count:
				_spawn_queue.append({
					"t": float(job["delay"]) + float(i) * float(job["spacing"]),
					"enemy_id": job["enemy_id"],
					"path": int(job["path"]),
				})
	if _spawn_queue.is_empty():
		for entry in _march.entries:
			if entry == null or int(entry.wave) != wave_index:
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
	_wave_committed = not _spawn_queue.is_empty()
	_wave_spawned = 0
	_wave_released = false
	if wave_index <= 0 or _spawn_queue.is_empty():
		return
	# The corner already reads "WAVE n/total". A second "WAVE n" toast is the same fact.
	if _march.boss_wave >= 0 and wave_index == _march.boss_wave:
		announce_kind = 8
		announce_left = 2.4


func wave_count() -> int:
	return _wave_total(_march)


func _update_phase(delta: float) -> void:
	if reward_open:
		phase = PHASE_REWARD
		return
	var fighting := not _spawn_queue.is_empty() or not enemies.is_empty()
	if not fighting:
		phase = PHASE_PREP
		_maybe_wipe()
		if not defeated:
			_maybe_victory()
		if defeated or reward_open or not _wave_committed:
			prep_left = 0.0
			_in_prep = false
			return
		if not _in_prep:
			_in_prep = true
			prep_left = PREP_WAIT
		prep_left = maxf(prep_left - delta, 0.0)
		if prep_left > 0.0:
			return
		_in_prep = false
		_wave_committed = false
		if wave_index + 1 >= _wave_total(_march):
			if announce_kind != 5:
				announce_kind = 6
				announce_left = 3.2
			_maybe_victory()
			return
		wave_index += 1
		match_time = 0.0
		phase = PHASE_COMBAT
		_arm_wave()
		return
	phase = PHASE_COMBAT
	_in_prep = false
	prep_left = 0.0


func _all_downed() -> bool:
	if players.is_empty():
		return false
	for id in players.keys():
		if float(players[id].get("hp", 1.0)) > 0.0:
			return false
	return true


func _maybe_wipe() -> void:
	if defeated or core_hp <= 0.0 or not _all_downed():
		return
	var chip_frac := balance.wipe_core_fraction if balance else 0.10
	var revive_frac := balance.wipe_revive_hp_fraction if balance else 0.40
	core_hp = maxf(core_hp - core_max_hp * chip_frac, 0.0)
	if core_hp <= 0.0:
		core_hp = 0.0
		defeated = true
		return
	var points := layout.spawn_points if layout else PackedVector2Array()
	for id in players.keys():
		var st: Dictionary = players[id]
		var max_hp := TdRewards.player_max_hp(st)
		st["hp"] = max_hp * revive_frac
		st["input"] = Vector2.ZERO
		var slot := int(st.get("slot", 0))
		if points.size() > 0:
			st["pos"] = _keep_on_screen(points[slot % points.size()])
	wipe_count = (wipe_count + 1) % 256


func _drain_spawns() -> void:
	while not _spawn_queue.is_empty() and float(_spawn_queue[0]["t"]) <= match_time:
		var job: Dictionary = _spawn_queue.pop_front()
		spawn_enemy(job["enemy_id"], int(job["path"]), 0.0, -1.0)
		_wave_spawned += 1
	if _spawn_queue.is_empty() and _wave_spawned > 0 and wave_index >= _wave_total(_march) - 1:
		_wave_released = true


func _sim_players(delta: float) -> void:
	var base_speed := 168.0
	var pebble := TdCatalog.character(&"pebble")
	if pebble:
		base_speed = pebble.speed
	var radius := balance.player_radius if balance else 14.0
	for id in players.keys():
		var st: Dictionary = players[id]
		if float(st.get("hp", 1.0)) <= 0.0:
			st["input"] = Vector2.ZERO
			continue
		var speed := base_speed * run.self_mul(int(id), &"move_speed")
		if float(st.get("ability_t", 0.0)) > 0.0 and String(st.get("weapon", "")) == "disintegrator":
			st["input"] = Vector2.ZERO
		var inp := st["input"] as Vector2
		var pos := st["pos"] as Vector2
		if inp.length_squared() > 0.0001:
			pos = _slide(pos, inp.normalized() * speed * delta, radius)
		st["pos"] = pos


func _slide(pos: Vector2, step: Vector2, radius: float) -> Vector2:
	var nxt := _keep_on_screen(pos + step)
	if not _blocked(nxt, radius):
		return nxt
	var x_only := Vector2(nxt.x, pos.y)
	if not _blocked(x_only, radius):
		return x_only
	var y_only := Vector2(pos.x, nxt.y)
	if not _blocked(y_only, radius):
		return y_only
	return pos


## Feet stay far enough inside the playfield that the body and helmet
## cannot slide under the screen edge or the shop.
func _keep_on_screen(pos: Vector2) -> Vector2:
	var size := layout.world_size if layout else Vector2(1280, 720)
	var screen := Vector2(1280, 720)
	var avail_x := maxf(screen.x - TdShop.PANEL_W, 320.0)
	var zoom_v := minf(avail_x / size.x, screen.y / size.y)
	var shift := TdShop.PANEL_W / (2.0 * zoom_v)
	var cam := size * 0.5 + Vector2(shift, 0.0)
	var half_w := 48.0
	var head := 96.0
	var pad := 8.0
	var left := cam.x + (pad - screen.x * 0.5) / zoom_v + half_w
	var right := cam.x + (screen.x - TdShop.PANEL_W - pad - screen.x * 0.5) / zoom_v - half_w
	var top := cam.y + (pad - screen.y * 0.5) / zoom_v + head
	var bottom := cam.y + (screen.y - pad - screen.y * 0.5) / zoom_v - 12.0
	left = clampf(left, half_w, size.x * 0.45)
	right = clampf(right, size.x * 0.55, size.x - half_w)
	top = clampf(top, 16.0, size.y * 0.45)
	bottom = clampf(bottom, size.y * 0.55, size.y - 12.0)
	return Vector2(clampf(pos.x, left, right), clampf(pos.y, top, bottom))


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
	var gone: Array[int] = []
	for id in enemies.keys():
		var st: Dictionary = enemies[id]
		var path_index := int(st["path"])
		if path_index < 0 or path_index >= _curves.size():
			gone.append(int(id))
			continue
		var length := maxf(_curves[path_index].get_baked_length(), 1.0)
		var mul := 1.0
		if float(st.get("freeze_until", 0.0)) > match_time or float(st.get("stun_until", 0.0)) > match_time:
			mul = 0.0
		elif float(st.get("slow_until", 0.0)) > match_time:
			mul = float(st.get("slow_mul", 1.0))
		var spd := float(st["speed"])
		if float(st.get("burst_until", 0.0)) > match_time:
			spd *= maxf(float(st.get("burst_mul", 1.0)), 1.0)
		if float(st.get("boost_until", 0.0)) > match_time:
			spd *= maxf(float(st.get("boost_mul", 1.0)), 1.0)
		st["progress"] = float(st["progress"]) + spd * mul * delta / length
		var spread := float(st.get("spread", 0.0))
		if absf(spread) > 0.15:
			var rate := 90.0
			if balance:
				rate = balance.child_spread / maxf(balance.child_spread_time, 0.05)
			st["spread"] = move_toward(spread, 0.0, rate * delta)
		if float(st["progress"]) >= 1.0:
			st["progress"] = 1.0
			dead.append(int(id))
	for id in gone:
		enemies.erase(id)
	for id in dead:
		leak_enemy(id)


func spawn_enemy(def_id: StringName, path_index: int, progress: float, speed_override: float, spread: float = 0.0) -> int:
	if not multiplayer.is_server():
		return -1
	var data := TdCatalog.enemy(def_id)
	if data == null or path_index < 0 or path_index >= _curves.size():
		return -1
	var id := _next_enemy
	_next_enemy += 1
	var speed := data.speed if speed_override < 0.0 else speed_override
	var squad_hp := 1.0
	var squad_spd := 1.0
	if balance:
		var heads := maxi(players.size(), 1)
		squad_hp = balance.hp_mul(heads)
		squad_spd = balance.speed_mul(heads)
	speed *= squad_spd
	var hp := data.max_hp * squad_hp
	if data.ability == &"boss" and layout and layout.boss_hp_mul > 0.0:
		hp *= layout.boss_hp_mul
	var shield := data.ability_a if data.ability == &"shield" else 0.0
	shield *= squad_hp
	enemies[id] = {
		"path": path_index,
		"progress": clampf(progress, 0.0, 0.98),
		"def_id": def_id,
		"speed": speed,
		"hp": hp,
		"hp_max": hp,
		"shield_max": shield,
		"spread": spread,
		"slow_mul": 1.0,
		"slow_until": 0.0,
		"burn_dps": 0.0,
		"burn_until": 0.0,
		"shield": shield,
		"shield_delay": 0.0,
		"burst_until": 0.0,
		"burst_cd": data.ability_c * 0.45 if data.ability == &"burst" else 0.0,
		"burst_mul": data.ability_a if data.ability == &"burst" else 1.0,
		"boost_until": 0.0,
		"boost_mul": 1.0,
		"phase": 0,
		"pulse_cd": 2.6 if data.ability == &"boss" else 0.0,
	}
	# The entrance banner waits until the crown is under the HUD. See TdElites.
	return id


func note_damage(bucket: String, amount: float) -> void:
	if amount <= 0.0 or bucket == "":
		return
	damage_by[bucket] = float(damage_by.get(bucket, 0.0)) + amount


func enemy_hp_cap(st: Dictionary) -> float:
	if st.has("hp_max"):
		return maxf(float(st["hp_max"]), 1.0)
	var data := TdCatalog.enemy(st.get("def_id", &""))
	var base := data.max_hp if data else 1.0
	var squad := 1.0
	if balance:
		squad = balance.hp_mul(maxi(players.size(), 1))
	return maxf(base * squad, 1.0)


func lane_curves() -> Array[Curve2D]:
	return _curves


## World y a crown must clear so the whole sprite sits under the top HUD bar.
func hud_floor_y() -> float:
	var screen := get_viewport().get_visible_rect().size
	if screen.y < 32.0:
		screen = Vector2(1280, 720)
	var world := layout.world_size if layout else Vector2(1280, 720)
	return TdRules.hud_floor_y(world, screen)


func enemy_world_pos(id: int) -> Vector2:
	if not enemies.has(id):
		return Vector2.ZERO
	var st: Dictionary = enemies[id]
	var pinned: Variant = st.get("pin", null)
	if pinned is Vector2:
		return pinned
	var path_index := int(st["path"])
	var base := sample(path_index, float(st["progress"]))
	var dir := heading(path_index, float(st["progress"]))
	var side := Vector2(-dir.y, dir.x)
	return base + side * float(st.get("spread", 0.0))


func clear_field() -> void:
	if not multiplayer.is_server():
		return
	_spawn_queue.clear()
	enemies.clear()
	bolts.clear()
	impacts.clear()
	fx.clear()
	zones.clear()
	_wave_committed = false
	_in_prep = false
	prep_left = 0.0
	lock_left = 0.0
	telegraph_left = 0.0
	announce_left = 0.0
	announce_kind = 0
	TdElites.drop()
	_wave_spawned = 0
	_wave_released = false


func kill_enemy(id: int, killer: int = 0) -> void:
	if not enemies.has(id):
		return
	var st: Dictionary = enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	var at := enemy_world_pos(id)
	enemies.erase(id)
	if data and data.ability == &"boss":
		TdElites.on_boss_down(self)
	var splitting := false
	if data:
		var bounty := float(data.gold)
		if balance:
			bounty *= balance.gold_mul(maxi(players.size(), 1))
		gold += int(round(bounty))
		if killer > 0 and players.has(killer):
			var gain := balance.scrap_per_kill if balance else 2
			var scrap_mul := float(st.get("scrap_mul", 1.0))
			if scrap_mul > 1.0:
				gain = int(round(float(gain) * scrap_mul))
			players[killer]["scrap"] = int(players[killer].get("scrap", 0)) + gain
			TdFight.scrap_extra(self, killer, at, gain, data)
		else:
			TdFight.scrap_extra(self, 0, at, balance.scrap_per_kill if balance else 2, data)
		var blocked := bool(st.get("no_split", false)) or TdFight.in_fissure(self, st)
		splitting = not blocked and data.child_count > 0 and data.child_id != &""
		if splitting:
			var gap := balance.child_spread if balance else 48.0
			var n := data.child_count
			var child_speed := -1.0
			if bool(st.get("split_slow", false)):
				var child := TdCatalog.enemy(data.child_id)
				child_speed = (child.speed if child else 70.0) * 0.55
			for i in n:
				# Elite splits and boss minions stay on the curve. Juice
				# children still step sideways, then walk back onto the lane.
				var born := -1
				if data.ability == &"split":
					var along := maxf(float(st["progress"]) - float(i) * 0.04, 0.0)
					born = spawn_enemy(data.child_id, int(st["path"]), along, child_speed, 0.0)
				else:
					var offset := (float(i) - (float(n) - 1.0) * 0.5) * gap
					born = spawn_enemy(data.child_id, int(st["path"]), float(st["progress"]), child_speed, offset)
				if bool(st.get("cinder", false)) and born >= 0:
					TdFight.burn(self, born, 12.0, 1.6, {"cinder": true}, false)
	# One pop for this bubble, split or final. speed is the bubble id so each
	# peer can play it once. tx is the catalog index (the position is x/y).
	impacts.append({
		"kind": TdCombat.FX_POP,
		"x": at.x,
		"y": at.y,
		"tx": float(TdCatalog.enemy_index(data.id) if data else 0),
		"ty": at.y,
		"age": 0.0,
		"life": 0.7,
		"speed": float(id),
		"scale": TdAudio.pop_scale(data),
	})


func leak_enemy(id: int) -> void:
	if not enemies.has(id):
		return
	var st: Dictionary = enemies[id]
	var data := TdCatalog.enemy(st["def_id"])
	enemies.erase(id)
	if defeated:
		return
	var dmg := data.core_damage if data else 8.0
	core_hp = maxf(core_hp - dmg, 0.0)
	if core_hp <= 0.0:
		core_hp = 0.0
		defeated = true


func player_pos(peer_id: int) -> Vector2:
	if not players.has(peer_id):
		return Vector2.ZERO
	return players[peer_id]["pos"]


func set_input(peer_id: int, dir: Vector2) -> void:
	if not players.has(peer_id):
		return
	players[peer_id]["input"] = dir.limit_length(1.0)


func local_set_pause(want: bool) -> void:
	if reward_open:
		return
	if not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.is_server():
		_apply_pause(want, multiplayer.get_unique_id())
	else:
		request_pause.rpc_id(1, want)


func _refresh_skins() -> void:
	if not multiplayer.is_server():
		return
	for id in players.keys():
		players[id]["skin"] = String(TdNet.skin_for(int(id)))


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
	_refresh_skins()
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
		buf.put_float(float(players[id].get("hp", 1.0)))
		buf.put_u16(mini(int(players[id].get("scrap", 0)), 65535))
		buf.put_u8(TdProgress.weapon_index(String(players[id].get("weapon", "zapper"))))
		var wp := TdProgress.paths_of(players[id])
		buf.put_u8(int(wp[0]))
		buf.put_u8(int(wp[1]))
		buf.put_u8(int(wp[2]))
		buf.put_float(float(players[id].get("ability_cd", 0.0)))
		buf.put_float(float(players[id].get("ability_t", 0.0)))
		var aim: Vector2 = players[id].get("aim", Vector2.RIGHT)
		buf.put_float(aim.x)
		buf.put_float(aim.y)
		buf.put_u8(mini(int(players[id].get("shield", 0)), 1))
		buf.put_u8(SkinCatalog.index_of(StringName(String(players[id].get("skin", "pebble")))))
	buf.put_u16(enemies.size())
	var eids: Array = enemies.keys()
	eids.sort()
	for id in eids:
		var st: Dictionary = enemies[id]
		buf.put_u32(int(id))
		buf.put_u8(int(st["path"]))
		buf.put_float(float(st["progress"]))
		buf.put_u8(TdCatalog.enemy_index(st["def_id"]))
		buf.put_float(float(st.get("hp", 1.0)))
		buf.put_float(float(st.get("spread", 0.0)))
		var flags := 0
		if float(st.get("slow_until", 0.0)) > match_time:
			flags |= 1
		if float(st.get("burn_until", 0.0)) > match_time:
			flags |= 2
		if float(st.get("freeze_until", 0.0)) > match_time:
			flags |= 4
		if float(st.get("stun_until", 0.0)) > match_time:
			flags |= 8
		buf.put_u8(flags)
		buf.put_float(float(st.get("shield", 0.0)))
		var tags := 0
		if float(st.get("burst_until", 0.0)) > match_time:
			tags |= 1
		if float(st.get("boost_until", 0.0)) > match_time:
			tags |= 2
		tags |= (int(st.get("phase", 0)) & 3) << 2
		buf.put_u8(tags)
	buf.put_32(gold)
	buf.put_u8(phase)
	buf.put_u8(wipe_count)
	buf.put_u16(towers.size())
	var tids: Array = towers.keys()
	tids.sort()
	for id in tids:
		var tower: Dictionary = towers[id]
		buf.put_u32(int(id))
		buf.put_u8(TdCatalog.tower_index(tower["def_id"]))
		var tpos: Vector2 = tower["pos"]
		buf.put_float(tpos.x)
		buf.put_float(tpos.y)
		buf.put_u8(int(tower["priority"]))
		buf.put_u8(int(tower.get("rank", 0)))
		buf.put_u16(mini(int(tower["invested"]), 65535))
		buf.put_float(float(tower["radius"]))
		var tp := TdProgress.paths_of(tower)
		buf.put_u8(int(tp[0]))
		buf.put_u8(int(tp[1]))
		buf.put_u8(int(tp[2]))
		buf.put_u8(mini(int(tower.get("level", 1)), 30))
		buf.put_u8(int(tower.get("evo", -1)) + 1)
		buf.put_u16(mini(int(tower.get("xp", 0.0)), 65535))
	buf.put_u8(mini(fx.size(), TdCombat.FX_CAP))
	var fx_n := 0
	for item in fx:
		if fx_n >= TdCombat.FX_CAP:
			break
		fx_n += 1
		buf.put_u8(int(item["kind"]))
		buf.put_float(float(item["x"]))
		buf.put_float(float(item["y"]))
		buf.put_float(float(item["tx"]))
		buf.put_float(float(item["ty"]))
		buf.put_float(float(item.get("age", 0.0)))
		buf.put_float(float(item.get("life", 0.2)))
		buf.put_float(float(item.get("speed", 0.0)))
		buf.put_float(float(item.get("scale", 1.0)))
	buf.put_u8(mini(zones.size(), 8))
	var zn := 0
	for zone in zones:
		if zn >= 8:
			break
		zn += 1
		buf.put_u8(int(zone.get("kind", 0)))
		buf.put_float(float(zone.get("x", 0.0)))
		buf.put_float(float(zone.get("y", 0.0)))
		buf.put_float(float(zone.get("r", 24.0)))
		buf.put_float(maxf(float(zone.get("until", 0.0)) - match_time, 0.0))
	buf.put_u16(mini(team_xp, 65535))
	buf.put_u8(mini(wave_index, 255))
	var blob := var_to_bytes(_reward_packet())
	buf.put_u32(blob.size())
	buf.put_data(blob)
	buf.put_u32(maxi(run_seed, 0))
	buf.put_float(prep_left)
	buf.put_float(lock_left)
	buf.put_float(telegraph_left)
	buf.put_float(announce_left)
	buf.put_u8(mini(announce_kind, 255))
	_pack_trailer(buf)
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
		var php := buf.get_float()
		var scrap := int(buf.get_u16())
		var weapon := TdProgress.weapon_by_index(int(buf.get_u8()))
		var w0 := int(buf.get_u8())
		var w1 := int(buf.get_u8())
		var w2 := int(buf.get_u8())
		var ability_cd := buf.get_float()
		var ability_t := buf.get_float()
		var aim := Vector2(buf.get_float(), buf.get_float())
		var shield := int(buf.get_u8())
		var skin_i := int(buf.get_u8())
		var skin_name := "pebble"
		var skin_data := SkinCatalog.by_index(skin_i)
		if skin_data:
			skin_name = String(skin_data.id)
		if players.has(id):
			players[id]["pos"] = pos
			players[id]["hp"] = php
			players[id]["scrap"] = scrap
			players[id]["weapon"] = StringName(weapon)
			players[id]["wpath"] = [w0, w1, w2]
			players[id]["paths"] = [w0, w1, w2]
			players[id]["ability_cd"] = ability_cd
			players[id]["ability_t"] = ability_t
			players[id]["aim"] = aim
			players[id]["shield"] = shield
			players[id]["skin"] = skin_name
	var ecount := buf.get_u16()
	var next: Dictionary = {}
	for _i in ecount:
		var id := int(buf.get_u32())
		var path_index := int(buf.get_u8())
		var progress := buf.get_float()
		var def_index := int(buf.get_u8())
		var def := TdCatalog.enemy_by_index(def_index)
		var hp := buf.get_float()
		var spread := buf.get_float()
		var flags := int(buf.get_u8())
		var shield := buf.get_float()
		var tags := int(buf.get_u8())
		next[id] = {
			"path": path_index,
			"progress": progress,
			"def_id": def.id if def else &"farmer",
			"speed": 0.0,
			"hp": hp,
			"spread": spread,
			"slowed": (flags & 1) != 0,
			"burning": (flags & 2) != 0,
			"frozen": (flags & 4) != 0,
			"stunned": (flags & 8) != 0,
			"shield": shield,
			"bursting": (tags & 1) != 0,
			"boosted": (tags & 2) != 0,
			"phase": (tags >> 2) & 3,
		}
	enemies = next
	if buf.get_available_bytes() < 4:
		return
	gold = int(buf.get_32())
	phase = int(buf.get_u8())
	wipe_count = int(buf.get_u8())
	var tcount := buf.get_u16()
	var next_towers: Dictionary = {}
	for _t in tcount:
		var tid := int(buf.get_u32())
		var def_i := int(buf.get_u8())
		var tpos := Vector2(buf.get_float(), buf.get_float())
		var priority := int(buf.get_u8())
		var rank := int(buf.get_u8())
		var invested := int(buf.get_u16())
		var radius := buf.get_float()
		var p0 := int(buf.get_u8())
		var p1 := int(buf.get_u8())
		var p2 := int(buf.get_u8())
		var level := int(buf.get_u8())
		var evo := int(buf.get_u8()) - 1
		var txp := int(buf.get_u16())
		var data := TdCatalog.tower_by_index(def_i)
		next_towers[tid] = {
			"pos": tpos,
			"def_id": data.id if data else &"machine_gun",
			"priority": priority,
			"rank": rank,
			"paths": [p0, p1, p2],
			"level": maxi(level, 1),
			"evo": evo,
			"xp": float(txp),
			"invested": invested,
			"radius": radius,
			"cd": 0.0,
			"focus": 0,
		}
	towers = next_towers
	if buf.get_available_bytes() < 1:
		return
	var fx_n := int(buf.get_u8())
	var next_fx: Array = []
	for _f in fx_n:
		next_fx.append({
			"kind": int(buf.get_u8()),
			"x": buf.get_float(),
			"y": buf.get_float(),
			"tx": buf.get_float(),
			"ty": buf.get_float(),
			"age": buf.get_float(),
			"life": buf.get_float(),
			"speed": buf.get_float(),
			"scale": buf.get_float(),
		})
	fx = next_fx
	if buf.get_available_bytes() < 1:
		return
	var zcount := int(buf.get_u8())
	var next_zones: Array[Dictionary] = []
	for _z in zcount:
		var kind := int(buf.get_u8())
		var zx := buf.get_float()
		var zy := buf.get_float()
		var zr := buf.get_float()
		var life := buf.get_float()
		next_zones.append({
			"kind": kind,
			"x": zx,
			"y": zy,
			"r": zr,
			"until": match_time + life,
			"path": -1,
			"p": 0.0,
			"half": 0.0,
			"dps": 0.0,
			"slow": 1.0,
			"tower": 0,
		})
	zones = next_zones
	if buf.get_available_bytes() >= 2:
		team_xp = int(buf.get_u16())
	if buf.get_available_bytes() >= 1:
		wave_index = int(buf.get_u8())
	if buf.get_available_bytes() >= 4:
		var blob_n := int(buf.get_u32())
		if blob_n > 0:
			if buf.get_available_bytes() < blob_n:
				return
			var got: Array = buf.get_data(blob_n)
			if int(got[0]) == OK:
				var pkt: Variant = bytes_to_var(got[1])
				if pkt is Dictionary:
					_apply_reward_packet(pkt)
	if buf.get_available_bytes() >= 4:
		run_seed = int(buf.get_u32())
	if buf.get_available_bytes() >= 16:
		prep_left = buf.get_float()
		lock_left = buf.get_float()
		telegraph_left = buf.get_float()
		announce_left = buf.get_float()
	if buf.get_available_bytes() >= 1:
		announce_kind = int(buf.get_u8())
	_unpack_trailer(buf)


@rpc("any_peer", "reliable")
func submit_skin(id: String) -> void:
	if not multiplayer.is_server():
		return
	TdNet.note_skin(multiplayer.get_remote_sender_id(), id)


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
		var pos := _keep_on_screen(points[i % maxi(points.size(), 1)] if points.size() else Vector2(200, 200))
		var max_hp: float = pebble.max_hp if pebble else 5.0
		max_hp += run.self_add(id, &"max_hp")
		var scrap: int = int(balance.starting_scrap) if balance else 0
		if layout and layout.start_scrap >= 0:
			scrap = layout.start_scrap
		var weapon := TdNet.weapon_for(id)
		players[id] = {
			"pos": pos,
			"input": Vector2.ZERO,
			"char_id": char_id,
			"slot": i,
			"shot_cd": 0.2,
			"hp": max_hp,
			"hp_bonus": run.self_add(id, &"max_hp"),
			"scrap": scrap,
			"weapon": weapon,
			"wpath": [0, 0, 0],
			"paths": [0, 0, 0],
			"ability_cd": 0.0,
			"ability_t": 0.0,
			"aim": Vector2.RIGHT,
			"face": 1.0,
			"shots": 0,
			"shield": 0,
			"shield_cd": 0.0,
			"skin": String(TdNet.skin_for(id)),
			"plevel": 1,
			"pxp": 0.0,
			"draft_gap": 0,
			"draft_toward": 0,
			"drafts_done": 0,
			"draft_queue": [],
			"free_tiers": 0,
			"cap_bonus": 0,
			"licenses": _starter_licenses(),
			"perks": {"frost_slow": 0.0, "range": {}, "damage": {}, "rate": {}},
		}
		if multiplayer.is_server():
			players[id]["draft_gap"] = _roll_gap(id)
	spawned = true
	apply_run_stats(true)


@rpc("any_peer", "unreliable")
func submit_input(x: float, y: float) -> void:
	if not multiplayer.is_server():
		return
	set_input(multiplayer.get_remote_sender_id(), Vector2(x, y))


@rpc("any_peer", "reliable")
func request_pause(want: bool) -> void:
	if not multiplayer.is_server() or reward_open:
		return
	_apply_pause(want, multiplayer.get_remote_sender_id())


@rpc("authority", "reliable")
func sync_pause(want: bool, by_peer: int) -> void:
	if multiplayer.is_server():
		return
	paused = want
	paused_by = by_peer if want else 0


func ask_build(def_id: StringName, at: Vector2) -> void:
	if not peer_connected(self):
		return
	var idx := TdCatalog.tower_index(def_id)
	if multiplayer.is_server():
		_accept_build(idx, at, multiplayer.get_unique_id())
	else:
		request_build.rpc_id(1, idx, at.x, at.y)


func ask_sell(tower_id: int) -> void:
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_sell(tower_id)
	else:
		request_sell.rpc_id(1, tower_id)


func ask_upgrade(tower_id: int, path_index: int = 0) -> void:
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_upgrade(tower_id, path_index)
	else:
		request_upgrade.rpc_id(1, tower_id, path_index)


func ask_evolve(tower_id: int, which: int) -> void:
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_evolve(tower_id, which)
	else:
		request_evolve.rpc_id(1, tower_id, which)


func ask_draft_pick(index: int) -> void:
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_draft(multiplayer.get_unique_id(), index)
	else:
		request_draft.rpc_id(1, index)


func ask_free_upgrade(tower_id: int, path_index: int) -> void:
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_free_upgrade(multiplayer.get_unique_id(), tower_id, path_index)
	else:
		request_free_upgrade.rpc_id(1, tower_id, path_index)


func ask_weapon_upgrade(path_index: int) -> void:
	if not peer_connected(self):
		return
	var who := multiplayer.get_unique_id()
	if multiplayer.is_server():
		_accept_weapon(who, path_index)
	else:
		request_weapon.rpc_id(1, path_index)


func ask_ability() -> void:
	if not peer_connected(self):
		return
	var who := multiplayer.get_unique_id()
	if multiplayer.is_server():
		TdFight.try_cast(self, who)
	else:
		request_ability.rpc_id(1)


func ask_spawn_boss() -> void:
	if reward_open:
		return
	if layout == null or not layout.wave_skip:
		return
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_spawn_debug_boss()
	else:
		request_boss.rpc_id(1)


func _spawn_debug_boss() -> void:
	if _march == null:
		_march = TdCatalog.wave_for(layout)
	var boss_id: StringName = _march.boss_id if _march else &""
	if boss_id == &"":
		boss_id = &"king_cluster"
	clear_field()
	if _march.boss_wave >= 0:
		wave_index = _march.boss_wave
	# Same lane the real boss wave uses. Progress is the spot on that lane
	# where his crown clears the top bar and his body is not standing on a prop.
	var lane := mini(1, maxi(_curves.size() - 1, 0))
	spawn_enemy(boss_id, lane, _boss_walk_progress(boss_id, lane), -1.0)


func _boss_walk_progress(boss_id: StringName, lane: int) -> float:
	var data := TdCatalog.enemy(boss_id)
	var best := 0.55
	var best_score := 100000.0
	var progress := 0.30
	while progress <= 0.78:
		var at := sample(lane, progress)
		var score := absf(progress - 0.55) * 30.0
		var top := at.y - 200.0
		if data:
			top = TdEnemyView.crown_world_y(data, at.y)
		if top < hud_floor_y() + 28.0:
			score += 900.0
		if _boss_covers_prop(data, at):
			score += 700.0
		var core_d := at.distance_to(layout.core_position) if layout else 200.0
		if core_d < 110.0:
			score += 500.0
		score += absf(core_d - 180.0) * 0.35
		if score < best_score:
			best_score = score
			best = progress
		progress += 0.04
	return best


func _boss_covers_prop(data: TdEnemyDef, feet: Vector2) -> bool:
	if layout == null:
		return false
	var rise := 200.0
	var half_w := 90.0
	if data:
		rise = TdEnemyView.sprite_rise(data)
		half_w = data.canvas.x * data.art_scale * 0.42
	var body := Rect2(feet.x - half_w, feet.y - rise, half_w * 2.0, rise * 0.92)
	for prop in layout.props:
		if prop == null or prop.texture_path == "":
			continue
		if not ResourceLoader.exists(prop.texture_path):
			continue
		var tex := load(prop.texture_path) as Texture2D
		if tex == null:
			continue
		var size := Vector2(tex.get_width(), tex.get_height()) * prop.sprite_scale
		var rect := Rect2(prop.position - size * 0.5, size)
		if body.intersects(rect, true):
			return true
	return false


func ask_next_wave() -> void:
	if reward_open:
		return
	if layout == null or not layout.wave_skip:
		return
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_advance_wave()
	else:
		request_next_wave.rpc_id(1)


func _advance_wave() -> void:
	if reward_open:
		return
	if _march == null:
		_march = TdCatalog.wave_for(layout)
	var count := _wave_total(_march)
	wave_index = (wave_index + 1) % maxi(count, 1)
	clear_field()
	match_time = 0.0
	phase = PHASE_COMBAT
	_arm_wave()


func _wave_total(march: TdWaveDef) -> int:
	if march != null and march.wave_count > 0:
		return march.wave_count
	if march == null or march.entries.is_empty():
		return 1
	var top := 0
	for entry in march.entries:
		if entry:
			top = maxi(top, int(entry.wave))
	return top + 1


func ask_priority(tower_id: int, priority: int) -> void:
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_priority(tower_id, priority)
	else:
		request_priority.rpc_id(1, tower_id, priority)


func _accept_build(def_index: int, at: Vector2, owner: int = -1) -> void:
	if paused or defeated or reward_open:
		return
	if owner < 0:
		owner = multiplayer.get_unique_id()
	var data := TdCatalog.tower_by_index(def_index)
	if data == null or gold < data.cost:
		return
	var block := place_block(owner, String(data.id))
	if block != "":
		_set_build_note(owner, block)
		return
	if TdRules.placement_error(layout, _curves, towers, at, data.footprint) != "":
		return
	gold -= data.cost
	var id := _next_tower
	_next_tower += 1
	towers[id] = {
		"pos": at,
		"def_id": data.id,
		"owner": owner,
		"priority": TdRules.PRIORITY_FIRST,
		"rank": 0,
		"paths": [0, 0, 0],
		"level": 1,
		"xp": 0.0,
		"xp_earned": 0.0,
		"evo": -1,
		"focus": 0,
		"invested": data.cost,
		"radius": data.footprint,
		"cd": 0.25,
		"shots": 0,
		"special": 0.4,
	}
	if build_note_peer == owner:
		build_note = ""
		build_note_peer = 0


func _accept_sell(tower_id: int) -> void:
	if paused or defeated or reward_open or not towers.has(tower_id):
		return
	var sold: Dictionary = towers[tower_id]
	gold += TdRules.sell_refund(int(sold["invested"]))
	var frac := balance.sell_xp_refund if balance else 0.5
	team_xp += int(floor(float(sold.get("xp_earned", 0.0)) * frac))
	towers.erase(tower_id)


func _accept_upgrade(tower_id: int, path_index: int = 0) -> void:
	if paused or defeated or reward_open or not towers.has(tower_id):
		return
	var tower: Dictionary = towers[tower_id]
	var data := TdCatalog.tower(tower["def_id"])
	if data == null:
		return
	var tiers := TdProgress.paths_of(tower)
	if TdProgress.can_buy(tiers, path_index) != "":
		return
	var cost := TdRules.upgrade_cost(data, int(tiers[path_index]))
	if gold < cost:
		return
	gold -= cost
	tiers[path_index] = int(tiers[path_index]) + 1
	tower["paths"] = tiers
	tower["focus"] = path_index
	tower["rank"] = int(tiers[0]) + int(tiers[1]) + int(tiers[2])
	tower["invested"] = int(tower["invested"]) + cost


func _accept_priority(tower_id: int, priority: int) -> void:
	if not towers.has(tower_id):
		return
	towers[tower_id]["priority"] = clampi(priority, 0, TdRules.PRIORITY_NAMES.size() - 1)


@rpc("any_peer", "reliable")
func request_build(def_index: int, x: float, y: float) -> void:
	if not multiplayer.is_server():
		return
	_accept_build(def_index, Vector2(x, y), multiplayer.get_remote_sender_id())


@rpc("any_peer", "reliable")
func request_sell(tower_id: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_sell(tower_id)


@rpc("any_peer", "reliable")
func request_upgrade(tower_id: int, path_index: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_upgrade(tower_id, path_index)


@rpc("any_peer", "reliable")
func request_evolve(tower_id: int, which: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_evolve(tower_id, which)


@rpc("any_peer", "reliable")
func request_draft(index: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_draft(multiplayer.get_remote_sender_id(), index)


@rpc("any_peer", "reliable")
func request_free_upgrade(tower_id: int, path_index: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_free_upgrade(multiplayer.get_remote_sender_id(), tower_id, path_index)


@rpc("any_peer", "reliable")
func request_weapon(path_index: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_weapon(multiplayer.get_remote_sender_id(), path_index)


@rpc("any_peer", "reliable")
func request_boss() -> void:
	if not multiplayer.is_server():
		return
	if reward_open or layout == null or not layout.wave_skip:
		return
	_spawn_debug_boss()


@rpc("any_peer", "reliable")
func request_next_wave() -> void:
	if not multiplayer.is_server():
		return
	if layout == null or not layout.wave_skip:
		return
	_advance_wave()


@rpc("any_peer", "reliable")
func request_ability() -> void:
	if not multiplayer.is_server():
		return
	TdFight.try_cast(self, multiplayer.get_remote_sender_id())


func _accept_evolve(tower_id: int, which: int) -> void:
	if paused or defeated or reward_open or not towers.has(tower_id):
		return
	var tower: Dictionary = towers[tower_id]
	if int(tower.get("evo", -1)) >= 0:
		return
	var data := TdCatalog.tower(tower["def_id"])
	if data == null:
		return
	var spec := TdProgress.evo_spec(String(data.id), which)
	if spec.is_empty():
		return
	var tiers := TdProgress.paths_of(tower)
	if not TdProgress.evo_ready(String(data.id), tiers, int(tower.get("level", 1)), which):
		return
	var cost := TdProgress.evo_gold_cost(spec)
	if gold < cost:
		return
	gold -= cost
	tower["evo"] = which
	tower["invested"] = int(tower["invested"]) + cost
	tower["special"] = 0.2


func _accept_weapon(peer: int, path_index: int) -> void:
	if paused or defeated or reward_open or not players.has(peer):
		return
	var st: Dictionary = players[peer]
	if float(st.get("hp", 1.0)) <= 0.0:
		return
	var tiers := TdProgress.paths_of(st)
	if TdProgress.can_buy(tiers, path_index) != "":
		return
	var cost := TdProgress.scrap_cost(int(tiers[path_index]))
	if int(st.get("scrap", 0)) < cost:
		return
	st["scrap"] = int(st["scrap"]) - cost
	tiers[path_index] = int(tiers[path_index]) + 1
	st["wpath"] = tiers
	st["paths"] = tiers


func towers_owned(peer: int) -> int:
	var n := 0
	for id in towers.keys():
		if int(towers[id].get("owner", 0)) == peer:
			n += 1
	return n


func tower_cap(peer: int) -> int:
	var base := 3
	if balance:
		base = maxi(int(balance.max_towers_per_player), 0)
	var bonus := 0
	if players.has(peer):
		bonus = maxi(int(players[peer].get("cap_bonus", 0)), 0)
	return base + bonus


func place_block(peer: int, def_id: String) -> String:
	if _placement_relaxed():
		return ""
	if not licensed(peer, def_id):
		var data := TdCatalog.tower(StringName(def_id))
		var name := data.display_name if data else def_id
		return "%s is locked until a draft unlocks it." % name
	var owned := towers_owned(peer)
	var cap := tower_cap(peer)
	if owned >= cap:
		return "Tower cap reached (%d/%d)." % [owned, cap]
	return ""


func licensed(peer: int, def_id: String) -> bool:
	if _placement_relaxed():
		return true
	if not players.has(peer):
		return false
	var rows: Variant = players[peer].get("licenses", [])
	if rows is PackedStringArray:
		return (rows as PackedStringArray).has(def_id)
	if rows is Array:
		return (rows as Array).has(def_id)
	return false


func perk_amount(peer: int, stat: String, tower_id: String = "") -> float:
	if not players.has(peer):
		return 0.0
	var perks: Variant = players[peer].get("perks", {})
	if perks is not Dictionary:
		return 0.0
	if stat == "frost_slow":
		return maxf(float(perks.get("frost_slow", 0.0)), 0.0)
	var table: Variant = perks.get(stat, {})
	if table is Dictionary:
		return maxf(float(table.get(tower_id, 0.0)), 0.0)
	return 0.0


func note_owner_xp(tower_id: int, source: String, magnitude: float) -> void:
	if magnitude <= 0.0 or not towers.has(tower_id) or not multiplayer.is_server():
		return
	var owner := int(towers[tower_id].get("owner", 0))
	if owner <= 0 or not players.has(owner):
		return
	var gain := 0.0
	if balance:
		match source:
			"kill":
				gain = balance.player_xp_per_kill * magnitude
			"slow":
				gain = balance.player_xp_per_slow * magnitude
			_:
				gain = balance.player_xp_per_damage * magnitude
	else:
		gain = magnitude
	grant_player_xp(owner, gain)


func grant_player_xp(peer: int, amount: float) -> void:
	if amount <= 0.0 or not players.has(peer) or not multiplayer.is_server():
		return
	var st: Dictionary = players[peer]
	st["pxp"] = float(st.get("pxp", 0.0)) + amount
	var level := int(st.get("plevel", 1))
	var guard := 0
	while level < 30 and float(st["pxp"]) >= float(TdProgress.player_xp_to_next(level)) and guard < 12:
		st["pxp"] = float(st["pxp"]) - float(TdProgress.player_xp_to_next(level))
		level += 1
		st["draft_toward"] = int(st.get("draft_toward", 0)) + 1
		guard += 1
		var gap := int(st.get("draft_gap", 0))
		if gap < 2:
			gap = _roll_gap(peer)
			st["draft_gap"] = gap
		if int(st["draft_toward"]) >= gap:
			_queue_draft(peer)
	st["plevel"] = level


func _queue_draft(peer: int) -> void:
	if not players.has(peer):
		return
	var st: Dictionary = players[peer]
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(run_seed) + peer * 9973 + int(st.get("drafts_done", 0)) * 17 + 3
	if rng.seed == 0:
		rng.seed = 1
	var offer := TdDraft.make_offer(rng, {
		"licenses": st.get("licenses", []),
		"towers": _owned_tower_rows(peer),
	})
	var queue: Array = st.get("draft_queue", [])
	queue.append(offer)
	while queue.size() > 3:
		queue.pop_front()
	st["draft_queue"] = queue
	st["draft_toward"] = 0
	st["drafts_done"] = int(st.get("drafts_done", 0)) + 1
	st["draft_gap"] = _roll_gap(peer)


func _owned_tower_rows(peer: int) -> Array:
	var rows: Array = []
	for id in towers.keys():
		var tower: Dictionary = towers[id]
		if int(tower.get("owner", 0)) != peer:
			continue
		rows.append({
			"def_id": String(tower.get("def_id", "")),
			"paths": TdProgress.paths_of(tower),
		})
	return rows


func _accept_draft(peer: int, index: int) -> void:
	if not players.has(peer) or not multiplayer.is_server():
		return
	var st: Dictionary = players[peer]
	var queue: Array = st.get("draft_queue", [])
	if queue.is_empty():
		return
	var offer: Variant = queue[0]
	if offer is not Array:
		queue.pop_front()
		st["draft_queue"] = queue
		return
	var cards: Array = offer
	if index < 0 or index >= cards.size():
		return
	var card: Variant = cards[index]
	if card is Dictionary:
		_apply_card(peer, card)
	queue.pop_front()
	st["draft_queue"] = queue


func _apply_card(peer: int, card: Dictionary) -> void:
	var st: Dictionary = players[peer]
	var kind := String(card.get("kind", ""))
	var id := String(card.get("id", ""))
	if kind == TdDraft.PLACE and id == "unlock":
		var lic: Array = st.get("licenses", [])
		var tower_id := String(card.get("tower", ""))
		if tower_id != "" and not lic.has(tower_id):
			lic.append(tower_id)
		st["licenses"] = lic
		return
	if kind == TdDraft.PLACE:
		st["cap_bonus"] = int(st.get("cap_bonus", 0)) + 1
		return
	if kind == TdDraft.UPGRADE:
		st["free_tiers"] = int(st.get("free_tiers", 0)) + 1
		return
	if kind != TdDraft.PERK:
		return
	var perks: Dictionary = st.get("perks", {})
	var amount := float(card.get("amount", 0.0))
	if id == "frost_slow":
		perks["frost_slow"] = float(perks.get("frost_slow", 0.0)) + amount
	else:
		var table: Variant = perks.get(id, {})
		if table is not Dictionary:
			table = {}
		var key := String(card.get("tower", ""))
		table[key] = float(table.get(key, 0.0)) + amount
		perks[id] = table
	st["perks"] = perks


func _accept_free_upgrade(peer: int, tower_id: int, path_index: int) -> void:
	if paused or defeated or reward_open or not players.has(peer) or not towers.has(tower_id):
		return
	var st: Dictionary = players[peer]
	if int(st.get("free_tiers", 0)) <= 0:
		return
	var tower: Dictionary = towers[tower_id]
	if int(tower.get("owner", 0)) != peer:
		return
	var tiers := TdProgress.paths_of(tower)
	if TdProgress.can_buy(tiers, path_index) != "":
		return
	tiers[path_index] = int(tiers[path_index]) + 1
	tower["paths"] = tiers
	tower["focus"] = path_index
	tower["rank"] = int(tiers[0]) + int(tiers[1]) + int(tiers[2])
	st["free_tiers"] = int(st["free_tiers"]) - 1


func _roll_gap(peer: int) -> int:
	var rng := RandomNumberGenerator.new()
	var n := 0
	if players.has(peer):
		n = int(players[peer].get("drafts_done", 0))
	rng.seed = absi(run_seed) + peer * 9973 + n * 131 + 17
	if rng.seed == 0:
		rng.seed = 1
	return TdDraft.roll_gap(rng)


func _starter_licenses() -> Array:
	var out: Array = []
	var raw := PackedStringArray()
	if balance:
		raw = balance.starter_towers
	if raw.is_empty():
		raw = TdProgress.tower_ids()
	for id in raw:
		var name := String(id)
		if TdProgress.has_tower(name) and not out.has(name):
			out.append(name)
	return out


func _placement_relaxed() -> bool:
	if TdNet == null:
		return false
	return TdNet.lane_demo or TdNet.showcase_dir != "" or TdNet.gallery_dir != "" or TdNet.juice_capture != "" or TdNet.sort_probe != ""


func _set_build_note(peer: int, text: String) -> void:
	build_note = text
	build_note_peer = peer
	build_note_until = match_time + 2.6


func _pack_trailer(buf: StreamPeerBuffer) -> void:
	buf.put_u8(1)
	var tids: Array = towers.keys()
	tids.sort()
	buf.put_u16(tids.size())
	for id in tids:
		buf.put_u32(int(id))
		buf.put_64(int(towers[id].get("owner", 0)))
	var blob := var_to_bytes(_player_meta())
	buf.put_u32(blob.size())
	buf.put_data(blob)
	buf.put_64(build_note_peer)
	var raw := build_note.to_utf8_buffer()
	if raw.size() > 180:
		raw = raw.slice(0, 180)
	buf.put_u16(raw.size())
	if raw.size() > 0:
		buf.put_data(raw)


func _player_meta() -> Dictionary:
	var meta := {}
	var ids: Array = players.keys()
	ids.sort()
	for id in ids:
		var st: Dictionary = players[id]
		meta[str(int(id))] = {
			"plevel": int(st.get("plevel", 1)),
			"pxp": int(st.get("pxp", 0.0)),
			"gap": int(st.get("draft_gap", 0)),
			"toward": int(st.get("draft_toward", 0)),
			"done": int(st.get("drafts_done", 0)),
			"bonus": int(st.get("cap_bonus", 0)),
			"free": int(st.get("free_tiers", 0)),
			"licenses": st.get("licenses", []),
			"perks": st.get("perks", {}),
			"queue": st.get("draft_queue", []),
		}
	return meta


func _unpack_trailer(buf: StreamPeerBuffer) -> void:
	if buf.get_available_bytes() < 1:
		return
	var version := int(buf.get_u8())
	if version != 1 or buf.get_available_bytes() < 2:
		return
	var n := int(buf.get_u16())
	for _i in n:
		if buf.get_available_bytes() < 12:
			return
		var tid := int(buf.get_u32())
		var owner := int(buf.get_64())
		if towers.has(tid):
			towers[tid]["owner"] = owner
	if buf.get_available_bytes() < 4:
		return
	var blob_n := int(buf.get_u32())
	if blob_n > 0:
		if buf.get_available_bytes() < blob_n:
			return
		var got: Array = buf.get_data(blob_n)
		if int(got[0]) == OK:
			var pkt: Variant = bytes_to_var(got[1])
			if pkt is Dictionary:
				_apply_player_meta(pkt)
	if buf.get_available_bytes() < 8:
		return
	build_note_peer = int(buf.get_64())
	if buf.get_available_bytes() < 2:
		return
	var note_n := int(buf.get_u16())
	build_note = ""
	if note_n > 0:
		if buf.get_available_bytes() < note_n:
			return
		var note: Array = buf.get_data(note_n)
		if int(note[0]) == OK:
			build_note = (note[1] as PackedByteArray).get_string_from_utf8()


func _apply_player_meta(pkt: Dictionary) -> void:
	for key in pkt.keys():
		var id := int(str(key))
		if not players.has(id):
			continue
		var row: Variant = pkt[key]
		if row is not Dictionary:
			continue
		var st: Dictionary = players[id]
		st["plevel"] = maxi(int(row.get("plevel", 1)), 1)
		st["pxp"] = float(row.get("pxp", 0))
		st["draft_gap"] = int(row.get("gap", 0))
		st["draft_toward"] = int(row.get("toward", 0))
		st["drafts_done"] = int(row.get("done", 0))
		st["cap_bonus"] = int(row.get("bonus", 0))
		st["free_tiers"] = int(row.get("free", 0))
		var lic: Variant = row.get("licenses", [])
		st["licenses"] = (lic as Array).duplicate() if lic is Array else []
		var perks: Variant = row.get("perks", {})
		st["perks"] = (perks as Dictionary).duplicate(true) if perks is Dictionary else {}
		var queue: Variant = row.get("queue", [])
		st["draft_queue"] = (queue as Array).duplicate(true) if queue is Array else []


func grant_tower_xp(tower_id: int, amount: float) -> void:
	if amount <= 0.0 or not towers.has(tower_id):
		return
	amount *= run.team_mul(&"tower_xp")
	var tower: Dictionary = towers[tower_id]
	tower["xp"] = float(tower.get("xp", 0.0)) + amount
	tower["xp_earned"] = float(tower.get("xp_earned", 0.0)) + amount
	var level := int(tower.get("level", 1))
	var guard := 0
	while level < 30 and float(tower["xp"]) >= float(TdProgress.xp_to_next(level)) and guard < 12:
		tower["xp"] = float(tower["xp"]) - float(TdProgress.xp_to_next(level))
		level += 1
		guard += 1
	tower["level"] = level


func damage_player(peer: int, amount: float) -> void:
	if amount <= 0.0 or not players.has(peer):
		return
	var st: Dictionary = players[peer]
	if float(st.get("hp", 1.0)) <= 0.0:
		return
	if int(st.get("shield", 0)) > 0:
		st["shield"] = 0
		impacts.append({
			"kind": TdCombat.FX_HEAL,
			"x": (st["pos"] as Vector2).x,
			"y": (st["pos"] as Vector2).y,
			"tx": (st["pos"] as Vector2).x,
			"ty": (st["pos"] as Vector2).y,
			"age": 0.0,
			"life": 0.35,
			"speed": 0.0,
			"scale": 0.8,
		})
		return
	st["hp"] = maxf(float(st["hp"]) - amount, 0.0)


@rpc("any_peer", "reliable")
func request_priority(tower_id: int, priority: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_priority(tower_id, priority)


@rpc("authority", "unreliable")
func net_snapshot(data: PackedByteArray) -> void:
	if multiplayer.is_server() or not spawned:
		return
	_unpack_snapshot(data)


func _process(delta: float) -> void:
	# The host counts the reward clock in _tick_reward. Clients ease the
	# same number down between snapshots.
	if reward_open and peer_connected(self) and not multiplayer.is_server():
		reward_left = maxf(reward_left - delta, 0.0)


func open_rewards() -> void:
	if not multiplayer.is_server() or reward_open or defeated or not spawned:
		return
	var book := TdCatalog.rewards()
	if book == null or players.is_empty():
		return
	if run.seed == 0:
		run.seed = TdNet.reward_seed if TdNet.reward_seed > 0 else (randi() % 2000000000) + 1
	run.offer_n += 1
	var rolled := TdRewards.roll(book, run.seed, run.offer_n, players.keys())
	team_offer = rolled.team
	self_offer = rolled.personal
	reward_votes = {}
	reward_picks = {}
	reward_winner = ""
	reward_step = REWARD_TEAM
	reward_left = book.vote_seconds
	reward_open = true
	phase = PHASE_REWARD
	_team_resolved = false
	_self_resolved = false
	_reward_hold = false
	if paused:
		_apply_pause(false, 0)
	_bump_reward()


func ask_debug_reward() -> void:
	if layout == null or layout.id != &"one_lane" or defeated or reward_open:
		return
	if not peer_connected(self):
		return
	if multiplayer.is_server():
		open_rewards()
	else:
		request_debug_reward.rpc_id(1)


func ask_reward_choice(index: int) -> void:
	if not reward_open or not peer_connected(self):
		return
	if multiplayer.is_server():
		_accept_reward_choice(multiplayer.get_unique_id(), index)
	else:
		request_reward_choice.rpc_id(1, index)


func ask_reward_continue() -> void:
	if not reward_open or reward_step != REWARD_DONE or not peer_connected(self):
		return
	if multiplayer.is_server():
		_continue_map()
	else:
		request_reward_continue.rpc_id(1)


func debug_resolve_reward() -> void:
	if not multiplayer.is_server() or not reward_open:
		return
	if reward_step == REWARD_TEAM:
		_resolve_team()
	elif reward_step == REWARD_SELF:
		_resolve_self()
	else:
		_continue_map()


func apply_run_stats(adjust_hp: bool) -> void:
	var base := balance.core_max_hp if balance else 100.0
	if balance:
		base *= balance.core_mul(maxi(players.size(), 1))
	var new_max := base * run.team_mul(&"core_hp")
	if adjust_hp:
		var gained := new_max - core_max_hp
		if gained > 0.01:
			core_hp = minf(core_hp + gained, new_max)
	core_max_hp = new_max
	for id in players.keys():
		var st: Dictionary = players[id]
		var bonus := run.self_add(int(id), &"max_hp")
		var prev := float(st.get("hp_bonus", 0.0))
		st["hp_bonus"] = bonus
		if adjust_hp and bonus > prev + 0.01:
			st["hp"] = minf(float(st.get("hp", 0.0)) + (bonus - prev), TdRewards.player_max_hp(st))


func _maybe_victory() -> void:
	if _victory_done or reward_open or defeated or not spawned or not _wave_released:
		return
	if _reward_blocked() or _all_downed():
		return
	_victory_done = true
	open_rewards()


func _reward_blocked() -> bool:
	if TdNet.suppress_scene_changes or TdNet.scripted or TdNet.reward_demo:
		return true
	if TdNet.build_demo or TdNet.upgrade_demo or TdNet.lane_demo:
		return true
	return TdNet.gallery_dir != "" or TdNet.showcase_dir != ""


func _tick_reward(delta: float) -> void:
	reward_left = maxf(reward_left - delta, 0.0)
	if reward_left > 0.0:
		return
	_reward_hold = false
	if reward_step == REWARD_TEAM:
		_resolve_team()
	elif reward_step == REWARD_SELF:
		_resolve_self()
	else:
		_continue_map()


func _accept_reward_choice(peer: int, index: int) -> void:
	if not reward_open or _reward_hold or not players.has(peer):
		return
	if reward_step == REWARD_TEAM:
		if index < 0 or index >= team_offer.size():
			return
		reward_votes[peer] = index
		if _all_answered(reward_votes):
			_begin_reward_hold()
		else:
			_bump_reward()
	elif reward_step == REWARD_SELF:
		var offer: PackedStringArray = self_offer.get(peer, PackedStringArray())
		if index < 0 or index >= offer.size():
			return
		reward_picks[peer] = index
		if _all_answered(reward_picks):
			_begin_reward_hold()
		else:
			_bump_reward()


func _all_answered(answers: Dictionary) -> bool:
	if players.is_empty():
		return false
	for id in players.keys():
		if not answers.has(id):
			return false
	return true


func _begin_reward_hold() -> void:
	_reward_hold = true
	reward_left = REWARD_REVEAL
	_bump_reward()


func _resolve_team() -> void:
	if _team_resolved or team_offer.is_empty():
		return
	_reward_hold = false
	_team_resolved = true
	var pick := TdRewards.tally(reward_votes, team_offer.size(), multiplayer.get_unique_id())
	reward_winner = String(team_offer[pick])
	reward_step = REWARD_SELF
	var book := TdCatalog.rewards()
	reward_left = book.pick_seconds if book else 20.0
	_bump_reward()


func _resolve_self() -> void:
	if _self_resolved:
		return
	_reward_hold = false
	_self_resolved = true
	for id in players.keys():
		var offer: PackedStringArray = self_offer.get(id, PackedStringArray())
		if offer.is_empty():
			continue
		var pick := clampi(int(reward_picks.get(id, 0)), 0, offer.size() - 1)
		reward_picks[id] = pick
	reward_step = REWARD_DONE
	var book := TdCatalog.rewards()
	reward_left = book.summary_seconds if book else 12.0
	_bump_reward()


func _continue_map() -> void:
	if not reward_open:
		return
	_restart_map()
	_bump_reward()


func _restart_map() -> void:
	reward_open = false
	reward_step = REWARD_TEAM
	reward_winner = ""
	reward_votes = {}
	reward_picks = {}
	team_offer = PackedStringArray()
	self_offer = {}
	_team_resolved = false
	_self_resolved = false
	_reward_hold = false
	_victory_done = false
	paused = false
	paused_by = 0
	defeated = false
	phase = PHASE_COMBAT
	clear_field()
	towers.clear()
	apply_run_stats(false)
	core_hp = core_max_hp
	var base_gold := int(balance.starting_gold) if balance else 450
	if layout and layout.start_gold >= 0:
		base_gold = layout.start_gold
	gold = base_gold + int(round(run.team_add(&"next_gold")))
	var scrap := int(balance.starting_scrap) if balance else 0
	if layout and layout.start_scrap >= 0:
		scrap = layout.start_scrap
	var points := layout.spawn_points if layout else PackedVector2Array()
	for id in players.keys():
		var st: Dictionary = players[id]
		var slot := int(st.get("slot", 0))
		if points.size() > 0:
			st["pos"] = _keep_on_screen(points[slot % points.size()])
		st["input"] = Vector2.ZERO
		st["hp_bonus"] = run.self_add(int(id), &"max_hp")
		st["hp"] = TdRewards.player_max_hp(st)
		st["scrap"] = scrap
		st["ability_cd"] = 0.0
		st["ability_t"] = 0.0
		st["shot_cd"] = 0.2
	wave_index = 0
	match_time = 0.0
	_arm_wave()


func _bump_reward() -> void:
	_reward_seq += 1
	sync_reward.rpc(_reward_packet())


func _reward_packet() -> Dictionary:
	return {
		"seq": _reward_seq,
		"open": reward_open,
		"step": reward_step,
		"left": reward_left,
		"seed": run.seed,
		"offer_n": run.offer_n,
		"team": _string_list(team_offer),
		"votes": _int_dict(reward_votes),
		"offers": _row_dict(self_offer),
		"picks": _int_dict(reward_picks),
		"winner": reward_winner,
		"got_team": _string_list(_granted_team()),
		"got_self": _row_dict(_granted_self()),
	}


func _granted_team() -> PackedStringArray:
	var ids := run.team_ids.duplicate()
	if _team_resolved and reward_winner != "" and not ids.has(reward_winner):
		ids.append(reward_winner)
	return ids


func _granted_self() -> Dictionary:
	var out := {}
	for key in run.self_ids.keys():
		out[int(key)] = _as_packed(run.self_ids[key])
	if not _self_resolved:
		return out
	for id in players.keys():
		var offer: PackedStringArray = self_offer.get(id, PackedStringArray())
		if offer.is_empty():
			continue
		var pick := clampi(int(reward_picks.get(id, 0)), 0, offer.size() - 1)
		var row: PackedStringArray = out.get(id, PackedStringArray())
		var chosen := String(offer[pick])
		if not row.has(chosen):
			row = row.duplicate()
			row.append(chosen)
		out[id] = row
	return out


func _apply_reward_packet(pkt: Dictionary) -> void:
	var seq := int(pkt.get("seq", 0))
	if seq < _reward_applied:
		return
	if seq == _reward_applied:
		reward_left = float(pkt.get("left", reward_left))
		return
	_reward_applied = seq
	reward_left = float(pkt.get("left", 0.0))
	reward_open = bool(pkt.get("open", false))
	reward_step = int(pkt.get("step", REWARD_TEAM))
	reward_winner = String(pkt.get("winner", ""))
	run.seed = int(pkt.get("seed", run.seed))
	run.offer_n = int(pkt.get("offer_n", run.offer_n))
	team_offer = _as_packed(pkt.get("team", []))
	self_offer = _parse_rows(pkt.get("offers", {}))
	reward_votes = _parse_ints(pkt.get("votes", {}))
	reward_picks = _parse_ints(pkt.get("picks", {}))
	var next_team := _as_packed(pkt.get("got_team", []))
	var next_self := _parse_rows(pkt.get("got_self", {}))
	var changed := not _same_packed(run.team_ids, next_team) or not _same_rows(run.self_ids, next_self)
	run.team_ids = next_team
	run.self_ids = next_self
	apply_run_stats(changed and multiplayer.is_server())
	if reward_open:
		phase = PHASE_REWARD
	elif phase == PHASE_REWARD:
		phase = PHASE_COMBAT


func _string_list(ids: PackedStringArray) -> Array:
	var out: Array = []
	for id in ids:
		out.append(String(id))
	return out


func _int_dict(src: Dictionary) -> Dictionary:
	var out := {}
	for key in src.keys():
		out[str(int(key))] = int(src[key])
	return out


func _row_dict(src: Dictionary) -> Dictionary:
	var out := {}
	for key in src.keys():
		out[str(int(key))] = _string_list(_as_packed(src[key]))
	return out


func _as_packed(raw: Variant) -> PackedStringArray:
	if raw is PackedStringArray:
		return (raw as PackedStringArray).duplicate()
	var out := PackedStringArray()
	if raw is Array:
		for item in raw:
			out.append(String(item))
	return out


func _parse_ints(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for key in raw.keys():
			out[int(key)] = int(raw[key])
	return out


func _parse_rows(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for key in raw.keys():
			out[int(key)] = _as_packed(raw[key])
	return out


func _same_packed(a: PackedStringArray, b: PackedStringArray) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if String(a[i]) != String(b[i]):
			return false
	return true


func _same_rows(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key in a.keys():
		if not b.has(key):
			return false
		if not _same_packed(_as_packed(a[key]), _as_packed(b[key])):
			return false
	return true


@rpc("any_peer", "reliable")
func request_debug_reward() -> void:
	if not multiplayer.is_server():
		return
	if layout == null or layout.id != &"one_lane":
		return
	open_rewards()


@rpc("any_peer", "reliable")
func request_reward_choice(index: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_reward_choice(multiplayer.get_remote_sender_id(), index)


@rpc("any_peer", "reliable")
func request_reward_continue() -> void:
	if not multiplayer.is_server():
		return
	if reward_open and reward_step == REWARD_DONE:
		_continue_map()


@rpc("authority", "call_local", "reliable")
func sync_reward(pkt: Dictionary) -> void:
	_apply_reward_packet(pkt)
