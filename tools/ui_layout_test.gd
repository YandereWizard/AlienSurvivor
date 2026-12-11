extends Node
## Companions layout + level-up pick chrome. No overlap at 1280×720 / 960×540.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_go")


func _go() -> void:
	get_tree().paused = false
	var errors: PackedStringArray = []
	_check_title(errors)
	await _check_companions(errors)
	await _check_levelup(errors)
	_check_icons(errors)

	if errors.is_empty():
		print("UI_LAYOUT PASS")
		get_tree().quit(0)
	else:
		print("UI_LAYOUT FAIL")
		for e in errors:
			printerr(" - ", e)
		get_tree().quit(1)


func _check_title(errors: PackedStringArray) -> void:
	var packed := load("res://scenes/ui/title.tscn") as PackedScene
	_ok(errors, packed != null, "title.tscn loads")
	var ui := packed.instantiate() as TitleScreen
	_ok(errors, ui.get_node_or_null("Menu/Companions") is Button, "title menu still has Companions button")
	var btn := ui.get_node("Menu/Companions") as Button
	_ok(errors, btn != null and String(btn.text).to_upper().find("COMPANION") >= 0, "Companions button label")
	var src := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	_ok(errors, src.find("$Menu/Companions") >= 0, "title_screen.gd companions_btn is wired")
	ui.free()


func _check_companions(errors: PackedStringArray) -> void:
	Meta.reset_all()
	Meta.level = 14
	Meta.class_points = 14
	Meta.class_points_granted = 14
	Meta.buy_class_perk(&"support", &"quick_dispatch")
	Meta.buy_class_perk(&"support", &"field_medic")
	var ui := (load("res://scenes/ui/companion_upgrades.tscn") as PackedScene).instantiate() as CompanionUpgrades
	add_child(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(errors, ui.get_node_or_null("%Columns") is HBoxContainer, "perk columns are an HBox")
	_ok(errors, ui.find_child("Scroll", true, false) is ScrollContainer, "columns live in a ScrollContainer")
	_ok(errors, ui.find_child("VBox", true, false) is VBoxContainer, "screen uses a VBox stack")
	_ok(errors, ui.status != null and ui.status.text.find("CLASS POINTS") >= 0, "Class Points total is visible")
	_ok(errors, ui.respec_btn != null and ui.respec_btn.visible and not ui.respec_btn.disabled, "free respec is visible")
	_ok(errors, ui.columns.get_child_count() == 3, "three class columns")
	var first: Node = ui.columns.get_child(0)
	_ok(errors, first is VBoxContainer and first.get_child_count() == 6, "column is header + 5 perks")
	_ok(errors, not _any_overlap(_leaf_controls(ui.columns)), "perk chrome does not overlap at 1280")
	get_tree().root.size = Vector2i(960, 540)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(errors, not _any_overlap(_leaf_controls(ui.columns)), "perk chrome does not overlap at 960")
	_ok(errors, ui.status.get_global_rect().size.y > 8.0, "status line still laid out after resize")
	_ok(errors, ui.respec_btn.get_global_rect().size.y > 8.0, "respec still laid out after resize")
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll := ui.find_child("Scroll", true, false) as ScrollContainer
	var btn_rect := ui.respec_btn.get_global_rect()
	_ok(errors, scroll != null and scroll.get_global_rect().end.y <= btn_rect.position.y + 4.0, "perk scroll stays above respec")
	var footer := ui.get_node_or_null("%Footer") as Control
	_ok(errors, footer != null and footer.get_global_rect().size.y >= 40.0, "footer bar holds respec/back")
	get_tree().root.size = Vector2i(1280, 720)
	ui.queue_free()
	await get_tree().process_frame


func _check_levelup(errors: PackedStringArray) -> void:
	Game.is_run_active = true
	Game.run_main = &"zapper"
	Game.run_level = 2
	Game.run_loadout = {&"zapper": WeaponCatalog.blank_entry(&"zapper")}
	var lv := (load("res://scenes/ui/level_up.tscn") as PackedScene).instantiate() as LevelUp
	add_child(lv)
	var zap := WeaponCatalog.get_data(&"zapper")
	var gren := WeaponCatalog.get_data(&"grenade")
	var choices: Array[Dictionary] = [
		{
			"id": &"grenade",
			"is_new": true,
			"is_crate": true,
			"title": "Weapon Crate",
			"tree_name": gren.display_name,
			"body": gren.blurb if gren else "A new extra weapon.",
			"icon": Game.upgrade_icon(&"grenade", &"", true),
			"accent": Color("EF765E"),
			"weapon_name": "Grenade Launcher",
			"extras": 0,
		},
		Game._tier_card(&"zapper", zap, zap.paths[0], 0, WeaponCatalog.epic_of(&"zapper")),
		Game._snack_card(),
	]
	lv.offer(choices)
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(errors, lv.cards.get_child_count() == 3, "three pick cards")
	var src := FileAccess.get_file_as_string("res://scripts/ui/level_up.gd")
	_ok(errors, src.find("NEW WEAPON") >= 0 and src.find("UPGRADE") >= 0, "cards label NEW WEAPON vs UPGRADE")
	_ok(errors, src.find("%d/%d") >= 0 or src.find("weapon_cap") >= 0, "upgrade cards show pick cap")
	var texts := _label_blob(lv.cards)
	_ok(errors, texts.find("NEW WEAPON") >= 0, "new-weapon badge is on the crate card")
	_ok(errors, texts.find("UPGRADE") >= 0, "upgrade badge is on the path card")
	_ok(errors, texts.find("/6") >= 0 or texts.find("0/6") >= 0 or texts.find("0 / 6") >= 0, "6-pick cap is visible")
	_ok(errors, texts.find("GRENADE") >= 0 or texts.find("Grenade") >= 0, "new pick reads as a named weapon")
	_ok(errors, not _any_overlap(_leaf_controls(lv.cards)), "level-up cards do not overlap")
	lv.queue_free()
	await get_tree().process_frame


func _check_icons(errors: PackedStringArray) -> void:
	var seen: Array[PackedByteArray] = []
	for id in [&"zapper", &"grenade", &"disc", &"probe", &"cryo", &"goo", &"probe_rain", &"saucer", &"telekinesis", &"heal"]:
		var tex := PickIcon.texture_for(id)
		_ok(errors, tex != null and tex.get_width() >= 32, "%s glyph exists" % String(id))
		var img := tex.get_image()
		var data := img.get_data() if img else PackedByteArray()
		var dup := false
		for prev in seen:
			if prev == data:
				dup = true
				break
		_ok(errors, not dup, "%s glyph is distinct" % String(id))
		seen.append(data)
	_ok(errors, Game.upgrade_icon(&"zapper", &"", true).ends_with("zapper.png"), "new-weapon zapper still uses zapper.png")


func _leaf_controls(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == null or not c.visible or c.get_global_rect().size.x < 2.0:
			continue
		if c is Label or c is Button or c is PanelContainer or c is Panel:
			out.append(c)
	return out


func _any_overlap(nodes: Array[Control]) -> bool:
	for i in nodes.size():
		var a := nodes[i]
		if not is_instance_valid(a):
			continue
		# Only flag overflow between different perk/card roots, not parent/child.
		for j in range(i + 1, nodes.size()):
			var b := nodes[j]
			if not is_instance_valid(b):
				continue
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			if a.get_parent() == b or b.get_parent() == a:
				continue
			if a.get_parent() == b.get_parent() and (a is Label or b is Label) and (a.get_parent() is HBoxContainer or a.get_parent() is VBoxContainer):
				# stacked/flow siblings in a box are allowed to share an edge
				var inter: Rect2 = a.get_global_rect().intersection(b.get_global_rect())
				if inter.size.x > 8.0 and inter.size.y > 8.0:
					print("  overlap ", a, " vs ", b, " ", inter)
					return true
				continue
			if a.get_parent() != b.get_parent():
				var ra := a.get_global_rect()
				var rb := b.get_global_rect()
				var hit: Rect2 = ra.intersection(rb)
				if hit.size.x > 10.0 and hit.size.y > 10.0:
					# BUY overflowing into the next class column
					if (a is Button and b is PanelContainer) or (b is Button and a is PanelContainer) or (a is Button and b is Button):
						print("  overflow ", a.get_path(), " vs ", b.get_path(), " ", hit)
						return true
	return false


func _label_blob(n: Node) -> String:
	var s := ""
	for lab in n.find_children("*", "Label", true, false):
		s += String((lab as Label).text) + "\n"
	return s


func _ok(errors: PackedStringArray, cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FAIL  ", msg)
		errors.append(msg)
