class_name MetaCatalog
extends Resource

@export var version: int = 1
@export var max_level: int = 20
@export var xp_base: float = 54.0
@export var xp_per_level_scale: float = 1.15
@export var run_xp_per_kill: float = 5.0
@export var run_xp_per_second: float = 0.7
@export var health_max_rank: int = 3
@export var health_costs: Array[int] = [1, 1, 2]
@export var pickup_max_rank: int = 5
@export var pickup_costs: Array[int] = [1, 1, 1, 2, 2]
@export var pickup_pct_per_rank: float = 0.18
@export var xp_value_max_rank: int = 5
@export var xp_value_costs: Array[int] = [1, 1, 1, 2, 2]
@export var xp_value_pct_per_rank: float = 0.12
@export var helmet_pip_cap: int = 8
@export var plasma_cost: int = 3
@export var plasma_min_level: int = 6
