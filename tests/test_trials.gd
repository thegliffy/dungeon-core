extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_happy()
	_veteran()
	return fails


func _happy() -> void:
	var state := _open_dungeon(41)
	for party in state.forecast:
		party["satisfaction"] = 100
		party["fear"] = 0
	var before: int = state.happy_exits
	check(state.open_gates().ok, "a satisfied forecast can visit")
	check(state.happy_exits > before, "happy exits increment only when a party leaves satisfied")
	check(int(state.night.get("visitors", 0)) == state.happy_exits - before, "each happy party counts once")


func _veteran() -> void:
	var state := _open_dungeon(42)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var veteran: Dictionary = PartyFactory.make_party(rng, "veteran", 2, false)
	veteran["fear"] = 500
	veteran["satisfaction"] = 0
	state.forecast = [veteran]
	check(state.open_gates().ok, "veteran visit runs")
	check(state.veteran_survived, "a veteran party that leaves the core standing clears the trial")
	check(str(state.night.get("then", "")) != "fail", "fleeing veterans do not destroy the core")
	var novice := _open_dungeon(43)
	novice.veteran_survived = false
	var party: Dictionary = PartyFactory.make_party(rng, "novice", 1, false)
	party["fear"] = 500
	novice.forecast = [party]
	novice.open_gates()
	check(not novice.veteran_survived, "a novice visit does not clear the veteran trial")
	var doomed := _open_dungeon(44)
	var saved_hp = Catalog.designs["warden"]["hp"]
	var saved_dmg = Catalog.designs["warden"]["dmg"]
	Catalog.designs["warden"]["hp"] = 1
	Catalog.designs["warden"]["dmg"] = 0
	doomed.core_hp = 1
	doomed.core_hp_max = 1
	var raid: Dictionary = PartyFactory.make_party(rng, "veteran", 4, true)
	raid["fear"] = 0
	raid["satisfaction"] = 0
	doomed.forecast = [raid]
	doomed.open_gates()
	check(doomed.fail_reason == "core", "a veteran party that breaks the core fails the run")
	check(not doomed.veteran_survived, "a destroyed core does not count as surviving the trial")
	Catalog.designs["warden"]["hp"] = saved_hp
	Catalog.designs["warden"]["dmg"] = saved_dmg


func _open_dungeon(seed: int) -> GameState:
	var state := GameState.new()
	state.new_run(seed)
	for row in range(1, 8):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	return state


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
