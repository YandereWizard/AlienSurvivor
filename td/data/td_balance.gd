class_name TdBalance
extends Resource
## Tunable tower-defense numbers. Edit res://td/data/balance.tres.
## wipe_* is the all-downed recovery Phillip picked: next prep, 40% HP, 10% core.
## Scrap is each player's own wallet. Gold is the shared tower wallet.

@export var core_max_hp: float = 100.0
@export var snapshot_hz: float = 20.0
@export var net_port: int = 24590
@export var max_players: int = 4
@export var player_radius: float = 14.0
@export var sell_gold_refund: float = 0.70
@export var sell_xp_refund: float = 0.50
@export var starting_gold: int = 450
@export var starting_scrap: int = 0
@export var scrap_per_kill: int = 2
@export var upgrade_damage_mul: float = 1.35
@export var max_tower_rank: int = 3
@export var child_spread: float = 64.0
@export var child_spread_time: float = 0.75
@export var wipe_core_fraction: float = 0.10
@export var wipe_revive_hp_fraction: float = 0.40
@export var tower_xp_per_damage: float = 1.0
@export var tower_xp_per_kill: float = 12.0
@export var tower_xp_per_slow: float = 6.0
@export var tower_xp_level_base: int = 45
@export var tower_xp_level_step: int = 30
@export var evo_level: int = 8
@export var evo_gold: int = 3000
