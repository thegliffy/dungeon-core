extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_core()
	_starve()
	return fails


func _core() -> void:
	var state := GameState.new()
	state.new_run(51)
	for row in range(1, 8):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	var saved_hp = Catalog.designs["warden"]["hp"]
	var saved_dmg = Catalog.designs["warden"]["dmg"]
	Catalog.designs["warden"]["hp"] = 1
	Catalog.designs["warden"]["dmg"] = 0
	state.core_hp = 1
	state.core_hp_max = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var raid: Dictionary = PartyFactory.make_party(rng, "veteran", 4, true)
	raid["fear"] = 0
	raid["satisfaction"] = 0
	state.forecast = [raid]
	state.owned["hallway"] = true
	check(state.open_gates().ok, "the raid night resolves")
	check(state.phase == "visit" and str(state.night.get("then", "")) == "fail", "core destruction ends the night")
	check(state.finish_playback().phase == "fail", "playback reveals the fail")
	check(state.fail_reason == "core", "the reason is the core")
	state.restart_after_fail()
	check(state.rank == "G" and state.day == 1, "a failed run restarts at G")
	check(state.core_xp == 0 and not state.owned.has("net"), "designs and XP reset")
	check(state.floors.size() == 1, "floor 2 does not carry over")
	Catalog.designs["warden"]["hp"] = saved_hp
	Catalog.designs["warden"]["dmg"] = saved_dmg


func _starve() -> void:
	var state := GameState.new()
	state.new_run(52)
	state.mana = 0
	state.reputation = 0
	state.forecast = []
	for index in 3:
		state.floors[0]["cells"]["0,%d" % index] = {"kind": "room", "content": "golem", "count": 1}
	var limit := int(Catalog.econ("starvation_days"))
	check(limit >= 7, "starvation waits through a long quiet stretch")
	for round in limit:
		state.phase = "summary"
		state.night = {"visitors": 0}
		state.mana = 0
		var result: Dictionary = state.continue_from_summary()
		if round < limit - 1:
			check(result.phase != "fail", "a warning dawn does not end the run (dawn %d)" % (round + 1))
			check(state.starvation_days == round + 1, "the counter advances")
			check(Economy.starvation_warning(state.starvation_days) != "", "the quiet stretch warns before it fails")
		else:
			check(result.phase == "fail" and state.fail_reason == "starvation", "only the last quiet dawn ends the run")
	var resting := GameState.new()
	resting.new_run(53)
	resting.starvation_days = 3
	resting.mana = 0
	resting.phase = "build"
	check(resting.rest_halls().ok, "resting the halls is free")
	check(resting.starvation_days == 0 and resting.mana == int(Catalog.econ("daily_trickle")), "rest clears the warning and leaves a little mana")
	state.mana = 30
	state.starvation_days = 2
	state.phase = "summary"
	state.night = {"visitors": 2}
	state.continue_from_summary()
	check(state.starvation_days == 0, "visitors reset the starvation counter")
	state.restart_after_fail()
	check(state.rank == "G" and state.mana == int(Catalog.econ("starting_mana")), "starvation restarts at G with starting mana")


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
