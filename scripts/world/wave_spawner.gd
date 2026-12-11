class_name WaveSpawner
extends Node
## Mix-aware spawner. Edges, barn doors, and corn bursts. Boss at timer end.
## Boss rotation lives on LevelData.boss_id: L1/L3 `betsy` (Ol' Betsy), L2 `chicken` (Big Cluck).
## TESTING: L1 also spawns Big Cluck at mid_boss_time (the 135s wave mark), then Ol' Betsy at 270s.
## Revert: clear `mid_boss_id` on level_1.tres (keep `boss_id` as `betsy`).

const ENEMY_PATHS := {
	&"farmer": "res://data/enemies/farmer.tres",
	&"blunderbuss": "res://data/enemies/blunderbuss.tres",
	&"rifle": "res://data/enemies/rifle.tres",
	&"shotgun": "res://data/enemies/shotgun.tres",
	&"police": "res://data/enemies/police.tres",
	&"police_sg": "res://data/enemies/police_sg.tres",
	&"police_tall": "res://data/enemies/police_tall.tres",
	&"juice_strawberry": "res://data/enemies/juice_strawberry.tres",
	&"juice_blueberry": "res://data/enemies/juice_blueberry.tres",
	&"juice_lime": "res://data/enemies/juice_lime.tres",
	&"juice_lemon": "res://data/enemies/juice_lemon.tres",
	&"juice_grape": "res://data/enemies/juice_grape.tres",
	&"chick": "res://data/enemies/chick.tres",
}
const FARMER_SCENE := "res://scenes/entities/farmer.tscn"
const BUBBLE_SCENE := "res://scenes/entities/juice_bubble.tscn"
const CHICK_SCENE := "res://scenes/entities/chick.tscn"
const BOSS_SCENE := "res://scenes/entities/tractor_boss.tscn"
const CHICKEN_BOSS_SCENE := "res://scenes/entities/chicken_boss.tscn"
const BossRing := preload("res://scripts/world/boss_arena.gd")
const VIEW_MARGIN := 96.0
const SPAWN_BAND := 88.0
const SPAWN_TRIES := 10
# TEMPORARY TEST CODE — remove/set false after playtesting to restore normal progression only.
# When true, L1 / L2 / L3 / TEST Orbs spawn one of each juice tier in a visible row at 0:00.
# Does NOT change mix weights or time-gates. test_farmers / test_chickens are excluded.
const TEMP_TEST_SPAWN_ALL_JUICE_TIERS := true

var entity_layer: Node2D
var director: SpawnDirector = SpawnDirector.new()
var _pool: Array[Farmer] = []
var _alive: int = 0
var _farmer_alive: int = 0
var _chick_alive: int = 0
var _timer: float = 0.2
var _elapsed: float = 0.0
var _started: bool = false
var _boss_out: bool = false
var _mid_spawned: bool = false
var _mid_live: bool = false
var _final_spawned: bool = false
var _rng := RandomNumberGenerator.new()
var _data_cache: Dictionary = {}
var _wave_warned: PackedByteArray = PackedByteArray()
var _wave_fired: PackedByteArray = PackedByteArray()
var _surge_sides: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	add_to_group("wave_spawner")
	_rng.randomize()
	if not Game.kill_registered.is_connected(_on_kill_registered):
		Game.kill_registered.connect(_on_kill_registered)
	if not Game.player_hurt.is_connected(_on_player_hurt):
		Game.player_hurt.connect(_on_player_hurt)


func begin(p_layer: Node2D) -> void:
	entity_layer = p_layer
	_started = true
	_elapsed = 0.0
	_timer = 0.15
	_boss_out = false
	_mid_spawned = false
	_mid_live = false
	_final_spawned = false
	_alive = 0
	_farmer_alive = 0
	_chick_alive = 0
	director.reset()
	_prepare_waves()
	call_deferred("spawn_wave", Tuning.data.wave_start_count)
	# TEMPORARY TEST CODE — remove/set false after playtesting to restore normal progression only.
	# Headless suites skip the row so PROBE_SPAWN / DISC_ORBIT keep a clean field; windowed playtests still get it.
	if TEMP_TEST_SPAWN_ALL_JUICE_TIERS and DisplayServer.get_name() != "headless":
		call_deferred("_temp_spawn_all_juice_tiers")


func _prepare_waves() -> void:
	var lv := Game.current_level
	var n := lv.wave_times().size() if lv else 0
	_wave_warned = PackedByteArray()
	_wave_fired = PackedByteArray()
	_wave_warned.resize(n)
	_wave_fired.resize(n)


func _process(delta: float) -> void:
	if not _started or Game.is_dead or Game.run_cleared:
		return
	if get_tree().paused:
		return
	_elapsed += delta
	var lv := Game.current_level
	var dur := lv.duration if lv else Tuning.data.wave_ramp_seconds
	var cap := lv.max_alive if lv else Tuning.data.max_alive
	var hp_f := 1.0
	var p := Game.player
	if p and is_instance_valid(p) and p.get("max_hp") != null:
		hp_f = clampf(float(p.hp) / maxf(float(p.max_hp), 1.0), 0.0, 1.0)
	director.set_alive(_alive, cap)
	director.tick(delta, hp_f)
	_tick_big_waves()
	if lv and lv.mid_boss_id != &"" and not _mid_spawned and not _final_spawned and Game.run_time >= lv.mid_boss_at() and Game.run_time < dur:
		_spawn_mid_boss()
		return
	if _mid_live:
		return
	if not _final_spawned and Game.run_time >= dur:
		spawn_boss()
		return
	if _final_spawned:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = _interval()
		var room := cap - _alive
		if room > 0:
			spawn_wave(mini(room, _wave_size()))


func _tick_big_waves() -> void:
	if _mid_live or _final_spawned or _boss_out:
		return
	var lv := Game.current_level
	if lv == null:
		return
	var times := lv.wave_times()
	var warn := lv.big_wave_warn
	var mid_t := lv.mid_boss_at()
	for i in times.size():
		var t := times[i]
		if _wave_warned.size() <= i:
			break
		if mid_t >= 0.0 and is_equal_approx(t, mid_t):
			_wave_warned[i] = 1
			_wave_fired[i] = 1
			continue
		if _wave_warned[i] == 0 and _elapsed >= t - warn:
			_wave_warned[i] = 1
			_announce_wave()
		if _wave_fired[i] == 0 and _elapsed >= t:
			_wave_fired[i] = 1
			_spawn_surge(lv)


func _announce_wave() -> void:
	_surge_sides = _pick_sides()
	var eta := 4.0
	if Game.current_level:
		eta = Game.current_level.big_wave_warn
	Game.wave_incoming.emit(_surge_sides, eta)
	AudioMgr.play(&"farm_alarm", 0.02, -1.0)
	AudioMgr.duck(0.30, 1.4)


func _spawn_surge(lv: LevelData) -> void:
	Game.wave_surge.emit()
	var n := lv.big_wave_size
	var cap_bump := n
	for i in cap_bump:
		var side := 0
		if _surge_sides.size() > 0:
			side = int(_surge_sides[i % _surge_sides.size()])
		spawn_one(side, true)


func _pick_sides() -> PackedInt32Array:
	var a := _rng.randi() % 4
	var b := (a + 1 + _rng.randi() % 3) % 4
	if _rng.randf() < 0.45:
		return PackedInt32Array([a])
	return PackedInt32Array([a, b])


func _ramp_u() -> float:
	var t := Tuning.data
	var lv := Game.current_level
	var ramp := t.wave_ramp_seconds
	if lv:
		ramp = maxf(lv.duration * 0.82, 1.0)
	return clampf(_elapsed / maxf(ramp, 1.0), 0.0, 1.0)


func _interval() -> float:
	var t := Tuning.data
	var lv := Game.current_level
	var u := _ramp_u()
	u = u * u
	var base := lerpf(t.wave_interval_start, t.wave_interval_min, u)
	if lv:
		base *= lv.spawn_interval_mult
	var rate := director.multiplier if director else 1.0
	return base / maxf(rate, 0.2)


func _wave_size() -> int:
	var u := _ramp_u()
	var n := int(round(lerp(2.0, 10.0, u * u)))
	var lv := Game.current_level
	if lv:
		n = int(round(float(n) * lv.wave_size_mult))
	var rate := director.multiplier if director else 1.0
	n = int(round(float(n) * lerpf(1.0, rate, 0.45)))
	return maxi(n, 1)


func spawn_wave(count: int) -> void:
	for i in count:
		spawn_one()


# TEMPORARY TEST CODE — remove/set false after playtesting to restore normal progression only.
func _temp_spawn_all_juice_tiers() -> void:
	if not TEMP_TEST_SPAWN_ALL_JUICE_TIERS:
		return
	if entity_layer == null:
		return
	var lv := Game.current_level
	if lv == null:
		return
	var id: StringName = lv.id
	if id != &"level_1" and id != &"level_2" and id != &"level_3" and id != &"test_orbs":
		return
	var origin := Game.player.global_position if Game.player else Vector2.ZERO
	var ids: Array[StringName] = [
		&"juice_strawberry",
		&"juice_blueberry",
		&"juice_lime",
		&"juice_lemon",
		&"juice_grape",
	]
	# Horizontal row just above the player: on-screen at 1.35× zoom, outside Pebble's touch range.
	var spacing := 52.0
	var start_x := -spacing * 2.0
	for i in ids.size():
		var n := spawn_named(ids[i], -1)
		if n == null:
			continue
		n.global_position = origin + Vector2(start_x + float(i) * spacing, -96.0)
		if n is JuiceBubble:
			var b := n as JuiceBubble
			b.velocity = Vector2.ZERO
			b._drift = Vector2.ZERO
			b._knock = Vector2.ZERO
			b._touch_cd = 0.8


func spawn_named(id: StringName, side: int = -1) -> Node2D:
	return _spawn_id(id, side, true)


func spawn_one(side: int = -1, surge: bool = false) -> Node2D:
	var lv := Game.current_level
	var id: StringName = &"farmer"
	if lv:
		var elite := director.elite_chance if director else 0.0
		id = lv.pick_enemy_id(_rng, _elapsed, _farmer_alive, elite, _chick_alive)
	return _spawn_id(id, side, surge)


func _spawn_id(id: StringName, side: int, surge: bool) -> Node2D:
	var lv := Game.current_level
	var cap := lv.max_alive if lv else Tuning.data.max_alive
	if not surge and _alive >= cap:
		return null
	var data := _enemy_data(id)
	if data and (data.role == &"bubble" or String(id).begins_with("bubble") or String(id).begins_with("juice")):
		return _spawn_bubble(data, side)
	if data and (data.role == &"chick" or id == &"chick"):
		return _spawn_chick(data, side)
	var f: Farmer
	if _pool.is_empty():
		f = (load(FARMER_SCENE) as PackedScene).instantiate() as Farmer
		f.configure(data, _on_farmer_rest)
		entity_layer.add_child(f)
	else:
		f = _pool.pop_back()
		if f.get_parent() != entity_layer:
			entity_layer.add_child(f)
		f.configure(data, _on_farmer_rest)
		f.reset_farmer()
	if side >= 0:
		f.global_position = _side_point(side)
	else:
		f.global_position = _spawn_point()
	f.visible = true
	f.set_physics_process(true)
	Vfx.spawn_telegraph(f.global_position)
	_alive += 1
	_farmer_alive += 1
	return f


func _spawn_bubble(data: EnemyData, side: int) -> Node2D:
	if entity_layer == null:
		return null
	var packed := load(BUBBLE_SCENE) as PackedScene
	var b := packed.instantiate()
	entity_layer.add_child(b)
	b.configure(data, _on_enemy_out)
	if side >= 0:
		b.global_position = _side_point(side)
	else:
		b.global_position = _spawn_point()
	Vfx.spawn_telegraph(b.global_position)
	_alive += 1
	return b


func _spawn_chick(data: EnemyData, side: int) -> Node2D:
	if entity_layer == null:
		return null
	var packed := load(CHICK_SCENE) as PackedScene
	var c := packed.instantiate() as Chick
	entity_layer.add_child(c)
	c.configure(data, _on_chick_out)
	if side >= 0:
		c.global_position = _side_point(side)
	else:
		c.global_position = _spawn_point()
	Vfx.spawn_telegraph(c.global_position)
	_alive += 1
	_chick_alive += 1
	return c


func _on_enemy_out(_n: Node) -> void:
	_alive = maxi(_alive - 1, 0)


func _on_chick_out(_n: Node) -> void:
	_alive = maxi(_alive - 1, 0)
	_chick_alive = maxi(_chick_alive - 1, 0)


func on_boss_down(_boss: Node) -> bool:
	_mid_live = false
	_boss_out = _final_spawned
	return not _final_spawned


func spawn_boss() -> Node2D:
	var id: StringName = &"betsy"
	if Game.current_level:
		id = Game.current_level.boss_id
	return _spawn_boss_kind(id, true)


func spawn_chicken_boss() -> Node2D:
	var lv := Game.current_level
	var as_final := lv != null and lv.boss_id == &"chicken" and lv.mid_boss_id == &""
	return _spawn_boss_kind(&"chicken", as_final)


func _spawn_mid_boss() -> Node2D:
	var lv := Game.current_level
	if lv == null or lv.mid_boss_id == &"":
		return null
	return _spawn_boss_kind(lv.mid_boss_id, false)


func _spawn_boss_kind(id: StringName, is_final: bool) -> Node2D:
	if entity_layer == null:
		return null
	if is_final:
		if _final_spawned:
			return null
		_final_spawned = true
		_mid_live = false
		_boss_out = true
	else:
		if _final_spawned or _mid_live:
			return null
		_mid_spawned = true
		_mid_live = true
		_boss_out = true
	var path := CHICKEN_BOSS_SCENE if id == &"chicken" else BOSS_SCENE
	var packed := load(path) as PackedScene
	var boss := packed.instantiate() as Node2D
	entity_layer.add_child(boss)
	var center := Game.player.global_position if Game.player else Vector2.ZERO
	var ring := BossRing.new()
	ring.name = "BossArena"
	entity_layer.add_child(ring)
	Game.boss_arena = ring
	ring.raise_around(center)
	boss.global_position = ring.edge_spawn(_rng.randi() % 4)
	Vfx.spawn_telegraph(boss.global_position, 1.8)
	AudioMgr.start_music(&"boss")
	AudioMgr.duck(0.35, 1.1)
	return boss


func _enemy_data(id: StringName) -> EnemyData:
	if _data_cache.has(id):
		return _data_cache[id]
	var path: String = ENEMY_PATHS.get(id, ENEMY_PATHS[&"farmer"])
	var d: EnemyData = load(path) as EnemyData
	_data_cache[id] = d
	return d


func _spawn_point() -> Vector2:
	var farm := Game.live_farm()
	var forbidden := camera_view_rect(get_tree(), _view_margin())
	if farm and not farm.barn_doors.is_empty() and _rng.randf() < 0.22:
		var door: Vector2 = farm.barn_doors[_rng.randi_range(0, farm.barn_doors.size() - 1)]
		if not forbidden.has_point(door) and _in_play(door):
			return door
	if farm and not farm.corn_fields.is_empty() and _rng.randf() < 0.28:
		var corn := farm.corn_spawn(_rng)
		if not forbidden.has_point(corn) and _in_play(corn):
			AudioMgr.play_at(&"corn_rustle", corn, 0.1, -10.0)
			return corn
	return pick_offscreen(get_tree(), _rng)


func _side_point(side: int) -> Vector2:
	return pick_offscreen(get_tree(), _rng, side)


func _offscreen_point() -> Vector2:
	return pick_offscreen(get_tree(), _rng)


static func _view_margin() -> float:
	if Tuning.data:
		return maxf(Tuning.data.spawn_margin, VIEW_MARGIN)
	return VIEW_MARGIN


static func camera_view_rect(tree: SceneTree, extra: float = 0.0) -> Rect2:
	var size := Vector2(1280, 720)
	var zoom := Vector2.ONE
	var center := Vector2.ZERO
	var have_cam := false
	if tree:
		var vp := tree.root
		if vp:
			size = vp.get_visible_rect().size
			var cam := vp.get_camera_2d()
			if cam and is_instance_valid(cam):
				have_cam = true
				zoom = cam.zoom
				center = cam.get_screen_center_position()
	if not have_cam and Game.player and is_instance_valid(Game.player):
		center = Game.player.global_position
	var world := Vector2(size.x / maxf(zoom.x, 0.001), size.y / maxf(zoom.y, 0.001))
	var grow := Vector2(extra, extra)
	return Rect2(center - world * 0.5 - grow, world + grow * 2.0)


static func play_bounds() -> Rect2:
	var ring = Game.boss_arena
	if ring and ring.has_method("is_up") and ring.is_up() and ring.has_method("inner_half"):
		var h: float = maxf(float(ring.inner_half()) - 80.0, 120.0)
		var c: Vector2 = ring.center
		return Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0)
	var half := 2000.0
	if Tuning.data:
		half = Tuning.data.arena_size * 0.5 - 8.0
	return Rect2(Vector2(-half, -half), Vector2(half * 2.0, half * 2.0))


static func _in_play(p: Vector2) -> bool:
	return play_bounds().has_point(p)


static func pick_offscreen(tree: SceneTree, rng: RandomNumberGenerator, force_side: int = -1) -> Vector2:
	var margin := _view_margin()
	var view := camera_view_rect(tree, 0.0)
	var padded := view.grow(margin)
	var bounds := play_bounds()
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for _i in SPAWN_TRIES:
		var side := force_side if force_side >= 0 else rng.randi() % 4
		var t := rng.randf()
		var depth := rng.randf_range(0.0, SPAWN_BAND)
		var p := _edge_outside(padded, side, t, depth)
		p = _clamp_to(p, bounds)
		if not padded.has_point(p) and bounds.has_point(p):
			return p
	return _fallback_offscreen(padded, bounds)


static func _edge_outside(padded: Rect2, side: int, t: float, depth: float) -> Vector2:
	var d := 2.0 + depth
	var x0 := padded.position.x
	var y0 := padded.position.y
	var x1 := padded.position.x + padded.size.x
	var y1 := padded.position.y + padded.size.y
	match side:
		0:
			return Vector2(x0 - d, lerpf(y0, y1, t))
		1:
			return Vector2(x1 + d, lerpf(y0, y1, t))
		2:
			return Vector2(lerpf(x0, x1, t), y0 - d)
		_:
			return Vector2(lerpf(x0, x1, t), y1 + d)


static func _clamp_to(p: Vector2, bounds: Rect2) -> Vector2:
	p.x = clampf(p.x, bounds.position.x, bounds.position.x + bounds.size.x)
	p.y = clampf(p.y, bounds.position.y, bounds.position.y + bounds.size.y)
	return p


static func _fallback_offscreen(padded: Rect2, bounds: Rect2) -> Vector2:
	var center := padded.get_center()
	var best := _clamp_to(center, bounds)
	var best_d := -1.0
	for i in 24:
		var p := center + Vector2.from_angle(TAU * float(i) / 24.0) * 8000.0
		p = _clamp_to(p, bounds)
		if padded.has_point(p):
			continue
		var d := p.distance_squared_to(center)
		if d > best_d:
			best_d = d
			best = p
	return best


func _on_farmer_rest(f: Farmer) -> void:
	_alive = maxi(_alive - 1, 0)
	_farmer_alive = maxi(_farmer_alive - 1, 0)
	if f.get_parent():
		f.get_parent().remove_child(f)
	_pool.append(f)


func _on_kill_registered(_combo: int) -> void:
	if director:
		director.note_kill()


func _on_player_hurt() -> void:
	if director:
		director.note_hit(1.0)


func alive_count() -> int:
	return _alive
