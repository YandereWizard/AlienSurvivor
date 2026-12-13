class_name TdBalance
extends Resource
## Tunable tower-defense numbers. Edit res://td/data/balance.tres.
## wipe_* is the recommended all-downed recovery (see docs/TD_PLAN.md).
## Nothing in gameplay reads wipe_* until that recovery is implemented.

@export var core_max_hp: float = 100.0
@export var snapshot_hz: float = 20.0
@export var net_port: int = 24590
@export var max_players: int = 4
@export var player_radius: float = 14.0
@export var sell_gold_refund: float = 0.70
@export var sell_xp_refund: float = 0.50
@export var wipe_core_fraction: float = 0.10
@export var wipe_revive_hp_fraction: float = 0.40
