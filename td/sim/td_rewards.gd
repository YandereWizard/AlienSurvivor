class_name TdRewards
extends RefCounted
## Pure reward rolls and the host's tie break. No scene state.


const STATS_TEAM: PackedStringArray = [
	"attack_speed", "core_hp", "next_gold", "tower_xp", "tower_range",
]
const STATS_SELF: PackedStringArray = [
	"move_speed", "lightning", "weapon_damage", "ability_cd", "max_hp",
]


static func roll(book: TdRewardBook, seed_value: int, offer_n: int, peer_ids: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix(seed_value, offer_n)
	var ids: Array = peer_ids.duplicate()
	ids.sort()
	# Team draw first, then each peer in id order, so the sequence never
	# depends on dictionary order.
	var personal := {}
	var team := _draw(rng, book.team, book.offer_count)
	for id in ids:
		personal[int(id)] = _draw(rng, book.personal, book.offer_count)
	return {"team": team, "personal": personal}


static func _mix(seed_value: int, offer_n: int) -> int:
	var mixed := int(seed_value) + int(offer_n) * 9973
	if mixed <= 0:
		mixed = 1
	return mixed


static func _draw(rng: RandomNumberGenerator, pool: Array[TdRewardDef], count: int) -> PackedStringArray:
	var bag: Array[int] = []
	for i in pool.size():
		if pool[i] != null and String(pool[i].id) != "":
			bag.append(i)
	for i in bag.size():
		var j := rng.randi_range(i, bag.size() - 1)
		var swap: int = bag[i]
		bag[i] = bag[j]
		bag[j] = swap
	var out := PackedStringArray()
	var n := mini(maxi(count, 0), bag.size())
	for i in n:
		out.append(String(pool[bag[i]].id))
	return out


## Highest vote count wins. A tie goes to the host's vote when the host
## voted for one of the tied cards, otherwise the leftmost card.
## No votes at all is a tie across every card, so the left card wins.
static func tally(votes: Dictionary, offer_size: int, host_id: int) -> int:
	var size := maxi(offer_size, 1)
	var counts: Array[int] = []
	counts.resize(size)
	for key in votes.keys():
		var choice := int(votes[key])
		if choice >= 0 and choice < size:
			counts[choice] += 1
	var best := 0
	for n in counts:
		best = maxi(best, n)
	var tied: Array[int] = []
	for i in size:
		if counts[i] == best:
			tied.append(i)
	var host_vote := int(votes.get(host_id, -1))
	if tied.has(host_vote):
		return host_vote
	return int(tied[0])


static func player_max_hp(st: Dictionary) -> float:
	var who := TdCatalog.character(st.get("char_id", &"pebble"))
	var base := who.max_hp if who else 5.0
	return base + float(st.get("hp_bonus", 0.0))
