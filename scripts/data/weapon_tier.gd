class_name WeaponTier
extends Resource
## One of five steps on a weapon path. Content is data-driven.

@export var id: StringName = &""
@export_range(1, 5) var tier: int = 1
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var budget: int = 3
## Additive/set stat deltas. Keys match WeaponRuntime fields, plus
## `damage_pct`, `fire_rate_mult`, and `*_set` (absolute assign).
@export var stats: Dictionary = {}
## Primary behaviour switch read via WeaponRuntime.has_flag.
@export var flag: StringName = &""
