class_name SpawnDirector
extends RefCounted
## Gentle performance director. Raises spawn rate when the player is crushing
## it, eases back toward the level baseline when they struggle, and briefly
## holds spawns after a hit. Never changes wave/boss clocks or max_alive.

var score: float = 0.5
var multiplier: float = 1.0
var target: float = 1.0
var elite_chance: float = 0.0
var time_since_hit: float = 99.0
var recent_damage: float = 0.0
var kills_ema: float = 0.0
var alive: int = 0
var alive_cap: int = 56

var _kill_acc: float = 0.0


func reset() -> void:
	score = 0.5
	multiplier = 1.0
	target = 1.0
	elite_chance = 0.0
	time_since_hit = 99.0
	recent_damage = 0.0
	kills_ema = 0.0
	alive = 0
	_kill_acc = 0.0


func note_hit(amount: float = 1.0) -> void:
	recent_damage += maxf(amount, 0.0)
	time_since_hit = 0.0


func note_kill() -> void:
	if Game.ufo_active:
		return
	_kill_acc += 1.0


func set_alive(n: int, cap: int) -> void:
	alive = n
	alive_cap = maxi(cap, 1)


func tick(delta: float, hp_frac: float) -> void:
	var dt := maxf(delta, 0.0001)
	var t: GameTuning = Tuning.data if Tuning else null
	var win := 10.0
	var lerp_s := 3.5
	var max_boost := 1.35
	var floor_x := 0.70
	var hold_s := 3.5
	var hold_x := 0.70
	var struggle_hp := 0.4
	var elite_bonus := 0.14
	var enabled := true
	if t:
		win = maxf(t.director_damage_window, 1.0)
		lerp_s = maxf(t.director_lerp_seconds, 0.25)
		max_boost = maxf(t.director_max_boost, 1.0)
		floor_x = clampf(t.director_floor, 0.4, 1.0)
		hold_s = maxf(t.director_hit_hold_seconds, 0.2)
		hold_x = clampf(t.director_hit_hold, floor_x, 1.0)
		struggle_hp = clampf(t.director_struggle_hp, 0.1, 0.9)
		elite_bonus = maxf(t.director_elite_bonus, 0.0)
		enabled = t.director_enabled
	time_since_hit += dt
	recent_damage *= exp(-dt / win)
	var inst_kps := _kill_acc / dt
	_kill_acc = 0.0
	var k_blend := 1.0 - exp(-dt / 2.4)
	kills_ema = lerpf(kills_ema, inst_kps, k_blend)
	var fill := clampf(float(alive) / float(maxi(alive_cap, 1)), 0.0, 1.0)
	var hp_s := clampf(hp_frac, 0.0, 1.0)
	var dmg_s := 1.0 - clampf(recent_damage / 2.4, 0.0, 1.0)
	var clear_s := 1.0 - fill
	var kill_s := clampf(kills_ema / 1.35, 0.0, 1.0)
	var recency_s := clampf(time_since_hit / 8.0, 0.0, 1.0)
	score = clampf(hp_s * 0.34 + dmg_s * 0.22 + clear_s * 0.16 + kill_s * 0.16 + recency_s * 0.12, 0.0, 1.0)
	if not enabled:
		target = 1.0
		elite_chance = 0.0
	else:
		var well := clampf(inverse_lerp(0.42, 0.84, score), 0.0, 1.0)
		target = lerpf(1.0, max_boost, well)
		var struggling := hp_s <= struggle_hp or time_since_hit < hold_s
		if struggling:
			target = minf(target, 1.0)
		if time_since_hit < hold_s:
			var u := clampf(time_since_hit / hold_s, 0.0, 1.0)
			target *= lerpf(hold_x, 1.0, u * u)
		target = clampf(target, floor_x, max_boost)
		elite_chance = 0.0 if struggling else well * elite_bonus
	var blend := 1.0 - exp(-dt / lerp_s)
	multiplier = lerpf(multiplier, target, blend)


func snapshot(at_t: float) -> String:
	return "t=%5.1fs  score=%.2f  target=%.2f  x=%.2f  elite=%.2f  dmg=%.2f  kps=%.2f" % [
		at_t, score, target, multiplier, elite_chance, recent_damage, kills_ema
	]


static func simulate(kind: StringName, seconds: float = 60.0) -> PackedStringArray:
	var d := SpawnDirector.new()
	d.reset()
	d.alive_cap = 56
	var lines: PackedStringArray = PackedStringArray()
	var t := 0.0
	var step := 0.25
	var next_print := 5.0
	var hp := 1.0
	var kps := 2.2
	var pop := 8
	var hit_every := 999.0
	if kind == &"struggle":
		hp = 0.4
		kps = 0.25
		pop = 48
		hit_every = 2.5
		d.note_hit(1.0)
	d.set_alive(pop, 56)
	lines.append(d.snapshot(0.0))
	var since_hit := 0.0 if kind == &"struggle" else 99.0
	var kill_frac := 0.0
	var printed_one := false
	while t < seconds - 0.0001:
		if kind == &"struggle":
			since_hit += step
			if since_hit + 0.0001 >= hit_every:
				d.note_hit(1.0)
				since_hit = 0.0
		kill_frac += kps * step
		while kill_frac >= 1.0:
			d.note_kill()
			kill_frac -= 1.0
		d.set_alive(pop, 56)
		d.tick(step, hp)
		t += step
		if kind == &"struggle" and not printed_one and t + 0.001 >= 1.0:
			printed_one = true
			lines.append(d.snapshot(t))
		if t + 0.001 >= next_print:
			lines.append(d.snapshot(t))
			next_print += 5.0
	return lines
