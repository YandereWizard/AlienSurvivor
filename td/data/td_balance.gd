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
## Placed towers this player owns. Draft "extra placement" cards add on top.
@export var max_towers_per_player: int = 3
## Each level above 1. 0.03 is +3% damage. Rate stays 0 unless you want fire rate instead.
@export var tower_level_damage: float = 0.03
@export var tower_level_rate: float = 0.0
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
## Tier-3 finale. Overrides the recipe when this is above 0.
@export var evo_gold: int = 1500
## Cross evolutions, one price per tower in catalog order.
## machine gun, cannon, frost, tesla, flamethrower.
@export var evo_cross_gold: PackedInt32Array = PackedInt32Array([600, 675, 750, 825, 900])
## Player level comes from that player's own towers.
@export var player_xp_per_damage: float = 0.15
@export var player_xp_per_kill: float = 6.0
@export var player_xp_per_slow: float = 4.0
@export var player_xp_level_base: int = 80
@export var player_xp_level_step: int = 45
## Host rolls a fresh gap in this range after every draft, and once at spawn.
@export var draft_gap_min: int = 2
@export var draft_gap_max: int = 6
@export var perk_frost_slow: float = 0.10
@export var perk_range: float = 0.05
@export var perk_damage: float = 0.08
@export var perk_rate: float = 0.06
## Empty means every tower is available at the start of the run.
@export var starter_towers: PackedStringArray = PackedStringArray([
	"machine_gun", "cannon", "frost", "tesla", "flamethrower",
])
## Each player after the first. 0 leaves a solo match on the raw stats.
## HP and speed hit enemies as they spawn. Gold hits the bounty. Core HP
## scales the shared base, then team rewards multiply that.
@export var hp_per_extra_player: float = 0.0
@export var speed_per_extra_player: float = 0.0
@export var gold_per_extra_player: float = 0.0
@export var core_per_extra_player: float = 0.0


func hp_mul(player_count: int) -> float:
	return _squad(hp_per_extra_player, player_count)


func speed_mul(player_count: int) -> float:
	return _squad(speed_per_extra_player, player_count)


func gold_mul(player_count: int) -> float:
	return _squad(gold_per_extra_player, player_count)


func core_mul(player_count: int) -> float:
	return _squad(core_per_extra_player, player_count)


func _squad(per_extra: float, player_count: int) -> float:
	return 1.0 + per_extra * float(maxi(player_count, 1) - 1)
