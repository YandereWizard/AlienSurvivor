class_name TdRewardBook
extends Resource
## The reward pools for a cleared map. The host draws offer_count entries
## from each pool with a seeded RNG so every peer can recompute the same cards.

@export var offer_count: int = 3
@export var vote_seconds: float = 20.0
@export var pick_seconds: float = 20.0
@export var summary_seconds: float = 12.0
@export var team: Array[TdRewardDef] = []
@export var personal: Array[TdRewardDef] = []
