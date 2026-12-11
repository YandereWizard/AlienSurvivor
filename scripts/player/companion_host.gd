class_name CompanionHost
extends Node2D
## Spawns one companion per extra weapon. Main stays on Pebble.

## ~1.3× Pebble's on-screen helmet width (~57px at ART_SCALE 0.5).
const RING_R := 75.0
const RING_SPIN := 0.87 ## ~50 deg/s clockwise while Pebble moves
const RING_EASE := 5.0

var _mates: Dictionary = {} ## StringName -> CompanionAlien
var _order: Array[StringName] = []
var _medic_cd: float = 20.0
var _cover_cd: float = 0.0
var _shield_cd: float = 0.0
var _shield_ready: bool = true
var _overclock_cd: float = 0.0
var _ring: float = -PI / 3.0 ## slot 0 starts upper-right, not on Pebble's helmet
var _spin_rate: float = 0.0


func _ready() -> void:
	z_index = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	if not Game.player_hurt.is_connected(_on_hurt):
		Game.player_hurt.connect(_on_hurt)
	rebuild()


func _exit_tree() -> void:
	_detach()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		call_deferred("_rebuild_if_live")
	elif what == NOTIFICATION_PREDELETE:
		_detach()


func _rebuild_if_live() -> void:
	if is_instance_valid(self) and is_inside_tree():
		rebuild()


func _detach() -> void:
	if Game.player_hurt.is_connected(_on_hurt):
		Game.player_hurt.disconnect(_on_hurt)
	_kill_tweens()
	_mates.clear()
	_order.clear()


func _kill_tweens() -> void:
	if not is_instance_valid(self):
		return
	for child in get_children():
		if not is_instance_valid(child):
			continue
		var ctw: Variant = child.get("tween")
		if ctw is Tween and is_instance_valid(ctw):
			(ctw as Tween).kill()


func extra_ids() -> Array[StringName]:
	var seen: Dictionary = {}
	var want: Array[StringName] = []
	for id in WeaponCatalog.ORDER:
		var sid := StringName(String(id))
		if Game.owns_weapon(sid) and sid != Game.run_main and not seen.has(String(sid)):
			seen[String(sid)] = true
			want.append(sid)
	for id in Game.run_loadout.keys():
		var sid := StringName(String(id))
		if Game.owns_weapon(sid) and sid != Game.run_main and not seen.has(String(sid)):
			seen[String(sid)] = true
			want.append(sid)
	return want


func _alive_mate(id: StringName) -> CompanionAlien:
	## Never `as`-cast a Dictionary value until is_instance_valid. Freed Objects throw.
	var raw: Variant = _mates.get(id)
	if raw == null:
		raw = _mates.get(String(id))
	if raw == null:
		return null
	if not is_instance_valid(raw):
		_mates.erase(id)
		_mates.erase(String(id))
		return null
	var c := raw as CompanionAlien
	if c == null or c.is_queued_for_deletion():
		_mates.erase(id)
		_mates.erase(String(id))
		return null
	return c


func rebuild() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var want := extra_ids()
	var keep: Dictionary = {}
	for id in want:
		var live := _alive_mate(id)
		if live:
			keep[id] = live
	for key in _mates.keys():
		if keep.has(key) or keep.has(StringName(String(key))):
			continue
		var raw: Variant = _mates[key]
		if is_instance_valid(raw) and raw is Node and not (raw as Node).is_queued_for_deletion():
			(raw as Node).queue_free()
	_mates.clear()
	_order = want
	for i in want.size():
		var id: StringName = want[i]
		var data := WeaponCatalog.get_data(id)
		var div: StringName = data.division if data else &"support"
		var c: CompanionAlien = null
		var kept: Variant = keep.get(id)
		if is_instance_valid(kept):
			c = kept as CompanionAlien
		if c == null:
			c = CompanionAlien.new()
			c.name = "Companion_%s" % String(id)
			c.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(c)
			c.setup(id, div, i)
			_beam_pop(c)
		else:
			c.slot = i
			c.division = div
			c.weapon_id = id
			if c.get_parent() != self:
				if is_instance_valid(c.get_parent()):
					c.reparent(self)
				else:
					add_child(c)
		_mates[id] = c
	_sync_zapper()
	var pnode := Game.live_player()
	if pnode and pnode.has_method("sync_class_vitals"):
		pnode.sync_class_vitals()


func _beam_pop(c: CompanionAlien) -> void:
	var p := Game.live_player()
	var at := p.global_position + Vector2(0, -20) if p else Vector2.ZERO
	if c and is_instance_valid(c):
		at = c.global_position
	Vfx.sparks(at, 5)


func slot_offset(index: int) -> Vector2:
	var n := maxi(_order.size(), 1)
	var ang := _ring + TAU * float(clampi(index, 0, n - 1)) / float(n)
	return Vector2.from_angle(ang) * RING_R


func slot_angle(index: int) -> float:
	var n := maxi(_order.size(), 1)
	return _ring + TAU * float(clampi(index, 0, n - 1)) / float(n)


func origin_of(id: StringName) -> Vector2:
	var c := _alive_mate(id)
	if c:
		return c.global_position + Vector2(0, -14)
	return Vector2(1000000, 1000000)


func has_division(div: StringName) -> bool:
	for id in _mates.keys():
		var c := _alive_mate(StringName(String(id)))
		if c and c.division == div:
			return true
	return false


func play_use(id: StringName) -> void:
	var c := _alive_mate(id)
	if c:
		c.play_use()


func try_mind_shield() -> bool:
	if not _shield_ready or not has_division(&"psychic"):
		return false
	if Game.class_perk_rank(&"mind_shield") < 1:
		return false
	_shield_ready = false
	_shield_cd = 25.0
	var p := Game.live_player()
	Vfx.sparks(p.global_position if p else Vector2.ZERO, 6)
	return true


func _process(delta: float) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var p := Game.live_player()
	if Game.ufo_active or p == null or Game.is_dead:
		return
	if get_tree().paused:
		return
	var body := Game.live_body()
	var moving := body != null and body.velocity.length_squared() > 90.0
	var want_spin := RING_SPIN if moving else 0.0
	_spin_rate = lerpf(_spin_rate, want_spin, 1.0 - exp(-delta * RING_EASE))
	if not moving and absf(_spin_rate) < 0.03:
		_spin_rate = 0.0
	_ring += _spin_rate * delta
	_cover_cd = maxf(_cover_cd - delta, 0.0)
	_shield_cd = maxf(_shield_cd - delta, 0.0)
	if _shield_cd <= 0.0:
		_shield_ready = true
	if has_division(&"support") and Game.class_perk_rank(&"field_medic") >= 1:
		_medic_cd -= delta
		if _medic_cd <= 0.0:
			_medic_cd = 20.0
			if p.has_method("heal"):
				p.heal(1.0)
	if has_division(&"support") and Game.class_perk_rank(&"overclock") >= 1:
		_overclock_cd = maxf(_overclock_cd - delta, 0.0)
		if _overclock_cd <= 0.0:
			Game.overclock_left = 3.0
			_overclock_cd = 15.0
	else:
		_overclock_cd = 0.0


func _sync_zapper() -> void:
	var parent := get_parent()
	if not is_instance_valid(parent) or not (parent is Pebble9):
		return
	var pebble := parent as Pebble9
	if pebble.zapper == null or not is_instance_valid(pebble.zapper):
		return
	var zap: Node2D = pebble.zapper
	if Game.run_main == &"zapper" or not Game.owns_weapon(&"zapper"):
		var arm := pebble.get_node_or_null("GunArm")
		var dest: Node = arm if arm else pebble
		if zap.get_parent() != dest:
			zap.reparent(dest)
		if dest == arm:
			zap.position = Vector2(8, 0)
		zap.visible = Game.owns_weapon(&"zapper")
		return
	var c := _alive_mate(&"zapper")
	if c == null:
		return
	if zap.get_parent() != c:
		zap.reparent(c)
	zap.position = Vector2(12, -10)
	zap.visible = true
	if is_instance_valid(c._held):
		c._held.visible = false


func _on_hurt() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if _cover_cd > 0.0:
		return
	if Game.class_perk_rank(&"covering_fire") < 1 or not has_division(&"firepower"):
		return
	_cover_cd = 8.0
	var p := Game.live_player()
	if p == null or not is_instance_valid(p.get("arsenal")):
		return
	if p.arsenal.has_method("force_fire"):
		for id in _mates.keys():
			var c := _alive_mate(StringName(String(id)))
			if c and c.division == &"firepower":
				p.arsenal.force_fire(c.weapon_id)
				play_use(c.weapon_id)
				break
