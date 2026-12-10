class_name WeaponPath
extends Resource
## One of three per-weapon upgrade tracks. Rank 0–`max_rank`.

@export var id: StringName = &"damage"
@export var display_name: String = "More Damage"
@export var max_rank: int = 6
@export var per_rank: float = 1.0
@export var card_line: String = "+1"
@export var milestone_3: String = ""
@export var milestone_6: String = ""


func line_for(from_rank: int) -> String:
	var to_rank := from_rank + 1
	var text := card_line
	text = text.replace("{from}", str(from_rank))
	text = text.replace("{to}", str(to_rank))
	text = text.replace("{delta}", str(per_rank))
	if to_rank == 3 and milestone_3 != "":
		text += "  ★ " + milestone_3
	elif to_rank == 6 and milestone_6 != "":
		text += "  ★ " + milestone_6
	return text
