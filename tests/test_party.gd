extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_stats()
	_size()
	_aura_cap()
	_income()
	_sheet_and_log()
	_pace()
	return fails


func _stats() -> void:
	var classes: Dictionary = Catalog.adventurers["classes"]
	var warrior: Dictionary = classes["warrior"]
	var mage: Dictionary = classes["mage"]
	var rogue: Dictionary = classes["rogue"]
	check(warrior["hp"] == [47, 68, 92], "warrior HP is the modest bump")
	check(warrior["dmg"] == [8, 12, 16], "warrior attack is the modest bump")
	check(mage["hp"] == [24, 33, 42] and mage["dmg"] == [5, 7, 9], "mage HP and attack are the modest bump")
	check(rogue["hp"] == [33, 47, 61] and rogue["dmg"] == [7, 11, 14], "rogue HP and attack are the modest bump")
	var state := GameState.new()
	state.new_run(9)
	var party := PartyFactory.make_party(state.rng, "novice", 1, false)
	var member: Dictionary = party["members"][0]
	var spec: Dictionary = classes[str(member["cls"])]
	check(int(member["hp"]) == int(spec["hp"][0]), "a novice is created from the bumped table")
	check(int(member["dmg"]) == int(spec["dmg"][0]), "novice attack matches the table")


func _size() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var safe_sum := 0
	var hard_sum := 0
	var saw_five := false
	for _i in 80:
		var safe := PartyFactory.roll_size("safe", 70, 0, rng)
		var hard := PartyFactory.roll_size("deadly", 85, 1, rng)
		check(safe >= 1 and safe <= 5, "a safe party stays within 1 to 5")
		check(hard >= 1 and hard <= 5, "a deadly party stays within 1 to 5")
		safe_sum += safe
		hard_sum += hard
		if hard == 5:
			saw_five = true
	check(hard_sum > safe_sum, "higher bands and Interest field larger parties")
	check(saw_five, "a strong hall can field a party of 5")
	var state := GameState.new()
	state.new_run(11)
	var raid := PartyFactory.make_arrival(state.rng, "watched", 90, 0, 0, true)
	check(raid["members"].size() == 5, "a raid arrives with 5")
	var town := PartyFactory.make_arrival(state.rng, "deadly", 90, 1, 1, false)
	check(town["members"].size() <= 5, "village size cannot pass 5")


func _aura_cap() -> void:
	var state := GameState.new()
	state.new_run(12)
	var party := PartyFactory.make_party(state.rng, "veteran", 5, false)
	for member in party["members"]:
		member["cls"] = "rogue"
		member["hp"] = 10
	var aura := Economy.party_aura(party)
	check(int(aura["trap_avoid"]) <= int(Catalog.econ("trap_avoid_cap")), "five rogues stay under the avoid cap")
	check(int(aura["trap_disarm"]) <= int(Catalog.econ("trap_disarm_cap")), "five rogues stay under the disarm cap")
	var saved: int = int(Catalog.adventurers["auras"]["rogue"]["trap_avoid"])
	Catalog.adventurers["auras"]["rogue"]["trap_avoid"] = 40
	var stacked := Economy.party_aura(party)
	Catalog.adventurers["auras"]["rogue"]["trap_avoid"] = saved
	check(int(stacked["trap_avoid"]) == int(Catalog.econ("trap_avoid_cap")), "the avoid cap still clamps a tall stack")


func _income() -> void:
	check(Economy.party_income(36, 4) == 36, "a party of 4 pays the old death mana")
	check(Economy.party_income(36, 1) == 36, "a solo still pays full mana")
	check(Economy.party_income(36, 5) == 29, "a party of 5 pays 4/5 of the mana, rounded")
	check(Economy.party_income(6, 5) == 5, "spell mana from five casters stays near four")
	check(Economy.party_income(0, 5) == 0, "zero stays zero")


func _sheet_and_log() -> void:
	var state := GameState.new()
	state.new_run(13)
	var party := PartyFactory.make_party(state.rng, "seasoned", 5, false)
	var sheet := Economy.party_sheet(party)
	check(sheet["members"].size() == 5, "the party card lists 5")
	var block := Economy.party_block(sheet)
	check(block.count("\n") >= 8, "the sheet has a line for each member")
	var visit := VisitSim.begin_visit(state.floors, party, {})
	state.absorb_events(visit["events"])
	var text := str(state.event_log[0].get("text", ""))
	check(text.find("arrives") >= 0, "the arrival log names the party")
	var named := 0
	for member in party["members"]:
		if text.find(str(member["name"])) >= 0:
			named += 1
	check(named == 5, "the arrival log names all 5")


func _pace() -> void:
	var state := GameState.new()
	state.new_run(21)
	state.mana += 400
	for row in range(1, 7):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	state.complete_construction()
	for i in 3:
		var party := PartyFactory.make_party(state.rng, "veteran", 5, false)
		var visit := VisitSim.begin_visit(state.floors, party, {"core_hp": state.core_hp, "boss_tier": 1, "siphon": 0, "gentle": 0, "promoted": {}})
		state.active.append(visit)
	var started := Time.get_ticks_msec()
	for _step in 200:
		state.advance(0.05 * 4.0)
		if state.phase != "live":
			if state.phase == "rankup":
				state.choose_upgrade(str(state.pending_offers[0]))
			else:
				break
	var elapsed := Time.get_ticks_msec() - started
	check(elapsed < 2500, "three parties at 4x stay cheap to simulate")
	check(state.event_log.size() > 0, "the fast walk still writes the log")


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
