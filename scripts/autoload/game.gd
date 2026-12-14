extends Node
## Autoload `Game` — run state, settings, scene flow, in-run XP / loadout.

signal run_stats_changed
signal player_hp_changed(current: float, maximum: float)
signal player_died
signal player_hurt
signal kill_registered(combo: int)
signal xp_changed(current: float, needed: float, run_level: int)
signal level_up_queued
signal boss_hp_changed(current: float, per_bar: float, bar_index: int, bars: int)
signal boss_spawned(boss: Node)
signal boss_phase(bar_index: int, bars: int)
signal wave_incoming(sides: PackedInt32Array, eta: float)
signal wave_surge
signal run_won
signal boss_cleared
signal buffs_changed

const TITLE_SCENE := "res://scenes/ui/title.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"
const UPGRADES_SCENE := "res://scenes/ui/upgrades.tscn"
const COMPANIONS_SCENE := "res://scenes/ui/companion_upgrades.tscn"
const SETTINGS_PATH := "user://settings.cfg"
const MAX_WEAPON_SLOTS := 4
const MAX_EXTRA_WEAPONS := 3
const ICON_DIR := "res://art/ui/upgrade_icons/"


func upgrade_icon(id: StringName, path_id: StringName = &"", is_new: bool = false) -> String:
	if id == &"heal":
		return ICON_DIR + "heal.png"
	if is_new or path_id == &"":
		return ICON_DIR + "%s.png" % String(id)
	var alias := _path_icon_alias(id, path_id)
	if alias != "" and ResourceLoader.exists(ICON_DIR + alias + ".png"):
		return ICON_DIR + alias + ".png"
	var specific := ICON_DIR + "%s_%s.png" % [String(id), String(path_id)]
	if ResourceLoader.exists(specific):
		return specific
	return ICON_DIR + "%s.png" % String(id)


func _path_icon_alias(id: StringName, path_id: StringName) -> String:
	var key := "%s:%s" % [String(id), String(path_id)]
	var map := {
		"zapper:a": "zapper_targets", "zapper:b": "zapper_damage", "zapper:c": "zapper_stun",
		"probe:a": "probe_drones", "probe:b": "probe_damage", "probe:c": "probe_mark",
		"grenade:a": "grenade_barrage", "grenade:b": "grenade_blast", "grenade:c": "grenade_trigger",
		"cryo:a": "cryo_pierce", "cryo:b": "cryo_damage", "cryo:c": "cryo_freeze",
		"disc:a": "disc_volley", "disc:b": "disc_orbit", "disc:c": "disc_edge",
		"goo:a": "goo_splatter", "goo:b": "goo_gloop", "goo:c": "goo_stickier",
		"probe_rain:a": "probe_rain_volley", "probe_rain:b": "probe_rain_impact", "probe_rain:c": "probe_rain_homing",
		"saucer:a": "saucer_squadron", "saucer:b": "saucer_beam", "saucer:c": "saucer_abduct",
		"telekinesis:a": "telekinesis_lift", "telekinesis:b": "telekinesis_hurl", "telekinesis:c": "telekinesis_mind",
	}
	return String(map.get(key, ""))


func upgrade_accent(id: StringName) -> Color:
	match id:
		&"zapper":
			return Color("51BFB4")
		&"grenade":
			return Color("EF765E")
		&"disc":
			return Color("F48FB1")
		&"disintegrator":
			return Color("8CE85A")
		&"probe":
			return Color("8879C4")
		&"cryo":
			return Color("8CE8FF")
		&"goo":
			return Color("8EE046")
		&"probe_rain":
			return Color("3EC8E8")
		&"saucer":
			return Color("F3C75E")
		&"telekinesis":
			return Color("9B7AE8")
		_:
			return Color("F3C75E")

var master_volume: float = 0.85
var sfx_volume: float = 0.9
var music_volume: float = 0.45
var ui_volume: float = 0.85
var screen_shake: bool = true
var god_mode: bool = false
var damage_numbers: bool = true
## Cosmetic alien. Free to switch; persisted in settings.cfg.
var skin_id: StringName = &"pebble"

var run_time: float = 0.0
var kills: int = 0
var best_combo: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var player: Node2D
var arena: Node2D
var boss_arena: Node2D
var is_run_active: bool = false
var is_dead: bool = false
var run_cleared: bool = false
var _run_clock_paused: bool = false
var selected_level_id: StringName = &"level_1"
var current_level: LevelData

var run_loadout: Dictionary = {}
var run_main: StringName = &"zapper"
var run_xp: float = 0.0
var run_level: int = 1
var pending_level_ups: int = 0
var last_meta_award: float = 0.0
var last_meta_gained_levels: int = 0
var last_round: Dictionary = {}
var run_xp_earned: float = 0.0
var bosses_downed: int = 0
var active_buffs: Dictionary = {} ## StringName -> remaining seconds
var abduct_buffs: Dictionary = {} ## "spd"|"atk"|"pick" stacks + "_t" timers, max 3
var _magnet_chime: int = 0
var ufo_active: bool = false
var active_boss_name: String = ""
var run_seed: int = 0
var offers_seen: int = 0
## In-run companion class perk ranks. Keys are perk ids (String).
var run_class_ranks: Dictionary = {}
var overclock_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_volumes()


func _process(delta: float) -> void:
	if not is_run_active or is_dead or run_cleared or _run_clock_paused:
		return
	if get_tree().paused:
		return
	var ts: float = Engine.time_scale
	if ts <= 0.001:
		return
	run_time += delta / maxf(ts, 0.001)
	var real_dt := delta / maxf(ts, 0.001)
	overclock_left = maxf(overclock_left - real_dt, 0.0)
	if combo > 0:
		combo_timer -= real_dt
		if combo_timer <= 0.0:
			combo = maxi(combo - 1, 0)
			combo_timer = Tuning.data.combo_decay_interval if combo > 0 else 0.0
			run_stats_changed.emit()
	_tick_buffs(real_dt)


func is_live(n: Object) -> bool:
	return is_instance_valid(n)


func live_player() -> Node2D:
	var raw: Variant = player
	if not is_instance_valid(raw):
		player = null
		return null
	return raw as Node2D


func live_arena() -> Node2D:
	var raw: Variant = arena
	if not is_instance_valid(raw):
		arena = null
		return null
	return raw as Node2D


func live_farm() -> FarmMap:
	var n := live_arena()
	if n is FarmMap:
		return n as FarmMap
	return null


func live_body() -> CharacterBody2D:
	var p := live_player()
	if p is CharacterBody2D:
		return p as CharacterBody2D
	return null


func start_run(level_id: StringName = &"") -> void:
	live_player()
	live_arena()
	Vfx.sweep_live()
	PinkDisc.clear_pool()
	clear_boss_visuals()
	if level_id != &"":
		selected_level_id = level_id
	current_level = LevelCatalog.get_data(selected_level_id)
	if current_level == null:
		current_level = LevelCatalog.get_data(&"level_1")
		selected_level_id = &"level_1"
	if current_level:
		Tuning.data.arena_size = current_level.arena_size
		Tuning.data.max_alive = current_level.max_alive
	run_time = 0.0
	kills = 0
	best_combo = 0
	combo = 0
	combo_timer = 0.0
	is_dead = false
	run_cleared = false
	is_run_active = true
	god_mode = false
	player = null
	arena = null
	boss_arena = null
	run_main = Meta.main_weapon_id() if Meta.has_method("main_weapon_id") else &"zapper"
	if not WeaponCatalog.picker_ids().has(run_main) or WeaponCatalog.get_data(run_main) == null:
		run_main = &"zapper"
	run_loadout = {run_main: WeaponCatalog.blank_entry(run_main)}
	run_class_ranks = Meta.seed_run_class_ranks() if Meta.has_method("seed_run_class_ranks") else {}
	overclock_left = 0.0
	abduct_buffs.clear()
	SaucerCraft.reset_abducts()
	run_seed = randi()
	offers_seen = 0
	run_xp = 0.0
	run_level = 1
	pending_level_ups = 0
	last_meta_award = 0.0
	last_meta_gained_levels = 0
	last_round = {}
	run_xp_earned = 0.0
	bosses_downed = 0
	clear_buffs()
	ufo_active = false
	active_boss_name = ""
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(GAME_SCENE)


func go_title() -> void:
	clear_boss_visuals()
	PinkDisc.clear_pool()
	is_run_active = false
	is_dead = false
	run_cleared = false
	player = null
	arena = null
	boss_arena = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(TITLE_SCENE)


func go_upgrades() -> void:
	is_run_active = false
	player = null
	arena = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(UPGRADES_SCENE)


func go_companions() -> void:
	is_run_active = false
	player = null
	arena = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(COMPANIONS_SCENE)


func register_kill() -> void:
	kills += 1
	combo += 1
	combo_timer = Tuning.data.combo_window
	if combo > best_combo:
		best_combo = combo
	kill_registered.emit(combo)
	run_stats_changed.emit()


func apply_buff(id: StringName, seconds: float) -> void:
	active_buffs[id] = maxf(float(active_buffs.get(id, 0.0)), seconds)
	if id == &"magnet":
		_magnet_chime = 0
	buffs_changed.emit()


func has_buff(id: StringName) -> bool:
	return float(active_buffs.get(id, 0.0)) > 0.0


func buff_left(id: StringName) -> float:
	return float(active_buffs.get(id, 0.0))


func clear_buffs() -> void:
	active_buffs.clear()
	abduct_buffs.clear()
	_magnet_chime = 0
	buffs_changed.emit()


func grant_abduct_buff(seconds: float) -> StringName:
	var kinds: Array[StringName] = [&"spd", &"atk", &"pick"]
	var k: StringName = kinds[randi() % kinds.size()]
	abduct_buffs[k] = mini(int(abduct_buffs.get(k, 0)) + 1, 3)
	abduct_buffs[String(k) + "_t"] = seconds
	buffs_changed.emit()
	return k


func abduct_buff_stacks(kind: StringName) -> int:
	if float(abduct_buffs.get(String(kind) + "_t", 0.0)) <= 0.0:
		return 0
	return int(abduct_buffs.get(kind, 0))


func remaining_hp_frac(n: Node) -> float:
	if n == null or not is_instance_valid(n):
		return 1.0
	var hp := 0.0
	var mx := 0.0
	var hpv: Variant = n.get("hp")
	var mxv: Variant = n.get("max_hp")
	if typeof(hpv) == TYPE_FLOAT or typeof(hpv) == TYPE_INT:
		hp = float(hpv)
	if typeof(mxv) == TYPE_FLOAT or typeof(mxv) == TYPE_INT:
		mx = float(mxv)
	if "bars" in n and "hp_per_bar" in n and "bar_index" in n:
		var bars := int(n.get("bars"))
		var per := float(n.get("hp_per_bar"))
		var idx := int(n.get("bar_index"))
		if bars > 0 and per > 0.0:
			var remain := float(maxi(bars - 1 - idx, 0)) * per + hp
			var total := float(bars) * per
			if total > 0.0:
				return remain / total
	if mx <= 0.0 and "hp_per_bar" in n:
		mx = float(n.hp_per_bar)
	if mx <= 0.0:
		return 1.0
	return hp / mx


func buff_speed_mult() -> float:
	var m := 1.55 if has_buff(&"speed") else 1.0
	m *= 1.0 + 0.10 * float(abduct_buff_stacks(&"spd"))
	return m


func buff_damage_mult() -> float:
	return 1.65 if has_buff(&"damage") else 1.0


func buff_fire_mult() -> float:
	var m := 1.85 if has_buff(&"rapid") else 1.0
	m *= 1.0 + 0.08 * float(abduct_buff_stacks(&"atk"))
	return m


func _tick_buffs(delta: float) -> void:
	var changed := false
	if not active_buffs.is_empty():
		var keys: Array = active_buffs.keys()
		for k in keys:
			var left := float(active_buffs[k]) - delta
			if left <= 0.0:
				active_buffs.erase(k)
				changed = true
			else:
				active_buffs[k] = left
	for kind in [&"spd", &"atk", &"pick"]:
		var tk := String(kind) + "_t"
		if not abduct_buffs.has(tk):
			continue
		var left := float(abduct_buffs[tk]) - delta
		if left <= 0.0:
			abduct_buffs.erase(tk)
			abduct_buffs.erase(kind)
			changed = true
		else:
			abduct_buffs[tk] = left
	if changed:
		buffs_changed.emit()


func magnet_chime() -> void:
	_magnet_chime += 1
	AudioMgr.play_streak(&"magnet_chime", _magnet_chime, 0.02, -6.0)


func add_run_xp(amount: float) -> void:
	if amount <= 0.0 or is_dead:
		return
	var xp := amount * Meta.xp_value_mult()
	if has_buff(&"double_xp"):
		xp *= 2.0
	run_xp += xp
	run_xp_earned += xp
	var need := xp_to_next()
	var ding := false
	while need > 0.0 and run_xp >= need:
		run_xp -= need
		run_level += 1
		pending_level_ups += 1
		ding = true
		need = xp_to_next()
	xp_changed.emit(run_xp, xp_to_next(), run_level)
	if ding:
		level_up_queued.emit()


func xp_to_next() -> float:
	return roundf(Tuning.data.xp_base * pow(float(run_level), Tuning.data.xp_exponent))


func owns_weapon(id: StringName) -> bool:
	var e: Variant = run_loadout.get(id, null)
	return typeof(e) == TYPE_DICTIONARY and bool(e.get("owned", false))


func path_rank(id: StringName, path_id: StringName) -> int:
	if not owns_weapon(id):
		return 0
	var e: Dictionary = run_loadout[id]
	var paths: Dictionary = e.get("paths", {})
	return int(paths.get(String(path_id), paths.get(path_id, 0)))


func weapon_level(id: StringName) -> int:
	if not owns_weapon(id):
		return 0
	var e: Dictionary = run_loadout[id]
	var paths: Dictionary = e.get("paths", {})
	var s := 0
	for k in paths.keys():
		s += int(paths[k])
	return s


func owned_weapon_count() -> int:
	var n := 0
	for id in run_loadout.keys():
		if owns_weapon(id):
			n += 1
	return n


func has_epic(id: StringName) -> bool:
	if not owns_weapon(id):
		return false
	var e: Dictionary = run_loadout[id]
	return bool(e.get("epic", false))


func extra_weapon_count() -> int:
	var n := 0
	for id in run_loadout.keys():
		if owns_weapon(id) and id != run_main:
			n += 1
	return n


func can_own_new_weapon() -> bool:
	return extra_weapon_count() < MAX_EXTRA_WEAPONS


func class_perk_rank(perk_id: StringName) -> int:
	return int(run_class_ranks.get(String(perk_id), 0))


func scrap_magnet_mult() -> float:
	if not has_companion_division(&"support"):
		return 1.0
	return 1.0 + 0.25 * float(class_perk_rank(&"scrap_magnet"))


func pickup_radius() -> float:
	var r := Tuning.data.pickup_radius * Meta.pickup_mult() * scrap_magnet_mult()
	if owns_weapon(&"disc"):
		var st := WeaponCatalog.resolve(&"disc")
		if st.has_flag(&"disc.vacuum"):
			r *= 1.0 + st.param("vac_pickup", 0.1)
	r *= 1.0 + 0.15 * abduct_buff_stacks(&"pick")
	return r


func plating_bonus() -> int:
	if not has_companion_division(&"support"):
		return 0
	return class_perk_rank(&"reinforced_plating")


func outgoing_hit(n: Node, dmg: float, status: Dictionary) -> float:
	if not is_instance_valid(n):
		return dmg
	var div := StringName(status.get("class", &""))
	if div == &"":
		return dmg
	if not has_companion_division(div):
		return dmg
	if div == &"firepower" and class_perk_rank(&"executioner") >= 1:
		if remaining_hp_frac(n) <= 0.25:
			dmg *= 1.2 if Foes.is_boss(n) else 1.5
	if div == &"psychic" and class_perk_rank(&"mind_spike") >= 1 and n.has_method("apply_slow"):
		n.apply_slow(0.80, 1.0)
	var crit := float(status.get("crit", 0.0))
	if crit <= 0.0 and div == &"psychic" and class_perk_rank(&"third_eye") >= 1:
		crit = 0.08 * float(class_perk_rank(&"third_eye"))
	if crit > 0.0 and randf() < crit:
		dmg *= float(status.get("crit_mult", 2.0))
	return dmg


func has_companion_division(div: StringName) -> bool:
	for id in run_loadout.keys():
		if not owns_weapon(id) or id == run_main:
			continue
		var d := WeaponCatalog.get_data(id)
		if d and d.division == div:
			return true
	return false


func has_companion_for(id: StringName) -> bool:
	return owns_weapon(id) and id != run_main


func weapon_origin(id: StringName) -> Vector2:
	var pnode := live_player()
	if pnode == null:
		return Vector2.ZERO
	if has_companion_for(id) and pnode.has_method("companion_origin"):
		var p: Vector2 = pnode.companion_origin(id)
		if p.x < 900000.0:
			return p
	return pnode.global_position


func apply_offer(offer: Dictionary) -> void:
	var id: StringName = offer.get("id", &"")
	if bool(offer.get("is_class_perk", false)):
		var pid := String(offer.get("perk_id", id))
		var mx := int(offer.get("max_rank", 1))
		run_class_ranks[pid] = mini(class_perk_rank(StringName(pid)) + 1, mx)
		return
	if id == &"heal" or bool(offer.get("is_snack", false)):
		var snack := live_player()
		if snack and snack.has_method("heal"):
			var mx := float(snack.max_hp) if snack is Pebble9 else 5.0
			snack.heal(mx * 0.25)
		return
	if bool(offer.get("is_new", false)) or bool(offer.get("is_crate", false)):
		if id == &"" or id == &"crate":
			return
		if id != run_main and not can_own_new_weapon() and not owns_weapon(id):
			return
		run_loadout[id] = WeaponCatalog.blank_entry(id)
	elif bool(offer.get("is_epic", false)):
		if not owns_weapon(id):
			return
		var ev: Dictionary = run_loadout[id]
		ev["epic"] = true
		run_loadout[id] = ev
	else:
		var path_id: StringName = offer.get("path_id", &"")
		if not owns_weapon(id):
			run_loadout[id] = WeaponCatalog.blank_entry(id)
		var data := WeaponCatalog.get_data(id)
		var pick_cap := Tuning.data.weapon_pick_cap if Tuning.data else 6
		if data:
			pick_cap = data.max_path_sum
		if weapon_level(id) >= pick_cap:
			return
		var e: Dictionary = run_loadout[id]
		var paths: Dictionary = e.get("paths", {})
		var cap := Tuning.data.path_tier_count if Tuning.data else 5
		if data:
			var pth := data.path_by_id(path_id)
			if pth:
				cap = pth.max_rank
		var cur := path_rank(id, path_id)
		var nxt := int(offer.get("next", cur + 1))
		if nxt != cur + 1:
			nxt = cur + 1
		paths[String(path_id)] = mini(nxt, cap)
		e["paths"] = paths
		e["picks"] = weapon_level(id)
		run_loadout[id] = e
	var pnode := live_player()
	if pnode and pnode.has_method("rebuild_arsenal"):
		pnode.rebuild_arsenal()
		if is_live(pnode) and pnode.is_inside_tree():
			pnode.call_deferred("rebuild_arsenal")


func _crate_candidates() -> Array[StringName]:
	var owned_groups: Dictionary = {}
	for oid in run_loadout.keys():
		if not owns_weapon(oid):
			continue
		var od := WeaponCatalog.get_data(oid)
		if od and od.exclusive_group != &"":
			owned_groups[String(od.exclusive_group)] = true
	var out: Array[StringName] = []
	for id in WeaponCatalog.offer_ids():
		if owns_weapon(id) or id == run_main:
			continue
		var d := WeaponCatalog.get_data(id)
		if d == null or not d.enabled:
			continue
		if d.exclusive_group != &"" and owned_groups.has(String(d.exclusive_group)):
			continue
		out.append(id)
	return out


func _epic_card(id: StringName, data: WeaponData, epic: WeaponEpic) -> Dictionary:
	return {
		"id": id,
		"is_new": false,
		"is_epic": true,
		"path_id": &"epic",
		"from": 0,
		"next": 1,
		"title": epic.display_name,
		"body": epic.blurb + "  (" + epic.req_line() + ")",
		"icon": upgrade_icon(id, &"", true),
		"accent": Color("F3C75E"),
		"weapon_name": data.display_name,
		"tree_name": epic.display_name,
		"weapon_level": weapon_level(id),
		"weapon_cap": data.max_path_sum,
		"max_rank": 5,
	}


func _tier_card(id: StringName, data: WeaponData, p: WeaponPath, r: int, epic: WeaponEpic) -> Dictionary:
	var hint := ""
	if epic and not has_epic(id):
		hint = "Needs " + epic.req_line() + " — %d of 6 picks" % weapon_level(id)
	var accent := p.color if p.color.a > 0.0 else upgrade_accent(id)
	var t := p.tier_at(r + 1)
	return {
		"id": id,
		"is_new": false,
		"is_epic": false,
		"path_id": p.id,
		"from": r,
		"next": r + 1,
		"title": p.display_name,
		"body": p.line_for(r),
		"icon": upgrade_icon(id, p.id, false),
		"accent": accent,
		"weapon_name": data.display_name,
		"tree_name": (t.display_name if t else p.display_name),
		"path_letter": p.letter,
		"weapon_level": weapon_level(id),
		"weapon_cap": data.max_path_sum,
		"max_rank": p.max_rank,
		"epic_hint": hint,
		"keystone": r + 1 >= 4,
	}


func _perk_card(cc: CompanionClass, perk: CompanionPerk, rank: int) -> Dictionary:
	var icon := "res://art/characters/companion/%s.png" % String(cc.id)
	if not ResourceLoader.exists(icon):
		icon = upgrade_icon(&"heal")
	return {
		"id": perk.id,
		"perk_id": perk.id,
		"is_class_perk": true,
		"is_new": false,
		"path_id": &"",
		"from": rank,
		"next": rank + 1,
		"title": perk.display_name,
		"body": perk.description,
		"icon": icon,
		"accent": cc.accent,
		"weapon_name": cc.display_name,
		"tree_name": perk.display_name,
		"path_letter": "",
		"weapon_level": rank,
		"weapon_cap": perk.max_rank,
		"max_rank": perk.max_rank,
		"class_id": cc.id,
	}


func _snack_card() -> Dictionary:
	return {
		"id": &"heal",
		"is_new": false,
		"is_snack": true,
		"path_id": &"",
		"from": 0,
		"next": 0,
		"title": "Snack Break",
		"body": "Restore 25% HP. Always useful.",
		"icon": upgrade_icon(&"heal"),
		"accent": upgrade_accent(&"heal"),
	}


func build_offers() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, offers_seen])
	offers_seen += 1
	var cards: Array[Dictionary] = []
	# 1) Epic pin — at most one, never random, until picked.
	for id in WeaponCatalog.offer_ids():
		if not owns_weapon(id):
			continue
		var data := WeaponCatalog.get_data(id)
		var epic := WeaponCatalog.epic_of(id)
		if data and epic and not has_epic(id) and epic.met(run_loadout[id].get("paths", {})):
			cards.append(_epic_card(id, data, epic))
			break
	# 2) Uniform pool: next tiers + one crate.
	var pool: Array[Dictionary] = []
	for id in WeaponCatalog.offer_ids():
		var data := WeaponCatalog.get_data(id)
		if data == null or not owns_weapon(id):
			continue
		if weapon_level(id) >= data.max_path_sum:
			continue
		var epic := WeaponCatalog.epic_of(id)
		for p in data.paths:
			if p == null:
				continue
			var r := path_rank(id, p.id)
			if r >= p.max_rank:
				continue
			pool.append(_tier_card(id, data, p, r, epic))
	for cid in CompanionCatalog.ORDER:
		if not has_companion_division(cid):
			continue
		var cc := CompanionCatalog.div_class(cid)
		if cc == null:
			continue
		for perk in cc.perks:
			if perk == null or not perk.in_run:
				continue
			var r := class_perk_rank(perk.id)
			if r >= perk.max_rank:
				continue
			pool.append(_perk_card(cc, perk, r))
	if can_own_new_weapon():
		pool.append({
			"id": &"crate",
			"is_new": true,
			"is_crate": true,
			"path_id": &"",
			"next": 0,
			"from": 0,
			"title": "Weapon Crate",
			"body": "Unwrap a random extra weapon.",
			"icon": upgrade_icon(&"heal"),
			"accent": Color("F3C75E"),
			"extras": extra_weapon_count(),
		})
	# Fisher–Yates with seeded rng.
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Dictionary = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	while cards.size() < 3 and not pool.is_empty():
		var nxt: Dictionary = pool.pop_back()
		# Don't duplicate an already-pinned Epic weapon's random copy.
		if bool(nxt.get("is_epic", false)):
			continue
		cards.append(nxt)
	for i in cards.size():
		if bool(cards[i].get("is_crate", false)):
			var cand := _crate_candidates()
			if cand.is_empty():
				cards[i] = _snack_card()
			else:
				var pick: StringName = cand[rng.randi_range(0, cand.size() - 1)]
				var wd := WeaponCatalog.get_data(pick)
				cards[i]["id"] = pick
				cards[i]["title"] = "Weapon Crate"
				cards[i]["tree_name"] = wd.display_name if wd else String(pick)
				cards[i]["body"] = (wd.display_name + " — " + wd.blurb) if wd else "A new extra weapon."
				cards[i]["icon"] = upgrade_icon(pick, &"", true)
				cards[i]["weapon_name"] = wd.display_name if wd else String(pick)
				cards[i]["extras"] = extra_weapon_count()
	while cards.size() < 3:
		cards.append(_snack_card())
	return cards


func award_meta_from_run() -> void:
	var before_aff := Meta.affordable_map()
	var kill_xp := float(kills) * Meta.catalog.run_xp_per_kill
	var time_xp := run_time * Meta.catalog.run_xp_per_second
	last_round = {
		"kills": kills,
		"time": run_time,
		"gems": run_xp_earned,
		"bosses": bosses_downed,
		"combo": best_combo,
		"start_level": Meta.level,
		"start_xp": Meta.xp,
		"start_points": Meta.points,
		"kill_xp": kill_xp,
		"time_xp": time_xp,
		"won": run_cleared,
	}
	last_meta_award = Meta.run_meta_xp(kills, run_time)
	last_meta_gained_levels = Meta.grant_xp(last_meta_award)
	last_round["award"] = last_meta_award
	last_round["gained"] = last_meta_gained_levels
	last_round["end_level"] = Meta.level
	last_round["end_xp"] = Meta.xp
	last_round["end_points"] = Meta.points
	last_round["points_earned"] = last_meta_gained_levels
	last_round["unlocks"] = Meta.unlock_cards(before_aff)


func notify_hp(current: float, maximum: float) -> void:
	player_hp_changed.emit(current, maximum)


func notify_hurt() -> void:
	player_hurt.emit()


func combo_mood() -> StringName:
	var t := Tuning.data
	if combo >= t.combo_evil:
		return &"evil"
	if combo >= t.combo_smug:
		return &"smug"
	if combo >= t.combo_mischief:
		return &"mischief"
	return &"cute"


func notify_death() -> void:
	if is_dead or run_cleared:
		return
	is_dead = true
	is_run_active = false
	clear_boss_visuals()
	award_meta_from_run()
	player_died.emit()


func notify_boss_defeated(_boss: Node = null) -> void:
	if is_dead or run_cleared:
		return
	var more := false
	var tree := get_tree()
	if tree:
		var sp = tree.get_first_node_in_group("wave_spawner")
		if sp and sp.has_method("on_boss_down"):
			more = bool(sp.on_boss_down(_boss))
	_end_live_boss_fx()
	active_boss_name = ""
	bosses_downed += 1
	if more:
		grant_player_iframes(0.5)
		if current_level:
			AudioMgr.start_music(current_level.music_id)
		return
	notify_victory()


func notify_victory() -> void:
	if is_dead or run_cleared:
		return
	run_cleared = true
	is_run_active = false
	clear_boss_visuals()
	award_meta_from_run()
	if current_level:
		Meta.unlock_next(current_level.id)
	run_won.emit()


func grant_player_iframes(seconds: float = 0.5) -> void:
	var pnode := live_player()
	if pnode and pnode.has_method("grant_iframes"):
		pnode.grant_iframes(seconds)


func _end_live_boss_fx() -> void:
	var tree := get_tree()
	if tree:
		for n in tree.get_nodes_in_group("chicken_egg"):
			_hide_and_free(n)
		for n in tree.get_nodes_in_group("boss_shockwave"):
			_hide_and_free(n)
		for n in tree.get_nodes_in_group("boss_telegraph"):
			if n and is_instance_valid(n) and n is CanvasItem:
				(n as CanvasItem).visible = false
		for n in tree.get_nodes_in_group("boss_arena"):
			if n and is_instance_valid(n) and n.has_method("drop"):
				n.drop()
	if boss_arena and is_instance_valid(boss_arena):
		if boss_arena.has_method("drop"):
			boss_arena.drop()
		boss_arena = null
	boss_cleared.emit()


func clear_boss_visuals() -> void:
	var tree := get_tree()
	if tree:
		for n in tree.get_nodes_in_group("boss"):
			if n and is_instance_valid(n) and n.has_method("clear_telegraph"):
				n.clear_telegraph()
			_hide_and_free(n)
		for n in tree.get_nodes_in_group("boss_debris"):
			_hide_and_free(n)
		for n in tree.get_nodes_in_group("chicken_egg"):
			_hide_and_free(n)
		for n in tree.get_nodes_in_group("boss_shockwave"):
			_hide_and_free(n)
		for n in tree.get_nodes_in_group("boss_arena"):
			if n and is_instance_valid(n) and n.has_method("drop"):
				n.drop()
	if boss_arena and is_instance_valid(boss_arena):
		if boss_arena.has_method("drop"):
			boss_arena.drop()
		_hide_and_free(boss_arena)
	boss_arena = null
	active_boss_name = ""
	boss_cleared.emit()


func _hide_and_free(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	if n is CanvasItem:
		(n as CanvasItem).visible = false
		(n as CanvasItem).modulate.a = 0.0
	n.queue_free()


func time_string() -> String:
	var t := int(run_time)
	return "%02d:%02d" % [t / 60, t % 60]


func apply_volumes() -> void:
	_set_bus("Master", master_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("Music", music_volume)
	_set_bus("UI", ui_volume)


func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	var v := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(v) if v > 0.001 else -80.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	ui_volume = float(cfg.get_value("audio", "ui", ui_volume))
	damage_numbers = bool(cfg.get_value("game", "damage_numbers", true))
	screen_shake = bool(cfg.get_value("game", "screen_shake", true))
	skin_id = SkinCatalog.normalize(String(cfg.get_value("player", "skin", "pebble")))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "ui", ui_volume)
	cfg.set_value("game", "damage_numbers", damage_numbers)
	cfg.set_value("game", "screen_shake", screen_shake)
	cfg.set_value("player", "skin", String(skin_id))
	cfg.save(SETTINGS_PATH)


func set_skin(id: StringName) -> void:
	var next := SkinCatalog.normalize(String(id))
	if next == skin_id:
		save_settings()
		return
	skin_id = next
	save_settings()
