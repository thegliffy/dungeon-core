extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_cap()
	_save()
	_builds()
	_arrival()
	_chest()
	_stamps()
	return fails


func _cap() -> void:
	var state := GameState.new()
	state.new_run(3)
	for i in 250:
		state.clock = float(i)
		state.log_line("combat", "Line %d" % i)
	check(state.event_log.size() == GameState.LOG_CAP, "the log keeps 200 lines")
	check(str(state.event_log[0].get("text", "")) == "Line 249", "the newest line stays at the top")
	check(str(state.event_log[199].get("text", "")) == "Line 50", "older lines fall off the end")
	state.log_line("combat", "")
	check(state.event_log.size() == GameState.LOG_CAP, "an empty line is not stored")


func _save() -> void:
	var state := GameState.new()
	state.new_run(4)
	state.clock = 75
	state.log_line("mana", "Trickle +8 mana.")
	state.log_line("loot", "The chest opens: Rusty Sword, 5 gold.")
	var path := "/tmp/dungeon-core-log-save.json"
	check(SaveCodec.write_state(state, path), "the log save writes")
	var loaded_result: Dictionary = SaveCodec.read_state(path)
	check(str(loaded_result.get("status", "")) == "ok", "the log save loads")
	var loaded = loaded_result.get("state", null)
	check(loaded != null, "the log save returns a run")
	if loaded == null:
		return
	check(loaded.event_log.size() == 2, "both lines round-trip")
	check(str(loaded.event_log[0].get("text", "")) == "The chest opens: Rusty Sword, 5 gold.", "the newest line is restored")
	check(str(loaded.event_log[0].get("kind", "")) == "loot", "the kind is restored")
	check(int(loaded.event_log[0].get("t", -1)) == 75, "the clock stamp is restored")
	var bare := GameState.new()
	bare.from_dict({"mana": 3})
	check(bare.event_log.is_empty(), "an older save loads with an empty log")


func _builds() -> void:
	var state := GameState.new()
	state.new_run(5)
	state.event_log.clear()
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway").ok, "a hallway can be started")
	check(_has(state, "Started Hallway. Cost 5."), "starting a build is logged")
	state.complete_construction()
	check(_has(state, "Hallway finished."), "a finished build is logged")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	check(_has(state, "Started Spike."), "stocking a trap is logged")
	state.complete_construction()
	check(state.place_tile(0, Pathing.ENTRANCE_COL, 2, "hallway").ok, "a second hallway can be started")
	state.event_log.clear()
	check(state.remove_tile(0, Pathing.ENTRANCE_COL, 2).ok, "a build can be cancelled")
	check(_has(state, "Cancelled Hallway."), "cancelling a build is logged")
	var gone := state.remove_tile(0, Pathing.ENTRANCE_COL, 1)
	check(bool(gone.get("ok", false)), "the finished hallway can be removed")
	check(_has(state, "Refund"), "the refund is logged")


func _arrival() -> void:
	var state := GameState.new()
	state.new_run(6)
	var party := PartyFactory.make_party(state.rng, "novice", 2, false)
	var visit := VisitSim.begin_visit(state.floors, party, {})
	state.event_log.clear()
	state.absorb_events(visit["events"])
	var text := str(state.event_log[0].get("text", ""))
	check(text.find("arrives") >= 0, "an arrival names the party")
	check(text.find("the ") >= 0, "an arrival names a class")
	check(str(state.event_log[0].get("kind", "")) == "reputation", "arrivals are reputation lines")
	state.absorb_events([{
		"type": "move",
		"text": "",
		"note": "Nia the rogue enters the Hallway (Spike).",
	}])
	check(str(state.event_log[0].get("text", "")).find("enters the Hallway") >= 0, "a quiet step still reaches the log")
	check(str(state.event_log[0].get("kind", "")) == "combat", "tile entry is combat")
	state.absorb_events([{
		"type": "cast",
		"text": "Sera the mage casts, +6 mana.",
	}])
	check(str(state.event_log[0].get("kind", "")) == "mana", "a cast is mana")


func _chest() -> void:
	var state := GameState.new()
	state.new_run(7)
	state.event_log.clear()
	state.chest_items = [Gear.drop_for("warrior", "novice")]
	state.chest_gold = 5
	var claim := state.claim_chest()
	check(int(claim.get("gold", 0)) == 5, "the claim still reports its gold")
	check(_has(state, "gold"), "the opened chest lists its gold")
	check(_has(state, "Interest"), "the chest interest change is logged")
	check(str(state.event_log[0].get("kind", "")) == "reputation" or str(state.event_log[1].get("kind", "")) == "loot", "chest lines keep their colors")


func _stamps() -> void:
	check(GameState.log_stamp(0) == "0:00", "zero is 0:00")
	check(GameState.log_stamp(65) == "1:05", "a minute and five seconds stamps as 1:05")
	check(GameState.log_color("combat") == Color("e07070"), "combat is red")
	check(GameState.log_color("mana") == Color("7eb6ff"), "mana is blue")
	check(GameState.log_color("build") == Color("b3a394"), "build is grey")
	check(GameState.log_color("loot") == Color("8ddea0"), "loot is green")
	check(GameState.log_color("reputation") == Color("f0c14a"), "reputation is gold")


func _has(state: GameState, needle: String) -> bool:
	for entry in state.event_log:
		if str(entry.get("text", "")).find(needle) >= 0:
			return true
	return false


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
