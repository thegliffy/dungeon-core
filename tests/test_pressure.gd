extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_difficulty()
	_interest()
	_raid()
	_sheet()
	return fails


func _difficulty() -> void:
	var state := GameState.new()
	state.new_run(4)
	var warden := int(Catalog.design("warden").get("difficulty", -1))
	var spike := int(Catalog.design("spike").get("difficulty", -1))
	check(Economy.dungeon_difficulty(state.floors, state.boss_tier) == warden, "a boss-only dungeon scores the warden")
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a hallway can be placed")
	check(state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike").ok, "a spike can be slotted")
	state.complete_construction()
	var with_spike := Economy.dungeon_difficulty(state.floors, state.boss_tier)
	check(with_spike == warden + spike, "a spike adds its own difficulty")
	var cell := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1)
	cell["count"] = 3
	check(Economy.dungeon_difficulty(state.floors, state.boss_tier) == with_spike, "a monster group counts once")
	state.boss_tier = 2
	var warden_ii := int(Catalog.design("warden_ii").get("difficulty", -1))
	check(Economy.dungeon_difficulty(state.floors, state.boss_tier) == spike + warden_ii, "tier II boss uses its own score")
	state.boss_tier = 1
	var prev := Economy.difficulty_bonus(0)
	var cap := int(Catalog.econ("difficulty_danger_cap"))
	for step in range(1, 8):
		var now := Economy.difficulty_bonus(step * 6)
		check(int(now["mana"]) > int(prev["mana"]), "higher difficulty pays more mana")
		check(int(now["xp"]) > int(prev["xp"]), "higher difficulty pays more core XP")
		if int(prev["danger"]) < cap:
			check(int(now["danger"]) > int(prev["danger"]), "danger rises with difficulty until the cap")
		else:
			check(int(now["danger"]) == cap, "danger stays at the cap")
		prev = now
	check(int(Economy.difficulty_bonus(500)["danger"]) == cap, "a huge dungeon still caps its danger bonus")
	check(Economy.scale_income(100, 70) == 100, "healthy interest leaves income alone")
	check(Economy.scale_income(100, 10) == int(100 * 7 / 10.0), "low interest pays seven tenths")
	var before_danger: int = state.danger
	state.forecast = []
	check(state.end_day_without_visitors().ok, "a closed dungeon can still end the day")
	var bonus := Economy.difficulty_bonus(Economy.dungeon_difficulty(state.floors, state.boss_tier))
	check(int(state.night["mana_earned"]) == int(bonus["mana"]), "the night pays the difficulty mana")
	check(int(state.night["xp_earned"]) == int(bonus["xp"]), "the night pays the difficulty XP")
	check(int(state.night["danger_delta"]) == int(bonus["danger"]), "the night adds the difficulty danger")
	check(state.danger == Economy.clamp_meter(before_danger + int(bonus["danger"])), "danger moves by that bonus")
	var poor := GameState.new()
	poor.new_run(5)
	poor.interest = 10
	check(poor.end_day_without_visitors().ok, "a low-interest night still runs")
	var raw := Economy.difficulty_bonus(Economy.dungeon_difficulty(poor.floors, poor.boss_tier))
	check(int(poor.night["mana_earned"]) == Economy.scale_income(int(raw["mana"]), 10), "low interest scales mana, including the difficulty pay")
	check(int(poor.night["xp_earned"]) == Economy.scale_income(int(raw["xp"]), 10), "low interest scales core XP")
	check(int(poor.night["danger_delta"]) == int(raw["danger"]), "low interest does not scale danger")


func _interest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var veterans: Dictionary = PartyFactory.make_party(rng, "veteran", 1, false)
	var easy := int(Catalog.econ("interest_decay_easy"))
	var stale := int(Catalog.econ("interest_decay_stale"))
	var cap := int(Catalog.econ("interest_decay_cap"))
	var recover := int(Catalog.econ("interest_recover"))
	check(Economy.interest_delta(0, [veterans], 0, true) == -easy, "a dungeon that is too easy for level 3 drops by the easy amount")
	var both := Economy.interest_delta(0, [veterans], 3, false)
	check(both < 0, "easy and stale both pull interest down")
	check(both >= -cap, "a day cannot drop interest past the cap")
	check(easy + stale > cap and both == -cap, "easy plus stale is clamped to the daily cap")
	var expected := Economy.expected_difficulty(3)
	check(Economy.interest_delta(expected, [veterans], 0, true) == recover, "matching the visitors' level recovers interest")
	check(Economy.interest_delta(0, [], 0, true) == 0, "a night with no visitors and recent progress holds interest")
	check(Economy.interest_delta(0, [], 3, false) == -stale, "four quiet days with no new work go stale")
	check(Economy.soften_band("veteran", 10) == "seasoned", "low interest softens veterans")
	check(Economy.soften_band("veteran", 70) == "veteran", "healthy interest leaves the band alone")
	check(Economy.interest_slot_penalty(10) == 1 and Economy.interest_slot_penalty(70) == 0, "only low interest removes a party slot")


func _raid() -> void:
	var raid_at := int(Catalog.econ("danger_raid"))
	check(Economy.danger_band(raid_at - 1) == "watched", "the day before a raid is only a warning")
	check(Economy.danger_warning(raid_at - 1) != "", "the watched band says a raid is coming")
	check(Economy.danger_band(raid_at) == "raid", "the raid band starts at the threshold")
	var below := _forecast_at(raid_at - 1)
	for party in below:
		check(not bool(party.get("raid", false)), "danger just under the threshold does not call a raid")
	var at := _forecast_at(raid_at)
	var saw := false
	for party in at:
		if bool(party.get("raid", false)):
			saw = true
	check(saw, "the same seed calls a raid once danger reaches the threshold")


func _sheet() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var party := PartyFactory.make_party(rng, "seasoned", 2, false)
	var sheet := Economy.party_sheet(party)
	check(int(sheet["level"]) == 2 and str(sheet["band"]) == "seasoned", "the party sheet keeps level and band")
	check(int(party["satisfaction"]) == 0 and int(party["fear"]) == 0 and int(party["visit_xp"]) == 0, "a new party starts the visit at zero")
	var members: Array = party["members"]
	check(members.size() == 2, "the party has both adventurers")
	for member in members:
		var person: Dictionary = member
		check(int(person["level"]) == 2 and str(person["cls"]) != "", "each adventurer has a level and a class")
		check(int(person["hp"]) > 0 and int(person["hp_max"]) == int(person["hp"]), "HP is filled in")
		check(int(person["mp"]) >= 0 and int(person["mp_max"]) == int(person["mp"]), "MP is filled in")
		check(int(person["atk"]) == int(person["dmg"]) and int(person["atk"]) > 0, "attack matches the combat damage")
		check(int(person["def"]) > 0 and int(person["spell"]) > 0, "defense and spell power come from the class table")
		check(int(person["greed"]) > 0 and int(person["courage"]) > 0, "greed and courage are set")
		check(int(person["satisfaction"]) == 0 and int(person["fear"]) == 0 and int(person["visit_xp"]) == 0, "mood and visit XP start at zero")
	var raid_rng := RandomNumberGenerator.new()
	raid_rng.seed = 4
	var raid := PartyFactory.make_party(raid_rng, "veteran", 4, true)
	var raider: Dictionary = raid["members"][0]
	check(int(raid["courage"]) == 100 and int(raider["courage"]) == 100, "a raid's courage is on the party and each member")
	VisitSim._grant_visit_xp(party, 5)
	var xp_total := 0
	for member in members:
		var person: Dictionary = member
		xp_total += int(person["visit_xp"])
	check(int(party["visit_xp"]) == 5 and xp_total == 5, "visit XP is kept on the party and split across the living")
	var first: Dictionary = members[0]
	var second: Dictionary = members[1]
	check(int(first["visit_xp"]) == int(second["visit_xp"]) + 1, "the remainder of visit XP goes to the first adventurer")


func _forecast_at(danger: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return PartyFactory.forecast(80, danger, 70, rng)


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
