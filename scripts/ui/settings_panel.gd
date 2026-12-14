class_name SettingsPanel
extends Control
## Shared title + pause audio panel. Persists to `user://settings.cfg` via Game.
## Master bus scales Music and SFX (effective = master × bus).

@onready var master_s: HSlider = $VBox/Master/Slider
@onready var music_s: HSlider = $VBox/Music/Slider
@onready var sfx_s: HSlider = $VBox/Sfx/Slider
@onready var ui_s: HSlider = $VBox/Ui/Slider
@onready var numbers: CheckButton = $VBox/DamageNumbers
@onready var shake: CheckButton = $VBox/ScreenShake
@onready var master_v: Label = $VBox/Master/Value
@onready var music_v: Label = $VBox/Music/Value
@onready var sfx_v: Label = $VBox/Sfx/Value
@onready var ui_v: Label = $VBox/Ui/Value


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_style()
	_sync_from_game()
	master_s.value_changed.connect(_on_master)
	music_s.value_changed.connect(_on_music)
	sfx_s.value_changed.connect(_on_sfx)
	ui_s.value_changed.connect(_on_ui)
	for slider in [master_s, music_s, sfx_s, ui_s]:
		slider.drag_ended.connect(_on_slider_released)
		slider.mouse_entered.connect(func() -> void: AudioMgr.play_ui_hover())
	numbers.toggled.connect(_on_numbers)
	shake.toggled.connect(_on_shake)
	numbers.mouse_entered.connect(func() -> void: AudioMgr.play_ui_hover())
	shake.mouse_entered.connect(func() -> void: AudioMgr.play_ui_hover())
	_wire_focus()


func refresh() -> void:
	_sync_from_game()


func _sync_from_game() -> void:
	master_s.set_value_no_signal(Game.master_volume)
	music_s.set_value_no_signal(Game.music_volume)
	sfx_s.set_value_no_signal(Game.sfx_volume)
	ui_s.set_value_no_signal(Game.ui_volume)
	numbers.set_pressed_no_signal(Game.damage_numbers)
	shake.set_pressed_no_signal(Game.screen_shake)
	_pct(master_v, master_s.value)
	_pct(music_v, music_s.value)
	_pct(sfx_v, sfx_s.value)
	_pct(ui_v, ui_s.value)


func _on_master(v: float) -> void:
	Game.master_volume = v
	Game.apply_volumes()
	Game.save_settings()
	_pct(master_v, v)


func _on_music(v: float) -> void:
	Game.music_volume = v
	Game.apply_volumes()
	Game.save_settings()
	_pct(music_v, v)


func _on_sfx(v: float) -> void:
	Game.sfx_volume = v
	Game.apply_volumes()
	Game.save_settings()
	_pct(sfx_v, v)


func _on_slider_released(_changed: bool) -> void:
	AudioMgr.play_ui()


func _on_ui(v: float) -> void:
	Game.ui_volume = v
	Game.apply_volumes()
	Game.save_settings()
	_pct(ui_v, v)


func _on_numbers(on: bool) -> void:
	Game.damage_numbers = on
	Tuning.data.damage_numbers = on
	Game.save_settings()
	AudioMgr.play_ui()


func _on_shake(on: bool) -> void:
	Game.screen_shake = on
	Game.save_settings()
	AudioMgr.play_ui()


func _pct(lab: Label, v: float) -> void:
	if lab:
		lab.text = "%d%%" % int(round(v * 100.0))


func _wire_focus() -> void:
	for s in [master_s, music_s, sfx_s, ui_s]:
		s.focus_mode = Control.FOCUS_ALL
	numbers.focus_mode = Control.FOCUS_ALL
	shake.focus_mode = Control.FOCUS_ALL
	master_s.focus_neighbor_bottom = music_s.get_path()
	music_s.focus_neighbor_top = master_s.get_path()
	music_s.focus_neighbor_bottom = sfx_s.get_path()
	sfx_s.focus_neighbor_top = music_s.get_path()
	sfx_s.focus_neighbor_bottom = ui_s.get_path()
	ui_s.focus_neighbor_top = sfx_s.get_path()
	ui_s.focus_neighbor_bottom = numbers.get_path()
	numbers.focus_neighbor_top = ui_s.get_path()
	numbers.focus_neighbor_bottom = shake.get_path()
	shake.focus_neighbor_top = numbers.get_path()
	shake.focus_neighbor_bottom = shake.get_path()
	master_s.focus_neighbor_top = master_s.get_path()
	for s in [master_s, music_s, sfx_s, ui_s]:
		s.focus_neighbor_left = s.get_path()
		s.focus_neighbor_right = s.get_path()


func _style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.20, 0.92)
	sb.border_color = Color("AFCEDB")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.anti_aliasing = true
	add_theme_stylebox_override("panel", sb)
	for lab in find_children("*", "Label", true, false):
		var l := lab as Label
		if l.get_theme_color("font_color") == Color.WHITE:
			l.add_theme_color_override("font_color", Color("F4E8D1"))
		l.add_theme_color_override("font_outline_color", Color("25354C"))
		l.add_theme_constant_override("outline_size", 4)
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0, 0, 0, 0)
	nsb.set_content_margin_all(4)
	var focus_box := nsb.duplicate() as StyleBoxFlat
	focus_box.border_color = Color("F3C75E")
	focus_box.set_border_width_all(2)
	focus_box.set_corner_radius_all(6)
	var hover_box := nsb.duplicate() as StyleBoxFlat
	hover_box.border_color = Color("AFCEDB")
	hover_box.set_border_width_all(2)
	hover_box.set_corner_radius_all(6)
	for toggle in [numbers, shake]:
		toggle.add_theme_stylebox_override("normal", nsb)
		toggle.add_theme_stylebox_override("pressed", nsb)
		toggle.add_theme_stylebox_override("hover", hover_box)
		toggle.add_theme_stylebox_override("focus", focus_box)
		toggle.add_theme_color_override("font_color", Color("AFCEDB"))
		toggle.add_theme_color_override("font_pressed_color", Color("F4E8D1"))
		toggle.add_theme_color_override("font_hover_color", Color("8CE8FF"))
		toggle.custom_minimum_size = Vector2(0, 28)
	for s in [master_s, music_s, sfx_s, ui_s]:
		s.custom_minimum_size = Vector2(160, 18)
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color("51BFB4")
		grab.border_color = Color("8CE8FF")
		grab.set_border_width_all(1)
		grab.set_corner_radius_all(6)
		grab.set_content_margin_all(4)
		var hi := grab.duplicate() as StyleBoxFlat
		hi.bg_color = Color("F3C75E")
		s.add_theme_stylebox_override("grabber_area", grab)
		s.add_theme_stylebox_override("grabber_area_highlight", hi)
		s.add_theme_stylebox_override("slider", _track())
		s.focus_entered.connect(_focus_slider.bind(s))
		s.focus_exited.connect(_blur_slider.bind(s))


func _focus_slider(slider: HSlider) -> void:
	var track := _track()
	track.border_color = Color("F3C75E")
	track.set_border_width_all(2)
	slider.add_theme_stylebox_override("slider", track)


func _blur_slider(slider: HSlider) -> void:
	slider.add_theme_stylebox_override("slider", _track())


func _track() -> StyleBoxFlat:
	var t := StyleBoxFlat.new()
	t.bg_color = Color("1A2433")
	t.border_color = Color("AFCEDB")
	t.set_border_width_all(1)
	t.set_corner_radius_all(6)
	t.content_margin_top = 4
	t.content_margin_bottom = 4
	return t
