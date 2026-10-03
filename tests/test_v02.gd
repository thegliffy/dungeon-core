extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_absorb()
	_evolution()
	_village()
	_grade()
	_rival()
	_mote()
	return fails


func _absorb() -> void:
	var state := GameState.new()
	state.new_run(71)
	var net := Catalog.design("net")
	check(Economy.source_text(net, {}) == "Absorb 3 Rogues: 0/3", "the shop names the absorb source and the empty progress")
	state.note_absorb("rogue", 1)
	check(Economy.source_text(net, state.absorb) == "Absorb 3 Rogues: 1/3", "one rogue death shows 1/3")
	check(RankRules.shop_status(state.view(), "net") == "locked", "two short of the threshold stays locked")
	state.note_absorb("rogue", 1)
	check(RankRules.shop_status(state.view(), "net") == "locked", "2/3 does not unlock the design")
	state.note_absorb("rogue", 1)
	check(Economy.source_text(net, state.absorb) == "Absorb 3 Rogues", "a finished absorb drops the fraction")
	check(RankRules.shop_status(state.view(), "net") == "buyable", "3/3 unlocks the design for purchase")
	check(not state.owned.has("net"), "unlocking does not grant the design")
	state.rank = "F"
	state.note_absorb("slime", 1)
	check(RankRules.shop_status(state.view(), "goblin") == "locked", "one wiped slime does not unlock the pack")
	state.note_absorb("slime", 1)
	check(RankRules.shop_status(state.view(), "goblin") == "buyable", "two slimes unlock the goblin pack")
	check(Economy.absorb_key("slime_ii") == "slime", "a tier II wipe counts as its base type")


func _evolution() -> void:
	var state := GameState.new()
	state.new_run(72)
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a hallway can join the entrance")
	check(state.place_tile(0, Pathing.ENTRANCE_COL - 1, 1, "room").ok, "a room can be placed")
	check(state.set_content(0, Pathing.ENTRANCE_COL - 1, 1, "slime").ok, "a slime group can be slotted")
	check(not state.promote_monster(0, Pathing.ENTRANCE_COL - 1, 1).ok, "a fresh group cannot lead the boss room")
	check(Economy.stars_for(19) == 0 and Economy.stars_for(20) == 1 and Economy.stars_for(50) == 2, "stars break at 20 and 50 XP")
	var base_hp := int(Catalog.design("slime").get("hp", 0))
	check(Economy.scaled_stat(base_hp, 2) == int(base_hp * 150 / 100.0), "two stars add half again to a stat")
	state.grant_monster_xp(0, Pathing.ENTRANCE_COL - 1, 1, 20)
	check(int(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 1).get("stars", 0)) == 1, "20 XP is one star")
	check(not state.promote_monster(0, Pathing.ENTRANCE_COL - 1, 1).ok, "one star is not enough to promote")
	state.grant_monster_xp(0, Pathing.ENTRANCE_COL - 1, 1, 30)
	var cell := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 1)
	check(int(cell.get("stars", 0)) == 2, "50 XP is two stars")
	var count := int(cell.get("count", 1))
	var before := int(Economy.boss_stats(state.boss_tier, {}).get("hp", 0))
	var promoted: Dictionary = state.promote_monster(0, Pathing.ENTRANCE_COL - 1, 1)
	check(promoted.ok and str(promoted.get("name", "")) == "Slime Prime", "a two-star group is promoted under its own name")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 1).get("content", "")) == "", "the group leaves its room")
	var after := Economy.boss_stats(state.boss_tier, state.promoted)
	var added := Economy.scaled_stat(base_hp, 2) * count
	check(int(after["hp"]) == before + added, "the prime's HP is added onto the Warden")
	check(str(after["title"]) == "Slime Prime", "the boss room takes the prime's name")


func _village() -> void:
	check(str(Economy.village_info(0).get("id", "")) == "camp" and int(Economy.village_info(0).get("pop", 0)) == 6, "Briar Rest starts as a camp of 6")
	check(str(Economy.village_info(2).get("id", "")) == "camp", "two high days are still a camp")
	check(str(Economy.village_info(3).get("id", "")) == "hamlet" and int(Economy.village_info(3).get("dawn_mana", 0)) == 2, "three high days make a hamlet with a small perk")
	check(str(Economy.village_info(7).get("id", "")) == "village" and int(Economy.village_info(7).get("slots", 0)) == 1, "the village adds a party")
	check(str(Economy.village_info(12).get("id", "")) == "town" and int(Economy.village_info(12).get("quality", 0)) == 1, "the town steps one party up")
	var state := GameState.new()
	state.new_run(73)
	for _i in 3:
		state.phase = "summary"
		state.night = {"visitors": 1, "mana_earned": 0, "xp_earned": 0}
		state.mana = 40
		state.continue_from_summary()
	check(state.village_days == 3 and str(Economy.village_info(state.village_days).get("id", "")) == "hamlet", "high Interest grows the settlement over dawns")
	var quiet := GameState.new()
	quiet.new_run(74)
	quiet.interest = 30
	quiet.village_days = 2
	quiet.phase = "summary"
	quiet.night = {"visitors": 0, "mana_earned": 0, "xp_earned": 0}
	quiet.mana = 40
	quiet.continue_from_summary()
	check(quiet.village_days == 2, "low Interest does not grow Briar Rest, and it does not shrink")
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 5
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 5
	var plain: Array = PartyFactory.forecast(100, 6, 80, rng_a, "hearth", 0, false, 0)
	var extra: Array = PartyFactory.forecast(100, 6, 80, rng_b, "hearth", 1, false, 0)
	check(extra.size() == plain.size() + 1, "a village slot adds one party")
	var rng_c := RandomNumberGenerator.new()
	rng_c.seed = 6
	var rng_d := RandomNumberGenerator.new()
	rng_d.seed = 6
	var novices: Array = PartyFactory.forecast(80, 6, 80, rng_c, "hearth", 0, false, 0)
	var stepped: Array = PartyFactory.forecast(80, 6, 80, rng_d, "hearth", 0, false, 1)
	check(str(novices[0].get("band", "")) == "novice", "Hearth visitors start as novices")
	check(str(stepped[0].get("band", "")) == "seasoned", "town quality steps the first party up one band")


func _grade() -> void:
	check(Economy.guild_score(6, 70) == 6 and Economy.grade_for_score(6) == "hearth", "a calm dungeon is Hearth")
	check(Economy.grade_for_score(Economy.guild_score(80, 70)) == "oath", "Danger 80 at healthy Interest is Oath")
	check(Economy.grade_warning("oath") != "" and Economy.grade_warning("hearth") == "", "Oath warns and Hearth does not")
	check(Economy.grade_for_score(89) == "oath" and Economy.grade_for_score(90) == "march", "March begins at 90, the same line as the old raid")
	check(Economy.grade_warning("march") != "", "March says a raid is coming")
	check(Economy.grade_for_score(Economy.guild_score(80, 10)) == "oath", "very low Interest nudges the score without skipping the warning")
	check(Economy.step_grade("hearth", "march") == "murmur", "the grade climbs one band a dawn")
	check(Economy.step_grade("oath", "march") == "march", "Oath can become March on the next dawn")
	check(Economy.step_grade("banner", "hearth") == "murmur", "the grade also falls one band at a time")
	check(Economy.grade_name("oath") == "Oath" and Economy.grade_mix("hearth") == "safe", "the public name and the visitor mix are data")
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 11
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 11
	var warned: Array = PartyFactory.forecast(80, 90, 70, rng_a, "oath")
	var marching: Array = PartyFactory.forecast(80, 90, 70, rng_b, "march")
	for party in warned:
		check(not bool(party.get("raid", false)), "Oath does not call a raid")
	var saw := false
	for party in marching:
		if bool(party.get("raid", false)):
			saw = true
	check(saw, "the same seed calls a raid only at March")


func _rival() -> void:
	var state := GameState.new()
	state.new_run(75)
	state.rival = {}
	state.rival_gap = 10
	for _i in 9:
		state.tick_rival()
		check(state.rival.is_empty(), "no rival appears before the tenth dawn")
	state.tick_rival()
	check(not state.rival.is_empty(), "a rival appears when the gap elapses")
	check(str(state.rival.get("kind", "")) == "draw" or str(state.rival.get("kind", "")) == "challenge", "the event is a draw or a challenge")
	state.rival = {"kind": "draw", "name": "Mothdeep", "days": 3, "goal": 0, "reward": 0, "resolved": false}
	state.tick_rival()
	check(int(state.rival.get("days", 0)) == 2, "a draw lasts across dawns")
	state.rival = {"kind": "challenge", "name": "Ashvault", "days": 1, "goal": 50, "reward": 40, "resolved": false}
	var before: int = state.mana
	check(state.resolve_challenge(10) == 0 and state.mana == before, "missing a challenge changes nothing")
	state.rival = {"kind": "challenge", "name": "Ashvault", "days": 1, "goal": 50, "reward": 40, "resolved": false}
	check(state.resolve_challenge(50) == 40, "beating the mark pays the reward")
	check(state.resolve_challenge(50) == 0, "the reward is paid once")
	state.tick_rival()
	check(state.rival.is_empty(), "the challenge leaves on the next dawn")
	check(state.rival_gap >= int(Catalog.econ("rival_min_gap")) and state.rival_gap <= int(Catalog.econ("rival_max_gap")), "the next rival waits 10 to 15 days")
	var gap: int = state.rival_gap
	for _i in gap - 1:
		state.tick_rival()
		check(state.rival.is_empty(), "the next rival does not arrive early")
	state.tick_rival()
	check(not state.rival.is_empty(), "the next rival arrives when its own gap ends")
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 8
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 8
	var full: Array = PartyFactory.forecast(100, 6, 80, rng_a, "hearth", 0, false, 0)
	var drawn: Array = PartyFactory.forecast(100, 6, 80, rng_b, "hearth", 0, true, 0)
	check(drawn.size() == full.size() - 1, "a draw takes one party, not the whole night")


func _mote() -> void:
	var text := Economy.companion_recap(36, 18, 1, 0, 0, 2, 3, 9, 70, "hearth")
	var lines: PackedStringArray = text.split("\n")
	check(lines.size() == 3, "the night recap is three lines")
	check(lines[0].find("36") >= 0 and lines[0].find("18") >= 0, "the recap names mana and core XP")
	check(lines[1].find("happy") >= 0 and lines[1].find("2") >= 0, "the recap names who left and the kills")
	check(lines[2].find("Hearth") >= 0 and lines[2].find("70") >= 0, "the recap names the grade and Interest")
	var state := GameState.new()
	state.new_run(76)
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a spine hallway can be placed")
	check(state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike").ok, "the first hallway gets a trap")
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 2, "hallway").ok, "the spine continues")
	check(state.set_content(0, Pathing.ENTRANCE_COL, 2, "spike").ok, "the second hallway gets a trap")
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 3, "hallway").ok, "an empty hallway can be placed")
	var tip := Economy.companion_tip(state.floors, {})
	check(tip == "Hallway 3 has no trap.", "Mote points at the empty hallway")
	state.rival = {"kind": "challenge", "name": "Cinderwell", "days": 1, "goal": 24, "reward": 40, "resolved": false}
	check(Economy.companion_tip(state.floors, state.rival).find("Cinderwell") >= 0, "a rival notice replaces the hallway tip")


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
