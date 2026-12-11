class_name DamageProfile
extends Resource
## Progressive damage presentation for one enemy type.
## Stage 1: HP above stage2_hp_ratio. Stage 2: at or below. Stage 3: the killing blow.

@export_range(0.2, 0.9, 0.01) var stage2_hp_ratio: float = 0.66

@export_group("Stage 1 — nick")
@export var s1_flash: float = 0.08
@export var s1_recoil: float = 20.0
@export var s1_squash: float = 0.20
@export var s1_stagger: float = 0.11
@export var s1_sparks: int = 7
@export var s1_sound: StringName = &"hit"

@export_group("Stage 2 — coming apart")
@export var s2_wobble: float = 0.38
@export var s2_smoke: int = 5
@export var s2_hat_pop_delay: float = 0.18
@export var s2_tint: Color = Color(0.92, 0.72, 0.78, 1)
@export var s2_sound: StringName = &"hat_pop"

@export_group("Stage 3 — zapper kill")
@export var s3_skeleton_time: float = 0.35
@export var s3_burst_particles: int = 26
@export var s3_sound: StringName = &"electric_burst"
@export var s3_kill_effect: StringName = &"electric"
