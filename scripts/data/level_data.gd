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


func wave_times() -> PackedFloat32Array:
	if big_wave_times.size() > 0:
		return big_wave_times
	# Sensible defaults: L1 one mid-level surge, L2 two, L3 three, all before the boss.
	var n := clampi(index, 1, 3)
	var out := PackedFloat32Array()
	for i in n:
		out.append(duration * (float(i + 1) / float(n + 1)))
	return out


func pick_enemy_id(rng: RandomNumberGenerator) -> StringName:
	if mix_ids.is_empty():
		return &"farmer"
	var total := 0.0
	var weighted: PackedFloat32Array = PackedFloat32Array()
	weighted.resize(mix_ids.size())
	var bubble_w := 1.0
	if Tuning and Tuning.data:
		bubble_w = Tuning.data.bubble_spawn_weight
	for i in mix_ids.size():
		var w := mix_weights[i] if i < mix_weights.size() else 1.0
		if String(mix_ids[i]).begins_with("bubble"):
			w *= bubble_w
		weighted[i] = w
		total += w
	var r := rng.randf() * maxf(total, 0.001)
	var acc := 0.0
	for i in mix_ids.size():
		acc += weighted[i]
		if r <= acc:
			return mix_ids[i]
	return mix_ids[mix_ids.size() - 1]
