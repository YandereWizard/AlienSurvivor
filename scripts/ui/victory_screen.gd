class_name VictoryScreen
extends CanvasLayer

@onready var headline: Label = $Root/Headline
@onready var unlock_l: Label = $Root/Summary/Unlock
@onready var retry_btn: Button = $Root/Menu/Retry
@onready var title_btn: Button = $Root/Menu/Title
@onready var summary: Control = $Root/Summary

var progress: RoundProgress
var shot_hold: RoundProgress.Hold = RoundProgress.Hold.NONE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.apply_tree(self)
	for n in ["Time", "Kills", "Combo", "Meta"]:
		var lab := summary.get_node_or_null(n) as CanvasItem
		if lab:
			lab.visible = false
	progress = RoundProgress.new()
	$Root.add_child(progress)
	progress.bind_menu($Root/Menu)
	retry_btn.pressed.connect(func() -> void:
		AudioMgr.play_ui()
		get_tree().paused = false
		Game.start_run(Game.selected_level_id)
	)
	var companions_btn := $Root/Menu.get_node_or_null("Companions") as Button
	if companions_btn:
		companions_btn.pressed.connect(func() -> void:
			AudioMgr.play_ui()
			get_tree().paused = false
			Game.go_companions()
		)
	title_btn.pressed.connect(_to_title)
	_wire_end_focus()


func _wire_end_focus() -> void:
	var companions_btn := $Root/Menu.get_node_or_null("Companions") as Button
	UiStyle.wire_vertical([retry_btn, companions_btn, title_btn])


func _to_title() -> void:
	AudioMgr.play_ui()
	get_tree().paused = false
	Game.go_title()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if progress and not progress.done:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_to_title()
		get_viewport().set_input_as_handled()


func show_summary() -> void:
	var lv := Game.current_level
	headline.text = "LEVEL CLEAR"
	if lv:
		headline.text = "%s  CLEARED" % lv.display_name.to_upper()
	var nxt := LevelCatalog.next_id(Game.selected_level_id)
	if nxt != &"":
		var nd := LevelCatalog.get_data(nxt)
		unlock_l.text = "UNLOCKED  %s" % (nd.display_name if nd else String(nxt))
	else:
		unlock_l.text = "ALL TEST LEVELS COMPLETE"
	AudioMgr.play(&"victory", 0.0, -4.0)
	if progress:
		progress.play(shot_hold)
