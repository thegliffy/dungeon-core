extends SceneTree

func _init() -> void:
	Catalog.load_all()
	var kill_fails := 0
	for seed in range(1, 13):
		var killed := _run("kill", seed, false)
		if str(killed["phase"]) == "fail":
			kill_fails += 1
	print("KILL_FAILS ", kill_fails, " / 12")
	var spare_days: Array = []
	var spare_fails := 0
	for seed in range(1, 13):
		var result := _run("spare", seed, true)
		if str(result["phase"]) == "fail":
			spare_fails += 1
			print("  spare seed %d FAIL %s day %d rank %s" % [seed, result["fail"], result["day"], result["rank"]])
		else:
			spare_days.append(int(result["day"]))
			print("  spare seed %d rank %s day %d mana %d danger %d" % [seed, result["rank"], result["day"], result["mana"], result["danger"]])
	print("SPARE_FAILS ", spare_fails, " / 12")
	if not spare_days.is_empty():
		spare_days.sort()
		print("SPARE_DAYS ", spare_days)
	quit(0)


func _run(label: String, seed: int, pull_spike: bool) -> Dictionary:
	var state := GameState.new()
	state.new_run(seed)
	var reached := ""
	for _day in 45:
		if state.phase == "fail":
			break
		_build(state, pull_spike)
		if Pathing.gates_open(state.floors):
			state.open_gates()
		else:
			state.end_day_without_visitors()
		state.finish_playback()
		if state.phase == "fail":
			break
		if state.phase == "summary":
			state.continue_from_summary()
		while state.phase == "rankup":
			if label == "kill" or label == "spare":
				print("  ", label, " seed ", seed, " rank offer ", state.pending_rank, " day ", state.day, " xp ", state.core_xp, " danger ", state.danger)
			state.choose_upgrade(str(state.pending_offers[0]))
			if state.rank == "D":
				reached = "D"
		if reached == "D" and state.phase == "build":
			break
	print(label, " seed ", seed, " END day ", state.day, " rank ", state.rank, " phase ", state.phase, " fail ", state.fail_reason, " xp ", state.core_xp, " mana ", state.mana, " danger ", state.danger)
	return {"phase": state.phase, "fail": state.fail_reason, "day": state.day, "rank": state.rank, "mana": state.mana, "danger": state.danger}


func _build(state: GameState, pull_spike: bool) -> void:
	var floor := state.floors.size() - 1
	for row in range(1, 8):
		if Pathing.cell_of(state.floors, floor, Pathing.ENTRANCE_COL, row).is_empty():
			state.place_tile(floor, Pathing.ENTRANCE_COL, row, "hallway")
	if Pathing.cell_of(state.floors, floor, Pathing.ENTRANCE_COL - 1, 3).is_empty():
		state.place_tile(floor, Pathing.ENTRANCE_COL - 1, 3, "room")
	if str(Pathing.cell_of(state.floors, floor, Pathing.ENTRANCE_COL - 1, 3).get("content", "")) == "":
		_slot(state, floor, Pathing.ENTRANCE_COL - 1, 3)
	if Pathing.cell_of(state.floors, floor, Pathing.ENTRANCE_COL + 1, 4).is_empty():
		state.place_tile(floor, Pathing.ENTRANCE_COL + 1, 4, "room")
	if str(Pathing.cell_of(state.floors, floor, Pathing.ENTRANCE_COL + 1, 4).get("content", "")) == "":
		_slot(state, floor, Pathing.ENTRANCE_COL + 1, 4)
	var spike_cell := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 2)
	var spiked := str(spike_cell.get("content", "")) == "spike"
	var want_spike := not pull_spike or (not state.veteran_survived and state.danger < 50)
	if want_spike and not spiked and state.owned.has("spike"):
		state.set_content(0, Pathing.ENTRANCE_COL, 2, "spike")
	elif not want_spike and spiked:
		state.set_content(0, Pathing.ENTRANCE_COL, 2, "")
	if state.owned.has("glyph") and str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 5).get("content", "")) == "":
		state.set_content(0, Pathing.ENTRANCE_COL, 5, "glyph")
	_buy(state)


func _slot(state: GameState, floor: int, col: int, row: int) -> void:
	var choice := "slime"
	if state.owned.has("skeleton") and state.mana > 40:
		choice = "skeleton"
	if state.owned.has("golem") and state.mana > 80 and row == 4:
		choice = "golem"
	state.set_content(floor, col, row, choice)


func _buy(state: GameState) -> void:
	state.note_absorb("rogue", 3)
	state.note_absorb("warrior", 2)
	state.note_absorb("mage", 2)
	state.note_absorb("slime", 2)
	for id in ["net", "skeleton", "glyph", "goblin", "golem", "spike_ii", "skeleton_ii", "warden_ii"]:
		var design := Catalog.design(id)
		if state.mana > int(design.get("design_cost", 0)) + 40:
			state.buy_design(id)
