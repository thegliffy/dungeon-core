extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	var state := GameState.new()
	state.new_run(61)
	state.place_tile(0, 2, 1, "hallway")
	state.set_content(0, 2, 1, "spike")
	state.mana = 44
	state.core_xp = 17
	state.reputation = 41
	state.danger = 12
	state.happy_exits = 2
	state.interest = 55
	state.kills = 3
	state.fled_count = 1
	state.mana_per_day = 12
	state.xp_per_day = 4
	state.days_since_progress = 2
	state.progress_today = true
	var path := "/tmp/dungeon-core-save-test.json"
	check(SaveCodec.write_state(state, path), "save writes")
	var loaded = SaveCodec.read_state(path)
	check(loaded != null, "save loads")
	if loaded == null:
		return fails
	check(loaded.mana == 44 and loaded.core_xp == 17, "meters round-trip")
	check(loaded.reputation == 41 and loaded.danger == 12 and loaded.happy_exits == 2, "reputation, danger, and trials round-trip")
	check(loaded.interest == 55 and loaded.kills == 3 and loaded.fled_count == 1, "interest and visit totals round-trip")
	check(loaded.mana_per_day == 12 and loaded.xp_per_day == 4 and loaded.days_since_progress == 2 and loaded.progress_today, "daily pressure meters round-trip")
	check(str(Pathing.cell_of(loaded.floors, 0, 2, 1).get("kind", "")) == "hallway", "tiles round-trip")
	check(str(Pathing.cell_of(loaded.floors, 0, 2, 1).get("content", "")) == "spike", "slot contents round-trip")
	check(loaded.forecast.size() == state.forecast.size(), "the visitor forecast is preserved")
	check(str(loaded.rng_state) == str(state.rng_state) and loaded.seed_value == state.seed_value, "the RNG stream is preserved")
	var again: int = int(loaded.rng.randi())
	var fresh := RandomNumberGenerator.new()
	fresh.seed = state.seed_value
	fresh.state = state.rng_state
	check(again == fresh.randi(), "loading restores the next random value")
	check(loaded.phase == state.phase and loaded.rank == "G", "phase and rank round-trip")
	check(SaveCodec.read_state("/tmp/dungeon-core-missing-save.json") == null, "a missing save loads as no run")
	var bad := FileAccess.open("/tmp/dungeon-core-bad-save.json", FileAccess.WRITE)
	bad.store_string("{\"version\":0}")
	bad.close()
	check(SaveCodec.read_state("/tmp/dungeon-core-bad-save.json") == null, "an unknown save version is rejected")
	return fails


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
