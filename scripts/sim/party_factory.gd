extends RefCounted
class_name PartyFactory


static func forecast(reputation: int, danger: int, interest: int, rng: RandomNumberGenerator, grade: String = "", extra_slots: int = 0, draw_away: bool = false, quality: int = 0) -> Array:
	var parties: Array = []
	var heads := 0
	var cap := int(Catalog.econ("max_adventurers"))
	var raid_now := grade == "march" if grade != "" else danger >= int(Catalog.econ("danger_raid"))
	if raid_now:
		var raid_size := int(Catalog.econ("party_size_cap"))
		var raid := make_party(rng, "veteran", raid_size, true)
		parties.append(raid)
		heads += raid_size
	var slots := Economy.party_slots(reputation)
	if raid_now:
		slots = maxi(0, slots - 1)
	slots = maxi(0, slots - Economy.interest_slot_penalty(interest))
	if draw_away:
		slots = maxi(0, slots - 1)
	slots += extra_slots
	if slots == 0 and danger < 30:
		var num := int(Catalog.econ("pity_chance_num"))
		var den := int(Catalog.econ("pity_chance_den"))
		if rng.randi_range(1, den) <= num:
			slots = 1
	var band_name := Economy.grade_mix(grade) if grade != "" else Economy.danger_band(danger)
	var bumped := false
	for _i in slots:
		var size := roll_size(band_name, interest, 0, rng)
		if heads + size > cap:
			size = cap - heads
		if size < 1:
			break
		var level := Economy.soften_band(_level_for(band_name, rng), interest)
		if quality > 0 and not bumped:
			level = Economy.bump_band(level)
			bumped = true
		parties.append(make_party(rng, level, size, false))
		heads += size
	return parties


static func make_party(rng: RandomNumberGenerator, band: String, size: int, raid: bool) -> Dictionary:
	var classes: Dictionary = Catalog.adventurers["classes"]
	var names: Array = Catalog.adventurers["names"].duplicate()
	_shuffle(names, rng)
	var courage_table: Dictionary = Catalog.adventurers["courage"]
	var courage := int(courage_table["raid"] if raid else courage_table[band])
	var band_i := 0 if band == "novice" else (1 if band == "seasoned" else 2)
	var level := band_i + 1
	var members: Array = []
	var greed_sum := 0
	for i in size:
		var cls := _class_for(band, rng, raid, i)
		var spec: Dictionary = classes[cls]
		var hp: int = spec["hp"][band_i]
		var mp: int = spec["mp"][band_i]
		var dmg: int = spec["dmg"][band_i]
		var defense: int = spec["def"][band_i]
		var spell: int = spec["spell"][band_i]
		var greed := int(Catalog.adventurers["greed"][cls])
		var name: String = names[i % names.size()]
		members.append({
			"name": name,
			"cls": cls,
			"band": band,
			"level": level,
			"hp": hp,
			"hp_max": hp,
			"mp": mp,
			"mp_max": mp,
			"dmg": dmg,
			"atk": dmg,
			"def": defense,
			"spell": spell,
			"greed": greed,
			"courage": courage,
			"satisfaction": 0,
			"fear": 0,
			"visit_xp": 0,
		})
		greed_sum += greed
	var lead: Dictionary = members[0]
	var label := "%s the %s" % [lead["name"], classes[lead["cls"]]["title"]]
	if members.size() > 1:
		label = "%s's party" % lead["name"]
	return {
		"members": members,
		"band": band,
		"level": level,
		"raid": raid,
		"courage": courage,
		"greed": int(greed_sum / float(maxi(1, members.size()))),
		"satisfaction": 0,
		"fear": 0,
		"visit_xp": 0,
		"label": label,
	}


static func make_arrival(rng: RandomNumberGenerator, band_name: String, interest: int, extra_size: int, quality: int, raid: bool) -> Dictionary:
	if raid:
		return make_party(rng, "veteran", int(Catalog.econ("party_size_cap")), true)
	var size := roll_size(band_name, interest, extra_size, rng)
	var level := Economy.soften_band(_level_for(band_name, rng), interest)
	if quality > 0:
		level = Economy.bump_band(level)
	return make_party(rng, level, size, false)


static func roll_size(band_name: String, interest: int, village_extra: int, rng: RandomNumberGenerator) -> int:
	var cap := int(Catalog.econ("party_size_cap"))
	var roll := rng.randi_range(1, 100)
	var size := 2
	match band_name:
		"safe":
			size = 1 if roll <= 62 else (2 if roll <= 94 else 3)
		"challenging":
			if roll <= 28:
				size = 2
			elif roll <= 72:
				size = 3
			else:
				size = 4
		"deadly", "watched":
			if roll <= 18:
				size = 3
			elif roll <= 52:
				size = 4
			else:
				size = 5
		"raid":
			size = cap
		_:
			size = 2 if roll <= 55 else 3
	if interest >= 80 and size < cap and rng.randi_range(1, 100) <= 40:
		size += 1
	elif interest >= 60 and band_name != "safe" and size < cap and rng.randi_range(1, 100) <= 22:
		size += 1
	size += maxi(0, village_extra)
	return mini(cap, maxi(1, size))


static func _size_for(band_name: String, rng: RandomNumberGenerator) -> int:
	return roll_size(band_name, 70, 0, rng)


static func _level_for(band_name: String, rng: RandomNumberGenerator) -> String:
	match band_name:
		"safe":
			return "novice"
		"challenging":
			return "seasoned" if rng.randi_range(1, 100) <= 40 else "novice"
		"deadly", "watched":
			return "veteran" if rng.randi_range(1, 100) <= 55 else "seasoned"
		"raid":
			return "veteran"
		_:
			return "novice"


static func _class_for(band_name: String, rng: RandomNumberGenerator, raid: bool, index: int) -> String:
	if raid:
		var cycle := ["warrior", "mage", "rogue", "warrior", "mage"]
		return cycle[index % cycle.size()]
	var roll := rng.randi_range(1, 100)
	match band_name:
		"safe":
			if roll <= 50:
				return "warrior"
			if roll <= 80:
				return "rogue"
			return "mage"
		"deadly", "watched", "raid":
			if roll <= 40:
				return "mage"
			if roll <= 70:
				return "rogue"
			return "warrior"
		_:
			if roll <= 34:
				return "warrior"
			if roll <= 67:
				return "mage"
			return "rogue"


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp
