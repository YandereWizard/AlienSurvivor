class_name TdWaveMix
extends Resource
## One weighted group a seeded march can roll into a wave.
## tier 1 is the opening mix, 2 adds tanks, 3 adds elites.
## lane_bias: 0 every lane, 1 the whole group on one lane, 2 most of them on one lane.

@export var id: StringName = &"farmers"
@export var tier: int = 1
@export var weight: int = 1
@export var enemy_id: StringName = &"farmer"
@export var count_min: int = 4
@export var count_max: int = 6
@export var spacing: float = 0.75
@export var delay: float = 0.3
@export var lane_bias: int = 0
