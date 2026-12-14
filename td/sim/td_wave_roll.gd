class_name TdWaveRoll
extends RefCounted
## Turns a march's mixes into spawn groups. The host's run seed is the only
## random input, so a client that rolls the same wave gets the same groups.
## Counts, unlocks, and the early-band gate live on the wave resource.


static func compose(book: TdWaveDef, seed: int, wave_index: int, lanes: int) -> Array:
	var jobs: Array = []
	if book == null or lanes <= 0:
		return jobs
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed(seed, wave_index)
	if book.boss_wave >= 0 and wave_index == book.boss_wave and book.boss_id != &"":
		var lane := mini(1, lanes - 1)
		jobs.append(_job(book.boss_id, lane, 0.85, 1, 1.0))
		var escort := book.boss_escort_id if book.boss_escort_id != &"" else &"farmer"
		var escort_n := maxi(book.boss_escort_count, 0)
		if escort_n > 0:
			var gap := _spacing(book, escort, book.boss_escort_spacing)
			for i in lanes:
				jobs.append(_job(escort, i, 0.25, escort_n, gap))
		return jobs
	var primary := _pick(rng, book, wave_index, 1, 99, &"")
	var avoid: StringName = &""
	if primary != null:
		avoid = primary.enemy_id
	var bounds := _pair_bounds(book, primary)
	var secondary := _pick(rng, book, wave_index, bounds.x, bounds.y, avoid)
	if secondary == null and primary != null:
		var relaxed := 99
		if book.special_tier > 0 and primary.tier >= book.special_tier:
			relaxed = book.special_tier - 1
		secondary = _pick(rng, book, wave_index, 1, relaxed, avoid)
	if primary == null:
		jobs.append(_job(&"farmer", 0, 0.3, 4, _spacing(book, &"farmer", 0.7)))
		return jobs
	_emit(jobs, rng, book, primary, wave_index, lanes)
	if secondary != null:
		_emit(jobs, rng, book, secondary, wave_index, lanes)
	if book.special_from >= 0 and wave_index >= book.special_from and book.special_tier > 0:
		var extra := _pick(rng, book, wave_index, book.special_tier, 99, primary.enemy_id)
		if extra != null:
			_emit(jobs, rng, book, extra, wave_index, lanes)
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


static func _emit(jobs: Array, rng: RandomNumberGenerator, book: TdWaveDef, mix: TdWaveMix, wave_index: int, lanes: int) -> void:
	var count := _count(rng, book, mix, wave_index)
	var gap := _spacing(book, mix.enemy_id, mix.spacing)
	var counts := lane_counts(mix.lane_bias, count, lanes, rng)
	for lane in lanes:
		var n := int(counts[lane])
		if n <= 0:
			continue
		jobs.append(_job(mix.enemy_id, lane, mix.delay, n, gap))


static func _count(rng: RandomNumberGenerator, book: TdWaveDef, mix: TdWaveMix, wave_index: int) -> int:
	var lo := mini(mix.count_min, mix.count_max)
	var hi := maxi(mix.count_min, mix.count_max)
	var count := rng.randi_range(lo, hi)
	var since := maxi(wave_index - mix.unlock_wave, 0)
	if mix.per_wave > 0.0 and since > 0:
		count += int(round(mix.per_wave * float(since)))
	if book.early_clump > 1.0 and book.early_until > 0 and wave_index < book.early_until and mix.tier <= book.early_tier:
		count = int(round(float(count) * book.early_clump))
	if mix.count_cap > 0:
		count = mini(count, mix.count_cap)
	return maxi(count, 1)


static func _spacing(book: TdWaveDef, enemy_id: StringName, requested: float) -> float:
	var gap := maxf(requested, 0.05)
	if book == null or book.spacing_pad <= 0.0:
		return gap
	var data := TdCatalog.enemy(enemy_id)
	if data == null or data.speed <= 1.0:
		return gap
	var width := data.canvas.x * data.art_scale
	if width <= 1.0:
		return gap
	return maxf(gap, book.spacing_pad * width / data.speed)


static func _pair_bounds(book: TdWaveDef, primary: TdWaveMix) -> Vector2i:
	if primary == null:
		return Vector2i(1, 99)
	if book.special_tier > 0 and primary.tier >= book.special_tier:
		var floor := book.early_tier if book.early_tier > 0 else 1
		return Vector2i(floor, book.special_tier - 1)
	if book.pair_span > 0:
		return Vector2i(maxi(1, primary.tier - book.pair_span), primary.tier + book.pair_span)
	return Vector2i(1, 99)


static func _pick(rng: RandomNumberGenerator, book: TdWaveDef, wave_index: int, floor_tier: int, cap: int, avoid: StringName) -> TdWaveMix:
	var pool: Array[TdWaveMix] = []
	var weights: Array[int] = []
	var total := 0
	for mix in book.mixes:
		var w := _weight(mix, wave_index)
		if w <= 0 or not _open(mix, book, wave_index, floor_tier, cap, avoid):
			continue
		pool.append(mix)
		weights.append(w)
		total += w
	if pool.is_empty() or total <= 0:
		return null
	var roll := rng.randi_range(0, total - 1)
	for i in pool.size():
		roll -= weights[i]
		if roll < 0:
			return pool[i]
	return pool[pool.size() - 1]


static func _weight(mix: TdWaveMix, wave_index: int) -> int:
	if mix == null:
		return 0
	if mix.late_weight >= 0 and wave_index >= mix.late_at:
		return mix.late_weight
	return mix.weight


static func _open(mix: TdWaveMix, book: TdWaveDef, wave_index: int, floor_tier: int, cap: int, avoid: StringName) -> bool:
	if mix == null or mix.tier < floor_tier or mix.tier > cap:
		return false
	if mix.unlock_wave > wave_index:
		return false
	if book.early_until > 0 and wave_index < book.early_until and mix.tier > book.early_tier:
		return false
	if avoid != &"" and mix.enemy_id == avoid:
		return false
	return true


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
