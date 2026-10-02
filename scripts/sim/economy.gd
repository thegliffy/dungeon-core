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
