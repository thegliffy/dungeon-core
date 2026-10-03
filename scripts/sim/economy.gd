extends RefCounted
class_name Economy


static func refund(cost: int) -> int:
	var num := int(Catalog.econ("refund_numerator"))
	var den := int(Catalog.econ("refund_denominator"))
	return int(cost * num / float(den))


static func move_cost(placement_cost: int) -> int:
	var num := int(Catalog.econ("move_numerator"))
	var den := int(Catalog.econ("move_denominator"))
	return maxi(1, int(placement_cost * num / float(den)))


static func upgrade_cost(from_id: String, to_id: String) -> int:
	var src: Dictionary = Catalog.design(from_id)
	var dst: Dictionary = Catalog.design(to_id)
	return maxi(0, int(dst.get("placement_cost", 0)) - int(src.get("placement_cost", 0)))


static func content_upkeep(design_id: String, lean_stacks: int) -> int:
	if design_id == "":
		return 0
	var design := Catalog.design(design_id)
	var amount := int(design.get("upkeep", 0))
	if lean_stacks > 0:
		amount = maxi(0, amount - int(Catalog.econ("upkeep_discount")) * lean_stacks)
	return amount


static func total_upkeep(floors: Array, lean_stacks: int) -> int:
	var total := 0
	for floor in floors:
		var cells: Dictionary = floor["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			total += content_upkeep(str(cell.get("content", "")), lean_stacks)
	return total


static func spell_leak(band: String, siphon_stacks: int) -> int:
	var table: Dictionary = Catalog.econ("spell_mana")
	var amount := int(table.get(band, 6))
	var num := int(Catalog.econ("spell_mana_upgrade_num"))
	var den := int(Catalog.econ("spell_mana_upgrade_den"))
	for _i in siphon_stacks:
		amount = int(amount * num / float(den))
	return amount


static func glyph_leak(band: String, siphon_stacks: int) -> int:
	var base := spell_leak(band, siphon_stacks)
	var num := int(Catalog.econ("glyph_mana_num"))
	var den := int(Catalog.econ("glyph_mana_den"))
	return int(base * num / float(den))


static func kill_danger(gentle_stacks: int, wiped: bool) -> int:
	var amount := int(Catalog.econ("kill_danger"))
	if wiped:
		amount += int(Catalog.econ("wipe_danger"))
	var num := int(Catalog.econ("kill_danger_upgrade_num"))
	var den := int(Catalog.econ("kill_danger_upgrade_den"))
	for _i in gentle_stacks:
		amount = int(round(amount * num / float(den)))
	return amount


static func xp_from_mana(mana: int) -> int:
	return int(mana * float(Catalog.econ("xp_from_mana_ratio")))


static func clamp_meter(value: int) -> int:
	return clampi(value, 0, 100)


static func danger_band(danger: int) -> String:
	if danger >= int(Catalog.econ("danger_raid")):
		return "raid"
	if danger >= int(Catalog.econ("danger_watched")):
		return "watched"
	if danger >= int(Catalog.econ("danger_deadly")):
		return "deadly"
	if danger >= int(Catalog.econ("danger_challenging")):
		return "challenging"
	return "safe"


static func danger_warning(danger: int) -> String:
	var band := danger_band(danger)
	if band == "raid":
		return "Guild raid. They came for the core."
	if band == "watched":
		return "The guild is watching. A raid waits until Danger %d." % int(Catalog.econ("danger_raid"))
	return ""


static func starvation_warning(days: int) -> String:
	if days <= 0:
		return ""
	var left := int(Catalog.econ("starvation_days")) - days
	if days <= 2:
		return "Soft warning: no mana and no visitors. Rest the halls for free. %d quiet dawns left." % left
	return "Still broke and empty. Rest the halls, or the run ends in %d dawns." % left


static func party_slots(reputation: int) -> int:
	var cuts: Array = Catalog.econ("rep_party_thresholds")
	if reputation < int(cuts[0]):
		return 0
	if reputation < int(cuts[1]):
		return 1
	if reputation < int(cuts[2]):
		return 2
	return 3


static func difficulty_of(design_id: String) -> int:
	if design_id == "":
		return 0
	return int(Catalog.design(design_id).get("difficulty", 0))


static func dungeon_difficulty(floors: Array, boss_tier: int) -> int:
	var total := 0
	for floor in floors:
		var cells: Dictionary = floor["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			total += difficulty_of(str(cell.get("content", "")))
	var boss_id := "warden_ii" if boss_tier >= 2 else "warden"
	total += difficulty_of(boss_id)
	return total


static func difficulty_bonus(difficulty: int) -> Dictionary:
	var mana := difficulty * int(Catalog.econ("difficulty_mana"))
	var xp := difficulty * int(Catalog.econ("difficulty_xp"))
	var div := int(Catalog.econ("difficulty_danger_div"))
	var danger := 0
	if div > 0:
		danger = int(difficulty / div)
	danger = mini(int(Catalog.econ("difficulty_danger_cap")), danger)
	return {"mana": mana, "xp": xp, "danger": danger}


static func scale_income(amount: int, interest: int) -> int:
	if interest >= int(Catalog.econ("interest_low")):
		return amount
	var num := int(Catalog.econ("interest_income_num"))
	var den := int(Catalog.econ("interest_income_den"))
	return int(amount * num / float(den))


static func band_level(band: String) -> int:
	if band == "veteran":
		return 3
	if band == "seasoned":
		return 2
	return 1


static func visitor_level(parties: Array) -> int:
	var level := 0
	for party in parties:
		var group: Dictionary = party
		var members: Array = group.get("members", [])
		if members.is_empty():
			level = maxi(level, band_level(str(group.get("band", "novice"))))
			continue
		for member in members:
			var person: Dictionary = member
			var lv := int(person.get("level", band_level(str(person.get("band", group.get("band", "novice"))))))
			level = maxi(level, lv)
	return level


static func expected_difficulty(level: int) -> int:
	return level * int(Catalog.econ("interest_per_level"))


static func interest_delta(difficulty: int, parties: Array, days_since_progress: int, made_progress: bool) -> int:
	var delta := 0
	var level := visitor_level(parties)
	if level > 0:
		var expected := expected_difficulty(level)
		if difficulty + int(Catalog.econ("interest_easy_gap")) < expected:
			delta -= int(Catalog.econ("interest_decay_easy"))
		elif difficulty + 2 >= expected:
			delta += int(Catalog.econ("interest_recover"))
	if not made_progress and days_since_progress + 1 >= int(Catalog.econ("interest_stale_days")):
		delta -= int(Catalog.econ("interest_decay_stale"))
	var cap := int(Catalog.econ("interest_decay_cap"))
	if delta < -cap:
		delta = -cap
	return delta


static func soften_band(band: String, interest: int) -> String:
	if interest >= int(Catalog.econ("interest_low")):
		return band
	if band == "veteran":
		return "seasoned"
	if band == "seasoned":
		return "novice"
	return band


static func interest_slot_penalty(interest: int) -> int:
	if interest < int(Catalog.econ("interest_low")):
		return 1
	return 0


static func interest_warning(interest: int) -> String:
	if interest < int(Catalog.econ("interest_low")):
		return "Interest is low. Fewer, weaker visitors, and less income, until the dungeon matches them."
	if interest < int(Catalog.econ("interest_warn")):
		return "Interest is fading. Raise difficulty with the visitors, or buy a new design."
	return ""


static func fit_note(difficulty: int, parties: Array) -> String:
	var level := visitor_level(parties)
	if level <= 0:
		return "No visitors tonight to measure. Difficulty still pays mana, core XP, and Danger."
	var expected := expected_difficulty(level)
	if difficulty + int(Catalog.econ("interest_easy_gap")) < expected:
		return "Too easy for these visitors. Interest fades until difficulty rises with them."
	if difficulty > expected + 2:
		return "Harder than these visitors. More mana and core XP, and more Danger."
	return "About right. Difficulty is near the visitors' level."


static func party_sheet(party: Dictionary) -> Dictionary:
	var members: Array = party.get("members", [])
	var hp := 0
	var mp := 0
	var atk := 0
	var spell := 0
	var defense := 0
	var copies: Array = []
	for member in members:
		var person: Dictionary = member.duplicate(true)
		hp += int(person.get("hp", 0))
		mp += int(person.get("mp", 0))
		atk += int(person.get("atk", person.get("dmg", 0)))
		spell += int(person.get("spell", 0))
		defense += int(person.get("def", 0))
		copies.append(person)
	var count := maxi(1, members.size())
	return {
		"label": str(party.get("label", "A party")),
		"band": str(party.get("band", "novice")),
		"raid": bool(party.get("raid", false)),
		"level": int(party.get("level", band_level(str(party.get("band", "novice"))))),
		"hp": hp,
		"mp": mp,
		"atk": atk,
		"def": int(round(float(defense) / float(count))),
		"spell": spell,
		"greed": int(party.get("greed", 0)),
		"courage": int(party.get("courage", 0)),
		"satisfaction": int(party.get("satisfaction", 0)),
		"fear": int(party.get("fear", 0)),
		"visit_xp": int(party.get("visit_xp", 0)),
		"members": copies,
	}


static func party_block(party: Dictionary) -> String:
	var sheet := party_sheet(party)
	var lines: PackedStringArray = []
	var tag := "Guild raid · " if bool(sheet["raid"]) else ""
	lines.append("%s%s   Lv %d %s" % [tag, sheet["label"], int(sheet["level"]), str(sheet["band"])])
	lines.append("HP %d   MP %d   Atk %d   Def %d   Spell %d" % [sheet["hp"], sheet["mp"], sheet["atk"], sheet["def"], sheet["spell"]])
	lines.append("Greed %d   Courage %d   Satisfaction %d   Fear %d   Visit XP %d" % [sheet["greed"], sheet["courage"], sheet["satisfaction"], sheet["fear"], sheet["visit_xp"]])
	for member in sheet["members"]:
		var person: Dictionary = member
		lines.append("%s the %s   Lv %d %s" % [person.get("name", ""), person.get("cls", ""), int(person.get("level", 1)), person.get("band", "")])
		lines.append("  HP %d/%d   MP %d/%d   Atk %d   Def %d   Spell %d" % [int(person.get("hp", 0)), int(person.get("hp_max", 0)), int(person.get("mp", 0)), int(person.get("mp_max", 0)), int(person.get("atk", person.get("dmg", 0))), int(person.get("def", 0)), int(person.get("spell", 0))])
		lines.append("  Greed %d   Courage %d   Satisfaction %d   Fear %d   Visit XP %d" % [int(person.get("greed", 0)), int(person.get("courage", 0)), int(person.get("satisfaction", 0)), int(person.get("fear", 0)), int(person.get("visit_xp", 0))])
	return "\n".join(lines)
