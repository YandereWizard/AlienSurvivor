class_name TdWaveRoll
extends RefCounted
## Turns a march's mixes into spawn groups. The host's run seed is the only
## random input, so a client that rolls the same wave gets the same groups.


static func compose(book: TdWaveDef, seed: int, wave_index: int, lanes: int) -> Array:
	var jobs: Array = []
	if book == null or lanes <= 0:
		return jobs
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed(seed, wave_index)
	if book.boss_wave >= 0 and wave_index == book.boss_wave and book.boss_id != &"":
		var lane := mini(1, lanes - 1)
		jobs.append(_job(book.boss_id, lane, 0.85, 1, 1.0))
		for i in lanes:
			jobs.append(_job(&"farmer", i, 0.25, 2, 0.55))
		return jobs
	var cap := 1
	if wave_index >= 6:
		cap = 3
	elif wave_index >= 3:
		cap = 2
	var primary := _pick(rng, book.mixes, cap, &"")
	var second_cap := cap
	var avoid: StringName = &""
	if primary != null:
		avoid = primary.enemy_id
		if primary.tier >= 3:
			second_cap = 2
	var secondary := _pick(rng, book.mixes, second_cap, avoid)
	if primary == null:
		jobs.append(_job(&"farmer", 0, 0.3, 4, 0.7))
		return jobs
	_emit(jobs, rng, primary, lanes)
	if secondary != null:
		_emit(jobs, rng, secondary, lanes)
	return jobs


static func lane_counts(bias: int, count: int, lanes: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	out.resize(lanes)
	for i in lanes:
		out[i] = 0
	if count <= 0 or lanes <= 0:
		return out
	if lanes == 1 or bias == 1:
		var lane := 0 if lanes == 1 else rng.randi_range(0, lanes - 1)
		out[lane] = count
		return out
	if bias == 2 and lanes > 1:
		var fav := rng.randi_range(0, lanes - 1)
		var pile := maxi(int(round(float(count) * 0.65)), 1)
		pile = mini(pile, count)
		out[fav] = pile
		var rest := count - pile
		var step := 0
		while rest > 0 and step < lanes * 8:
			var lane := (fav + 1 + step) % lanes
			step += 1
			if lane == fav:
				continue
			out[lane] = int(out[lane]) + 1
			rest -= 1
		return out
	var start := rng.randi_range(0, lanes - 1)
	for i in count:
		var lane := (start + i) % lanes
		out[lane] = int(out[lane]) + 1
	return out


static func signature(jobs: Array) -> String:
	var parts: PackedStringArray = []
	for job in jobs:
		if job is Dictionary:
			parts.append("%s@%d#%d" % [String(job["enemy_id"]), int(job["path"]), int(job["count"])])
	return "|".join(parts)


static func _emit(jobs: Array, rng: RandomNumberGenerator, mix: TdWaveMix, lanes: int) -> void:
	var count := rng.randi_range(mini(mix.count_min, mix.count_max), maxi(mix.count_min, mix.count_max))
	var counts := lane_counts(mix.lane_bias, count, lanes, rng)
	for lane in lanes:
		var n := int(counts[lane])
		if n <= 0:
			continue
		jobs.append(_job(mix.enemy_id, lane, mix.delay, n, mix.spacing))


static func _pick(rng: RandomNumberGenerator, mixes: Array[TdWaveMix], cap: int, avoid: StringName) -> TdWaveMix:
	var pool: Array[TdWaveMix] = []
	var total := 0
	for mix in mixes:
		if mix == null or mix.tier > cap or mix.weight <= 0:
			continue
		if avoid != &"" and mix.enemy_id == avoid:
			continue
		pool.append(mix)
		total += mix.weight
	if pool.is_empty() or total <= 0:
		return null
	var roll := rng.randi_range(0, total - 1)
	for mix in pool:
		roll -= mix.weight
		if roll < 0:
			return mix
	return pool[pool.size() - 1]


static func _job(enemy_id: StringName, path: int, delay: float, count: int, spacing: float) -> Dictionary:
	return {
		"enemy_id": enemy_id,
		"path": path,
		"delay": delay,
		"count": count,
		"spacing": spacing,
	}


static func _seed(seed: int, wave: int) -> int:
	var x := (int(seed) ^ (wave * 0x9E3779B1)) & 0x7fffffff
	return x if x != 0 else 1
