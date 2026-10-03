extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	var state := GameState.new()
	state.new_run(61)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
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
	check(str(Pathing.cell_of(loaded.floors, 0, Pathing.ENTRANCE_COL, 1).get("kind", "")) == "hallway", "tiles round-trip")
	check(str(Pathing.cell_of(loaded.floors, 0, Pathing.ENTRANCE_COL, 1).get("content", "")) == "spike", "slot contents round-trip")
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
	_migrates_wide_map()
	return fails


func _migrates_wide_map() -> void:
	var state := GameState.new()
	state.new_run(62)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 1, "room")
	var data := state.to_dict()
	var packed: Array = data["floors"]
	var narrowed: Array = []
	for floor in packed:
		var cells: Dictionary = floor["cells"]
		var back := {}
		for id in cells.keys():
			var bits: PackedStringArray = str(id).split(",")
			var col := int(bits[0]) - Pathing.MAP_PAD
			var row := int(bits[1])
			var cell: Dictionary = (cells[id] as Dictionary).duplicate(true)
			if cell.has("anchor_col"):
				cell["anchor_col"] = int(cell["anchor_col"]) - Pathing.MAP_PAD
			back[Pathing.key(col, row)] = cell
		narrowed.append({"cells": back})
	data["floors"] = narrowed
	var loaded := GameState.new()
	loaded.from_dict(data)
	check(str(Pathing.cell_of(loaded.floors, 0, Pathing.ENTRANCE_COL, 0).get("kind", "")) == "entrance", "an old entrance shifts onto the center column")
	check(str(Pathing.cell_of(loaded.floors, 0, Pathing.ENTRANCE_COL, 1).get("kind", "")) == "hallway", "old tiles shift two columns right")
	check(str(Pathing.cell_of(loaded.floors, 0, Pathing.ENTRANCE_COL - 1, 1).get("kind", "")) == "room", "a side room keeps its offset")
	check(str(Pathing.cell_of(loaded.floors, 0, Pathing.CORE_COL, Pathing.CORE_ROW).get("kind", "")) == "core", "the core stays centered after migration")
	var boss := Pathing.cell_of(loaded.floors, 0, Pathing.BOSS_COL, Pathing.BOSS_ROW)
	check(str(boss.get("kind", "")) == "boss" and int(boss.get("anchor_col", -1)) == Pathing.BOSS_COL, "the boss anchor shifts with the room")
	var again := GameState.new()
	again.from_dict(loaded.to_dict())
	check(str(Pathing.cell_of(again.floors, 0, Pathing.ENTRANCE_COL, 1).get("kind", "")) == "hallway", "a wide save does not shift a second time")
	check(Pathing.cell_of(again.floors, 0, Pathing.ENTRANCE_COL - Pathing.MAP_PAD, 0).is_empty(), "the old entrance cell stays empty")


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
