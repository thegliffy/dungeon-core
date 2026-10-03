extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_aura()
	_traps()
	_builds()
	_interval()
	_tick()
	return fails


func _aura() -> void:
	check(Economy.diminish(22, 1) == 22, "the first rogue adds the full avoid chance")
	check(Economy.diminish(22, 2) == 33, "a second rogue adds half")
	check(Economy.diminish(22, 3) == 38, "a third rogue adds half of the remainder")
	check(Economy.diminish(10, 2) == 15, "disarm stacks the same way")
	var solo := _party("rogue")
	var aura := Economy.party_aura(solo)
	check(int(aura["trap_avoid"]) == 22 and int(aura["trap_disarm"]) == 10, "one living rogue covers the whole party")
	var pair := _party("rogue")
	pair["members"].append(_member("rogue", "Lira"))
	var stacked := Economy.party_aura(pair)
	check(int(stacked["trap_avoid"]) == 33 and int(stacked["trap_disarm"]) == 15, "two rogues stack with diminishing returns")
	var warrior := _party("warrior")
	var bare := Economy.party_aura(warrior)
	check(int(bare["trap_avoid"]) == 0 and int(bare["trap_disarm"]) == 0, "a party with no rogue has no trap aura")
	var sheet := Economy.party_sheet(solo)
	check(int(sheet["trap_avoid"]) == 22, "the party sheet shows trap avoid")
	check(Economy.party_block(solo).find("Trap avoid 22%") >= 0, "the party card names the aura")
	var dead := _party("rogue")
	dead["members"][0]["hp"] = 0
	check(int(Economy.party_aura(dead)["trap_avoid"]) == 0, "a dead rogue no longer covers the party")


func _traps() -> void:
	var saved_avoid: int = int(Catalog.adventurers["auras"]["rogue"]["trap_avoid"])
	var saved_disarm: int = int(Catalog.adventurers["auras"]["rogue"]["trap_disarm"])
	var saved_avoid_cap: int = int(Catalog.economy["trap_avoid_cap"])
	var saved_disarm_cap: int = int(Catalog.economy["trap_disarm_cap"])
	Catalog.economy["trap_avoid_cap"] = 100
	Catalog.economy["trap_disarm_cap"] = 100
	Catalog.adventurers["auras"]["rogue"]["trap_avoid"] = 0
	Catalog.adventurers["auras"]["rogue"]["trap_disarm"] = 100
	var state := _spiked(81)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rogue := _party("rogue")
	var before: int = int(rogue["members"][0]["hp"])
	var first := VisitSim.simulate(state.floors, rogue, rng, {"core_hp": state.core_hp, "boss_tier": 1, "clock": 0.0})
	check(int(first["disarms"]) >= 1, "the aura disarms the spike")
	check(int(first["visit_xp"]) >= int(Catalog.econ("visit_xp_trap")), "a disarmed trap still gives visit XP")
	check(int(first["sheet"]["members"][0]["hp"]) == before, "a disarm does not cut HP")
	var again := VisitSim.simulate(state.floors, _party("warrior"), rng, {"core_hp": state.core_hp, "boss_tier": 1, "clock": 1.0})
	check(int(again["disarms"]) >= 1, "the disarmed trap stays harmless for the rest of the minute")
	check(str(again["events"]).find("Disarmed") >= 0 or int(again["disarms"]) >= 1, "the second party meets a disarmed trap")
	Catalog.adventurers["auras"]["rogue"]["trap_avoid"] = 0
	Catalog.adventurers["auras"]["rogue"]["trap_disarm"] = 0
	var plain := _spiked(82)
	var walker := _party("warrior")
	var hp_before: int = int(walker["members"][0]["hp"])
	var hit := VisitSim.simulate(plain.floors, walker, rng, {"core_hp": plain.core_hp, "boss_tier": 1, "clock": 0.0})
	check(int(hit["dodges"]) == 0 and int(hit["disarms"]) == 0, "without a rogue the trap still fires")
	check(int(hit["sheet"]["members"][0]["hp"]) < hp_before, "a spike still hurts a party with no aura")
	Catalog.adventurers["auras"]["rogue"]["trap_avoid"] = 100
	Catalog.adventurers["auras"]["rogue"]["trap_disarm"] = 0
	var dodging := _spiked(83)
	var nimble := _party("rogue")
	var dodge := VisitSim.simulate(dodging.floors, nimble, rng, {"core_hp": dodging.core_hp, "boss_tier": 1, "clock": 0.0})
	check(int(dodge["dodges"]) >= 1, "the aura lets the party dodge")
	check(int(dodge["visit_xp"]) >= int(Catalog.econ("visit_xp_trap")), "a dodge still gives visit XP")
	check(str(dodge["events"]).find("Dodged") >= 0, "the dodge event carries the floating label")
	Catalog.adventurers["auras"]["rogue"]["trap_avoid"] = saved_avoid
	Catalog.adventurers["auras"]["rogue"]["trap_disarm"] = saved_disarm
	Catalog.economy["trap_avoid_cap"] = saved_avoid_cap
	Catalog.economy["trap_disarm_cap"] = saved_disarm_cap
	var note := Economy.companion_recap(8, 2, 1, 0, 0, 0, 1, 7, 70, "hearth", 2, 1)
	check(note.find("Dodged 2") >= 0 and note.find("disarmed 1") >= 0, "Mote mentions dodges and disarms when they happened")
	check(note.split("\n").size() == 3, "the recap stays three lines")


func _builds() -> void:
	var state := GameState.new()
	state.new_run(84)
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a hallway can start building")
	var hall := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1)
	check(float(hall.get("build", 0.0)) == float(Catalog.econ("build_hallway")), "a hallway takes the short build")
	check(state.place_tile(0, Pathing.ENTRANCE_COL - 1, 1, "room").ok, "a room can start beside it")
	var room := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 1)
	check(float(room.get("build", 0.0)) == float(Catalog.econ("build_room")), "a room takes about ten seconds")
	check(state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike").ok, "a trap can be ordered while the tile finishes")
	check(Economy.live_content(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1)) == "", "a trap under construction does not fire")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1).get("content", "")) == "spike", "the ordered trap is stored on the tile")
	state.advance(float(Catalog.econ("build_hallway")) + 0.1)
	check(Economy.live_content(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1)) == "spike", "the trap arms when its build ends")
	check(float(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 1).get("build", 0.0)) > 0.0, "the room is still building")
	state.advance(float(Catalog.econ("build_room")))
	check(float(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 1).get("build", 0.0)) == 0.0, "the room finishes on its own timer")
	for row in range(2, 8):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	check(float(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 4).get("build", 0.0)) > 0.0, "a new hallway is still under construction")
	check(Pathing.gates_open(state.floors), "an unfinished tile can still be a path")


func _interval() -> void:
	var calm := Economy.party_interval(70, 0, false)
	var eager := Economy.party_interval(100, 12, false)
	var quiet := Economy.party_interval(25, 0, false)
	var drawn := Economy.party_interval(70, 0, true)
	check(eager < calm, "high Interest and a later village shorten the gap")
	check(quiet > calm, "low Interest lengthens the gap")
	check(drawn > calm, "a rival draw stretches the gap instead of emptying the dungeon")
	check(calm >= float(Catalog.econ("party_interval_min")) and drawn <= float(Catalog.econ("party_interval_max")), "the gap stays inside the relaxed band")
	var state := GameState.new()
	state.new_run(85)
	for row in range(1, 8):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	state.next_party_at = 0.0
	state.advance(0.05)
	check(state.visitors_this_tick == 1 and state.active.size() == 1, "a party enters when the countdown elapses")
	check(state.party_countdown() > 20.0, "the next countdown starts as soon as a party enters")


func _tick() -> void:
	check(float(Catalog.econ("tick_seconds")) == 60.0, "a former dawn is one minute")
	var state := GameState.new()
	state.new_run(86)
	state.danger = 80
	state.interest = 70
	state.guild_grade = "hearth"
	state.phase = "summary"
	state.night = {"visitors": 1, "mana_earned": 0, "xp_earned": 0}
	state.forecast = []
	state.continue_from_summary()
	check(state.guild_grade == "murmur", "the grade still climbs only one band per minute")
	var broke := GameState.new()
	broke.new_run(87)
	broke.disarms_this_tick = 2
	broke.interest = 50
	broke.phase = "summary"
	broke.night = {"visitors": 1}
	broke.forecast = []
	broke.continue_from_summary()
	check(broke.interest == 52, "a disarm is a small Interest win, capped")


func _spiked(seed: int) -> GameState:
	var state := GameState.new()
	state.new_run(seed)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	state.complete_construction()
	return state


func _party(cls: String) -> Dictionary:
	var member := _member(cls, "Ned")
	return {
		"members": [member],
		"band": "novice",
		"level": 1,
		"raid": false,
		"courage": 80,
		"greed": 40,
		"satisfaction": 0,
		"fear": 0,
		"visit_xp": 0,
		"label": "Ned the %s" % cls,
	}


func _member(cls: String, name: String) -> Dictionary:
	var spec: Dictionary = Catalog.adventurers["classes"][cls]
	return {
		"name": name,
		"cls": cls,
		"band": "novice",
		"level": 1,
		"hp": int(spec["hp"][0]),
		"hp_max": int(spec["hp"][0]),
		"mp": int(spec["mp"][0]),
		"mp_max": int(spec["mp"][0]),
		"dmg": int(spec["dmg"][0]),
		"atk": int(spec["dmg"][0]),
		"def": int(spec["def"][0]),
		"spell": int(spec["spell"][0]),
		"greed": 40,
		"courage": 80,
		"satisfaction": 0,
		"fear": 0,
		"visit_xp": 0,
	}


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
