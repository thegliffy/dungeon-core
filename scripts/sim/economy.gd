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
			total += content_upkeep(live_content(cell), lean_stacks)
	return total


static func party_income(amount: int, heads: int) -> int:
	if amount == 0:
		return 0
	var cap := int(Catalog.econ("party_pay_heads"))
	var size := maxi(1, heads)
	if size <= cap:
		return amount
	return int(round(float(amount) * float(cap) / float(size)))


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
		return "Soft warning: no mana and no visitors. Rest the halls for free. %d quiet minutes left." % left
	return "Still broke and empty. Rest the halls, or the run ends in %d minutes." % left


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


static func dungeon_difficulty(floors: Array, boss_tier: int, promoted_design: String = "") -> int:
	var total := 0
	for floor in floors:
		var cells: Dictionary = floor["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			total += difficulty_of(live_content(cell))
	var boss_id := "warden_ii" if boss_tier >= 2 else "warden"
	total += difficulty_of(boss_id)
	if promoted_design != "":
		total += difficulty_of(promoted_design)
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
		return "No visitors this minute to measure. Difficulty still pays mana, core XP, and Danger."
	var expected := expected_difficulty(level)
	if difficulty + int(Catalog.econ("interest_easy_gap")) < expected:
		return "Too easy for these visitors. Interest fades until difficulty rises with them."
	if difficulty > expected + 2:
		return "Harder than these visitors. More mana and core XP, and more Danger."
	return "About right. Difficulty is near the visitors' level."


static func live_content(cell: Dictionary) -> String:
	if float(cell.get("build", 0.0)) > 0.0:
		return ""
	return str(cell.get("content", ""))


static func build_seconds(design: Dictionary) -> float:
	var kind := str(design.get("kind", ""))
	if kind == "tile":
		if int(design.get("span", 1)) >= 2:
			return float(Catalog.econ("build_big_room"))
		if str(design.get("tile", "")) == "room":
			return float(Catalog.econ("build_room"))
		return float(Catalog.econ("build_hallway"))
	if kind == "trap":
		return float(Catalog.econ("build_trap"))
	if kind == "monster":
		return float(Catalog.econ("build_monster"))
	return float(Catalog.econ("build_upgrade"))


static func diminish(base: int, count: int) -> int:
	if base <= 0 or count <= 0:
		return 0
	var total := 0
	var add := base
	var num := int(Catalog.econ("aura_diminish_num"))
	var den := maxi(1, int(Catalog.econ("aura_diminish_den")))
	for _i in count:
		total += add
		add = int(add * float(num) / float(den))
	return total


static func party_aura(party: Dictionary) -> Dictionary:
	var counts := {}
	for member in party.get("members", []):
		var person: Dictionary = member
		if int(person.get("hp", 1)) <= 0:
			continue
		var cls := str(person.get("cls", ""))
		counts[cls] = int(counts.get(cls, 0)) + 1
	var avoid := 0
	var disarm := 0
	var auras: Dictionary = Catalog.adventurers.get("auras", {})
	for cls in counts.keys():
		var spec: Dictionary = auras.get(cls, {})
		avoid += diminish(int(spec.get("trap_avoid", 0)), int(counts[cls]))
		disarm += diminish(int(spec.get("trap_disarm", 0)), int(counts[cls]))
	return {
		"trap_avoid": mini(int(Catalog.econ("trap_avoid_cap")), avoid),
		"trap_disarm": mini(int(Catalog.econ("trap_disarm_cap")), disarm),
	}


static func party_interval(interest: int, village_days: int, draw: bool) -> float:
	var base := float(Catalog.econ("party_interval"))
	var shift := (float(interest) - 70.0) * float(Catalog.econ("party_interval_interest"))
	var stage_i := 0
	var stages: Array = Catalog.econ("village_stages")
	var info := village_info(village_days)
	for i in stages.size():
		var stage: Dictionary = stages[i]
		if str(stage.get("id", "")) == str(info.get("id", "")):
			stage_i = i
	var gap := base - shift - float(stage_i) * float(Catalog.econ("party_interval_village"))
	if draw:
		var den := maxf(1.0, float(Catalog.econ("party_draw_den")))
		gap = gap * float(Catalog.econ("party_draw_num")) / den
	return clampf(gap, float(Catalog.econ("party_interval_min")), float(Catalog.econ("party_interval_max")))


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
		"trap_avoid": int(party_aura(party).get("trap_avoid", 0)),
		"trap_disarm": int(party_aura(party).get("trap_disarm", 0)),
		"members": copies,
	}


static func absorb_key(design_id: String) -> String:
	if design_id.ends_with("_ii"):
		return design_id.trim_suffix("_ii")
	return design_id


static func absorb_ready(design: Dictionary, absorb: Dictionary) -> bool:
	if str(design.get("source", "rank")) != "absorb":
		return true
	return int(absorb.get(str(design.get("absorb_type", "")), 0)) >= int(design.get("absorb_need", 1))


static func design_facts(design: Dictionary) -> String:
	var lines: PackedStringArray = []
	var blurb := str(design.get("blurb", ""))
	if blurb != "":
		lines.append(blurb)
	var stats := _design_stats(design)
	if stats != "":
		lines.append(stats)
	return "\n".join(lines)


static func _design_stats(design: Dictionary) -> String:
	var kind := str(design.get("kind", ""))
	var place := int(design.get("placement_cost", 0))
	var upkeep := int(design.get("upkeep", 0))
	if kind == "tile":
		if int(design.get("span", 1)) >= 2:
			return "2x2. Place %d. Group +%d, +%d HP, +%d attack." % [place, int(design.get("group_extra", 0)), int(design.get("bonus_hp", 0)), int(design.get("bonus_dmg", 0))]
		if str(design.get("tile", "")) == "hallway":
			return "Place %d. Holds one trap." % place
		return "Place %d. Holds one monster group." % place
	if kind == "trap":
		if bool(design.get("lethal", false)):
			return "%d damage. Lethal. Upkeep %d. Place %d." % [int(design.get("damage", 0)), upkeep, place]
		if bool(design.get("glyph", false)):
			return "Drains MP. Casters pay mana. Upkeep %d. Place %d." % [upkeep, place]
		if bool(design.get("slow", false)):
			return "Nonlethal. Slows the party. Upkeep %d. Place %d." % [upkeep, place]
		return "Upkeep %d. Place %d." % [upkeep, place]
	if kind == "monster":
		var low := int(design.get("count_min", 1))
		var high := int(design.get("count_max", low))
		var group := str(low) if low == high else "%d-%d" % [low, high]
		var attacks := int(design.get("attacks", 1))
		var attack := str(int(design.get("dmg", 0)))
		if attacks > 1:
			attack = "%d x %d" % [int(design.get("dmg", 0)), attacks]
		return "HP %d, attack %s, group %s. Upkeep %d. Place %d." % [int(design.get("hp", 0)), attack, group, upkeep, place]
	if kind == "boss" or kind == "boss_upgrade":
		return "HP %d, attack %d." % [int(design.get("hp", 0)), int(design.get("dmg", 0))]
	if kind == "floor":
		return "No mana cost."
	return ""


static func source_text(design: Dictionary, absorb: Dictionary) -> String:
	if str(design.get("source", "rank")) == "absorb":
		var need := int(design.get("absorb_need", 1))
		var have := int(absorb.get(str(design.get("absorb_type", "")), 0))
		var label := str(design.get("absorb_label", "foes"))
		if have < need:
			return "Absorb %d %s: %d/%d" % [need, label, have, need]
		return "Absorb %d %s" % [need, label]
	return "Rank %s" % str(design.get("rank", "G"))


static func stars_for(xp: int) -> int:
	var cuts: Array = Catalog.econ("evo_star_xp")
	var stars := 0
	for cut in cuts:
		if xp >= int(cut):
			stars += 1
	return mini(stars, cuts.size())


static func scaled_stat(base: int, stars: int) -> int:
	var pct := stars * int(Catalog.econ("evo_stat_pct"))
	return int(base * (100 + pct) / 100.0)


static func boss_stats(boss_tier: int, promoted: Dictionary) -> Dictionary:
	var boss_id := "warden_ii" if boss_tier >= 2 else "warden"
	var design := Catalog.design(boss_id)
	var hp := int(design.get("hp", 1))
	var dmg := int(design.get("dmg", 1))
	var title := str(design.get("name", "Warden"))
	if not promoted.is_empty() and str(promoted.get("name", "")) != "":
		hp += int(promoted.get("hp", 0))
		dmg += int(promoted.get("dmg", 0))
		title = str(promoted.get("name", title))
	return {
		"id": boss_id,
		"hp": hp,
		"dmg": dmg,
		"title": title,
		"fear": int(design.get("fear", 14)),
	}


static func village_info(days: int) -> Dictionary:
	var stages: Array = Catalog.econ("village_stages")
	var picked: Dictionary = stages[0]
	for stage in stages:
		var info: Dictionary = stage
		if days >= int(info.get("days", 0)):
			picked = info
	return picked


static func guild_score(danger: int, interest: int) -> int:
	var pivot := int(Catalog.econ("grade_interest_pivot"))
	var div := int(Catalog.econ("grade_interest_div"))
	var extra := 0
	if div > 0 and interest < pivot:
		extra = int((pivot - interest) / float(div))
	return danger + extra


static func grade_for_score(score: int) -> String:
	var bands: Array = Catalog.econ("grade_bands")
	for band in bands:
		var info: Dictionary = band
		if score < int(info.get("below", 999)):
			return str(info.get("id", "hearth"))
	var last: Dictionary = bands[bands.size() - 1]
	return str(last.get("id", "march"))


static func grade_index(grade: String) -> int:
	var bands: Array = Catalog.econ("grade_bands")
	for i in bands.size():
		var info: Dictionary = bands[i]
		if str(info.get("id", "")) == grade:
			return i
	return 0


static func grade_name(grade: String) -> String:
	var bands: Array = Catalog.econ("grade_bands")
	for band in bands:
		var info: Dictionary = band
		if str(info.get("id", "")) == grade:
			return str(info.get("name", grade))
	return grade.capitalize()


static func grade_mix(grade: String) -> String:
	var bands: Array = Catalog.econ("grade_bands")
	for band in bands:
		var info: Dictionary = band
		if str(info.get("id", "")) == grade:
			return str(info.get("mix", "safe"))
	return "safe"


static func step_grade(current: String, target: String) -> String:
	var bands: Array = Catalog.econ("grade_bands")
	var at := grade_index(current)
	var goal := grade_index(target)
	if at == goal:
		var info: Dictionary = bands[at]
		return str(info.get("id", current))
	var nxt := at + (1 if goal > at else -1)
	var stepped: Dictionary = bands[nxt]
	return str(stepped.get("id", current))


static func grade_warning(grade: String) -> String:
	if grade == "march":
		return "Guild notice: March. A raid is on the road."
	if grade == "oath":
		return "Guild notice: Oath. A March, and a raid, waits if this grade climbs."
	return ""


static func bump_band(band: String) -> String:
	if band == "novice":
		return "seasoned"
	if band == "seasoned":
		return "veteran"
	return band


static func rival_goal(mana_per_day: int) -> int:
	return maxi(int(Catalog.econ("rival_goal_floor")), mana_per_day)


static func companion_tip(floors: Array, rival: Dictionary) -> String:
	if str(rival.get("kind", "")) == "draw" and int(rival.get("days", 0)) > 0:
		return "%s is drawing parties away for %d minutes." % [str(rival.get("name", "A rival")), int(rival.get("days", 0))]
	if str(rival.get("kind", "")) == "challenge" and not bool(rival.get("resolved", false)):
		return "%s posts a mark: earn %d mana this minute." % [str(rival.get("name", "A rival")), int(rival.get("goal", 0))]
	for floor in floors:
		var cells: Dictionary = floor["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			if str(cell.get("kind", "")) != "hallway" or str(cell.get("content", "")) != "":
				continue
			var bits: PackedStringArray = str(id).split(",")
			var row := bits[1] if bits.size() > 1 else str(id)
			return "Hallway %s has no trap." % row
	for floor in floors:
		var cells: Dictionary = floor["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			if str(cell.get("kind", "")) != "room" or str(cell.get("content", "")) != "":
				continue
			var bits: PackedStringArray = str(id).split(",")
			var row := bits[1] if bits.size() > 1 else str(id)
			return "Room on row %s has no monsters." % row
	return ""


static func companion_recap(mana: int, xp: int, happy: int, fled: int, dead: int, kills: int, danger_delta: int, danger: int, interest: int, grade: String, dodges: int = 0, disarms: int = 0, drops: int = 0, chest_note: String = "") -> String:
	var line1 := "Mote: +%d mana, +%d core XP." % [mana, xp]
	var line2 := "%d left happy, %d fled, %d died. Kills %d." % [happy, fled, dead, kills]
	if dodges > 0 or disarms > 0:
		line2 += " Dodged %d, disarmed %d." % [dodges, disarms]
	if drops > 0:
		line2 += " Dropped %d." % drops
	var line3 := "Danger %+d to %d. Interest %d. Grade %s." % [danger_delta, danger, interest, grade_name(grade)]
	if chest_note != "":
		line3 += " " + chest_note
	return "%s\n%s\n%s" % [line1, line2, line3]


static func treasury_value(items: Array) -> int:
	var total := 0
	for entry in items:
		var item: Dictionary = entry
		total += int(item.get("value", 0))
	return total


static func chest_interest(value: int, empty: bool) -> int:
	if empty:
		return -int(Catalog.econ("chest_empty_interest"))
	if value < int(Catalog.econ("chest_poor_value")):
		return -int(Catalog.econ("chest_poor_interest"))
	var step := maxi(1, int(Catalog.econ("chest_interest_step")))
	var gain := maxi(1, int(float(value) / float(step)))
	return mini(int(Catalog.econ("chest_interest_cap")), gain)


static func party_block(party: Dictionary) -> String:
	var sheet := party_sheet(party)
	var lines: PackedStringArray = []
	var tag := "Guild raid · " if bool(sheet["raid"]) else ""
	lines.append("%s%s   Lv %d %s" % [tag, sheet["label"], int(sheet["level"]), str(sheet["band"])])
	lines.append("HP %d   MP %d   Atk %d   Def %d   Spell %d" % [sheet["hp"], sheet["mp"], sheet["atk"], sheet["def"], sheet["spell"]])
	lines.append("Trap avoid %d%%   Disarm %d%%" % [int(sheet.get("trap_avoid", 0)), int(sheet.get("trap_disarm", 0))])
	lines.append("Greed %d   Courage %d   Satisfaction %d   Fear %d   Visit XP %d" % [sheet["greed"], sheet["courage"], sheet["satisfaction"], sheet["fear"], sheet["visit_xp"]])
	for member in sheet["members"]:
		var person: Dictionary = member
		lines.append("%s the %s   Lv %d %s" % [person.get("name", ""), person.get("cls", ""), int(person.get("level", 1)), person.get("band", "")])
		lines.append("  HP %d/%d   MP %d/%d   Atk %d   Def %d   Spell %d" % [int(person.get("hp", 0)), int(person.get("hp_max", 0)), int(person.get("mp", 0)), int(person.get("mp_max", 0)), int(person.get("atk", person.get("dmg", 0))), int(person.get("def", 0)), int(person.get("spell", 0))])
		lines.append("  Greed %d   Courage %d   Satisfaction %d   Fear %d   Visit XP %d" % [int(person.get("greed", 0)), int(person.get("courage", 0)), int(person.get("satisfaction", 0)), int(person.get("fear", 0)), int(person.get("visit_xp", 0))])
		lines.append("  Trap avoid %d%%" % int(sheet.get("trap_avoid", 0)))
	return "\n".join(lines)
