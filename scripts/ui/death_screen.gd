class_name DeathScreen
extends CanvasLayer

@onready var time_l: Label = $Root/Summary/Time
@onready var kills_l: Label = $Root/Summary/Kills
@onready var combo_l: Label = $Root/Summary/Combo
@onready var meta_l: Label = $Root/Summary/Meta
@onready var meta_bar: ProgressBar = $Root/Summary/MetaBar
@onready var retry_btn: Button = $Root/Menu/Retry
@onready var title_btn: Button = $Root/Menu/Title


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	retry_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.start_run()
	)
	title_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.go_title()
	)


func show_summary() -> void:
	time_l.text = "TIME  %s" % Game.time_string()
	kills_l.text = "FARMERS ZAPPED  %d" % Game.kills
	combo_l.text = "BEST COMBO  x%d" % Game.best_combo
	var award := Game.last_meta_award
	var lv_now := Meta.level
	var need := Meta.xp_to_next()
	meta_l.text = "META XP  +%d    PLAYER LV %d" % [int(round(award)), lv_now]
	if Game.last_meta_gained_levels > 0:
		meta_l.text += "  (+%d)" % Game.last_meta_gained_levels
	meta_bar.max_value = maxf(need, 1.0)
	meta_bar.value = 0.0
	retry_btn.grab_focus()
	_animate_fill(Meta.xp, need)


func _animate_fill(target: float, need: float) -> void:
	meta_bar.max_value = maxf(need, 1.0)
	var tw := create_tween()
	tw.tween_property(meta_bar, "value", target, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	AudioMgr.play(&"meta_fill", 0.0, -6.0)
