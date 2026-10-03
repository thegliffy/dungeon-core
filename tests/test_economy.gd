extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_prices()
	_refunds_and_upgrades()
	_upkeep_and_income()
	_tray_and_cap()
	return fails


func _prices() -> void:
	check(_cost("hallway") == 5 and _design("hallway") == 0, "hallway 5")
	check(_cost("room") == 10, "room 10")
	check(_cost("spike") == 8 and _design("spike") == 0, "spike 8, owned")
	check(_cost("slime") == 10 and _design("slime") == 0, "slime 10, owned")
	check(_design("net") == 120 and _cost("net") == 8, "net design 120, place 8")
	check(_design("skeleton") == 200 and _cost("skeleton") == 15, "skeleton design 200, place 15")
	check(_design("glyph") == 250 and _cost("glyph") == 15, "glyph design 250, place 15")
	check(_design("goblin") == 300 and _cost("goblin") == 20, "goblin design 300, place 20")
	check(_design("golem") == 500 and _cost("golem") == 30, "golem design 500, place 30")
	check(_cost("skeleton_ii") == 25 and _design("skeleton_ii") == 375, "skeleton II is 25 / 375")
	check(_design("warden_ii") == 800 and _cost("warden_ii") == 0, "warden II is 800 once")
	check(_design("spike_ii") == 15 * _cost("spike_ii"), "spike II design is 15x placement")
	check(_design("glyph_ii") == 15 * _cost("glyph_ii"), "glyph II design is 15x placement")
	check(int(Catalog.design("floor_2").get("design_cost", 1)) == 0, "floor 2 is free")


func _refunds_and_upgrades() -> void:
	check(Economy.refund(5) == 2, "hallway refunds 2")
	check(Economy.refund(8) == 4, "trap refunds 4")
	check(Economy.refund(15) == 7, "odd placement refunds the floor half")
	check(Economy.upgrade_cost("skeleton", "skeleton_ii") == 10, "upgrade pays the placement difference")
	check(Economy.move_cost(5) == 1, "moving a hallway costs 1")
	var state := GameState.new()
	state.new_run(21)
	state.mana = 200
	check(not state.buy_design("net").ok, "net stays locked until rogues are absorbed")
	state.note_absorb("rogue", 3)
	check(state.buy_design("net").ok, "net can be bought")
	check(state.mana == 80, "design purchase spends 120")
	check(not state.buy_design("net").ok, "a design is bought once")
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "place hallway")
	check(state.set_content(0, Pathing.ENTRANCE_COL, 1, "net").ok, "slot net")
	state.complete_construction()
	var before: int = state.mana
	var removed: Dictionary = state.remove_tile(0, Pathing.ENTRANCE_COL, 1)
	check(removed.ok, "remove returns the tile")
	check(state.mana == before + Economy.refund(5) + Economy.refund(8), "remove refunds placement only")
	check(state.mana < 200, "the design purchase is never refunded")
	state.rank = "D"
	state.mana = 200
	check(state.buy_design("spike_ii").ok, "spike II can be bought at D")
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	state.mana = 10
	var upgraded: Dictionary = state.upgrade_content(0, Pathing.ENTRANCE_COL, 1)
	check(upgraded.ok and int(upgraded.get("cost", -1)) == 4, "upgrade costs 4")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1).get("content", "")) == "spike_ii", "slot becomes spike II")


func _upkeep_and_income() -> void:
	var state := GameState.new()
	state.new_run(22)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 1, "room")
	state.set_content(0, Pathing.ENTRANCE_COL - 1, 1, "slime")
	state.complete_construction()
	check(Economy.total_upkeep(state.floors, 0) == 2, "spike 1 plus slime 1")
	check(Economy.total_upkeep(state.floors, 1) == 0, "lean upkeep subtracts 1 from each, floored at 0")
	var novice := int(Catalog.econ("spell_mana")["novice"])
	var seasoned := int(Catalog.econ("spell_mana")["seasoned"])
	check(Economy.spell_leak("novice", 0) == novice, "spell leak uses the data table")
	check(Economy.spell_leak("novice", 1) == int(novice * 5 / 4.0), "siphon is 25 percent more")
	check(Economy.glyph_leak("seasoned", 0) == int(seasoned * 5 / 4.0), "glyph pays extra on the spell")
	var kill := int(Catalog.econ("kill_danger"))
	var quiet := int(round(kill * int(Catalog.econ("kill_danger_upgrade_num")) / float(Catalog.econ("kill_danger_upgrade_den"))))
	check(Economy.kill_danger(0, false) == kill, "a kill adds the data-table danger")
	check(Economy.kill_danger(1, false) == quiet, "quiet graves cuts that by 30 percent")
	check(Economy.xp_from_mana(50) == int(50 * float(Catalog.econ("xp_from_mana_ratio"))), "core XP is a share of absorbed mana")


func _tray_and_cap() -> void:
	var state := GameState.new()
	state.new_run(23)
	var tray: Array = state.tray_ids()
	check(tray.has("hallway") and tray.has("slime") and tray.has("spike"), "owned designs are in the tray")
	check(not tray.has("net") and not tray.has("skeleton") and not tray.has("warden"), "unowned and non-placeable designs stay out")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var calm: Array = PartyFactory.forecast(100, 80, 70, rng)
	for party in calm:
		check(not bool(party.get("raid", false)), "danger 80 warns, it does not call a raid")
	check(Economy.danger_band(80) == "watched", "high danger is a warning band")
	check(Economy.danger_warning(80) != "", "the watched band has a warning")
	var parties: Array = PartyFactory.forecast(100, int(Catalog.econ("danger_raid")), 70, rng)
	var heads := 0
	var saw_raid := false
	for party in parties:
		heads += party["members"].size()
		if bool(party.get("raid", false)):
			saw_raid = true
			check(party["members"].size() <= 5, "raid party is at most 5")
	check(heads <= int(Catalog.econ("max_adventurers")), "forecast stays within 12 adventurers")
	check(heads >= 1 and saw_raid, "a guild raid is forecast only at the raid threshold")


func _cost(id: String) -> int:
	return int(Catalog.design(id).get("placement_cost", -1))


func _design(id: String) -> int:
	return int(Catalog.design(id).get("design_cost", -1))


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
