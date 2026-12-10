class_name WeaponTier
extends Resource
## One of five steps on a weapon path. Content is data-driven.

@export var display_name: String = ""
@export var description: String = ""
## Additive stat deltas applied when this tier is owned. Keys match WeaponRuntime fields.
@export var stats: Dictionary = {}
## Optional behaviour switch (Acid Goo, Uplink, linger burn, …). Empty = stats only.
@export var flag: StringName = &""
