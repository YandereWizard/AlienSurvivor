class_name DeathScreen
extends CanvasLayer

@onready var time_l: Label = $Root/Summary/Time
@onready var kills_l: Label = $Root/Summary/Kills
@onready var combo_l: Label = $Root/Summary/Combo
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
	retry_btn.grab_focus()
