class_name CompanionPerk
extends Resource
## One class perk. In-run ranks live on Game; meta ranks are a later hook.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var max_rank: int = 1
@export var per_rank: float = 0.0
@export var permanent: bool = false
@export var source: String = "run" ## "run" now; "meta" later
