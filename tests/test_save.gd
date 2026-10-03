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
	var path := "/tmp/dungeon-core-v032-save/round-trip.json"
	_reset_dir()
	check(SaveCodec.write_state(state, path), "save writes")
	var loaded_result: Dictionary = SaveCodec.read_state(path)
	check(str(loaded_result.get("status", "")) == "ok", "save loads")
	var loaded = loaded_result.get("state", null)
	check(loaded != null, "a current save returns a run")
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
	var bare := GameState.new()
	bare.from_dict({"mana": 3})
	check(bare.boss_attempts == 0, "a save without boss attempts defaults to zero")
	_missing()
	_corrupt()
	_future()
	_older_migrates()
	_backup_never_overwrites()
	SaveCodec.migrations.erase(0)
	_migrates_wide_map()
	return fails


func _dir() -> String:
	return "/tmp/dungeon-core-v032-save"


func _reset_dir() -> void:
	var dir := _dir()
	if DirAccess.dir_exists_absolute(dir):
		for name in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + str(name))
	else:
		DirAccess.make_dir_recursive_absolute(dir)


func _missing() -> void:
	var path := _dir() + "/missing.json"
	var before := DirAccess.get_files_at(_dir()).size()
	var result: Dictionary = SaveCodec.read_state(path)
	check(str(result.get("status", "")) == "missing", "a missing save is not a corrupt save")
	check(result.get("state", null) == null, "a missing save has no run")
	check(str(result.get("backup", "")) == "", "a missing save is not backed up")
	check(DirAccess.get_files_at(_dir()).size() == before, "a missing save creates no backup file")


func _corrupt() -> void:
	var path := _dir() + "/corrupt.json"
	var body := "{not json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(body)
	file.close()
	var result: Dictionary = SaveCodec.read_state(path)
	check(str(result.get("status", "")) == "backup", "corrupt JSON is backed up")
	check(result.get("state", null) == null, "corrupt JSON does not load a run")
	check(str(result.get("notice", "")) == SaveCodec.BACKUP_NOTICE, "corrupt JSON names the backup notice")
	check(not FileAccess.file_exists(path), "the corrupt file is moved aside")
	var backup := str(result.get("backup", ""))
	check(FileAccess.file_exists(backup), "the backup file exists")
	check(FileAccess.get_file_as_string(backup) == body, "the backup keeps the original bytes")
	var fresh := GameState.new()
	fresh.new_run(3)
	fresh.mana = 9
	check(SaveCodec.write_state(fresh, path), "a new run can take the original path")
	check(FileAccess.get_file_as_string(backup) == body, "writing the new run leaves the backup alone")


func _future() -> void:
	var path := _dir() + "/future.json"
	var state := GameState.new()
	state.new_run(8)
	state.mana = 77
	check(SaveCodec.write_state(state, path), "a future-version fixture writes")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	data["version"] = 99
	var raw := JSON.stringify(data)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(raw)
	file.close()
	var result: Dictionary = SaveCodec.read_state(path)
	check(str(result.get("status", "")) == "backup", "a future save version is backed up")
	check(result.get("state", null) == null, "a future save version is not loaded")
	check(not FileAccess.file_exists(path), "the future save is moved aside")
	check(FileAccess.get_file_as_string(str(result.get("backup", ""))) == raw, "the future save bytes are kept")


func _older_migrates() -> void:
	SaveCodec.migrations[0] = Callable(self, "_fake_v0")
	var path := _dir() + "/v0.json"
	var state := GameState.new()
	state.new_run(9)
	state.mana = 10
	check(SaveCodec.write_state(state, path), "a v0 fixture writes")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	data["version"] = 0
	data["mana"] = 10
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var result: Dictionary = SaveCodec.read_state(path)
	check(str(result.get("status", "")) == "ok", "an older save migrates")
	check(bool(result.get("migrated", false)), "migration is reported")
	var loaded = result.get("state", null)
	check(loaded != null and loaded.mana == 123, "the v0 hook rewrites the save")
	check(FileAccess.file_exists(path), "a migrated save is not renamed")
	SaveCodec.migrations.erase(0)


func _fake_v0(data: Dictionary) -> Dictionary:
	var next := data.duplicate(true)
	next["version"] = 1
	next["mana"] = 123
	return next


func _backup_never_overwrites() -> void:
	var path := _dir() + "/twice.json"
	var first := FileAccess.open(path, FileAccess.WRITE)
	first.store_string("first")
	first.close()
	var a := SaveCodec.backup_save(path)
	var second := FileAccess.open(path, FileAccess.WRITE)
	second.store_string("second")
	second.close()
	var b := SaveCodec.backup_save(path)
	check(a != "" and b != "" and a != b, "a second backup gets its own name")
	check(FileAccess.get_file_as_string(a) == "first", "the first backup is left intact")
	check(FileAccess.get_file_as_string(b) == "second", "the second backup keeps its own bytes")
	check(not FileAccess.file_exists(path), "the original path is clear after the rename")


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
