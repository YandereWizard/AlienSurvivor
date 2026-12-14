class_name TdWaveDef
extends Resource

@export var id: StringName = &"farm_march"
@export var display_name: String = "Farm March"
@export var entries: Array[TdSpawnEntry] = []
## 0 keeps the march as the entries above. A seeded march rolls mixes on every wave, including the opener.
@export var wave_count: int = 0
@export var boss_wave: int = -1
@export var boss_id: StringName = &""
@export var seeded: bool = false
@export var mixes: Array[TdWaveMix] = []
## Waves before this index only roll mixes at or under early_tier. 0 turns the gate off.
@export var early_until: int = 0
@export var early_tier: int = 3
## Scale on early-band counts for mixes at or under early_tier. 1.0 keeps the mix counts.
@export var early_clump: float = 1.0
## Minimum gap between bodies in a clump, as a multiple of sprite width. 1.0 sets them edge to edge.
@export var spacing_pad: float = 1.05
## A mix at or above this tier is a special. It shares the wave with a lower tier, not another special.
@export var special_tier: int = 6
## The second group stays within this many tiers of the first. 0 allows any open mix.
@export var pair_span: int = 1
## From this 0-based wave on, every roll also adds one special (tier >= special_tier). -1 adds none.
@export var special_from: int = -1
@export var boss_escort_id: StringName = &"farmer"
@export var boss_escort_count: int = 2
@export var boss_escort_spacing: float = 1.3
