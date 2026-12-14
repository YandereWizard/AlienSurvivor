class_name TdProgress
extends RefCounted
## Pebble-9 tower and weapon progression. Names, costs, and effect tags
## live here. Combat reads the tags. It does not invent a fourth path.

const SCRAP_COST: Array[int] = [30, 70, 140]
const WEAPON_ORDER: PackedStringArray = ["zapper", "disintegrator", "probe"]

const ABILITIES := {
	"zapper": {
		"name": "Tower Surge",
		"cd": 30.0,
		"dur": 6.0,
		"text": "Towers near Pebble fire 40% faster for 6s. Surges refresh. They do not stack.",
	},
	"disintegrator": {
		"name": "Annihilation Beam",
		"cd": 45.0,
		"dur": 3.0,
		"text": "A wide beam down the aim line. 6x damage a tick, ignores armor, and bubbles do not split.",
	},
	"probe": {
		"name": "Lifeline Burst",
		"cd": 60.0,
		"dur": 4.0,
		"text": "Nearby allies heal. A drone revives every downed ally at 40% health after a short channel.",
	},
}

# op: "*" multiply, "=" replace, "+" add, "!" flag.
const TOWERS := {
	"machine_gun": {
		"paths": [
			{"name": "Rate of Fire", "tiers": [
				{"name": "Hot Barrels", "text": "Fires 25% faster.", "fx": [["rate", "*", 1.25]]},
				{"name": "Twin Feed", "text": "Second barrel. Two shots a volley.", "fx": [["volley", "=", 2]]},
				{"name": "Gatling Rotor", "text": "Six-barrel rotary. Fastest sustained fire.", "fx": [["volley", "=", 6], ["rate", "*", 1.7]]},
			]},
			{"name": "Armor Piercing", "tiers": [
				{"name": "Slug Rounds", "text": "More damage per bullet.", "fx": [["damage", "*", 1.45]]},
				{"name": "Piercing Cores", "text": "Bullets pass through 2 enemies and crack armor.", "fx": [["pierce", "=", 2], ["crack", "!"]]},
				{"name": "Rail Coil", "text": "Long-range rails pierce 5 enemies.", "fx": [["pierce", "=", 5], ["range", "*", 1.4], ["rail", "!"]]},
			]},
			{"name": "Recon", "tiers": [
				{"name": "Scope Lens", "text": "More range.", "fx": [["range", "*", 1.3]]},
				{"name": "Juice Seeker", "text": "Homing rounds that prefer bubble fragments.", "fx": [["home", "!"], ["juice", "!"]]},
				{"name": "Overwatch Drone", "text": "A scout drone fires beside the tower.", "fx": [["drone", "!"]]},
			]},
		],
		"evos": [
			{"id": "hailstorm", "name": "Hailstorm Maelstrom", "kind": "finale", "path": 0, "gold": 1500, "level": 8,
				"text": "Continuous spray, and a bullet nova across every lane every few seconds."},
			{"id": "skewer", "name": "Skewer Lance", "kind": "cross", "path": 1, "path_b": 2, "gold": 600, "level": 0,
				"text": "One homing lance every 2s. It skewers a lane and marks targets for +25% damage."},
		],
	},
	"cannon": {
		"paths": [
			{"name": "Blast Zone", "tiers": [
				{"name": "Wide Shells", "text": "Larger splash.", "fx": [["splash", "*", 1.4]]},
				{"name": "Cluster Shells", "text": "The shell bursts into 4 bomblets.", "fx": [["cluster", "=", 4]]},
				{"name": "Seismic Mortar", "text": "Impact sends a shockwave ring.", "fx": [["seismic", "!"]]},
			]},
			{"name": "Payload", "tiers": [
				{"name": "Dense Core", "text": "More direct damage.", "fx": [["damage", "*", 1.5]]},
				{"name": "Armor Cracker", "text": "Hits strip armor for 4s.", "fx": [["crack", "!"]]},
				{"name": "Meteor Round", "text": "A huge blast that leaves a burning crater.", "fx": [["meteor", "!"]]},
			]},
			{"name": "Loader", "tiers": [
				{"name": "Auto-Loader", "text": "Fires 30% faster.", "fx": [["rate", "*", 1.3]]},
				{"name": "Twin Mortar Rack", "text": "Two barrels alternate shots.", "fx": [["twin", "!"]]},
				{"name": "Barrage Silo", "text": "Every 4th shot is a salvo of six rockets.", "fx": [["barrage", "=", 4]]},
			]},
		],
		"evos": [
			{"id": "earthsplitter", "name": "Earthsplitter", "kind": "finale", "path": 0, "gold": 1500, "level": 8,
				"text": "Shells rip a fissure along the lane. It burns, slows, and bubbles that die in it do not split."},
			{"id": "mothership", "name": "Mothership Barrage", "kind": "cross", "path": 0, "path_b": 2, "gold": 675, "level": 0,
				"text": "Every 15s an orbital volley hits the densest cluster on the map."},
		],
	},
	"frost": {
		"paths": [
			{"name": "Deep Freeze", "tiers": [
				{"name": "Chilled Core", "text": "A stronger slow.", "fx": [["slow", "*", 0.72]]},
				{"name": "Flash Freeze", "text": "Every 5th pulse freezes enemies for 1.5s.", "fx": [["freeze", "=", 5]]},
				{"name": "Absolute Zero Prism", "text": "Frozen enemies shatter for area damage.", "fx": [["shatter", "!"]]},
			]},
			{"name": "Aura", "tiers": [
				{"name": "Frost Field", "text": "A constant weak slow around the tower.", "fx": [["aura", "=", 0.78]]},
				{"name": "Glacier Pulse", "text": "A wide pulse every 3s.", "fx": [["glacier", "=", 3]]},
				{"name": "Blizzard Engine", "text": "A wide blizzard. Slowed bubbles split into slower children.", "fx": [["range", "*", 2.1], ["split_slow", "!"]]},
			]},
			{"name": "Support", "tiers": [
				{"name": "Rime Lens", "text": "More range.", "fx": [["range", "*", 1.28]]},
				{"name": "Brittle Frost", "text": "Slowed enemies take +15% damage from towers.", "fx": [["brittle", "!"]]},
				{"name": "Cryo-Link", "text": "Nearby towers shoot 10% faster.", "fx": [["cryo", "=", 1.10]]},
			]},
		],
		"evos": [
			{"id": "monolith", "name": "Absolute Zero Monolith", "kind": "finale", "path": 0, "gold": 1500, "level": 8,
				"text": "Every 12s the whole field freezes. Shattering a block hits its neighbors."},
			{"id": "aurora", "name": "Aurora Beacon", "kind": "cross", "path": 1, "path_b": 2, "gold": 750, "level": 0,
				"text": "Towers in the aurora shoot 20% faster, enemies slow, and the core heals 1% a second."},
		],
	},
	"tesla": {
		"paths": [
			{"name": "Chain Length", "tiers": [
				{"name": "Long Arcs", "text": "Two extra chain jumps.", "fx": [["jumps", "+", 2]]},
				{"name": "Forked Lightning", "text": "Each jump forks into a second bolt.", "fx": [["fork", "!"]]},
				{"name": "Storm Lattice", "text": "The chain hits up to 12 enemies and can bounce back.", "fx": [["lattice", "=", 12]]},
			]},
			{"name": "Voltage", "tiers": [
				{"name": "Overcharge", "text": "More damage.", "fx": [["damage", "*", 1.4]]},
				{"name": "Stun Jolt", "text": "15% chance to stun for 1s.", "fx": [["stun", "=", 0.15]]},
				{"name": "Thunder Core", "text": "Every 6th zap is a thunderclap down the chain.", "fx": [["thunder", "=", 6]]},
			]},
			{"name": "Conduction", "tiers": [
				{"name": "Static Field", "text": "Enemies near the tower take chip damage.", "fx": [["static", "=", 8]]},
				{"name": "Ground Rods", "text": "Chains relay through the tower pad.", "fx": [["rods", "!"]]},
				{"name": "Pylon Network", "text": "Chains jump through other Tesla towers.", "fx": [["pylon", "!"]]},
			]},
		],
		"evos": [
			{"id": "tempest", "name": "Tempest Engine", "kind": "finale", "path": 0, "gold": 1500, "level": 8,
				"text": "A storm over the lane. It strikes on its own, and each strike chains."},
			{"id": "plasma", "name": "Plasma Eye", "kind": "cross", "path": 1, "path_b": 2, "gold": 825, "level": 0,
				"text": "A plasma eye follows the front of the wave and burns everything under it."},
		],
	},
	"flamethrower": {
		"paths": [
			{"name": "Fuel", "tiers": [
				{"name": "Hot Mix", "text": "A stronger burn.", "fx": [["burn", "*", 1.5]]},
				{"name": "Napalm Pitch", "text": "Leaves burning tar on the path.", "fx": [["napalm", "!"]]},
				{"name": "Inferno Tanks", "text": "Burning spreads to nearby enemies.", "fx": [["spread", "!"]]},
			]},
			{"name": "Nozzle", "tiers": [
				{"name": "Long Nozzle", "text": "More range.", "fx": [["range", "*", 1.35]]},
				{"name": "Wide Fan", "text": "The cone becomes a wide fan.", "fx": [["fan", "!"]]},
				{"name": "Dragon Breath", "text": "Fire jets along the whole lane.", "fx": [["lane", "!"]]},
			]},
			{"name": "Heat", "tiers": [
				{"name": "Pilot Light", "text": "Ignites instantly.", "fx": [["ignite", "!"]]},
				{"name": "Cinder Pop", "text": "Burning kills burst. Bubble children spawn on fire.", "fx": [["cinder", "!"]]},
				{"name": "Furnace Core", "text": "The longer something burns, the harder it burns.", "fx": [["furnace", "!"]]},
			]},
		],
		"evos": [
			{"id": "wyrm", "name": "Wyrm Furnace", "kind": "finale", "path": 1, "gold": 1500, "level": 8,
				"text": "A sheet of flame along the lane. Burning enemies are stuck in place."},
			{"id": "sun", "name": "Mini-Sun Lobber", "kind": "cross", "path": 0, "path_b": 2, "gold": 900, "level": 0,
				"text": "Every 10s a mini-sun hovers on the path for 6s and flares onto other lanes."},
		],
	},
}

const WEAPONS := {
	"zapper": {
		"name": "Zapper",
		"pitch": "Single-target bolts that make nearby towers better.",
		"paths": [
			{"name": "Overclock", "tiers": [
				{"name": "Hair Trigger", "text": "+20% fire rate.", "fx": [["rate", "*", 1.2]]},
				{"name": "Twin Capacitors", "text": "Two bolts per volley.", "fx": [["volley", "=", 2]]},
				{"name": "Storm Pistol", "text": "A three-bolt fan.", "fx": [["volley", "=", 3], ["fan", "!"]]},
			]},
			{"name": "Charge", "tiers": [
				{"name": "Hot Cell", "text": "+30% bolt damage.", "fx": [["damage", "*", 1.3]]},
				{"name": "Piercing Bolt", "text": "Bolts pass through 2 enemies.", "fx": [["pierce", "=", 2]]},
				{"name": "Rail Zap", "text": "Every 5th shot is a piercing rail that cracks armor.", "fx": [["rail", "=", 5], ["crack", "!"]]},
			]},
			{"name": "Link", "tiers": [
				{"name": "Tuning Fork", "text": "Nearby towers gain +5% fire rate.", "fx": [["link_rate", "=", 1.05], ["link_range", "=", 140]]},
				{"name": "Relay Antenna", "text": "Wider aura: +10% fire rate and +20% tower XP.", "fx": [["link_rate", "=", 1.10], ["link_range", "=", 220], ["link_xp", "=", 1.2]]},
				{"name": "Command Uplink", "text": "+15% fire rate, +50% tower XP, Surge lasts 3s longer.", "fx": [["link_rate", "=", 1.15], ["link_range", "=", 260], ["link_xp", "=", 1.5], ["surge", "=", 3]]},
			]},
		],
	},
	"disintegrator": {
		"name": "Disintegrator",
		"pitch": "A beam rifle. Bubbles it pops do not split.",
		"paths": [
			{"name": "Beam Focus", "tiers": [
				{"name": "Narrow Lens", "text": "+25% range.", "fx": [["range", "*", 1.25]]},
				{"name": "Sustained Burn", "text": "Damage ramps while the same target stays in the beam.", "fx": [["ramp", "=", 2.0]]},
				{"name": "Singularity Lens", "text": "The beam pierces the line and ramps to 3x.", "fx": [["ramp", "=", 3.0], ["line", "!"]]},
			]},
			{"name": "Disintegrate", "tiers": [
				{"name": "Unstable Matter", "text": "Hits strip armor.", "fx": [["crack", "!"]]},
				{"name": "Cell Unraveling", "text": "Enemies under 20% health are erased.", "fx": [["execute", "!"]]},
				{"name": "Total Erasure", "text": "Erased enemies drop +50% Scrap and leave no fragments.", "fx": [["scrap", "=", 1.5], ["erase", "!"]]},
			]},
			{"name": "Reactor", "tiers": [
				{"name": "Power Cell", "text": "+25% damage.", "fx": [["damage", "*", 1.25]]},
				{"name": "Battery Swap", "text": "Ability cooldown -15%.", "fx": [["cd", "=", 0.85]]},
				{"name": "Fusion Core", "text": "Ability cooldown -30% and +1s beam.", "fx": [["cd", "=", 0.70], ["beam_dur", "=", 1]]},
			]},
		],
	},
	"probe": {
		"name": "Probe Launcher",
		"pitch": "Drones orbit, shoot, collect, and patch people up.",
		"paths": [
			{"name": "Swarm", "tiers": [
				{"name": "Twin Drone", "text": "A second drone orbits Pebble.", "fx": [["drones", "=", 2]]},
				{"name": "Wingmen", "text": "Three drones, each firing twice as fast.", "fx": [["drones", "=", 3], ["drone_rate", "=", 2]]},
				{"name": "Hive Cloud", "text": "Five drones that also ram.", "fx": [["drones", "=", 5], ["ram", "!"]]},
			]},
			{"name": "Salvage", "tiers": [
				{"name": "Magnet Beam", "text": "Double the radius for bonus Scrap.", "fx": [["magnet", "=", 220]]},
				{"name": "Scrap Sifter", "text": "+20% Scrap from kills near drones.", "fx": [["scrap", "=", 1.2]]},
				{"name": "Recycler Core", "text": "Drones collect from anywhere. Kills grant +10% team XP.", "fx": [["fetch", "!"], ["team", "=", 0.10]]},
			]},
			{"name": "Rescue", "tiers": [
				{"name": "Patch Beam", "text": "Drones heal Pebble 1% max health a second.", "fx": [["heal", "=", 0.01]]},
				{"name": "Rescue Tether", "text": "Revive time -30%, and drones heal nearby allies.", "fx": [["revive", "=", 0.7], ["heal_ally", "=", 0.01]]},
				{"name": "Guardian Halo", "text": "A halo blocks one hit every 10s for Pebble and the nearest ally.", "fx": [["shield", "!"]]},
			]},
		],
	},
}


static func tower_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id in TOWERS.keys():
		ids.append(String(id))
	return ids


static func has_tower(id: String) -> bool:
	return TOWERS.has(id)


static func has_weapon(id: String) -> bool:
	return WEAPONS.has(id)


static func path_name(group: String, id: String, path: int) -> String:
	var book: Dictionary = TOWERS if group == "tower" else WEAPONS
	if not book.has(id):
		return ""
	var paths: Array = book[id]["paths"]
	if path < 0 or path >= paths.size():
		return ""
	return String(paths[path]["name"])


static func tier_spec(group: String, id: String, path: int, tier: int) -> Dictionary:
	var book: Dictionary = TOWERS if group == "tower" else WEAPONS
	if tier < 1 or not book.has(id):
		return {}
	var paths: Array = book[id]["paths"]
	if path < 0 or path >= paths.size():
		return {}
	var tiers: Array = paths[path]["tiers"]
	if tier > tiers.size():
		return {}
	return tiers[tier - 1]


static func tier_name(group: String, id: String, path: int, tier: int) -> String:
	var spec := tier_spec(group, id, path, tier)
	return String(spec.get("name", ""))


static func evo_spec(id: String, index: int) -> Dictionary:
	if not TOWERS.has(id):
		return {}
	var evos: Array = TOWERS[id]["evos"]
	if index < 0 or index >= evos.size():
		return {}
	return evos[index]


static func ability(weapon_id: String) -> Dictionary:
	if ABILITIES.has(weapon_id):
		return ABILITIES[weapon_id]
	return ABILITIES["zapper"]


static func weapon_index(id: String) -> int:
	var idx := WEAPON_ORDER.find(id)
	return idx if idx >= 0 else 0


static func weapon_by_index(index: int) -> String:
	if index < 0 or index >= WEAPON_ORDER.size():
		return "zapper"
	return String(WEAPON_ORDER[index])


static func paths_of(record: Dictionary) -> Array:
	var raw: Variant = record.get("paths", record.get("wpath", [0, 0, 0]))
	if raw is Array and (raw as Array).size() >= 3:
		return [int(raw[0]), int(raw[1]), int(raw[2])]
	return [0, 0, 0]


static func layout_legal(tiers: Array) -> bool:
	var open := 0
	var deep := 0
	for i in 3:
		var tier := int(tiers[i])
		if tier < 0 or tier > 3:
			return false
		if tier > 0:
			open += 1
		if tier >= 3:
			deep += 1
	if open > 2 or deep > 1:
		return false
	if deep == 1:
		for i in 3:
			if int(tiers[i]) > 2 and int(tiers[i]) < 3:
				return false
	return true


## "" if the next tier on this path can be bought. "max" or "locked" otherwise.
static func can_buy(tiers: Array, path: int) -> String:
	if path < 0 or path > 2:
		return "locked"
	var cur := int(tiers[path])
	if cur >= 3:
		return "max"
	var trial := [int(tiers[0]), int(tiers[1]), int(tiers[2])]
	trial[path] = cur + 1
	if not layout_legal(trial):
		return "locked"
	return ""


## Why can_buy is not "". Empty when the next tier is legal.
static func block_reason(tiers: Array, path: int) -> String:
	var code := can_buy(tiers, path)
	if code == "":
		return ""
	if code == "max":
		return "Path is at T3"
	if path < 0 or path > 2 or tiers.size() < 3:
		return "Path is locked"
	var cur := int(tiers[path])
	var open := 0
	var deep := 0
	for i in 3:
		if int(tiers[i]) > 0:
			open += 1
		if int(tiers[i]) >= 3:
			deep += 1
	if cur <= 0 and open >= 2:
		return "Only two paths can be opened"
	if deep >= 1 and cur + 1 >= 3:
		return "Only one path can reach T3"
	return "Path is locked"


static func scrap_cost(have: int) -> int:
	if have < 0 or have >= SCRAP_COST.size():
		return 0
	return SCRAP_COST[have]


static func evo_level_need(spec: Dictionary) -> int:
	if String(spec.get("kind", "")) != "finale":
		return 0
	var bal := TdCatalog.balance()
	if bal and bal.evo_level > 0:
		return int(bal.evo_level)
	return int(spec.get("level", 8))


static func evo_gold_cost(spec: Dictionary) -> int:
	var bal := TdCatalog.balance()
	if String(spec.get("kind", "")) != "finale":
		if bal and bal.evo_cross_gold.size() > 0:
			var idx := _evo_tower_index(spec)
			if idx >= 0 and idx < bal.evo_cross_gold.size():
				var tuned := int(bal.evo_cross_gold[idx])
				if tuned > 0:
					return tuned
			var first := int(bal.evo_cross_gold[0])
			if first > 0:
				return first
		var listed := int(spec.get("gold", 0))
		return listed if listed > 0 else 750
	if bal and bal.evo_gold > 0:
		return int(bal.evo_gold)
	return int(spec.get("gold", 1500))


static func _evo_tower_index(spec: Dictionary) -> int:
	var want := String(spec.get("id", ""))
	if want == "":
		return -1
	for id in TOWERS.keys():
		for evo in TOWERS[id]["evos"]:
			if String(evo.get("id", "")) == want:
				return TdCatalog.tower_index(StringName(String(id)))
	return -1


static func evo_ready(id: String, tiers: Array, level: int, index: int) -> bool:
	var spec := evo_spec(id, index)
	if spec.is_empty():
		return false
	if String(spec.get("kind", "")) == "finale":
		return int(tiers[int(spec["path"])]) >= 3 and level >= evo_level_need(spec)
	var a := int(spec["path"])
	var b := int(spec["path_b"])
	return int(tiers[a]) >= 2 and int(tiers[b]) >= 2


static func evo_need_text(id: String, index: int) -> String:
	var spec := evo_spec(id, index)
	if spec.is_empty() or not TOWERS.has(id):
		return ""
	var paths: Array = TOWERS[id]["paths"]
	if String(spec.get("kind", "")) == "finale":
		var pname := String(paths[int(spec["path"])]["name"])
		return "%s T3 · level %d · %dg" % [pname, evo_level_need(spec), evo_gold_cost(spec)]
	var an := String(paths[int(spec["path"])]["name"])
	var bn := String(paths[int(spec["path_b"])]["name"])
	var cost := evo_gold_cost(spec)
	if cost > 0:
		return "%s T2 + %s T2 · %dg" % [an, bn, cost]
	return "%s T2 + %s T2" % [an, bn]


## One row per requirement. met is true when that row is already satisfied.
static func evo_checks(id: String, tiers: Array, level: int, gold: int, index: int) -> Array:
	var spec := evo_spec(id, index)
	var out: Array = []
	if spec.is_empty() or not TOWERS.has(id):
		return out
	var paths: Array = TOWERS[id]["paths"]
	if String(spec.get("kind", "")) == "finale":
		var p := int(spec["path"])
		var pname := String(paths[p]["name"])
		out.append({"text": "%s T3" % pname, "met": int(tiers[p]) >= 3})
		var need := evo_level_need(spec)
		out.append({"text": "Level %d (now %d)" % [need, level], "met": level >= need})
	else:
		var a := int(spec["path"])
		var b := int(spec["path_b"])
		out.append({"text": "%s T2 (now T%d)" % [String(paths[a]["name"]), int(tiers[a])], "met": int(tiers[a]) >= 2})
		out.append({"text": "%s T2 (now T%d)" % [String(paths[b]["name"]), int(tiers[b])], "met": int(tiers[b]) >= 2})
	var cost := evo_gold_cost(spec)
	if cost > 0:
		out.append({"text": "%dg (have %dg)" % [cost, gold], "met": gold >= cost})
	return out


## Combat numbers for the next tier on this path. Level scaling is on both sides.
static func upgrade_lines(data: TdTowerDef, tiers: Array, path: int, level: int) -> PackedStringArray:
	var lines: Array[String] = []
	if data == null or path < 0 or path > 2:
		return PackedStringArray(lines)
	var id := String(data.id)
	var cur := mods_for("tower", id, tiers)
	var nxt_tiers: Array = [int(tiers[0]), int(tiers[1]), int(tiers[2])]
	nxt_tiers[path] = int(tiers[path]) + 1
	var nxt := mods_for("tower", id, nxt_tiers)
	var dmg_l := TdRules.level_damage_mul(level)
	var rate_l := TdRules.level_rate_mul(level)
	_pair(lines, "Damage", data.damage * float(cur.get("damage", 1.0)) * dmg_l, data.damage * float(nxt.get("damage", 1.0)) * dmg_l)
	_pair(lines, "Fire rate", data.fire_rate * float(cur.get("rate", 1.0)) * rate_l, data.fire_rate * float(nxt.get("rate", 1.0)) * rate_l)
	_pair(lines, "Range", data.range_px * float(cur.get("range", 1.0)), data.range_px * float(nxt.get("range", 1.0)))
	if data.splash_radius > 0.0:
		_pair(lines, "Splash", data.splash_radius * float(cur.get("splash", 1.0)), data.splash_radius * float(nxt.get("splash", 1.0)))
	if data.dot_dps > 0.0:
		_pair(lines, "Burn", data.dot_dps * float(cur.get("burn", 1.0)) * dmg_l, data.dot_dps * float(nxt.get("burn", 1.0)) * dmg_l)
	if data.slow_factor < 0.999 or not is_equal_approx(float(cur.get("slow", 1.0)), float(nxt.get("slow", 1.0))):
		var before := data.slow_factor * float(cur.get("slow", 1.0))
		var after := data.slow_factor * float(nxt.get("slow", 1.0))
		_pair(lines, "Slow", (1.0 - before) * 100.0, (1.0 - after) * 100.0, "%")
	_pair_int(lines, "Volley", int(cur.get("volley", 1)), int(nxt.get("volley", 1)))
	_pair_int(lines, "Pierce", int(cur.get("pierce", 0)), int(nxt.get("pierce", 0)))
	_pair_int(lines, "Jumps", data.chain_jumps + int(cur.get("jumps", 0)), data.chain_jumps + int(nxt.get("jumps", 0)))
	if lines.is_empty():
		var spec := tier_spec("tower", id, path, int(tiers[path]) + 1)
		var blurb := String(spec.get("text", ""))
		if blurb != "":
			lines.append(blurb)
	return PackedStringArray(lines)


static func _pair(lines: Array[String], label: String, before: float, after: float, suffix: String = "") -> void:
	if is_equal_approx(before, after):
		return
	lines.append("%s  %s%s  ->  %s%s" % [label, _num(before), suffix, _num(after), suffix])


static func _pair_int(lines: Array[String], label: String, before: int, after: int) -> void:
	if before == after:
		return
	lines.append("%s  %d  ->  %d" % [label, before, after])


static func _num(n: float) -> String:
	if is_equal_approx(n, round(n)):
		return str(int(round(n)))
	return "%.1f" % n


static func player_xp_to_next(level: int) -> int:
	var base := 80
	var step := 45
	var bal := TdCatalog.balance()
	if bal:
		base = int(bal.player_xp_level_base)
		step = int(bal.player_xp_level_step)
	return base + step * maxi(level, 1)


static func xp_to_next(level: int) -> int:
	var base := 45
	var step := 30
	var bal := TdCatalog.balance()
	if bal:
		base = int(bal.tower_xp_level_base)
		step = int(bal.tower_xp_level_step)
	return base + step * maxi(level, 1)


static func mods_for(group: String, id: String, tiers: Array) -> Dictionary:
	var mods := {
		"rate": 1.0,
		"damage": 1.0,
		"range": 1.0,
		"splash": 1.0,
		"burn": 1.0,
		"slow": 1.0,
		"volley": 1,
		"pierce": 0,
		"jumps": 0,
		"cd": 1.0,
	}
	var book: Dictionary = TOWERS if group == "tower" else WEAPONS
	if not book.has(id):
		return mods
	var paths: Array = book[id]["paths"]
	for p in mini(paths.size(), tiers.size()):
		var owned := clampi(int(tiers[p]), 0, 3)
		var list: Array = paths[p]["tiers"]
		for t in owned:
			if t >= list.size():
				break
			for entry in list[t]["fx"]:
				_apply(mods, entry as Array)
	return mods


static func _apply(mods: Dictionary, entry: Array) -> void:
	var key := String(entry[0])
	var op := String(entry[1])
	var n := float(entry[2]) if entry.size() > 2 else 1.0
	match op:
		"*":
			mods[key] = float(mods.get(key, 1.0)) * n
		"=":
			mods[key] = n
		"+":
			mods[key] = float(mods.get(key, 0.0)) + n
		_:
			mods[key] = true


static func flag(mods: Dictionary, key: String) -> bool:
	return bool(mods.get(key, false))


static func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if TOWERS.size() != 5 or WEAPONS.size() != 3 or ABILITIES.size() != 3:
		errors.append("progress count")
	for id in TOWERS.keys():
		var paths: Array = TOWERS[id]["paths"]
		var evos: Array = TOWERS[id]["evos"]
		if paths.size() != 3 or evos.size() != 2:
			errors.append("progress %s" % String(id))
			continue
		for path in paths:
			if (path["tiers"] as Array).size() != 3:
				errors.append("tiers %s" % String(id))
		if not layout_legal([3, 2, 0]) or not layout_legal([2, 2, 0]) or layout_legal([2, 2, 1]) or layout_legal([3, 3, 0]):
			errors.append("cap %s" % String(id))
		if not evo_ready(String(id), [3, 0, 0], 8, 0) and String(evo_spec(String(id), 0).get("kind", "")) == "finale":
			if int(evo_spec(String(id), 0)["path"]) == 0:
				errors.append("finale %s" % String(id))
	if scrap_cost(0) != 30 or scrap_cost(1) != 70 or scrap_cost(2) != 140:
		errors.append("scrap")
	if can_buy([3, 2, 0], 2) != "locked" or can_buy([3, 2, 0], 1) != "locked" or can_buy([3, 0, 0], 0) != "max":
		errors.append("cap buy")
	if can_buy([2, 2, 0], 0) != "" or can_buy([1, 0, 0], 1) != "":
		errors.append("cap open")
	if not evo_ready("machine_gun", [0, 2, 2], 1, 1) or evo_ready("machine_gun", [3, 2, 0], 8, 1):
		errors.append("cross")
	if evo_ready("machine_gun", [3, 0, 0], 7, 0) or not evo_ready("machine_gun", [3, 0, 0], 8, 0):
		errors.append("finale level")
	return errors
