class_name WeaponRuntime
extends RefCounted
## Resolved combat stats for the current run's path ranks.

var damage: float = 5.0
var fire_rate: float = 2.15
var attack_range: float = 250.0
var projectile_speed: float = 480.0
var chain_hops: int = 0
var drones: int = 0
var pierce: int = 0
var splash_radius: float = 0.0
var stun_chance: float = 0.0
var mark_chance: float = 0.0
var disintegrate_chance: float = 0.0
var freeze_chance: float = 0.0
var bolt_scale: float = 1.0
var arc_width: float = 1.0
var crackling: bool = false
var hit_shake: float = 0.0
var fork_arcs: bool = false
var overload_pop: bool = false
var chain_explode: bool = false
var double_shot: bool = false
var burst_count: int = 3
var orbit_speed: float = 1.4
var orbit_radius: float = 180.0
var charge_time: float = 0.0
var blink_time: float = 1.2
var grenade_count: int = 1
var arc_time: float = 0.5
var knock_force: float = 150.0
var pool_time: float = 0.0
var pool_tick: float = 0.35
var pool_dps: float = 0.0
var blob_count: int = 1
var slow_remain: float = 0.7
var puddle_radius: float = 34.0
var acid: bool = false
var stuck_bonus: float = 0.0
var dart_count: int = 1
var homing: bool = false
var crit_chance: float = 0.0
var uplink: bool = false
var saucer_count: int = 1
var beam_width: float = 12.0
var linger_burn: bool = false
var abduct_on_kill: bool = false
var abduct_chance: float = 0.0
var flags: Dictionary = {}
var params: Dictionary = {}
var is_main: bool = false
var picks: int = 0
var shot_index: int = 0


func has_flag(f: StringName) -> bool:
	return bool(flags.get(String(f), false))


func param(key: String, default: float = 0.0) -> float:
	return float(params.get(key, default))


func epic_scale() -> float:
	if not is_main or Tuning.data == null:
		return 1.0
	return Tuning.data.epic_main_damage_mult
