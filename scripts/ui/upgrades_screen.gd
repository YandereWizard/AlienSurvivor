class_name UpgradesScreen
extends Control
## Title-menu meta shop. Three upgrades, refund, reset.

@onready var status: Label = $Panel/Status
@onready var list: VBoxContainer = $Panel/List
@onready var refund_btn: Button = $Panel/Buttons/Refund
@onready var reset_btn: Button = $Panel/Buttons/Reset
@onready var close_btn: Button = $Panel/Buttons/Close

const IDS := ["max_health", "pickup_radius", "xp_value"]
const LABELS := {
	"max_health": "Max Health",
	"pickup_radius": "Pickup Radius",
	"xp_value": "XP Value",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	refund_btn.pressed.connect(_on_refund)
	reset_btn.pressed.connect(_on_reset)
	close_btn.pressed.connect(func() -> void: visible = false)
	if not Meta.changed.is_connected(_rebuild):
		Meta.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	status.text = "PLAYER LV %d    POINTS %d    XP %d / %d" % [
		Meta.level,
		Meta.points,
		int(Meta.xp),
		int(Meta.xp_to_next()),
	]
	for c in list.get_children():
		c.queue_free()
	for id in IDS:
		list.add_child(_row(id))
	UiStyle.apply_tree(list)


func _row(id: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab := Label.new()
	var rank := int(Meta.ranks.get(id, 0))
	var mx := Meta.max_rank(id)
	var extra := ""
	match id:
		"max_health":
			extra = "+%d pip  (helmet %d)" % [rank, Meta.helmet_pips()]
		"pickup_radius":
			extra = "+%d%%" % int(round(Meta.catalog.pickup_pct_per_rank * 100.0 * rank))
		"xp_value":
			extra = "+%d%%" % int(round(Meta.catalog.xp_value_pct_per_rank * 100.0 * rank))
	lab.text = "%s  %d/%d  %s" % [LABELS.get(id, id), rank, mx, extra]
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lab)
	var cost := Meta.cost_for(id)
	var b := Button.new()
	if rank >= mx:
		b.text = "MAX"
		b.disabled = true
	else:
		b.text = "BUY  %d" % cost
		b.disabled = not Meta.can_buy(id)
	b.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.buy(id)
	)
	row.add_child(b)
	return row


func _on_refund() -> void:
	AudioMgr.play_ui()
	Meta.refund_all()


func _on_reset() -> void:
	AudioMgr.play_ui()
	Meta.reset_all()
