class_name TdDraft
extends RefCounted
## Host-side player drafts. A gap of 2-6 level-ups is rolled per player,
## then again after each offer. The offer is three cards. The player picks one.
## Nothing here pauses the match.

const PLACE := "place"
const UPGRADE := "upgrade"
const PERK := "perk"


static func roll_gap(rng: RandomNumberGenerator) -> int:
	var lo := 2
	var hi := 6
	var bal := TdCatalog.balance()
	if bal:
		lo = maxi(int(bal.draft_gap_min), 1)
		hi = maxi(int(bal.draft_gap_max), lo)
	return rng.randi_range(lo, hi)


static func gap_ok(n: int) -> bool:
	var lo := 2
	var hi := 6
	var bal := TdCatalog.balance()
	if bal:
		lo = maxi(int(bal.draft_gap_min), 1)
		hi = maxi(int(bal.draft_gap_max), lo)
	return n >= lo and n <= hi


## ctx keys: licenses (Array), towers (Array of {def_id, paths}).
static func make_offer(rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var cards: Array = []
	var place := _place_card(rng, ctx)
	if not place.is_empty():
		cards.append(place)
	var upgrade := _upgrade_card(ctx)
	if not upgrade.is_empty():
		cards.append(upgrade)
	var used := {}
	var guard := 0
	while cards.size() < 3 and guard < 12:
		guard += 1
		var perk := _perk_card(rng, used)
		if perk.is_empty():
			break
		var key := "%s:%s" % [String(perk.get("id", "")), String(perk.get("tower", ""))]
		if used.has(key):
			continue
		used[key] = true
		cards.append(perk)
	while cards.size() < 3:
		cards.append(_extra_card())
	return cards.slice(0, 3)


static func _place_card(rng: RandomNumberGenerator, ctx: Dictionary) -> Dictionary:
	var have: Array = ctx.get("licenses", [])
	var missing: Array[String] = []
	for id in TdProgress.tower_ids():
		if not have.has(String(id)):
			missing.append(String(id))
	if not missing.is_empty() and rng.randf() < 0.7:
		var pick := missing[rng.randi() % missing.size()]
		var data := TdCatalog.tower(StringName(pick))
		var name := data.display_name if data else pick
		return {
			"kind": PLACE,
			"id": "unlock",
			"tower": pick,
			"title": "Unlock %s" % name,
			"text": "You may place %s towers for the rest of this run. Gold still buys the pad." % name,
			"amount": 1.0,
		}
	return _extra_card()


static func _extra_card() -> Dictionary:
	return {
		"kind": PLACE,
		"id": "extra",
		"tower": "",
		"title": "Extra Tower",
		"text": "Place one more tower this run, on top of the usual cap.",
		"amount": 1.0,
	}


static func _upgrade_card(ctx: Dictionary) -> Dictionary:
	var towers: Array = ctx.get("towers", [])
	for tower in towers:
		if tower is not Dictionary:
			continue
		var tiers: Array = tower.get("paths", [0, 0, 0])
		for path in 3:
			if TdProgress.can_buy(tiers, path) == "":
				return {
					"kind": UPGRADE,
					"id": "tier",
					"tower": "",
					"title": "Free Tier",
					"text": "Add one upgrade tier to a tower you own. The path cap still applies.",
					"amount": 1.0,
				}
	return {}


static func _perk_card(rng: RandomNumberGenerator, used: Dictionary) -> Dictionary:
	var pool: Array[Dictionary] = []
	var bal := TdCatalog.balance()
	var slow := 0.10
	var range_n := 0.05
	var damage_n := 0.08
	var rate_n := 0.06
	if bal:
		slow = bal.perk_frost_slow
		range_n = bal.perk_range
		damage_n = bal.perk_damage
		rate_n = bal.perk_rate
	pool.append({
		"kind": PERK,
		"id": "frost_slow",
		"tower": "frost",
		"title": "Deeper Frost",
		"text": "Your Frost towers slow %d%% harder for the rest of the run." % int(round(slow * 100.0)),
		"amount": slow,
	})
	for id in TdProgress.tower_ids():
		var data := TdCatalog.tower(StringName(String(id)))
		var name := data.display_name if data else String(id)
		pool.append({
			"kind": PERK,
			"id": "range",
			"tower": String(id),
			"title": "%s Reach" % name,
			"text": "+%d%% range on your %s towers this run." % [int(round(range_n * 100.0)), name],
			"amount": range_n,
		})
		pool.append({
			"kind": PERK,
			"id": "damage",
			"tower": String(id),
			"title": "%s Punch" % name,
			"text": "+%d%% damage on your %s towers this run." % [int(round(damage_n * 100.0)), name],
			"amount": damage_n,
		})
		pool.append({
			"kind": PERK,
			"id": "rate",
			"tower": String(id),
			"title": "%s Cadence" % name,
			"text": "+%d%% fire rate on your %s towers this run." % [int(round(rate_n * 100.0)), name],
			"amount": rate_n,
		})
	var open: Array[Dictionary] = []
	for card in pool:
		var key := "%s:%s" % [String(card.get("id", "")), String(card.get("tower", ""))]
		if not used.has(key):
			open.append(card)
	if open.is_empty():
		return {}
	return open[rng.randi() % open.size()]
