class_name UpgradesScreen
extends Control
## Dedicated title-menu meta shop. Back returns to the title scene.

@onready var status: Label = $Panel/Status
@onready var list: VBoxContainer = $Panel/List
@onready var refund_btn: Button = $Panel/Buttons/Refund
@onready var reset_btn: Button = $Panel/Buttons/Reset
@onready var back_btn: Button = $Panel/Buttons/Back

const IDS := ["max_health", "pickup_radius", "xp_value"]
const LABELS := {
	"max_health": "Max Health",
	"pickup_radius": "Pickup Radius",
	"xp_value": "XP Value",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	get_tree().paused = false
	Engine.time_scale = 1.0
	refund_btn.pressed.connect(_on_refund)
	reset_btn.pressed.connect(_on_reset)
	back_btn.pressed.connect(_on_back)
	if not Meta.changed.is_connected(_rebuild):
		Meta.changed.connect(_rebuild)
	_rebuild()
	back_btn.grab_focus()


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
	list.add_child(_plasma_row())
	if Meta.plasma_unlocked:
		list.add_child(_heavy_toggle())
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


func _plasma_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab := Label.new()
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Meta.plasma_unlocked:
		lab.text = "Plasma Weapon  UNLOCKED"
	else:
		var need := Meta.catalog.plasma_min_level
		lab.text = "Plasma Weapon  (account lv %d, %d pts)" % [need, Meta.catalog.plasma_cost]
	row.add_child(lab)
	var b := Button.new()
	if Meta.plasma_unlocked:
		b.text = "OWNED"
		b.disabled = true
	else:
		b.text = "BUY  %d" % Meta.cost_for("plasma")
		b.disabled = not Meta.can_buy("plasma")
		b.pressed.connect(func() -> void:
			AudioMgr.play_ui()
			Meta.buy("plasma")
		)
	row.add_child(b)
	return row


func _heavy_toggle() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab := Label.new()
	lab.text = "Heavy slot"
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lab)
	var g := Button.new()
	g.text = "GRENADE"
	g.toggle_mode = true
	g.button_pressed = Meta.heavy_slot() == &"grenade"
	g.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.set_heavy_slot(&"grenade")
	)
	row.add_child(g)
	var p := Button.new()
	p.text = "PLASMA"
	p.toggle_mode = true
	p.button_pressed = Meta.heavy_slot() == &"disintegrator"
	p.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		Meta.set_heavy_slot(&"disintegrator")
	)
	row.add_child(p)
	return row


func _on_refund() -> void:
	AudioMgr.play_ui()
	Meta.refund_all()


func _on_reset() -> void:
	AudioMgr.play_ui()
	Meta.reset_all()


func _on_back() -> void:
	AudioMgr.play_ui()
	Game.go_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_back()
		get_viewport().set_input_as_handled()
