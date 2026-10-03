extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	_threshold()
	_press_and_retreat()
	_mage_caution()
	_low_party()
	_raid_commits()
	_log_lines()
	_shop_facts()
	return fails


func _threshold() -> void:
	check(int(Catalog.econ("delve_press_pct")) == 40, "parties press on at about a 40 percent win")
	check(int(Catalog.econ("delve_low_hp_pct")) == 45, "a low party is under 45 percent HP")
	check(int(Catalog.econ("satisfaction_leave")) == 96, "satisfaction no longer ends a delve after one room")


func _press_and_retreat() -> void:
	var state := GameState.new()
	state.new_run(11)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "room")
	_install(state, "slime")
	var slime := Vector3i(0, Pathing.ENTRANCE_COL, 1)
	var party := _party(["warrior", "mage", "rogue"], "novice")
	var easy: Dictionary = VisitSim.judge_tile(party, state.floors, slime, {}, {}, 1, {}, 0.0)
	check(bool(easy.get("threat", false)) and bool(easy.get("press", false)), "a fresh party presses into a slime")
	check(int(easy.get("win", 0)) >= 40, "the slime estimate stays at least 40, got %d" % int(easy.get("win", 0)))
	_install(state, "golem")
	var plain: Dictionary = VisitSim.judge_tile(party, state.floors, slime, {}, {}, 1, {}, 0.0)
	var solo := _party(["warrior"], "novice")
	var hard: Dictionary = VisitSim.judge_tile(solo, state.floors, slime, {}, {}, 1, {}, 0.0)
	check(not bool(hard.get("press", false)), "a solo novice retreats from a golem")
	check(int(hard.get("win", 100)) < 40, "the golem estimate stays under 40, got %d" % int(hard.get("win", 0)))
	var cell := Pathing.cell_of(state.floors, 0, Pathing.ENTRANCE_COL, 1)
	cell["stars"] = 2
	var harder: Dictionary = VisitSim.judge_tile(party, state.floors, slime, {}, {}, 1, {}, 0.0)
	check(int(harder.get("win", 100)) < int(plain.get("win", 0)), "stars make the same room look worse")
	var saved: int = int(Catalog.economy["delve_press_pct"])
	Catalog.economy["delve_press_pct"] = 99
	var timid: Dictionary = VisitSim.judge_tile(party, state.floors, slime, {}, {}, 1, {}, 0.0)
	check(not bool(timid.get("press", false)), "the press threshold is tunable")
	Catalog.economy["delve_press_pct"] = saved


func _mage_caution() -> void:
	var state := GameState.new()
	state.new_run(12)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "room")
	_install(state, "skeleton")
	var room := Vector3i(0, Pathing.ENTRANCE_COL, 1)
	var ready := _party(["mage"], "novice")
	var dry := _party(["mage"], "novice")
	dry["members"][0]["mp"] = 0
	var full: Dictionary = VisitSim.judge_tile(ready, state.floors, room, {}, {}, 1, {}, 0.0)
	var empty: Dictionary = VisitSim.judge_tile(dry, state.floors, room, {}, {}, 1, {}, 0.0)
	check(int(empty.get("win", 100)) <= int(full.get("win", 0)) - 6, "a mage with no mana is more cautious")


func _low_party() -> void:
	var state := GameState.new()
	state.new_run(13)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "hallway")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "spike")
	state.complete_construction()
	var hall := Vector3i(0, Pathing.ENTRANCE_COL, 1)
	var healthy := _party(["warrior"], "novice")
	var fine: Dictionary = VisitSim.judge_tile(healthy, state.floors, hall, {}, {}, 1, {}, 0.0)
	check(bool(fine.get("press", false)), "a healthy warrior still walks into spikes")
	var hurt := _party(["warrior"], "novice")
	hurt["members"][0]["hp"] = 8
	var bad: Dictionary = VisitSim.judge_tile(hurt, state.floors, hall, {}, {}, 1, {}, 0.0)
	check(not bool(bad.get("press", false)), "a low party retreats when the next hit would kill someone")


func _raid_commits() -> void:
	var state := GameState.new()
	state.new_run(14)
	var boss := Vector3i(0, Pathing.BOSS_COL, Pathing.BOSS_ROW)
	var raid := PartyFactory.make_party(state.rng, "veteran", 5, true)
	var saved: int = int(Catalog.economy["delve_press_pct"])
	Catalog.economy["delve_press_pct"] = 99
	var verdict: Dictionary = VisitSim.judge_tile(raid, state.floors, boss, {}, {}, 1, {}, 0.0)
	Catalog.economy["delve_press_pct"] = saved
	check(bool(verdict.get("press", false)), "a raid presses on even when the estimate is grim")


func _log_lines() -> void:
	var state := GameState.new()
	state.new_run(15)
	state.place_tile(0, Pathing.ENTRANCE_COL, 1, "room")
	state.set_content(0, Pathing.ENTRANCE_COL, 1, "slime")
	state.complete_construction()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var party := _party(["warrior", "rogue", "mage"], "novice")
	var visit := VisitSim.simulate(state.floors, party, rng, {"core_hp": state.core_hp, "boss_tier": 1, "clock": 0.0})
	var text := _texts(visit)
	check(text.find("presses on (win est ") >= 0, "a delve logs the press-on estimate")
	var blocked := GameState.new()
	blocked.new_run(16)
	blocked.place_tile(0, Pathing.ENTRANCE_COL, 1, "room")
	_install(blocked, "golem")
	var solo := _party(["warrior"], "novice")
	var fled := VisitSim.simulate(blocked.floors, solo, rng, {"core_hp": blocked.core_hp, "boss_tier": 1, "clock": 0.0})
	var retreat := _texts(fled)
	check(retreat.find("retreats (win est ") >= 0, "a delve logs the retreat estimate")
	check(str(fled.get("outcome", "")) == "fled", "a failed estimate ends the visit")
	check(int(fled.get("danger", 0)) == 0, "a judged retreat adds no Danger")
	var host := GameState.new()
	host.new_run(17)
	host.absorb_events([{"type": "delve", "text": "Bram's party presses on (win est 62%)."}])
	check(str(host.event_log[0].get("kind", "")) == "reputation", "delve lines use the reputation color")


func _shop_facts() -> void:
	var slime := Economy.design_facts(Catalog.design("slime"))
	check(slime.find("HP 16") >= 0 and slime.find("group 1-2") >= 0, "a slime row names HP and group size")
	check(slime.find("Weak and safe") >= 0, "a slime row keeps what it does")
	var spike := Economy.design_facts(Catalog.design("spike"))
	check(spike.find("28 damage") >= 0 and spike.find("Lethal") >= 0, "a spike row names its damage")
	var glyph := Economy.design_facts(Catalog.design("glyph"))
	check(glyph.find("Drains MP") >= 0, "a glyph row names its effect")
	var big := Economy.design_facts(Catalog.design("big_room"))
	check(big.find("2x2") >= 0 and big.find("Group +2") >= 0, "a big room row names its size and group")
	var source := Economy.source_text(Catalog.design("skeleton"), {})
	check(source.find("Absorb") >= 0 and source.find("Warriors") >= 0, "the shop still names the unlock source")


func _install(state: GameState, design_id: String) -> void:
	state.owned[design_id] = true
	state.mana += 80
	var placed: Dictionary = state.set_content(0, Pathing.ENTRANCE_COL, 1, design_id)
	check(bool(placed.get("ok", false)), "installed %s" % design_id)
	state.complete_construction()


func _party(classes: Array, band: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var party := PartyFactory.make_party(rng, band, classes.size(), false)
	for i in classes.size():
		var want := str(classes[i])
		var person: Dictionary = party["members"][i]
		if str(person.get("cls", "")) == want:
			continue
		var spec: Dictionary = Catalog.adventurers["classes"][want]
		var band_i := 0 if band == "novice" else (1 if band == "seasoned" else 2)
		person["cls"] = want
		person["hp"] = int(spec["hp"][band_i])
		person["hp_max"] = int(spec["hp"][band_i])
		person["mp"] = int(spec["mp"][band_i])
		person["mp_max"] = int(spec["mp"][band_i])
		person["dmg"] = int(spec["dmg"][band_i])
		person["atk"] = int(spec["dmg"][band_i])
	var lead: Dictionary = party["members"][0]
	party["label"] = "%s's party" % str(lead.get("name", "Bram"))
	return party


func _texts(visit: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for event in visit.get("events", []):
		var row: Dictionary = event
		lines.append(str(row.get("text", "")))
	return "\n".join(lines)


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
