class_name LevelData
extends Resource
## One selectable run. Same farm map; mix and multipliers change per level.

@export var id: StringName = &"level_1"
@export var index: int = 1
@export var display_name: String = "Level 1"
@export var subtitle: String = "The Farm"
@export var blurb: String = "Pitchfork farmers. Survive until Ol' Betsy rolls in."
@export var duration: float = 90.0
@export var boss_bars: int = 1
@export var boss_name: String = "OL' BETSY"
@export var hp_mult: float = 1.0
@export var dmg_mult: float = 1.0
@export var speed_mult: float = 1.0
@export var spawn_interval_mult: float = 1.0
@export var wave_size_mult: float = 1.0
@export var max_alive: int = 48
@export var arena_size: float = 3840.0
@export var music_id: StringName = &"farm"
@export var show_police_cars: bool = false
@export var mix_ids: Array[StringName] = [&"farmer"]
@export var mix_weights: Array[float] = [1.0]
@export var cow_count: int = 6
@export var cow_health_drop_chance: float = 0.10


func pick_enemy_id(rng: RandomNumberGenerator) -> StringName:
	if mix_ids.is_empty():
		return &"farmer"
	var total := 0.0
	for w in mix_weights:
		total += w
	var r := rng.randf() * maxf(total, 0.001)
	var acc := 0.0
	for i in mix_ids.size():
		var w := mix_weights[i] if i < mix_weights.size() else 1.0
		acc += w
		if r <= acc:
			return mix_ids[i]
	return mix_ids[mix_ids.size() - 1]
