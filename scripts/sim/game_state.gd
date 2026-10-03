extends RefCounted
class_name GameState

var day: int = 1
var mana: int = 0
var core_xp: int = 0
var rank: String = "G"
var reputation: int = 0
var danger: int = 0
var core_hp: int = 0
var core_hp_max: int = 0
var boss_tier: int = 1
var owned: Dictionary = {}
var upgrades: Dictionary = {}
var happy_exits: int = 0
var veteran_survived: bool = false
var starvation_days: int = 0
var interest: int = 70
var days_since_progress: int = 0
var progress_today: bool = false
var kills: int = 0
var fled_count: int = 0
var mana_per_day: int = 0
var xp_per_day: int = 0
var absorb: Dictionary = {}
var village_days: int = 0
var guild_grade: String = "hearth"
var tips_enabled: bool = true
var rival: Dictionary = {}
var rival_gap: int = 12
var promoted: Dictionary = {}
var floors: Array = []
var seed_value: int = 1
var rng_state: int = 0
var forecast: Array = []
var phase: String = "build"
var fail_reason: String = ""
var v0_complete: bool = false
var pending_rank: String = ""
var pending_offers: Array = []
var spent_today: int = 0
var night: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func new_run(run_seed: int) -> void:
	Catalog.load_all()
	day = 1
	mana = int(Catalog.econ("starting_mana"))
	core_xp = 0
	rank = "G"
	reputation = int(Catalog.econ("starting_reputation"))
	danger = int(Catalog.econ("starting_danger"))
	core_hp_max = int(Catalog.econ("starting_core_hp"))
	core_hp = core_hp_max
	boss_tier = 1
	owned = {}
	for id in Catalog.design_order:
		var design: Dictionary = Catalog.design(id)
		if bool(design.get("starts_owned", false)):
			owned[id] = true
	upgrades = {}
	happy_exits = 0
	veteran_survived = false
	starvation_days = 0
	interest = int(Catalog.econ("starting_interest"))
	days_since_progress = 0
	progress_today = false
	kills = 0
	fled_count = 0
	mana_per_day = 0
	xp_per_day = 0
	absorb = {}
	village_days = 0
	tips_enabled = true
	rival = {}
	rival_gap = 10 + absi(run_seed) % 6
	promoted = {}
	floors = [_floor_one()]
	seed_value = run_seed
	phase = "build"
	fail_reason = ""
	v0_complete = false
	pending_rank = ""
	pending_offers = []
	spent_today = 0
	night = {}
	rng.seed = run_seed
	rng_state = rng.state
	guild_grade = Economy.grade_for_score(Economy.guild_score(danger, interest))
	forecast = _make_forecast()
	_sync_rng()


func view() -> Dictionary:
	return {
		"rank": rank,
		"core_xp": core_xp,
		"reputation": reputation,
		"danger": danger,
		"happy_exits": happy_exits,
		"veteran_survived": veteran_survived,
		"owned": owned,
		"floor_count": floors.size(),
		"absorb": absorb,
	}


func place_tile(floor: int, col: int, row: int, design_id: String) -> Dictionary:
	var design := Catalog.design(design_id)
	if design.is_empty() or str(design.get("kind", "")) != "tile":
		return _no("That is not a tile.")
	if not owned.has(design_id):
		return _no("You don't own that design.")
	if not _in_bounds(floor, col, row):
		return _no("That cell is outside the floor.")
	if not Pathing.cell_of(floors, floor, col, row).is_empty():
		return _no("That cell is occupied.")
	if not Pathing.adjacent_to_network(floors, floor, col, row):
		return _no("Tiles must touch the entrance network.")
	var cost := int(design.get("placement_cost", 0))
	if mana < cost:
		return _no("Not enough mana.")
	mana -= cost
	spent_today += cost
	floors[floor]["cells"][Pathing.key(col, row)] = {"kind": str(design.get("tile", "hallway"))}
	_sync_rng()
	return {"ok": true}


func set_content(floor: int, col: int, row: int, design_id: String) -> Dictionary:
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty():
		return _no("Nothing is built there.")
	var kind := str(cell.get("kind", ""))
	if design_id == "":
		return _clear_content(floor, col, row)
	var design := Catalog.design(design_id)
	if design.is_empty():
		return _no("Unknown design.")
	if not owned.has(design_id):
		return _no("You don't own that design.")
	var want := str(design.get("kind", ""))
	if kind == "hallway" and want != "trap":
		return _no("Hallways take traps.")
	if kind == "room" and want != "monster":
		return _no("Rooms take monsters.")
	if kind != "hallway" and kind != "room":
		return _no("That tile has no slot.")
	if str(cell.get("content", "")) == design_id:
		return _no("That is already installed.")
	var refund := 0
	if str(cell.get("content", "")) != "":
		refund = Economy.refund(int(Catalog.design(str(cell.get("content", ""))).get("placement_cost", 0)))
	var cost := int(design.get("placement_cost", 0))
	if mana + refund < cost:
		return _no("Not enough mana.")
	mana += refund
	mana -= cost
	spent_today += maxi(0, cost - refund)
	var count := 1
	if want == "monster":
		count = rng.randi_range(int(design.get("count_min", 1)), int(design.get("count_max", 1)))
	cell["content"] = design_id
	cell["count"] = count
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	_sync_rng()
	return {"ok": true, "count": count}


func upgrade_content(floor: int, col: int, row: int) -> Dictionary:
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty():
		return _no("Nothing is built there.")
	var current := str(cell.get("content", ""))
	if current == "" and str(cell.get("kind", "")) == "boss":
		current = "warden" if boss_tier < 2 else "warden_ii"
	if current == "" or not Catalog.upgrade_of.has(current):
		return _no("Nothing here can be upgraded.")
	var nxt: String = Catalog.upgrade_of[current]
	if not owned.has(nxt):
		return _no("Buy %s in the Design Shop first." % Catalog.design(nxt).get("name", "the design"))
	if str(Catalog.design(nxt).get("kind", "")) == "boss_upgrade":
		return _no("The Warden is upgraded from the Design Shop.")
	var cost := Economy.upgrade_cost(current, nxt)
	if mana < cost:
		return _no("Not enough mana.")
	mana -= cost
	spent_today += cost
	cell["content"] = nxt
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	progress_today = true
	_sync_rng()
	return {"ok": true, "cost": cost}


func move_tile(floor: int, col: int, row: int, dest_col: int, dest_row: int) -> Dictionary:
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty() or not _is_player_tile(str(cell.get("kind", ""))):
		return _no("That tile cannot be moved.")
	if not _in_bounds(floor, dest_col, dest_row):
		return _no("That cell is outside the floor.")
	if not Pathing.cell_of(floors, floor, dest_col, dest_row).is_empty():
		return _no("The destination is occupied.")
	if not Pathing.adjacent_to_network(floors, floor, dest_col, dest_row, Vector3i(floor, col, row)):
		return _no("The destination must stay on the network.")
	var tile_id := "hallway" if str(cell.get("kind", "")) == "hallway" else "room"
	var cost := Economy.move_cost(int(Catalog.design(tile_id).get("placement_cost", 0)))
	if mana < cost:
		return _no("Not enough mana.")
	mana -= cost
	spent_today += cost
	floors[floor]["cells"].erase(Pathing.key(col, row))
	floors[floor]["cells"][Pathing.key(dest_col, dest_row)] = cell
	_sync_rng()
	return {"ok": true, "cost": cost}


func remove_tile(floor: int, col: int, row: int) -> Dictionary:
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty() or not _is_player_tile(str(cell.get("kind", ""))):
		return _no("That tile cannot be removed.")
	var tile_id := "hallway" if str(cell.get("kind", "")) == "hallway" else "room"
	var back := Economy.refund(int(Catalog.design(tile_id).get("placement_cost", 0)))
	var content := str(cell.get("content", ""))
	if content != "":
		back += Economy.refund(int(Catalog.design(content).get("placement_cost", 0)))
	mana += back
	floors[floor]["cells"].erase(Pathing.key(col, row))
	_sync_rng()
	return {"ok": true, "refund": back}


func buy_design(design_id: String) -> Dictionary:
	var status := RankRules.shop_status(view(), design_id)
	if status == "owned":
		return _no("You already own that design.")
	if status == "locked":
		return _no("Locked until rank %s." % Catalog.design(design_id).get("rank", ""))
	var design := Catalog.design(design_id)
	if bool(design.get("granted_by_rank", false)):
		return _no("This arrives free with the rank.")
	var cost := int(design.get("design_cost", 0))
	if mana < cost:
		return _no("Not enough mana.")
	mana -= cost
	spent_today += cost
	owned[design_id] = true
	if str(design.get("kind", "")) == "boss_upgrade":
		boss_tier = int(design.get("tier", 2))
	progress_today = true
	_sync_rng()
	return {"ok": true, "cost": cost}


func can_open_gates() -> Dictionary:
	if phase != "build":
		return {"ok": false, "reason": "The gates are not ready."}
	if not Pathing.gates_open(floors):
		return {"ok": false, "reason": "The gates stay shut until a path reaches the Boss Room."}
	return {"ok": true, "reason": ""}


func open_gates() -> Dictionary:
	var check := can_open_gates()
	if not check.ok:
		return check
	return _run_night(forecast.size())


func rest_halls() -> Dictionary:
	if phase != "build":
		return _no("The day has already moved on.")
	if starvation_days <= 0:
		return _no("The dungeon is not going quiet.")
	starvation_days = 0
	var gift := int(Catalog.econ("daily_trickle"))
	if mana < gift:
		mana = gift
	_sync_rng()
	return {"ok": true, "reason": ""}


func end_day_without_visitors() -> Dictionary:
	if phase != "build":
		return _no("The day has already moved on.")
	if Pathing.gates_open(floors):
		return _no("A path is open. Open the gates.")
	return _run_night(0)


func _run_night(visitors: int) -> Dictionary:
	var events: Array = []
	var reports: Array = []
	var core_before := core_hp
	var mana_earned := 0
	var xp_earned := 0
	var rep_delta := 0
	var danger_delta := 0
	var hp := core_hp
	var destroyed := false
	var parties: Array = forecast if visitors > 0 else []
	var night_kills := 0
	for party in parties:
		if destroyed:
			break
		var result := VisitSim.simulate(floors, party, rng, {
			"core_hp": hp,
			"boss_tier": boss_tier,
			"siphon": int(upgrades.get("spell_mana", 0)),
			"gentle": int(upgrades.get("gentle_kills", 0)),
			"promoted": promoted,
		})
		hp = int(result["core_hp"])
		mana_earned += int(result["mana"])
		xp_earned += int(result["xp"])
		rep_delta += int(result["rep"])
		danger_delta += int(result["danger"])
		if bool(result["happy"]):
			happy_exits += 1
		if bool(result["veteran_survived"]):
			veteran_survived = true
		kills += int(result["kills"])
		night_kills += int(result["kills"])
		_apply_spoils(result)
		if str(result["outcome"]) == "fled":
			fled_count += 1
		events.append_array(result["events"])
		reports.append({
			"label": result["label"],
			"outcome": result["outcome"],
			"band": result["band"],
			"raid": result["raid"],
			"sheet": result["sheet"],
			"visit_xp": result["visit_xp"],
		})
		if bool(result["core_destroyed"]):
			destroyed = true
	if visitors > 0 and not _dungeon_has_content() and not destroyed:
		rep_delta += int(Catalog.econ("empty_rep"))
	if visitors == 0:
		rep_delta += int(Catalog.econ("no_visitor_rep"))
	var difficulty := Economy.dungeon_difficulty(floors, boss_tier, str(promoted.get("design", "")))
	var bonus := Economy.difficulty_bonus(difficulty)
	mana_earned += int(bonus["mana"])
	xp_earned += int(bonus["xp"])
	danger_delta += int(bonus["danger"])
	mana_earned = Economy.scale_income(mana_earned, interest)
	xp_earned = Economy.scale_income(xp_earned, interest)
	var rival_bonus := resolve_challenge(mana_earned)
	mana_earned += rival_bonus
	mana += mana_earned
	core_xp += xp_earned
	reputation = Economy.clamp_meter(reputation + rep_delta)
	danger = Economy.clamp_meter(danger + danger_delta)
	core_hp = maxi(0, hp)
	night = {
		"events": events,
		"reports": reports,
		"mana_earned": mana_earned,
		"xp_earned": xp_earned,
		"rep_delta": rep_delta,
		"danger_delta": danger_delta,
		"spent": spent_today,
		"visitors": visitors,
		"core_hp": core_hp,
		"core_hp_before": core_before,
		"difficulty": difficulty,
		"bonus_mana": int(bonus["mana"]),
		"bonus_xp": int(bonus["xp"]),
		"bonus_danger": int(bonus["danger"]),
		"kills": night_kills,
	}
	if destroyed or core_hp <= 0:
		core_hp = 0
		fail_reason = "core"
		night["then"] = "fail"
	else:
		night["then"] = "summary"
	phase = "visit"
	_sync_rng()
	return {"ok": true, "phase": phase}


func finish_playback() -> Dictionary:
	if phase != "visit":
		return _no("No visit is playing.")
	phase = str(night.get("then", "summary"))
	_sync_rng()
	return {"ok": true, "phase": phase}


func continue_from_summary() -> Dictionary:
	if phase != "summary":
		return _no("There is no summary to leave.")
	return _dawn()


func _dawn() -> Dictionary:
	day += 1
	core_hp = core_hp_max
	_settle_interest()
	var upkeep := Economy.total_upkeep(floors, int(upgrades.get("lean_upkeep", 0)))
	mana = maxi(0, mana - upkeep)
	var visitors := int(night.get("visitors", 0))
	if visitors == 0 and mana == 0:
		starvation_days += 1
	else:
		starvation_days = 0
	if starvation_days >= int(Catalog.econ("starvation_days")):
		phase = "fail"
		fail_reason = "starvation"
		_sync_rng()
		return {"ok": true, "phase": phase}
	mana += int(Catalog.econ("daily_trickle"))
	var stage := Economy.village_info(village_days)
	mana += int(stage.get("dawn_mana", 0))
	if interest >= int(Catalog.econ("village_interest")):
		village_days += 1
	danger = Economy.clamp_meter(danger - int(Catalog.econ("danger_decay")))
	var target := Economy.grade_for_score(Economy.guild_score(danger, interest))
	guild_grade = Economy.step_grade(guild_grade, target)
	tick_rival()
	spent_today = 0
	night = {}
	return _offer_or_build()


func _offer_or_build() -> Dictionary:
	var ev := RankRules.evaluate(view())
	if bool(ev["ready"]):
		pending_rank = str(ev["next"])
		pending_offers = RankRules.offers_for(pending_rank, upgrades)
		phase = "rankup"
		_sync_rng()
		return {"ok": true, "phase": phase, "rank": pending_rank}
	phase = "build"
	forecast = _make_forecast()
	_sync_rng()
	return {"ok": true, "phase": phase}


func choose_upgrade(upgrade_id: String) -> Dictionary:
	if phase != "rankup":
		return _no("No rank-up is waiting.")
	if not pending_offers.has(upgrade_id):
		return _no("That upgrade is not on offer.")
	upgrades[upgrade_id] = int(upgrades.get(upgrade_id, 0)) + 1
	if upgrade_id == "core_hp":
		var bonus := int(Catalog.econ("core_hp_upgrade"))
		core_hp_max += bonus
		core_hp += bonus
	rank = pending_rank
	if rank == "E":
		_add_floor_two()
	if rank == "D":
		v0_complete = true
	pending_rank = ""
	pending_offers = []
	progress_today = true
	return _offer_or_build()


func restart_after_fail() -> void:
	new_run(int(Time.get_unix_time_from_system()) + randi() % 100000)


func dungeon_has_content() -> bool:
	return _dungeon_has_content()


func tray_ids() -> Array:
	var ids: Array = []
	for id in Catalog.design_order:
		if not owned.has(str(id)):
			continue
		var kind := str(Catalog.design(str(id)).get("kind", ""))
		if kind in ["tile", "trap", "monster"]:
			ids.append(str(id))
	return ids


func to_dict() -> Dictionary:
	_sync_rng()
	return {
		"version": 1,
		"day": day,
		"mana": mana,
		"core_xp": core_xp,
		"rank": rank,
		"reputation": reputation,
		"danger": danger,
		"core_hp": core_hp,
		"core_hp_max": core_hp_max,
		"boss_tier": boss_tier,
		"owned": owned.duplicate(true),
		"upgrades": upgrades.duplicate(true),
		"happy_exits": happy_exits,
		"veteran_survived": veteran_survived,
		"starvation_days": starvation_days,
		"interest": interest,
		"days_since_progress": days_since_progress,
		"progress_today": progress_today,
		"kills": kills,
		"fled_count": fled_count,
		"mana_per_day": mana_per_day,
		"xp_per_day": xp_per_day,
		"absorb": absorb.duplicate(true),
		"village_days": village_days,
		"guild_grade": guild_grade,
		"tips_enabled": tips_enabled,
		"rival": rival.duplicate(true),
		"rival_gap": rival_gap,
		"promoted": promoted.duplicate(true),
		"floors": floors.duplicate(true),
		"seed_value": seed_value,
		"rng_state": str(rng_state),
		"forecast": forecast.duplicate(true),
		"phase": phase,
		"fail_reason": fail_reason,
		"v0_complete": v0_complete,
		"pending_rank": pending_rank,
		"pending_offers": pending_offers.duplicate(),
		"spent_today": spent_today,
		"night": night.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	Catalog.load_all()
	day = int(data.get("day", 1))
	mana = int(data.get("mana", 0))
	core_xp = int(data.get("core_xp", 0))
	rank = str(data.get("rank", "G"))
	reputation = int(data.get("reputation", 0))
	danger = int(data.get("danger", 0))
	core_hp = int(data.get("core_hp", 1))
	core_hp_max = int(data.get("core_hp_max", core_hp))
	boss_tier = int(data.get("boss_tier", 1))
	owned = data.get("owned", {}).duplicate(true)
	upgrades = data.get("upgrades", {}).duplicate(true)
	happy_exits = int(data.get("happy_exits", 0))
	veteran_survived = bool(data.get("veteran_survived", false))
	starvation_days = int(data.get("starvation_days", 0))
	interest = int(data.get("interest", int(Catalog.econ("starting_interest"))))
	days_since_progress = int(data.get("days_since_progress", 0))
	progress_today = bool(data.get("progress_today", false))
	kills = int(data.get("kills", 0))
	fled_count = int(data.get("fled_count", 0))
	mana_per_day = int(data.get("mana_per_day", 0))
	xp_per_day = int(data.get("xp_per_day", 0))
	absorb = data.get("absorb", {}).duplicate(true)
	village_days = int(data.get("village_days", 0))
	guild_grade = str(data.get("guild_grade", "hearth"))
	tips_enabled = bool(data.get("tips_enabled", true))
	rival = data.get("rival", {}).duplicate(true)
	rival_gap = int(data.get("rival_gap", 12))
	promoted = data.get("promoted", {}).duplicate(true)
	floors = data.get("floors", [_floor_one()]).duplicate(true)
	seed_value = int(data.get("seed_value", 1))
	rng_state = int(str(data.get("rng_state", "0")))
	forecast = data.get("forecast", []).duplicate(true)
	phase = str(data.get("phase", "build"))
	fail_reason = str(data.get("fail_reason", ""))
	v0_complete = bool(data.get("v0_complete", false))
	pending_rank = str(data.get("pending_rank", ""))
	pending_offers = data.get("pending_offers", []).duplicate()
	spent_today = int(data.get("spent_today", 0))
	night = data.get("night", {}).duplicate(true)
	rng.seed = seed_value
	rng.state = rng_state


func _settle_interest() -> void:
	var came: Array = forecast if int(night.get("visitors", 0)) > 0 else []
	var delta := Economy.interest_delta(Economy.dungeon_difficulty(floors, boss_tier, str(promoted.get("design", ""))), came, days_since_progress, progress_today)
	interest = Economy.clamp_meter(interest + delta)
	if progress_today:
		days_since_progress = 0
	else:
		days_since_progress += 1
	progress_today = false
	mana_per_day = int(night.get("mana_earned", 0))
	xp_per_day = int(night.get("xp_earned", 0))


func note_absorb(kind: String, amount: int = 1) -> void:
	if kind == "" or amount <= 0:
		return
	absorb[kind] = int(absorb.get(kind, 0)) + amount


func grant_monster_xp(floor: int, col: int, row: int, amount: int) -> void:
	if amount <= 0:
		return
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty() or str(cell.get("content", "")) == "":
		return
	cell["mxp"] = int(cell.get("mxp", 0)) + amount
	cell["stars"] = Economy.stars_for(int(cell["mxp"]))
	floors[floor]["cells"][Pathing.key(col, row)] = cell


func promote_monster(floor: int, col: int, row: int) -> Dictionary:
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty():
		return _no("Nothing is built there.")
	var content := str(cell.get("content", ""))
	var design := Catalog.design(content)
	if str(design.get("kind", "")) != "monster":
		return _no("Only a monster group can be promoted.")
	if int(cell.get("stars", 0)) < 2:
		return _no("A group needs two stars before it can lead the boss room.")
	var stars := int(cell.get("stars", 0))
	var count := int(cell.get("count", 1))
	promoted = {
		"name": "%s Prime" % str(design.get("name", "Monster")),
		"design": content,
		"hp": Economy.scaled_stat(int(design.get("hp", 1)), stars) * count,
		"dmg": Economy.scaled_stat(int(design.get("dmg", 1)), stars),
		"stars": stars,
	}
	cell.erase("content")
	cell.erase("count")
	cell.erase("mxp")
	cell.erase("stars")
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	progress_today = true
	_sync_rng()
	return {"ok": true, "name": str(promoted.get("name", ""))}


func resolve_challenge(earned: int) -> int:
	if str(rival.get("kind", "")) != "challenge":
		return 0
	if bool(rival.get("resolved", false)):
		return 0
	rival["resolved"] = true
	if earned < int(rival.get("goal", 0)):
		return 0
	return int(rival.get("reward", 0))


func tick_rival() -> void:
	if not rival.is_empty():
		if str(rival.get("kind", "")) == "challenge":
			_arm_rival_gap()
			rival = {}
			return
		rival["days"] = int(rival.get("days", 1)) - 1
		if int(rival.get("days", 0)) <= 0:
			_arm_rival_gap()
			rival = {}
		return
	rival_gap -= 1
	if rival_gap <= 0:
		_spawn_rival()


func _apply_spoils(result: Dictionary) -> void:
	var gained: Dictionary = result.get("absorbed", {})
	for key in gained.keys():
		note_absorb(str(key), int(gained[key]))
	for entry in result.get("growth", []):
		var growth: Dictionary = entry
		grant_monster_xp(int(growth.get("floor", 0)), int(growth.get("col", 0)), int(growth.get("row", 0)), int(growth.get("xp", 0)))


func _make_forecast() -> Array:
	var stage := Economy.village_info(village_days)
	var draw := str(rival.get("kind", "")) == "draw" and int(rival.get("days", 0)) > 0
	return PartyFactory.forecast(reputation, danger, interest, rng, guild_grade, int(stage.get("slots", 0)), draw, int(stage.get("quality", 0)))


func _spawn_rival() -> void:
	var names: Array = Catalog.econ("rival_names")
	var name: String = names[rng.randi_range(0, names.size() - 1)]
	var kind := "draw" if rng.randi_range(0, 1) == 0 else "challenge"
	rival = {
		"name": name,
		"kind": kind,
		"days": int(Catalog.econ("rival_draw_days")),
		"goal": Economy.rival_goal(mana_per_day),
		"reward": int(Catalog.econ("rival_reward")),
		"resolved": false,
	}


func _arm_rival_gap() -> void:
	rival_gap = rng.randi_range(int(Catalog.econ("rival_min_gap")), int(Catalog.econ("rival_max_gap")))


func _add_floor_two() -> void:
	if floors.size() >= 2:
		return
	var cells: Dictionary = floors[0]["cells"]
	if cells.has("2,8"):
		cells["2,8"] = {"kind": "stairs"}
	cells.erase("2,9")
	floors.append({
		"cells": {
			"2,0": {"kind": "landing"},
			"2,8": {"kind": "boss"},
			"2,9": {"kind": "core"},
		}
	})


func _dungeon_has_content() -> bool:
	for floor in floors:
		for id in floor["cells"].keys():
			if str(floor["cells"][id].get("content", "")) != "":
				return true
	return false


func _clear_content(floor: int, col: int, row: int) -> Dictionary:
	var cell := Pathing.cell_of(floors, floor, col, row)
	var content := str(cell.get("content", ""))
	if content == "":
		return _no("The slot is already empty.")
	var back := Economy.refund(int(Catalog.design(content).get("placement_cost", 0)))
	mana += back
	cell.erase("content")
	cell.erase("count")
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	_sync_rng()
	return {"ok": true, "refund": back}


func _floor_one() -> Dictionary:
	return {
		"cells": {
			"2,0": {"kind": "entrance"},
			"2,8": {"kind": "boss"},
			"2,9": {"kind": "core"},
		}
	}


func _is_player_tile(kind: String) -> bool:
	return kind == "hallway" or kind == "room"


func _in_bounds(floor: int, col: int, row: int) -> bool:
	return floor >= 0 and floor < floors.size() and col >= 0 and row >= 0 and col < Pathing.COLS and row < Pathing.ROWS


func _sync_rng() -> void:
	rng_state = rng.state


func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
