class_name CompanionPerk
extends Resource
## One class perk. Meta ranks persist on Meta; in-run cards add leftover ranks.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var max_rank: int = 1
@export var per_rank: float = 0.0
@export var permanent: bool = true
@export var source: String = "meta" ## "meta" shop; in-run cards still add leftover ranks
@export var costs: Array[int] = []
@export var requires_id: StringName = &""
@export var in_run: bool = false ## In-run level-up cards. Meta shop lists every perk.


func cost_for_next(current_rank: int) -> int:
	if current_rank < 0 or current_rank >= max_rank:
		return 0
	if current_rank < costs.size():
		return int(costs[current_rank])
	if max_rank <= 1:
		return 3
	return current_rank + 1
