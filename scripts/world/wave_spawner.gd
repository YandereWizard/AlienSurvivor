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
	&"bubble_1": "res://data/enemies/bubble_1.tres",
	&"bubble_2": "res://data/enemies/bubble_2.tres",
	&"bubble_3": "res://data/enemies/bubble_3.tres",
	&"chick": "res://data/enemies/chick.tres",
}
const FARMER_SCENE := "res://scenes/entities/farmer.tscn"
const BUBBLE_SCENE := "res://scenes/entities/bubble.tscn"
const CHICK_SCENE := "res://scenes/entities/chick.tscn"
const BOSS_SCENE := "res://scenes/entities/tractor_boss.tscn"
const CHICKEN_BOSS_SCENE := "res://scenes/entities/chicken_boss.tscn"
const BossRing := preload("res://scripts/world/boss_arena.gd")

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
	if data and (data.role == &"bubble" or String(id).begins_with("bubble")):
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
	var arena = Game.boss_arena
	if arena and arena.has_method("is_up") and arena.is_up():
		return arena.inner_point(_rng)
	var farm := Game.arena as FarmMap
	var roll := _rng.randf()
	if farm and roll < 0.22 and not farm.barn_doors.is_empty():
		return farm.barn_doors[_rng.randi_range(0, farm.barn_doors.size() - 1)]
	if farm and roll < 0.42 and not farm.corn_fields.is_empty():
		var p := farm.corn_spawn(_rng)
		AudioMgr.play_at(&"corn_rustle", p, 0.1, -10.0)
		return p
	return _offscreen_point()


func _side_point(side: int) -> Vector2:
	var arena = Game.boss_arena
	if arena and arena.has_method("is_up") and arena.is_up():
		return arena.edge_spawn(side)
	var cam := get_viewport().get_camera_2d()
	var center := Game.player.global_position if Game.player else Vector2.ZERO
	if cam:
		center = cam.global_position
	var vis := get_viewport().get_visible_rect().size / (cam.zoom if cam else Vector2.ONE)
	var margin := Tuning.data.spawn_margin
	var half := vis * 0.5 + Vector2(margin, margin)
	var p := center
	match side:
		0:
			p = Vector2(center.x - half.x, center.y + randf_range(-half.y, half.y))
		1:
			p = Vector2(center.x + half.x, center.y + randf_range(-half.y, half.y))
		2:
			p = Vector2(center.x + randf_range(-half.x, half.x), center.y - half.y)
		_:
			p = Vector2(center.x + randf_range(-half.x, half.x), center.y + half.y)
	var arena_half := Tuning.data.arena_size * 0.5 - 8.0
	p.x = clampf(p.x, -arena_half, arena_half)
	p.y = clampf(p.y, -arena_half, arena_half)
	return p


func _offscreen_point() -> Vector2:
	return _side_point(_rng.randi() % 4)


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
