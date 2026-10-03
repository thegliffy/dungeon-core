extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	var state := GameState.new()
	state.new_run(31)
	check(not RankRules.evaluate(state.view()).ready, "a new core is rank G")
	state.core_xp = int(Catalog.ranks["F"]["xp"])
	state.reputation = 20
	state.happy_exits = 4
	check(not RankRules.evaluate(state.view()).ready, "four happy exits do not clear the F trial")
	state.happy_exits = 5
	check(RankRules.evaluate(state.view()).ready, "XP, reputation, and the trial promote to F")
	check(RankRules.offers_for("F", {}).size() == 3, "rank F offers 3 upgrades")
	state.phase = "summary"
	state.night = {"visitors": 1}
	state.mana = 40
	check(state.continue_from_summary().phase == "rankup", "dawn offers the rank-up")
	check(state.pending_offers.size() == 3, "the pending offer is one of three")
	var pick: String = state.pending_offers[0]
	check(state.choose_upgrade(pick).ok, "the pick applies")
	check(state.rank == "F" and state.upgrades.has(pick), "rank is now F and the upgrade stuck")
	check(RankRules.shop_status(state.view(), "glyph") == "locked", "glyph wants absorbed mages")
	state.note_absorb("mage", 2)
	check(RankRules.shop_status(state.view(), "glyph") == "buyable", "glyph is for sale once absorbed, not owned")
	check(not state.owned.has("glyph"), "ranking up does not give the design")
	check(RankRules.shop_status(state.view(), "golem") == "locked", "golem still wants rank E")
	state.reputation = 0
	check(state.rank == "F", "rank does not fall when reputation does")
	state.reputation = 30
	state.core_xp = int(Catalog.ranks["E"]["xp"])
	state.phase = "summary"
	state.night = {"visitors": 1}
	state.continue_from_summary()
	check(state.pending_rank == "E", "E is next")
	state.choose_upgrade(state.pending_offers[0])
	check(state.floors.size() == 2, "floor 2 arrives with E")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 8).get("kind", "")) == "stairs", "the stair replaces the old boss")
	check(RankRules.shop_status(state.view(), "floor_2") == "owned", "floor 2 counts as owned once granted")
	check(RankRules.shop_status(state.view(), "golem") == "buyable", "golem is buyable and not granted")
	state.core_xp = int(Catalog.ranks["D"]["xp"])
	state.reputation = 40
	state.veteran_survived = true
	state.phase = "summary"
	state.night = {"visitors": 1}
	state.continue_from_summary()
	check(state.pending_rank == "D", "D is offered")
	state.choose_upgrade(state.pending_offers[0])
	check(state.rank == "D" and state.v0_complete, "reaching D completes v0")
	check(RankRules.shop_status(state.view(), "skeleton_ii") == "buyable", "tier II is for sale after D")
	check(not state.owned.has("skeleton_ii"), "tier II is not free")
	return fails


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
