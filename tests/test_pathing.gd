extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_gates()
	_placement()
	_floor_two()
	_avoids_deadly()
	_visit_stays_on_path()
	return fails


func _gates() -> void:
	var state := GameState.new()
	state.new_run(3)
	check(Pathing.COLS == 9 and Pathing.ROWS == 10, "the floor is 9 by 10")
	check(Pathing.ENTRANCE_COL == 4 and Pathing.CORE_COL == 4, "entrance and core share the center column")
	check(Pathing.BOSS_COL == 3 and Pathing.BOSS_COL + Pathing.BLOCK > Pathing.CORE_COL, "the boss room covers the center column")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 0).get("kind", "")) == "entrance", "the entrance is centered")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.CORE_COL, Pathing.CORE_ROW).get("kind", "")) == "core", "the core is centered")
	check(not Pathing.gates_open(state.floors), "fresh grid has no path to the boss")
	check(not state.can_open_gates().ok, "gates stay shut without a path")
	for row in range(1, 7):
		check(state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway").ok, "spine hallway %d" % row)
	check(Pathing.gates_open(state.floors), "connected spine opens the gates")
	state.remove_tile(0, Pathing.ENTRANCE_COL, 4)
	check(not Pathing.gates_open(state.floors), "a gap closes the gates")
	state.place_tile(0, Pathing.ENTRANCE_COL, 4, "room")
	check(Pathing.gates_open(state.floors), "a room can complete the path")
	var diagonal := GameState.new()
	diagonal.new_run(4)
	diagonal.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	diagonal.place_tile(0, Pathing.ENTRANCE_COL - 1, 2, "hallway")
	check(not Pathing.gates_open(diagonal.floors), "diagonal tiles do not connect")


func _placement() -> void:
	var state := GameState.new()
	state.new_run(5)
	var blocked: Dictionary = state.place_tile(0, 0, 5, "hallway")
	check(not blocked.ok, "a tile off the network is rejected")
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a tile under the entrance is accepted")


func _floor_two() -> void:
	var state := GameState.new()
	state.new_run(6)
	for row in range(1, 8):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	state._add_floor_two()
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 8).get("kind", "")) == "stairs", "old boss cell becomes stairs")
	check(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 9).is_empty(), "old core cell is free")
	check(not Pathing.gates_open(state.floors), "floor 2 still needs a path to the boss")
	for row in range(1, 8):
		state.place_tile(1, Pathing.ENTRANCE_COL, row, "hallway")
	check(Pathing.gates_open(state.floors), "stairs plus a floor 2 spine reach the boss")
	check(Pathing.path_exists(state.floors, Pathing.entrance_cell(state.floors), Pathing.boss_cell(state.floors)), "explicit path exists")


func _avoids_deadly() -> void:
	var state := GameState.new()
	state.new_run(7)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL, 2, "room")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 0, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 1, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 2, "hallway")
	var weight := func(cell: Vector3i) -> int:
		if cell.y == Pathing.ENTRANCE_COL and cell.z == 1:
			return 80
		return 10
	var path: Array = Pathing.find_path(state.floors, Vector3i(0, Pathing.ENTRANCE_COL, 0), Vector3i(0, Pathing.ENTRANCE_COL, 2), weight)
	check(not path.is_empty(), "a safe route exists")
	check(not path.has(Vector3i(0, Pathing.ENTRANCE_COL, 1)), "weighted path avoids the known deadly hallway")


func _visit_stays_on_path() -> void:
	var state := GameState.new()
	state.new_run(11)
	for row in range(1, 8):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 3, "room")
	state.set_content(0, Pathing.ENTRANCE_COL - 1, 3, "slime")
	check(state.open_gates().ok, "night can start")
	var previous := Vector3i(-1, -1, -1)
	for event in state.night.get("events", []):
		var kind := str(event.get("type", ""))
		if kind == "enter":
			previous = Vector3i(int(event["floor"]), int(event["col"]), int(event["row"]))
			continue
		if kind != "move":
			continue
		var cell := Vector3i(int(event["floor"]), int(event["col"]), int(event["row"]))
		var tile := Pathing.cell_of(state.floors, cell.x, cell.y, cell.z)
		check(Pathing.is_walkable(str(tile.get("kind", ""))), "event stays on a walkable tile")
		var linked := previous == cell
		if previous.x >= 0:
			for nxt in Pathing.neighbors(state.floors, previous.x, previous.y, previous.z):
				if nxt == cell:
					linked = true
		check(linked, "steps follow connected tiles")
		previous = cell


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
