class_name TdWaveDef
extends Resource

@export var id: StringName = &"farm_march"
@export var display_name: String = "Farm March"
@export var entries: Array[TdSpawnEntry] = []
## 0 keeps the march as the entries above. A seeded march rolls mixes per wave.
@export var wave_count: int = 0
@export var boss_wave: int = -1
@export var boss_id: StringName = &""
@export var seeded: bool = false
@export var mixes: Array[TdWaveMix] = []
