extends RefCounted
class_name BalanceRun

const STEP := 1.0


static func simulate(seed: int, minutes: int, pull_spike: bool) -> Dictionary:
	var state := GameState.new()
	state.new_run(seed)
	var tick := float(Catalog.econ("tick_seconds"))
	if tick < 1.0:
		tick = 60.0
	var limit := float(maxi(0, minutes)) * tick
	var guard := 0
	var guard_max := maxi(8, minutes * int(tick) + 8)
	while state.clock + 0.001 < limit and state.phase != "fail" and guard < guard_max:
		guard += 1
		_resolve_rank(state)
		if state.phase == "fail":
			break
		if state.phase != "live":
			break
		build(state, pull_spike)
		var minute_end := minf(limit, float(int(state.clock / tick)) * tick + tick)
		var steps := 0
		var step_cap := int(tick) + 2
		while state.clock + 0.001 < minute_end and state.phase == "live" and steps < step_cap:
			steps += 1
			var before := state.clock
			state.advance(STEP)
			if state.phase == "rankup":
				_resolve_rank(state)
				if state.phase == "live":
					build(state, pull_spike)
			if state.clock <= before and state.phase == "live":
				break
		if state.phase == "rankup":
			_resolve_rank(state)
	return {
		"minutes": int(state.clock / tick),
		"rank": state.rank,
		"arrived": state.parties_seen,
		"killed": state.parties_killed,
		"escaped": state.parties_escaped,
		"boss_attempts": state.boss_attempts,
		"mana": state.mana,
		"danger": state.danger,
		"interest": state.interest,
		"fail": state.fail_reason,
		"phase": state.phase,
		"gates": Pathing.gates_open(state.floors),
	}


static func build(state: GameState, pull_spike: bool) -> void:
	var floor := state.floors.size() - 1
	var col := Pathing.ENTRANCE_COL
	for row in range(1, Pathing.BOSS_ROW):
		if Pathing.cell_of(state.floors, floor, col, row).is_empty():
			state.place_tile(floor, col, row, "hallway")
	if Pathing.cell_of(state.floors, floor, col - 1, 3).is_empty():
		state.place_tile(floor, col - 1, 3, "room")
	if str(Pathing.cell_of(state.floors, floor, col - 1, 3).get("content", "")) == "":
		_slot(state, floor, col - 1, 3)
	if Pathing.cell_of(state.floors, floor, col + 1, 4).is_empty():
		state.place_tile(floor, col + 1, 4, "room")
	if str(Pathing.cell_of(state.floors, floor, col + 1, 4).get("content", "")) == "":
		_slot(state, floor, col + 1, 4)
	var spike_cell := Pathing.cell_of(state.floors, 0, col, 2)
	var spiked := str(spike_cell.get("content", "")) == "spike"
	var want_spike := not pull_spike or (not state.veteran_survived and state.danger < 50)
	if want_spike and not spiked and state.owned.has("spike") and str(spike_cell.get("kind", "")) == "hallway":
		state.set_content(0, col, 2, "spike")
	elif not want_spike and spiked:
		state.set_content(0, col, 2, "")
	var glyph_cell := Pathing.cell_of(state.floors, 0, col, 5)
	if state.owned.has("glyph") and str(glyph_cell.get("kind", "")) == "hallway" and str(glyph_cell.get("content", "")) == "":
		state.set_content(0, col, 5, "glyph")
	_buy(state)


static func _resolve_rank(state: GameState) -> void:
	var guard := 0
	while state.phase == "rankup" and guard < 8:
		guard += 1
		if state.pending_offers.is_empty():
			break
		state.choose_upgrade(str(state.pending_offers[0]))


static func _slot(state: GameState, floor: int, col: int, row: int) -> void:
	var cell := Pathing.cell_of(state.floors, floor, col, row)
	if str(cell.get("kind", "")) != "room":
		return
	var choice := "slime"
	if state.owned.has("skeleton") and state.mana > 40:
		choice = "skeleton"
	if state.owned.has("golem") and state.mana > 80 and row == 4:
		choice = "golem"
	if state.owned.has(choice):
		state.set_content(floor, col, row, choice)


static func _buy(state: GameState) -> void:
	state.note_absorb("rogue", 3)
	state.note_absorb("warrior", 2)
	state.note_absorb("mage", 2)
	state.note_absorb("slime", 2)
	for id in ["net", "skeleton", "glyph", "goblin", "golem", "spike_ii", "skeleton_ii", "warden_ii"]:
		var design := Catalog.design(id)
		if design.is_empty():
			continue
		if state.mana > int(design.get("design_cost", 0)) + 40:
			state.buy_design(id)
