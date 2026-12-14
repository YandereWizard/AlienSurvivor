class_name TdCatalog
extends RefCounted
## Loads every tower-defense definition. Gameplay reads this; it does not
## invent stats.

const BALANCE_PATH := "res://td/data/balance.tres"
const REWARD_PATH := "res://td/data/rewards.tres"
const MAP_PATH := "res://td/data/maps/farm_test.tres"
## Add a map by dropping a TdMapDef in this list. Order is the menu order.
const MAP_PATHS: Array[String] = [
	"res://td/data/maps/farm_test.tres",
	"res://td/data/maps/one_lane.tres",
]
const WAVE_PATH := "res://td/data/waves/farm_march.tres"
const CHARACTER_PATHS: Array[String] = [
	"res://td/data/characters/pebble.tres",
	"res://td/data/characters/support.tres",
	"res://td/data/characters/firepower.tres",
	"res://td/data/characters/psychic.tres",
]
const ENEMY_PATHS: Array[String] = [
	"res://td/data/enemies/farmer.tres",
	"res://td/data/enemies/juice_grape.tres",
	"res://td/data/enemies/juice_lemon.tres",
	"res://td/data/enemies/juice_lime.tres",
	"res://td/data/enemies/juice_blueberry.tres",
	"res://td/data/enemies/juice_strawberry.tres",
	"res://td/data/enemies/pip.tres",
	"res://td/data/enemies/runner.tres",
	"res://td/data/enemies/bruiser.tres",
	"res://td/data/enemies/elite_shield.tres",
	"res://td/data/enemies/elite_burst.tres",
	"res://td/data/enemies/elite_split.tres",
	"res://td/data/enemies/elite_aura.tres",
	"res://td/data/enemies/king_cluster.tres",
]
const TOWER_PATHS: Array[String] = [
	"res://td/data/towers/machine_gun.tres",
	"res://td/data/towers/cannon.tres",
	"res://td/data/towers/frost.tres",
	"res://td/data/towers/tesla.tres",
	"res://td/data/towers/flamethrower.tres",
]

static var _balance: TdBalance
static var _rewards: TdRewardBook
static var _maps: Dictionary = {}
static var _characters: Array[TdCharacterDef] = []
static var _enemies: Array[TdEnemyDef] = []
static var _towers: Array[TdTowerDef] = []
static var _wave: TdWaveDef


static func clear_cache() -> void:
	_balance = null
	_rewards = null
	_maps = {}
	_characters = []
	_enemies = []
	_towers = []
	_wave = null


static func balance() -> TdBalance:
	if _balance == null:
		_balance = load(BALANCE_PATH) as TdBalance
	return _balance


static func maps() -> Array[TdMapDef]:
	var out: Array[TdMapDef] = []
	for path in MAP_PATHS:
		var data := _load_map(path)
		if data:
			out.append(data)
	return out


static func map_by_id(id: StringName) -> TdMapDef:
	for data in maps():
		if data.id == id:
			return data
	return null


static func map() -> TdMapDef:
	var id := &"farm_test"
	if TdNet != null and TdNet.map_id != &"":
		id = TdNet.map_id
	var data := map_by_id(id)
	if data == null:
		data = map_by_id(&"farm_test")
	if data == null:
		data = _load_map(MAP_PATH)
	return data


static func blurb_for(layout: TdMapDef) -> String:
	if layout == null:
		return ""
	if layout.blurb != "":
		return layout.blurb
	return "Three dirt lanes meet at the core."


static func _load_map(path: String) -> TdMapDef:
	if _maps.has(path):
		return _maps[path] as TdMapDef
	var data := load(path) as TdMapDef
	if data:
		_maps[path] = data
	return data


static func characters() -> Array[TdCharacterDef]:
	if _characters.is_empty():
		for path in CHARACTER_PATHS:
			var data := load(path) as TdCharacterDef
			if data:
				_characters.append(data)
	return _characters


static func playable_characters() -> Array[TdCharacterDef]:
	var out: Array[TdCharacterDef] = []
	for data in characters():
		if data.playable:
			out.append(data)
	return out


static func character(id: StringName) -> TdCharacterDef:
	for data in characters():
		if data.id == id:
			return data
	return null


static func enemies() -> Array[TdEnemyDef]:
	if _enemies.is_empty():
		for path in ENEMY_PATHS:
			var data := load(path) as TdEnemyDef
			if data:
				_enemies.append(data)
	return _enemies


static func enemy(id: StringName) -> TdEnemyDef:
	for data in enemies():
		if data.id == id:
			return data
	return null


static func enemy_index(id: StringName) -> int:
	var all := enemies()
	for i in all.size():
		if all[i].id == id:
			return i
	return 0


static func enemy_by_index(index: int) -> TdEnemyDef:
	var all := enemies()
	if all.is_empty():
		return null
	return all[clampi(index, 0, all.size() - 1)]


static func towers() -> Array[TdTowerDef]:
	if _towers.is_empty():
		for path in TOWER_PATHS:
			var data := load(path) as TdTowerDef
			if data:
				_towers.append(data)
	return _towers


static func tower(id: StringName) -> TdTowerDef:
	for data in towers():
		if data.id == id:
			return data
	return null


static func tower_index(id: StringName) -> int:
	var all := towers()
	for i in all.size():
		if all[i].id == id:
			return i
	return -1


static func tower_by_index(index: int) -> TdTowerDef:
	var all := towers()
	if index < 0 or index >= all.size():
		return null
	return all[index]


static func wave() -> TdWaveDef:
	if _wave == null:
		_wave = load(WAVE_PATH) as TdWaveDef
	return _wave


static func rewards() -> TdRewardBook:
	if _rewards == null:
		_rewards = load(REWARD_PATH) as TdRewardBook
	return _rewards


static func reward(id: StringName) -> TdRewardDef:
	var book := rewards()
	if book == null:
		return null
	for data in book.team:
		if data and data.id == id:
			return data
	for data in book.personal:
		if data and data.id == id:
			return data
	return null


static func wave_for(layout: TdMapDef) -> TdWaveDef:
	if layout and layout.wave_path != "" and ResourceLoader.exists(layout.wave_path):
		return load(layout.wave_path) as TdWaveDef
	return wave()


static func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	var bal := balance()
	if bal == null or bal.core_max_hp <= 0.0 or bal.max_players < 2:
		errors.append("balance")
	var layout := map_by_id(&"farm_test")
	if layout == null or layout.paths.size() < 2 or layout.build_areas.is_empty() or layout.props.is_empty():
		errors.append("map")
	elif layout.spawn_points.size() < layout.paths.size():
		errors.append("spawns")
	if maps().size() < 2:
		errors.append("map list")
	for candidate in maps():
		if candidate == null or candidate.paths.is_empty() or candidate.build_areas.is_empty():
			errors.append("map shape")
			continue
		if candidate.spawn_points.size() < 4:
			errors.append("map %s spawns" % String(candidate.id))
		for path in candidate.paths:
			if path == null or path.points.size() < 2:
				errors.append("map %s path" % String(candidate.id))
				continue
			var end: Vector2 = path.points[path.points.size() - 1]
			if end.distance_to(candidate.core_position) > 2.0:
				errors.append("map %s path end" % String(candidate.id))
		var book := wave_for(candidate)
		if book == null or book.entries.is_empty():
			errors.append("map %s wave" % String(candidate.id))
		else:
			for entry in book.entries:
				if entry == null or enemy(entry.enemy_id) == null:
					errors.append("map %s wave entry" % String(candidate.id))
					break
				if entry.path_index < 0 or entry.path_index >= candidate.paths.size():
					errors.append("map %s wave path" % String(candidate.id))
					break
		if candidate.pads_must_reach:
			for problem in TdRules.pad_range_errors(candidate):
				errors.append("%s %s" % [String(candidate.id), problem])
		if candidate.wave_skip and (candidate.start_gold < 2000 or candidate.start_scrap < 200):
			errors.append("map %s purse" % String(candidate.id))
	if playable_characters().size() != 1 or character(&"pebble") == null:
		errors.append("characters")
	for problem in TdProgress.validate():
		errors.append(problem)
	if towers().size() != 5 or tower(&"machine_gun") == null or tower(&"flamethrower") == null:
		errors.append("towers")
	for problem in _reward_errors():
		errors.append(problem)
	var grape := enemy(&"juice_grape")
	if grape == null or grape.child_id != &"juice_lemon" or grape.child_count < 2:
		errors.append("grape split")
	var link := &"juice_grape"
	var guard := 0
	while String(link) != "" and guard < 8:
		var data := enemy(link)
		if data == null:
			errors.append("missing %s" % String(link))
			break
		link = data.child_id
		guard += 1
	if guard < 5:
		errors.append("juice chain")
	var march := wave()
	if march == null or march.entries.is_empty():
		errors.append("wave")
	else:
		for entry in march.entries:
			if entry == null or enemy(entry.enemy_id) == null:
				errors.append("wave entry")
				break
			if layout and (entry.path_index < 0 or entry.path_index >= layout.paths.size()):
				errors.append("wave path")
				break
	for data in enemies():
		if data == null or not _art_ok(data):
			errors.append("enemy art")
			break
	var shield := enemy(&"elite_shield")
	var burst := enemy(&"elite_burst")
	var split := enemy(&"elite_split")
	var aura := enemy(&"elite_aura")
	if shield == null or shield.ability != &"shield" or shield.ability_a < 40.0 or not shield.elite or shield.gold < 15:
		errors.append("elite shield")
	if burst == null or burst.ability != &"burst" or burst.ability_a < 1.5 or not burst.elite:
		errors.append("elite burst")
	if split == null or split.child_count < 3 or enemy(split.child_id) == null or split.child_id != &"pip":
		errors.append("elite split")
	if aura == null or aura.ability != &"aura" or aura.ability_a < 40.0 or not aura.elite:
		errors.append("elite aura")
	var boss := enemy(&"king_cluster")
	if boss == null or boss.ability != &"boss" or boss.phase_at.size() < 2 or boss.pierce_role != &"splash" or boss.pierce_role_b != &"chain" or boss.gold < 200 or boss.minion_count < 3:
		errors.append("boss")
	var farm_wave := wave_for(map_by_id(&"farm_test"))
	if farm_wave == null or farm_wave.wave_count < 15 or farm_wave.boss_wave != farm_wave.wave_count - 1 or farm_wave.boss_id != &"king_cluster" or not farm_wave.seeded or farm_wave.mixes.size() < 6:
		errors.append("farm waves")
	else:
		var opening := 0
		var favors := false
		for entry in farm_wave.entries:
			if entry and entry.wave == 0 and entry.enemy_id == &"juice_grape":
				opening += 1
		if opening < 3:
			errors.append("farm opening")
		for mix in farm_wave.mixes:
			if mix == null or enemy(mix.enemy_id) == null or mix.count_min < 1 or mix.count_max < mix.count_min:
				errors.append("mix")
				break
			if mix.lane_bias == 2:
				favors = true
		if not favors:
			errors.append("lane favor")
		var same_a := TdWaveRoll.signature(TdWaveRoll.compose(farm_wave, 4242, 6, 3))
		var same_b := TdWaveRoll.signature(TdWaveRoll.compose(farm_wave, 4242, 6, 3))
		if same_a == "" or same_a != same_b:
			errors.append("wave seed")
		var boss_sig := TdWaveRoll.signature(TdWaveRoll.compose(farm_wave, 5, farm_wave.boss_wave, 3))
		if boss_sig.find("king_cluster@") < 0:
			errors.append("boss wave")
	var lane_wave := wave_for(map_by_id(&"one_lane"))
	if lane_wave == null or lane_wave.boss_id != &"king_cluster" or lane_wave.boss_wave < 0:
		errors.append("lane boss")
	else:
		var lane_boss := TdWaveRoll.signature(TdWaveRoll.compose(lane_wave, 5, lane_wave.boss_wave, 1))
		if lane_boss.find("king_cluster@0#") < 0 or lane_boss.find("@1#") >= 0:
			errors.append("lane boss path")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var piled: Array = TdWaveRoll.lane_counts(2, 8, 3, rng)
	var piled_sum := 0
	var piled_max := 0
	for n in piled:
		piled_sum += int(n)
		piled_max = maxi(piled_max, int(n))
	if piled_sum != 8 or piled_max < 5:
		errors.append("lane favor roll")
	rng.seed = 9
	var rushed: Array = TdWaveRoll.lane_counts(1, 5, 3, rng)
	var rush_sum := 0
	var rush_used := 0
	for n in rushed:
		if int(n) > 0:
			rush_used += 1
		rush_sum += int(n)
	if rush_sum != 5 or rush_used != 1:
		errors.append("lane rush")
	return errors


static func _art_ok(data: TdEnemyDef) -> bool:
	var stem := "%s/%s_0.png" % [data.frames_folder, data.frame_stem]
	var single := "%s/%s.png" % [data.frames_folder, data.frame_stem]
	return ResourceLoader.exists(stem) or ResourceLoader.exists(single)


static func _reward_errors() -> PackedStringArray:
	var errors: PackedStringArray = []
	var book := rewards()
	if book == null or book.offer_count < 3:
		errors.append("rewards")
		return errors
	if book.team.size() < book.offer_count or book.personal.size() < book.offer_count:
		errors.append("reward pool")
	if book.vote_seconds < 5.0 or book.pick_seconds < 5.0:
		errors.append("reward timer")
	var seen := {}
	for data in book.team:
		_check_reward(data, &"team", TdRewards.STATS_TEAM, seen, errors)
	for data in book.personal:
		_check_reward(data, &"self", TdRewards.STATS_SELF, seen, errors)
	return errors


static func _check_reward(data: TdRewardDef, scope: StringName, stats: PackedStringArray, seen: Dictionary, errors: PackedStringArray) -> void:
	if data == null or String(data.id) == "" or seen.has(data.id):
		errors.append("reward id")
		return
	seen[data.id] = true
	if data.scope != scope or stats.find(String(data.stat)) < 0:
		errors.append("reward %s stat" % String(data.id))
	if data.mode != &"mul" and data.mode != &"add":
		errors.append("reward %s mode" % String(data.id))
	if data.mode == &"mul" and data.amount <= 0.0:
		errors.append("reward %s amount" % String(data.id))
	if data.display_name == "" or data.blurb == "":
		errors.append("reward %s text" % String(data.id))
	if data.icon_path == "" or not ResourceLoader.exists(data.icon_path):
		errors.append("reward %s icon" % String(data.id))
