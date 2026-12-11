class_name SaucerCraft
extends Node2D
## Tiny 1950s saucer. Trails Pebble, fires a down-beam, optional abduct.

const CRAFT := "res://art/weapons/saucer/craft.png"
const SCORCH := "res://art/weapons/saucer/scorch.png"
const SHADOW := "res://art/vfx/shadow.png"

var index: int = 0
var of: int = 1
var _spr: Sprite2D
var _shade: Sprite2D
var _cd: float = 0.0
var _aim: Vector2 = Vector2.ZERO
var _beam_on: float = 0.0
var _beam_w: float = 10.0
var _t: float = 0.0
var _add: CanvasItemMaterial
var _blink: float = 0.0
var _cd_flash: float = 0.0
var _heat: Dictionary = {}
static var abducts: int = 0


static func reset_abducts() -> void:
	abducts = 0


func _ready() -> void:
	add_to_group("saucer_craft")
	z_index = 8
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spr = Sprite2D.new()
	_spr.centered = true
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(CRAFT):
		_spr.texture = load(CRAFT) as Texture2D
	_spr.scale = Vector2(1.35, 1.35)
	add_child(_spr)
	_shade = Sprite2D.new()
	_shade.centered = true
	_shade.z_index = -4
	_shade.z_as_relative = false
	if ResourceLoader.exists(SHADOW):
		_shade.texture = load(SHADOW) as Texture2D
	_shade.modulate = Color(0.08, 0.1, 0.16, 0.4)
	_shade.scale = Vector2(0.7, 0.28)
	add_child(_shade)
	_aim = Vector2.ZERO


func _process(delta: float) -> void:
	if Game.ufo_active or Game.live_player() == null or Game.is_dead:
		visible = false
		return
	if not Game.owns_weapon(&"saucer"):
		visible = false
		return
	visible = true
	_t += delta
	_blink += delta
	var st := WeaponCatalog.resolve(&"saucer")
	_beam_w = st.beam_width
	var origin: Vector2 = Game.weapon_origin(&"saucer")
	var slot := _slot_offset(st.saucer_count)
	if st.has_flag(&"saucer.lead"):
		var body := Game.live_body()
		if body and body.velocity.length_squared() > 16.0:
			slot += body.velocity.normalized() * st.param("lead_px", 90.0)
	var want := origin + slot + Vector2(sin(_t * 1.6 + float(index)) * 4.0, -6.0 + sin(_t * 2.4 + float(index)) * 3.0)
	if st.has_flag(&"saucer.auto"):
		var dens := Foes.densest_point(origin, st.param("auto_px", 300.0))
		if dens.x < 900000.0:
			want = dens + slot * 0.4
	global_position = global_position.lerp(want, 1.0 - exp(-delta * 5.5))
	_shade.global_position = Vector2(global_position.x, origin.y + 10.0)
	_shade.modulate.a = 0.32
	if _spr:
		_spr.rotation = sin(_t * 1.8 + float(index)) * 0.06
		# blink rim via modulate pulse
		_spr.modulate = Color(1, 1, 1, 1).lerp(Color(1.15, 1.05, 0.9, 1), 0.5 + 0.5 * sin(_blink * 8.0 + float(index)))
	_cd -= delta
	_beam_on = maxf(_beam_on - delta, 0.0)
	var nearest := _nearest(st.attack_range + 40.0)
	if nearest:
		var foot := Vector2(nearest.global_position.x, nearest.global_position.y)
		_aim = _aim.lerp(foot, 1.0 - exp(-delta * 4.0))
	else:
		_aim = _aim.lerp(global_position + Vector2(0, 48), 1.0 - exp(-delta * 2.0))
	if _cd <= 0.0 and nearest:
		_cd = 1.0 / maxf(st.fire_rate * Game.buff_fire_mult(), 0.2)
		_fire(st, nearest)
	queue_redraw()


func _slot_offset(count: int) -> Vector2:
	var n := maxi(count, 1)
	if n == 1:
		return Vector2(-26.0, -44.0)
	if n == 2:
		return Vector2(-28.0 if index == 0 else 28.0, -42.0)
	if n >= 5:
		var ang := TAU * float(index) / float(n) - PI * 0.5
		return Vector2.from_angle(ang) * 48.0 + Vector2(0, -40)
	match index:
		0:
			return Vector2(0.0, -54.0)
		1:
			return Vector2(-32.0, -38.0)
		_:
			return Vector2(32.0, -38.0)


func _nearest(radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	var from := Vector2(global_position.x, global_position.y + 36.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d: float = from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _fire(st: WeaponRuntime, target: Node2D) -> void:
	if not is_instance_valid(target):
		return
	var p := Game.live_player()
	if p and p.has_method("companion_play_use"):
		p.companion_play_use(&"saucer")
	_beam_on = 1.2 if st.has_flag(&"saucer.sun") else 0.16
	_aim = target.global_position
	AudioMgr.play(&"zap_shot", 0.1, -14.0, 0.7)
	if st.has_flag(&"saucer.flash"):
		_cd_flash = float(get_meta("flash_cd", 0.0)) - 0.016
		if _cd_flash <= 0.0:
			set_meta("flash_cd", st.param("flash_cd", 5.0))
			_beam_w = st.param("flash_px", 120.0)
			_beam_on = st.param("flash_t", 0.5)
		else:
			set_meta("flash_cd", _cd_flash)
	var half := _beam_w * 0.5
	var foot := Vector2(global_position.x, _aim.y)
	foot.x = lerpf(global_position.x, _aim.x, 0.85)
	var base_dmg := st.damage * Game.buff_damage_mult()
	if st.has_flag(&"saucer.flash") and _beam_w > 80.0:
		base_dmg *= st.param("flash_mult", 3.0)
	var hit_any := false
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == null or not is_instance_valid(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var at: Vector2 = n.global_position
		if absf(at.x - foot.x) > half + 8.0:
			continue
		if at.y < global_position.y - 4.0 or at.y > foot.y + 18.0:
			# also allow slightly above foot
			if at.distance_squared_to(foot) > (half + 14.0) * (half + 14.0):
				continue
		hit_any = true
		var dmg := base_dmg
		if st.has_flag(&"saucer.heat"):
			var iid := n.get_instance_id()
			var stacks := int(_heat.get(iid, 0)) + 1
			_heat[iid] = stacks
			dmg *= minf(1.0 + float(stacks - 1) * st.param("heat_pct", 0.1), st.param("heat_cap", 2.0))
		var lethal := false
		var hpv: Variant = n.get("hp")
		if (typeof(hpv) == TYPE_FLOAT or typeof(hpv) == TYPE_INT) and float(hpv) <= dmg + 0.01 and not n.is_in_group("boss"):
			lethal = true
		if st.has_flag(&"saucer.harvest") and not Foes.is_boss(n):
			var mxv: Variant = n.get("max_hp")
			var hpv2: Variant = n.get("hp")
			if (typeof(mxv) == TYPE_FLOAT or typeof(mxv) == TYPE_INT) and (typeof(hpv2) == TYPE_FLOAT or typeof(hpv2) == TYPE_INT) and float(mxv) > 0.0 and float(hpv2) / float(mxv) <= 0.20:
				_abduct(n, st)
				continue
		if lethal and st.abduct_on_kill and randf() < st.abduct_chance:
			_abduct(n, st)
		elif n.has_method("take_hit"):
			var status := {}
			if st.has_flag(&"saucer.tractor"):
				status["slow"] = 1.0
			n.take_hit(dmg, foot, false, &"cooked", WeaponCatalog.class_status(&"saucer", null, status))
	_drop_scorch(foot, st)
	if hit_any:
		Vfx.sparks(foot, 3)


func _abduct(n: Node, st: WeaponRuntime) -> void:
	if not is_instance_valid(n):
		return
	var at: Vector2 = global_position
	if n is Node2D:
		at = (n as Node2D).global_position
	if n.has_method("abduct"):
		n.abduct()
	elif n.has_method("take_hit"):
		n.take_hit(9999.0, global_position, false, &"electric", {})
	Vfx.sparks(global_position, 4)
	AudioMgr.play(&"beam", 0.08, -10.0)
	abducts += 1
	if st.has_flag(&"saucer.cargo"):
		var every := maxi(1, int(st.param("cargo_n", 8.0)))
		if abducts % every == 0:
			_drop_cow(at, st)
	if st.has_flag(&"saucer.buff"):
		Game.grant_abduct_buff(st.param("buff_t", 6.0))
	if st.abduct_chance >= 0.28:
		if randf() < 0.5:
			var kinds: Array[StringName] = [&"speed", &"damage", &"rapid", &"double_xp"]
			BuffPickup.spawn(get_tree(), at, kinds[randi() % kinds.size()])
		else:
			XpGem.spawn(get_tree(), global_position + Vector2(0, 20), 8.0)


func _drop_cow(at: Vector2, st: WeaponRuntime) -> void:
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.z_index = 16
	var path := "res://art/vfx/cow_poof.png"
	if ResourceLoader.exists("res://art/characters/cow/walk_00.png"):
		path = "res://art/characters/cow/walk_00.png"
	if ResourceLoader.exists(path):
		spr.texture = load(path) as Texture2D
	spr.scale = Vector2(0.55, 0.55)
	var parent := get_tree().get_first_node_in_group("entity_layer")
	if parent == null:
		parent = get_parent()
	parent.add_child(spr)
	spr.global_position = at + Vector2(0, -90)
	spr.add_to_group("saucer_cow")
	var tw := spr.create_tween()
	tw.tween_property(spr, "global_position", at, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(spr):
			return
		var r := st.param("cargo_px", 120.0)
		var dmg := st.param("cargo_dmg", 80.0)
		Foes.splash(spr.global_position, r, dmg, spr.global_position, &"cooked", {"stun": true, "stun_time": st.param("cargo_stun", 0.6)})
		Vfx.explosion(spr.global_position, 1.1, Color(0.85, 0.7, 0.4))
		AudioMgr.play(&"grenade_thump", 0.06, -6.0)
		spr.queue_free()
	)


func _drop_scorch(at: Vector2, st: WeaponRuntime) -> void:
	var s := Sprite2D.new()
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(SCORCH):
		s.texture = load(SCORCH) as Texture2D
	s.z_index = -2
	s.z_as_relative = false
	s.modulate = Color(1, 0.7, 0.3, 0.85)
	s.scale = Vector2.ONE * clampf(_beam_w / 12.0, 0.8, 1.8)
	var parent := get_tree().get_first_node_in_group("entity_layer")
	if parent == null:
		parent = get_parent()
	parent.add_child(s)
	s.global_position = at + Vector2(0, 6)
	var life := 0.35
	if st.linger_burn or st.has_flag(&"saucer.scorch"):
		life = st.param("scorch_t", 2.0)
	if st.has_flag(&"saucer.sun"):
		life = st.param("sun_t", 3.0)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, life)
	tw.tween_callback(s.queue_free)
	if st.linger_burn:
		var dps := st.pool_dps if st.pool_dps > 0.0 else 3.0
		_burn_ticks(at, _beam_w * 0.9, life, dps)


func _burn_ticks(at: Vector2, radius: float, life: float, dps: float) -> void:
	var left := life
	while left > 0.0:
		await get_tree().create_timer(0.28).timeout
		left -= 0.28
		if not is_inside_tree():
			return
		var r2 := radius * radius
		for n in get_tree().get_nodes_in_group("enemies"):
			if n == null or not is_instance_valid(n):
				continue
			if n.has_method("is_targetable") and not n.is_targetable():
				continue
			if at.distance_squared_to(n.global_position) > r2:
				continue
			if n.has_method("take_hit"):
				n.take_hit(dps, at, false, &"cooked", {})


func _draw() -> void:
	if _beam_on <= 0.02:
		return
	var u := clampf(_beam_on / 0.16, 0.0, 1.0)
	var top := Vector2(0, 10)
	var foot := to_local(Vector2(lerpf(global_position.x, _aim.x, 0.85), _aim.y))
	var w := _beam_w * 0.5 * u
	var col := Color(1.0, 0.85, 0.25, 0.45 * u)
	var core := Color(1.0, 0.35, 0.18, 0.7 * u)
	var pts := PackedVector2Array([
		top + Vector2(-3, 0), top + Vector2(3, 0),
		foot + Vector2(w, 0), foot + Vector2(-w, 0),
	])
	draw_colored_polygon(pts, col)
	var ipts := PackedVector2Array([
		top + Vector2(-1.2, 0), top + Vector2(1.2, 0),
		foot + Vector2(w * 0.32, 0), foot + Vector2(-w * 0.32, 0),
	])
	draw_colored_polygon(ipts, core)
