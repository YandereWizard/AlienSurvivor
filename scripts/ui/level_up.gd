class_name LevelUp
extends CanvasLayer
## Vampire Survivors-style pause: 3 random weapon / path cards.

signal closed

@onready var flash: ColorRect = $Flash
@onready var headline: Label = $Root/Headline
@onready var cards: HBoxContainer = $Root/Cards


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UiStyle.apply_tree(self)


func offer(choices: Array[Dictionary]) -> void:
	visible = true
	HitStop.cancel()
	Engine.time_scale = 1.0
	get_tree().paused = true
	if cards:
		cards.clip_contents = false
	AudioMgr.play(&"level_up", 0.02, -4.0)
	AudioMgr.duck(0.32, 120.0)
	_flash()
	headline.text = "LEVEL %d" % Game.run_level
	for c in cards.get_children():
		c.queue_free()
	for i in mini(3, choices.size()):
		cards.add_child(_make_card(choices[i], i))
	UiStyle.apply_tree(cards)


func _flash() -> void:
	flash.visible = true
	flash.modulate = Color(0.55, 0.9, 1.0, 0.85)
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: flash.visible = false)


func _make_card(offer: Dictionary, idx: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(280, 300)
	b.clip_contents = false
	b.clip_text = false
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_top = 10
	col.offset_right = -12
	col.offset_bottom = -10
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tag := Label.new()
	if bool(offer.get("is_new", false)):
		tag.text = "NEW WEAPON"
	elif StringName(offer.get("id", &"")) == &"heal":
		tag.text = "HEAL"
	else:
		var from_r := int(offer.get("from", 0))
		var to_r := int(offer.get("next", from_r + 1))
		tag.text = "%s  %d → %d" % [String(offer.get("weapon_name", "")), from_r, to_r]
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 13)
	col.add_child(tag)

	var icon_path := String(offer.get("icon", ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var tex := TextureRect.new()
		tex.texture = load(icon_path) as Texture2D
		tex.custom_minimum_size = Vector2(120, 108)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(tex)

	var title := Label.new()
	title.text = String(offer.get("title", "??"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	col.add_child(title)

	var body := Label.new()
	body.text = String(offer.get("body", ""))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	col.add_child(body)

	b.add_child(col)
	b.pressed.connect(_pick.bind(offer))
	if idx == 0:
		b.focus_mode = Control.FOCUS_ALL
		b.call_deferred("grab_focus")
	return b


func _pick(offer: Dictionary) -> void:
	AudioMgr.play_ui()
	Game.apply_offer(offer)
	Game.pending_level_ups = maxi(Game.pending_level_ups - 1, 0)
	if Game.pending_level_ups > 0:
		offer_next()
		return
	visible = false
	get_tree().paused = false
	AudioMgr.unduck()
	Game.grant_player_iframes(0.5)
	closed.emit()


func offer_next() -> void:
	offer(Game.build_offers())
