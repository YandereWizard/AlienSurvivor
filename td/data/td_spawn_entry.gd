class_name TdSpawnEntry
extends Resource

@export var enemy_id: StringName = &"farmer"
@export var path_index: int = 0
@export var delay: float = 0.0
@export var count: int = 1
@export var spacing: float = 1.2
## Entries with the same wave index spawn together. 0 keeps the farm march as one wave.
@export var wave: int = 0
