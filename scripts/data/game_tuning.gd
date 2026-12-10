class_name GameTuning
extends Resource
## Single live-tweakable knobs file. Bound to the F1 debug panel.

@export_group("Player")
@export var player_speed: float = 168.0
@export var player_accel: float = 2600.0
@export var player_friction: float = 3000.0
@export var player_turn_accel: float = 4200.0
@export var player_max_hp: float = 5.0
@export var player_iframes: float = 0.65

@export_group("Zapper")
@export var zapper_damage: float = 9.0
@export var zapper_fire_rate: float = 3.4
@export var zapper_range: float = 290.0
@export var zapper_bolt_speed: float = 560.0
@export var zapper_chain_enabled: bool = false
@export var zapper_chain_targets: int = 2
@export var zapper_chain_range: float = 150.0
@export var zapper_chain_falloff: float = 0.72

@export_group("Farmer")
@export var farmer_max_hp: float = 72.0
@export var farmer_speed: float = 76.0
@export var farmer_limp_speed: float = 46.0
@export var farmer_damage: float = 1.0
@export var farmer_attack_range: float = 58.0
@export var farmer_windup: float = 0.42
@export var farmer_jab: float = 0.20
@export var farmer_jab_reach: float = 20.0
@export var farmer_attack_cooldown: float = 0.90
@export var farmer_xp: float = 7.0
@export var stun_time: float = 0.55
@export var farmer_separation: float = 30.0
@export var farmer_separation_force: float = 150.0
@export var farmer_wobble: float = 0.18

@export_group("Damage Stages")
@export_range(0.2, 0.9, 0.01) var stage2_hp_ratio: float = 0.66
@export var stage1_flash_duration: float = 0.08
@export var stage1_recoil: float = 20.0
@export var stage1_squash: float = 0.20
@export var stage1_stagger: float = 0.11
@export var stage1_sparks: int = 7
@export var stage2_wobble: float = 0.38
@export var stage2_smoke: int = 5
@export var stage2_hat_pop_delay: float = 0.18
@export var stage3_skeleton_time: float = 0.50
@export var stage3_burst_particles: int = 26
@export var kill_finisher: String = "weapon"
@export var disintegrate_flickers: int = 6
@export var disintegrate_flicker_s: float = 0.16
@export var disintegrate_hold_s: float = 0.55
@export var cooked_time: float = 0.55

@export_group("Juice")
@export var hitstop_kill_ms: float = 58.0
@export var hitstop_big_hit_ms: float = 42.0
@export var hitstop_timescale: float = 0.07
@export var knockback_hit: float = 95.0
@export var knockback_kill: float = 170.0
@export var knockback_decay: float = 11.0
@export var shake_hit: float = 2.0
@export var shake_kill: float = 4.2
@export var shake_max: float = 5.5
@export var shake_decay: float = 9.0
@export var damage_numbers: bool = true
@export var combo_window: float = 2.0
@export var combo_decay_interval: float = 0.35
@export var combo_mischief: int = 10
@export var combo_smug: int = 25
@export var combo_evil: int = 50

@export_group("Waves")
@export var wave_start_count: int = 8
@export var wave_interval_start: float = 6.0
@export var wave_interval_min: float = 1.55
@export var wave_ramp_seconds: float = 221.0
@export var max_alive: int = 56
@export var spawn_margin: float = 96.0
@export var arena_size: float = 12000.0
@export var boss_hp_per_bar: float = 420.0
@export var boss_telegraph: float = 1.0
@export var ufo_interval_min: float = 90.0
@export var ufo_interval_max: float = 120.0
@export var ufo_channel: float = 2.5
@export var ufo_flight: float = 6.0
@export var ufo_speed_mult: float = 1.6
@export var ufo_boss_chip: float = 28.0
@export var ufo_land_iframes: float = 1.0
@export var buff_channel: float = 2.5
@export var chick_intro_seconds: float = 42.0
@export var chick_alive_cap: int = 10
@export var chick_hp: float = 6.0
@export var chick_speed: float = 118.0
@export var chick_xp: float = 3.0
@export var chicken_hop_windup: float = 0.9
@export var chicken_hop_air: float = 0.42
@export var chicken_lay_cd: float = 2.2
@export var chicken_egg_time: float = 6.0
@export var chicken_egg_step: float = 1.25
@export var chicken_egg_hatch_max: int = 5
@export var chicken_egg_hp: float = 8.0
@export var chicken_egg_cap: int = 6
@export var chicken_baby_cap: int = 10
@export var cow_max_hp: float = 64.0
@export var bubble_spawn_weight: float = 2.25
@export var bubble_size_mult: float = 0.36
@export var zapper_charge_time: float = 0.18
@export var bubble_speed_mult: float = 1.18
@export var farmer_intro_seconds: float = 38.0
@export var farmer_early_cap: int = 1
@export var farmer_early_weight: float = 0.06
@export var armed_intro_seconds: float = 50.0
@export var police_intro_seconds: float = 58.0
@export var enemy_phase_in_seconds: float = 55.0
@export var bubble_early_bonus: float = 1.55
@export var director_enabled: bool = true
@export var director_max_boost: float = 1.35
@export var director_floor: float = 0.70
@export var director_hit_hold: float = 0.70
@export var director_hit_hold_seconds: float = 3.5
@export var director_lerp_seconds: float = 3.5
@export var director_damage_window: float = 10.0
@export var director_struggle_hp: float = 0.4
@export var director_elite_bonus: float = 0.14

@export_group("Weapon Progression")
@export var main_weapon_damage_mult: float = 2.4
@export var extra_weapon_damage_mult: float = 1.0
@export var main_tier_scale: float = 1.0
@export var extra_tier_scale: float = 1.0
@export var epic_main_damage_mult: float = 0.75
@export var weapon_pick_cap: int = 6
@export var path_tier_count: int = 5
## MAIN damage multiplier by picks 0..6 (doc §7).
@export var main_dmg_curve: PackedFloat32Array = PackedFloat32Array([2.40, 2.00, 1.65, 1.35, 1.10, 0.95, 0.90])

@export_group("XP")
@export var xp_base: float = 6.0
@export var xp_exponent: float = 1.18
@export var pickup_radius: float = 78.0
@export var gem_magnet: float = 260.0
