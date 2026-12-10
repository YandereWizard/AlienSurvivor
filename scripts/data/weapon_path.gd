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
	text = text.replace("{charge_from}", charge_label(from_rank))
	text = text.replace("{charge_to}", charge_label(to_rank))
	text = text.replace("{blink_from}", blink_label(from_rank))
	text = text.replace("{blink_to}", blink_label(to_rank))
	if to_rank == 3 and milestone_3 != "":
		text += "  ★ " + milestone_3
	elif to_rank == 6 and milestone_6 != "":
		text += "  ★ " + milestone_6
	return text


static func charge_seconds(rank: int) -> float:
	var base := 0.18
	if Tuning and Tuning.data:
		base = Tuning.data.zapper_charge_time
	return base * (1.0 - float(clampi(rank, 0, 6)) / 6.0)


static func charge_label(rank: int) -> String:
	var s := charge_seconds(rank)
	if s <= 0.001:
		return "instant"
	return "%dms" % int(round(s * 1000.0))


static func blink_seconds(rank: int) -> float:
	return lerpf(1.2, 0.4, float(clampi(rank, 0, 6)) / 6.0)


static func blink_label(rank: int) -> String:
	return "%dms" % int(round(blink_seconds(rank) * 1000.0))
