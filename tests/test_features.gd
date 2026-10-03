extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_boss()
	_big_room()
	_loot()
	_stats()
	_remove()
	return fails


func _boss() -> void:
	var state := GameState.new()
	state.new_run(91)
	var boss := Pathing.boss_cell(state.floors)
	check(boss == Vector3i(0, Pathing.BOSS_COL, Pathing.BOSS_ROW), "the boss anchor sits above the core")
	var span := 0
	for dc in Pathing.BLOCK:
		for dr in Pathing.BLOCK:
			var cell := Pathing.cell_of(state.floors, 0, Pathing.BOSS_COL + dc, Pathing.BOSS_ROW + dr)
			check(str(cell.get("kind", "")) == "boss" and int(cell.get("span", 0)) == 2, "each boss cell is part of the 2x2")
			span += 1
	check(span == 4, "the boss room is four cells")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.CORE_COL, Pathing.CORE_ROW).get("kind", "")) == "core", "the core stays under the boss")
	check(not state.remove_tile(0, Pathing.BOSS_COL, Pathing.BOSS_ROW).ok, "the boss room cannot be demolished")
	for row in range(1, 7):
		check(state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway").ok, "the shorter spine still reaches the boss")
	check(Pathing.gates_open(state.floors), "a path to the 2x2 boss opens the gates")


func _big_room() -> void:
	var state := GameState.new()
	state.new_run(92)
	check(RankRules.shop_status(state.view(), "big_room") == "locked", "the big room waits for rank F")
	state.rank = "F"
	check(RankRules.shop_status(state.view(), "big_room") == "buyable", "rank F unlocks the big room")
	state.owned["big_room"] = true
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	var blocked := state.place_tile(0, Pathing.COLS - 1, Pathing.ROWS - 1, "big_room")
	check(not blocked.ok, "a 2x2 that leaves the floor is rejected")
	check(state.place_tile(0, Pathing.ENTRANCE_COL - 1, 2, "big_room").ok, "a connected 2x2 big room can be placed")
	check(float(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 2).get("build", 0.0)) == float(Catalog.econ("build_big_room")), "a big room takes about twenty seconds")
	check(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 3).get("kind", "") == "room", "the footprint fills all four cells")
	check(str(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 3).get("content", "")) == "", "only the anchor will hold the monsters")
	var crowded := GameState.new()
	crowded.new_run(93)
	crowded.owned["big_room"] = true
	crowded.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	crowded.place_tile(0, Pathing.ENTRANCE_COL, 2, "hallway")
	check(not crowded.place_tile(0, Pathing.ENTRANCE_COL - 1, 2, "big_room").ok, "a blocked cell rejects the footprint")
	state.complete_construction()
	check(state.set_content(0, Pathing.ENTRANCE_COL, 3, "slime").ok, "slotting any cell of the big room arms the anchor")
	var anchor := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 2)
	check(int(anchor.get("count", 0)) >= 3, "a big room holds a larger group")
	check(int(anchor.get("bonus_hp", 0)) > 0, "a big room group has higher stats")
	check(state.remove_tile(0, Pathing.ENTRANCE_COL, 3).ok, "demolishing one cell frees the block")
	check(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 2).is_empty() and Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 3).is_empty(), "all four cells are free")
	var path_state := GameState.new()
	path_state.new_run(94)
	path_state.owned["big_room"] = true
	path_state.mana += 80
	path_state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	path_state.place_tile(0, Pathing.ENTRANCE_COL - 1, 2, "big_room")
	path_state.place_tile(0, Pathing.ENTRANCE_COL, 4, "hallway")
	path_state.place_tile(0, Pathing.ENTRANCE_COL, 5, "hallway")
	path_state.place_tile(0, Pathing.ENTRANCE_COL, 6, "hallway")
	var path: Array = Pathing.find_path(path_state.floors, Pathing.entrance_cell(path_state.floors), Pathing.boss_cell(path_state.floors))
	var inside := 0
	for step in path:
		var cell: Vector3i = step
		if cell.y >= Pathing.ENTRANCE_COL - 1 and cell.y <= Pathing.ENTRANCE_COL and cell.z >= 2 and cell.z <= 3:
			inside += 1
	check(inside == 1, "pathing enters the big room once")


func _loot() -> void:
	var sword := Gear.drop_for("warrior", "novice")
	var cap := Gear.drop_for("warrior", "seasoned")
	var staff := Gear.drop_for("mage", "seasoned")
	check(str(sword.get("name", "")) == "Rusty Sword", "a novice warrior drops a rusty sword")
	check(str(cap.get("name", "")) == "Leather Cap", "a seasoned warrior drops a leather cap")
	check(str(staff.get("name", "")) == "Mage Staff", "a seasoned mage drops a mage staff")
	var state := GameState.new()
	state.new_run(95)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	state.complete_construction()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var warrior := {
		"members": [{
			"name": "Ned", "cls": "warrior", "band": "novice", "level": 1,
			"hp": 26, "hp_max": 40, "mp": 6, "mp_max": 6, "dmg": 7, "atk": 7, "def": 8, "spell": 2,
			"greed": 35, "courage": 80, "satisfaction": 0, "fear": 0, "visit_xp": 0,
		}],
		"band": "novice", "level": 1, "raid": false, "courage": 80, "greed": 35,
		"satisfaction": 0, "fear": 0, "visit_xp": 0, "label": "Ned the warrior",
	}
	var visit := VisitSim.simulate(state.floors, warrior, rng, {"core_hp": state.core_hp, "boss_tier": 1, "clock": 0.0})
	check(visit.get("drops", []).size() >= 1, "a death drops gear")
	check(str(visit["drops"][0].get("name", "")) == "Rusty Sword", "the dropped gear matches the class and band")
	state._record_visit(visit, 0)
	check(state.treasury.size() >= 1 and int(state.kills_by_class.get("warrior", 0)) >= 1, "the drop enters the treasury and still counts as a kill")
	var before: int = state.mana
	check(state.absorb_item(0).ok, "gear can be absorbed")
	check(state.mana == before + int(sword.get("value", 0)) and state.treasury.is_empty(), "absorbing gear pays a little mana")
	state.treasury.append(staff.duplicate(true))
	var interest_before: int = state.interest
	check(state.place_in_chest(0).ok, "treasury gear can fill the chest")
	check(state.treasury.is_empty() and state.chest_items.size() == 1, "a slotted item leaves the treasury")
	var claim := state.claim_chest()
	check(int(claim.get("interest_delta", 0)) > 0 and state.interest > interest_before, "a stocked chest raises Interest")
	check(state.chests_given == 1 and state.chest_items.is_empty(), "giving the chest clears it")
	var empty_before: int = state.interest
	var empty := state.claim_chest()
	check(bool(empty.get("empty", false)) and state.interest == empty_before - int(Catalog.econ("chest_empty_interest")), "an empty chest opens and drops Interest")


func _stats() -> void:
	var state := GameState.new()
	state.new_run(96)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 1, "room")
	state.owned["big_room"] = true
	state.mana += 40
	state.place_tile(0, Pathing.ENTRANCE_COL + 1, 1, "big_room")
	state.best_party_mana = 18
	state.traps_triggered = 2
	state.traps_dodged = 1
	state.parties_seen = 3
	var text := "\n".join(state.dungeon_lines())
	check(text.find("XP") >= 0 and text.find("income") >= 0, "stats show rank progress and income per minute")
	check(text.find("Danger") >= 0 and text.find("Interest") >= 0 and text.find("Guild grade") >= 0, "stats show danger, interest, and grade")
	check(text.find("Parties 3") >= 0 and text.find("Traps triggered 2") >= 0, "stats show parties and traps")
	check(text.find("Rooms built 1") >= 0 and text.find("big rooms built 1") >= 0, "stats show rooms and big rooms")
	check(text.find("Treasury value") >= 0 and text.find("Chests given") >= 0 and text.find("Best mana") >= 0, "stats show treasury, chests, and best party")


func _remove() -> void:
	var state := GameState.new()
	state.new_run(97)
	var core := state.removal_preview(0, Pathing.CORE_COL, Pathing.CORE_ROW)
	check(not core.ok and str(core.get("reason", "")) == "The core cannot be removed.", "the core cannot be removed")
	var boss := state.removal_preview(0, Pathing.BOSS_COL, Pathing.BOSS_ROW)
	check(not boss.ok and str(boss.get("reason", "")) == "The Boss Room cannot be removed.", "the boss room stays fixed")
	var before: int = state.mana
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a hallway can be placed for removal")
	var cancel := state.remove_tile(0, Pathing.ENTRANCE_COL, 1)
	check(cancel.ok and int(cancel.get("refund", 0)) == 5 and state.mana == before, "cancelling a build refunds the full placement cost")
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "the hallway can be placed again")
	state.complete_construction()
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	state.complete_construction()
	var armed_before: int = state.mana
	var finished := state.remove_tile(0, Pathing.ENTRANCE_COL, 1)
	check(finished.ok and int(finished.get("refund", 0)) == Economy.refund(5) + Economy.refund(8), "a finished tile refunds half the placement cost")
	check(state.mana == armed_before + int(finished.get("refund", 0)), "the half refund is paid")
	for row in range(1, 7):
		state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	state.complete_construction()
	var gap := state.removal_preview(0, Pathing.ENTRANCE_COL, 4)
	check(gap.ok and str(gap.get("warning", "")).find("boss") >= 0, "cutting the path warns that parties can't reach the boss")
	check(state.remove_tile(0, Pathing.ENTRANCE_COL, 4).ok and not Pathing.gates_open(state.floors), "the gap is allowed")
	state.place_tile(0, Pathing.ENTRANCE_COL, 4, "hallway")
	state.place_tile(0, Pathing.ENTRANCE_COL - 1, 4, "room")
	state.complete_construction()
	var side := state.removal_preview(0, Pathing.ENTRANCE_COL - 1, 4)
	check(side.ok and str(side.get("warning", "")) == "", "a side room does not cut the path")
	state.set_content(0, Pathing.ENTRANCE_COL - 1, 4, "slime")
	state.complete_construction()
	state.active = [{"fighting": true, "done": false, "pos": Vector3i(0, Pathing.ENTRANCE_COL - 1, 4)}]
	var busy := state.remove_tile(0, Pathing.ENTRANCE_COL - 1, 4)
	check(not busy.ok and str(busy.get("reason", "")) == "Busy", "a tile in a fight is busy")
	check(not Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 4).is_empty(), "a busy tile stays")
	state.active = [{"fighting": false, "done": false, "pos": Vector3i(0, Pathing.ENTRANCE_COL - 1, 4)}]
	check(state.remove_tile(0, Pathing.ENTRANCE_COL - 1, 4).ok, "a party that is only walking does not block removal")
	state.owned["big_room"] = true
	state.mana += 40
	var purse: int = state.mana
	check(state.place_tile(0, Pathing.ENTRANCE_COL - 2, 1, "big_room").ok, "a big room can be placed for removal")
	var quote := state.removal_preview(0, Pathing.ENTRANCE_COL - 1, 2)
	check(int(quote.get("refund", 0)) == 28, "an unfinished big room refunds its full cost")
	check(state.remove_tile(0, Pathing.ENTRANCE_COL - 1, 2).ok, "the big room can be cancelled")
	check(Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 2, 1).is_empty() and Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL - 1, 2).is_empty(), "cancelling a big room frees all four cells")
	check(state.mana == purse, "the full big-room cost comes back")


func check(cond: bool, message: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", message)
