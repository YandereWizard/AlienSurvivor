class_name DeathScreen
extends CanvasLayer

@onready var retry_btn: Button = $Root/Menu/Retry
@onready var title_btn: Button = $Root/Menu/Title
@onready var summary: Control = $Root/Summary

var progress: RoundProgress
var shot_hold: RoundProgress.Hold = RoundProgress.Hold.NONE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	if summary:
		summary.visible = false
	progress = RoundProgress.new()
	$Root.add_child(progress)
	progress.bind_menu($Root/Menu)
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
	if progress:
		progress.play(shot_hold)
