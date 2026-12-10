class_name VictoryScreen
extends CanvasLayer

@onready var headline: Label = $Root/Headline
@onready var time_l: Label = $Root/Summary/Time
@onready var kills_l: Label = $Root/Summary/Kills
@onready var combo_l: Label = $Root/Summary/Combo
@onready var meta_l: Label = $Root/Summary/Meta
@onready var unlock_l: Label = $Root/Summary/Unlock
@onready var retry_btn: Button = $Root/Menu/Retry
@onready var title_btn: Button = $Root/Menu/Title


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	retry_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.start_run(Game.selected_level_id)
	)
	title_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.go_title()
	)


func show_summary() -> void:
	var lv := Game.current_level
	headline.text = "LEVEL CLEAR"
	if lv:
		headline.text = "%s  CLEARED" % lv.display_name.to_upper()
	time_l.text = "TIME  %s" % Game.time_string()
	kills_l.text = "FARMERS ZAPPED  %d" % Game.kills
	combo_l.text = "BEST COMBO  x%d" % Game.best_combo
	meta_l.text = "META XP  +%d    PLAYER LV %d" % [int(round(Game.last_meta_award)), Meta.level]
	var nxt := LevelCatalog.next_id(Game.selected_level_id)
	if nxt != &"":
		var nd := LevelCatalog.get_data(nxt)
		unlock_l.text = "UNLOCKED  %s" % (nd.display_name if nd else String(nxt))
	else:
		unlock_l.text = "ALL TEST LEVELS COMPLETE"
	AudioMgr.play(&"victory", 0.0, -4.0)
	retry_btn.call_deferred("grab_focus")
