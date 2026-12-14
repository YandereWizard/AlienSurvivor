class_name TdWaveMix
extends Resource
## One weighted group a seeded march can roll into a wave.
## tier follows the juice shells: 1 strawberry, 2 blueberry, 3 lime,
## 4 lemon, 5 grape. 6 is a plain special, 7 a tank, 8 an elite.
## lane_bias: 0 every lane, 1 the whole group on one lane, 2 most of them on one lane.

@export var id: StringName = &"farmers"
@export var tier: int = 1
@export var weight: int = 1
@export var enemy_id: StringName = &"farmer"
@export var count_min: int = 4
@export var count_max: int = 6
## Bodies added for each wave after unlock_wave. The ramp lives on the mix.
@export var per_wave: float = 0.0
## Hard cap on the rolled count. 0 means no cap.
@export var count_cap: int = 0
## First 0-based wave index that can roll this mix.
@export var unlock_wave: int = 0
## Weight used once wave_index reaches late_at. -1 keeps the base weight.
@export var late_weight: int = -1
@export var late_at: int = 0
@export var spacing: float = 0.75
@export var delay: float = 0.3
@export var lane_bias: int = 0
