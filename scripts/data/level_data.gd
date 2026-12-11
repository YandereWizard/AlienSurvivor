class_name LevelData
extends Resource
## One selectable run. Same farm map; mix and multipliers change per level.

@export var id: StringName = &"level_1"
@export var index: int = 1
@export var display_name: String = "Level 1"
@export var subtitle: String = "The Farm"
@export var blurb: String = "Pitchfork farmers. Survive until Ol' Betsy rolls in."
@export var duration: float = 270.0
@export var boss_bars: int = 1
@export var boss_name: String = "OL' BETSY"
## End-of-level boss. L1/L3: `betsy` (Ol' Betsy). L2: `chicken` (Big Cluck).
@export var boss_id: StringName = &"betsy"
## TESTING: L1 sets this to `&"chicken"` so Big Cluck is a mid-level boss at the wave mark.
## Revert: set `mid_boss_id` to `&""` on level_1.tres (keep `boss_id` as `betsy`).
@export var mid_boss_id: StringName = &""
## Seconds; `< 0` uses the last WAVE INCOMING time. L1 TESTING: 135s.
@export var mid_boss_time: float = -1.0
@export var hp_mult: float = 1.0
@export var dmg_mult: float = 1.0
@export var speed_mult: float = 1.0
@export var spawn_interval_mult: float = 1.0
@export var wave_size_mult: float = 1.0
@export var max_alive: int = 56
@export var big_wave_times: PackedFloat32Array = PackedFloat32Array()
@export var big_wave_warn: float = 4.0
@export var big_wave_size: int = 16
@export var arena_size: float = 3840.0
@export var music_id: StringName = &"farm"
@export var show_police_cars: bool = false
@export var mix_ids: Array[StringName] = [&"farmer"]
@export var mix_weights: Array[float] = [1.0]
@export var cow_count: int = 6
@export var cow_health_drop_chance: float = 0.10
## Always-unlocked sandbox. Skips intro spawn gates so the mix plays immediately.
@export var test_level: bool = false
## `-1` uses Tuning.chick_alive_cap. Chicken-only tests raise this so chicks can fill the map.
@export var chick_cap_override: int = -1
## Seconds until blueberry / lime / lemon / grape may spawn. Strawberry is always 0:00.
## `< 0` uses duration×0.08 / 0.16 / 0.23 / 0.35. `0` = from the start.
## `bubble_2_intro` / `bubble_3_intro` remain lemon / grape (legacy pink/gold names).
@export var bubble_blueberry_intro: float = -1.0
@export var bubble_lime_intro: float = -1.0
@export var bubble_2_intro: float = -1.0
@export var bubble_3_intro: float = -1.0


func mid_boss_at() -> float:
	if mid_boss_id == &"":
		return -1.0
	if mid_boss_time >= 0.0:
		return mid_boss_time
	var waves := wave_times()
	if waves.size() > 0:
		return waves[waves.size() - 1]
	return duration * 0.5


func wave_times() -> PackedFloat32Array:
	if big_wave_times.size() > 0:
		return big_wave_times
	# Sensible defaults: L1 one mid-level surge, L2 two, L3 three, all before the boss.
	var n := clampi(index, 1, 3)
	var out := PackedFloat32Array()
	for i in n:
		out.append(duration * (float(i + 1) / float(n + 1)))
	return out


func mix_kind(id: StringName) -> StringName:
	var s := String(id)
	if s.begins_with("bubble") or s.begins_with("juice"):
		return &"bubble"
	if s.begins_with("police"):
		return &"police"
	if id == &"farmer":
		return &"farmer"
	if id == &"chick":
		return &"chick"
	return &"armed"


func is_human(id: StringName) -> bool:
	var k := mix_kind(id)
	return k != &"bubble" and k != &"chick"


func blueberry_unlock_at() -> float:
	if bubble_blueberry_intro >= 0.0:
		return bubble_blueberry_intro
	return duration * 0.08


func lime_unlock_at() -> float:
	if bubble_lime_intro >= 0.0:
		return bubble_lime_intro
	return duration * 0.16


func pink_unlock_at() -> float:
	if bubble_2_intro >= 0.0:
		return bubble_2_intro
	return duration * 0.23


func gold_unlock_at() -> float:
	if bubble_3_intro >= 0.0:
		return bubble_3_intro
	return duration * 0.35


func lemon_unlock_at() -> float:
	return pink_unlock_at()


func grape_unlock_at() -> float:
	return gold_unlock_at()


func bubble_unlock_at(id: StringName) -> float:
	if id == &"juice_blueberry":
		return blueberry_unlock_at()
	if id == &"juice_lime":
		return lime_unlock_at()
	if id == &"juice_lemon":
		return lemon_unlock_at()
	if id == &"juice_grape":
		return grape_unlock_at()
	return 0.0


func _phase_mult(id: StringName, elapsed: float) -> float:
	var t: GameTuning = Tuning.data if Tuning else null
	var fade := 55.0
	var farmer_intro := 38.0
	var armed_intro := 50.0
	var police_intro := 58.0
	var chick_intro := 42.0
	var early_w := 0.06
	var bubble_bonus := 1.35
	if t:
		fade = maxf(t.enemy_phase_in_seconds, 1.0)
		farmer_intro = t.farmer_intro_seconds
		armed_intro = t.armed_intro_seconds
		police_intro = t.police_intro_seconds
		chick_intro = t.chick_intro_seconds
		early_w = t.farmer_early_weight
		bubble_bonus = t.bubble_early_bonus
	var kind := mix_kind(id)
	if kind == &"bubble":
		var bonus := 1.0
		if not test_level:
			var early := 1.0 - _smooth_gate(elapsed, farmer_intro, fade, 0.0)
			bonus = 1.0 + early * bubble_bonus
		return bonus * _bubble_tier_gate(id, elapsed, fade)
	if test_level:
		return 1.0
	if kind == &"farmer":
		return _smooth_gate(elapsed, farmer_intro, fade, early_w)
	if kind == &"chick":
		return _smooth_gate(elapsed, chick_intro, fade, 0.0)
	if kind == &"armed":
		return _smooth_gate(elapsed, armed_intro, fade, 0.0)
	return _smooth_gate(elapsed, police_intro, fade, 0.0)


func _bubble_tier_gate(id: StringName, elapsed: float, fade: float) -> float:
	var intro := bubble_unlock_at(id)
	var appear := 1.0
	if intro > 0.0:
		appear = _smooth_gate(elapsed, intro, maxf(fade * 0.65, 24.0), 0.0)
	return appear * _bubble_tier_ramp(id, elapsed)


func _bubble_tier_ramp(id: StringName, elapsed: float) -> float:
	# Harder shells trickle in after unlock and ease to full mix weight by the boss.
	# Strawberry stays the early staple and eases down so lemon/grape can take over late.
	var dur := maxf(duration, 1.0)
	if id == &"juice_strawberry":
		var late := clampf(elapsed / dur, 0.0, 1.0)
		late = late * late * (3.0 - 2.0 * late)
		return lerpf(1.0, 0.62, late)
	var intro := bubble_unlock_at(id)
	var t0 := maxf(intro, 0.0)
	var span := maxf(dur - t0, 1.0)
	var u := clampf((elapsed - t0) / span, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	if id == &"juice_blueberry":
		return lerpf(0.42, 1.0, u)
	if id == &"juice_lime":
		return lerpf(0.22, 1.0, u)
	if id == &"juice_lemon":
		return lerpf(0.10, 1.0, u)
	if id == &"juice_grape":
		return lerpf(0.04, 1.0, u)
	return 1.0


func _smooth_gate(elapsed: float, intro: float, fade: float, early: float) -> float:
	if elapsed <= intro:
		return early
	var u := clampf((elapsed - intro) / maxf(fade, 1.0), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	return lerpf(early, 1.0, u)


func farmer_alive_cap(elapsed: float) -> int:
	var t: GameTuning = Tuning.data if Tuning else null
	var intro := 38.0
	var early := 1
	if t:
		intro = t.farmer_intro_seconds
		early = maxi(t.farmer_early_cap, 0)
	if test_level:
		intro = 0.0
		early = maxi(early, 10)
	if elapsed <= intro:
		return early
	var peak_t := maxf(duration * 0.82, intro + 1.0)
	var u := clampf((elapsed - intro) / maxf(peak_t - intro, 1.0), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var human_share := 0.7
	var tot := 0.0
	var humans := 0.0
	for i in mix_ids.size():
		var w := mix_weights[i] if i < mix_weights.size() else 1.0
		tot += w
		if is_human(mix_ids[i]):
			humans += w
	if tot > 0.0:
		human_share = humans / tot
	var peak := int(round(float(max_alive) * human_share))
	return maxi(early, int(round(lerpf(float(early), float(maxi(peak, early + 1)), u))))


func _fallback_bubble() -> StringName:
	for id in mix_ids:
		if mix_kind(id) == &"bubble":
			return id
	if mix_ids.is_empty():
		return &"farmer"
	return mix_ids[0]


func _next_bubble(id: StringName) -> StringName:
	if id == &"juice_strawberry":
		return &"juice_blueberry"
	if id == &"juice_blueberry":
		return &"juice_lime"
	if id == &"juice_lime":
		return &"juice_lemon"
	if id == &"juice_lemon":
		return &"juice_grape"
	return id


func _bump_bubble(id: StringName, rng: RandomNumberGenerator, elite_chance: float, elapsed: float = 0.0) -> StringName:
	if elite_chance <= 0.0 or mix_kind(id) != &"bubble":
		return id
	if rng.randf() > elite_chance:
		return id
	var nxt := _next_bubble(id)
	if nxt == id or not mix_ids.has(nxt):
		return id
	var intro := bubble_unlock_at(nxt)
	if intro > 0.0 and elapsed < intro:
		return id
	return nxt


func pick_enemy_id(rng: RandomNumberGenerator, elapsed: float = 0.0, farmer_alive: int = 0, elite_chance: float = 0.0, chick_alive: int = 0) -> StringName:
	if mix_ids.is_empty():
		return &"farmer"
	var total := 0.0
	var weighted: PackedFloat32Array = PackedFloat32Array()
	weighted.resize(mix_ids.size())
	var bubble_w := 1.0
	if Tuning and Tuning.data:
		bubble_w = Tuning.data.bubble_spawn_weight
	var cap := farmer_alive_cap(elapsed)
	var humans_blocked := farmer_alive >= cap
	var chick_cap := 10
	if chick_cap_override >= 0:
		chick_cap = chick_cap_override
	elif Tuning and Tuning.data:
		chick_cap = maxi(Tuning.data.chick_alive_cap, 0)
	var chicks_blocked := chick_alive >= chick_cap
	for i in mix_ids.size():
		var w := mix_weights[i] if i < mix_weights.size() else 1.0
		var id: StringName = mix_ids[i]
		if mix_kind(id) == &"bubble":
			w *= bubble_w
		w *= _phase_mult(id, elapsed)
		if humans_blocked and is_human(id):
			w = 0.0
		if chicks_blocked and mix_kind(id) == &"chick":
			w = 0.0
		weighted[i] = maxf(w, 0.0)
		total += weighted[i]
	if total <= 0.001:
		return _bump_bubble(_fallback_bubble(), rng, elite_chance, elapsed)
	var r := rng.randf() * total
	var acc := 0.0
	var picked: StringName = mix_ids[mix_ids.size() - 1]
	for i in mix_ids.size():
		acc += weighted[i]
		if r <= acc:
			picked = mix_ids[i]
			break
	return _bump_bubble(picked, rng, elite_chance, elapsed)
