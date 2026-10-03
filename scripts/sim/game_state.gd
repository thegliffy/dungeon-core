extends RefCounted
class_name GameState

const LOG_CAP := 200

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
var clock: float = 0.0
var speed: float = 1.0
var paused: bool = false
var next_party_at: float = 42.0
var next_tick_at: float = 60.0
var visitors_this_tick: int = 0
var mana_this_tick: int = 0
var xp_this_tick: int = 0
var rep_this_tick: int = 0
var danger_this_tick: int = 0
var kills_this_tick: int = 0
var dodges_this_tick: int = 0
var disarms_this_tick: int = 0
var happy_this_tick: int = 0
var fled_this_tick: int = 0
var dead_this_tick: int = 0
var parties_since_recap: int = 0
var ticks_since_recap: int = 0
var raid_this_tick: bool = false
var tick_parties: Array = []
var active: Array = []
var last_event: String = ""
var save_notice: String = ""
var event_log: Array = []
var pending_fx: Array = []
var tutorial_step: int = 0
var sfx_volume: int = 70
var music_volume: int = 35
var muted: bool = false
var banner_text: String = ""
var banner_life: float = 0.0
var banner_at: Vector3i = Vector3i(-1, -1, -1)
var recap_text: String = ""
var recap_life: float = 0.0
var mote_line: String = ""
var mote_tip_at: float = 25.0
var challenge_earned: int = 0
var parties_seen: int = 0
var parties_killed: int = 0
var parties_escaped: int = 0
var bosses_cleared: int = 0
var boss_attempts: int = 0
var kills_by_class: Dictionary = {}
var traps_triggered: int = 0
var traps_dodged: int = 0
var traps_disarmed: int = 0
var rooms_built: int = 0
var big_rooms_built: int = 0
var chests_given: int = 0
var best_party_mana: int = 0
var treasury: Array = []
var chest_items: Array = []
var chest_gold: int = 0
var chest_renown: int = 0
var drops_this_tick: int = 0
var chest_note: String = ""
var sparkle_life: float = 0.0
var loot_popup: Dictionary = {}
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
	phase = "live"
	fail_reason = ""
	v0_complete = false
	pending_rank = ""
	pending_offers = []
	spent_today = 0
	night = {}
	clock = 0.0
	speed = 1.0
	paused = false
	visitors_this_tick = 0
	mana_this_tick = 0
	xp_this_tick = 0
	rep_this_tick = 0
	danger_this_tick = 0
	kills_this_tick = 0
	dodges_this_tick = 0
	disarms_this_tick = 0
	happy_this_tick = 0
	fled_this_tick = 0
	dead_this_tick = 0
	parties_since_recap = 0
	ticks_since_recap = 0
	raid_this_tick = false
	tick_parties = []
	active = []
	last_event = ""
	save_notice = ""
	event_log = []
	pending_fx = []
	tutorial_step = 0
	banner_text = ""
	banner_life = 0.0
	banner_at = Vector3i(-1, -1, -1)
	recap_text = ""
	recap_life = 0.0
	mote_line = ""
	challenge_earned = 0
	parties_seen = 0
	parties_killed = 0
	parties_escaped = 0
	bosses_cleared = 0
	boss_attempts = 0
	kills_by_class = {}
	traps_triggered = 0
	traps_dodged = 0
	traps_disarmed = 0
	rooms_built = 0
	big_rooms_built = 0
	chests_given = 0
	best_party_mana = 0
	treasury = []
	chest_items = []
	chest_gold = 0
	chest_renown = 0
	drops_this_tick = 0
	chest_note = ""
	sparkle_life = 0.0
	loot_popup = {}
	rng.seed = run_seed
	rng_state = rng.state
	guild_grade = Economy.grade_for_score(Economy.guild_score(danger, interest))
	forecast = _make_forecast()
	next_party_at = Economy.party_interval(interest, village_days, false)
	next_tick_at = float(Catalog.econ("tick_seconds"))
	mote_tip_at = float(Catalog.econ("mote_tip_seconds"))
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
	var span := maxi(1, int(design.get("span", 1)))
	if span >= 2:
		var problem := Pathing.footprint_problem(floors, floor, col, row, span)
		if problem != "":
			return _no(problem)
	else:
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
	var seconds := Economy.build_seconds(design)
	var kind := str(design.get("tile", "hallway"))
	if span >= 2:
		_write_block(floor, col, row, span, kind, design_id, seconds, {})
		big_rooms_built += 1
	else:
		floors[floor]["cells"][Pathing.key(col, row)] = {
			"kind": kind,
			"design": design_id,
			"build": seconds,
			"build_total": seconds,
		}
		if kind == "room":
			rooms_built += 1
	log_line("build", "Started %s. Cost %d. %ds to build." % [str(design.get("name", design_id)), cost, int(seconds)])
	_sync_rng()
	return {"ok": true}


func can_place_tile(floor: int, col: int, row: int, design_id: String) -> bool:
	var design := Catalog.design(design_id)
	if design.is_empty() or not owned.has(design_id):
		return false
	var span := maxi(1, int(design.get("span", 1)))
	if span >= 2:
		if Pathing.footprint_problem(floors, floor, col, row, span) != "":
			return false
	else:
		if not _in_bounds(floor, col, row):
			return false
		if not Pathing.cell_of(floors, floor, col, row).is_empty():
			return false
		if not Pathing.adjacent_to_network(floors, floor, col, row):
			return false
	return mana >= int(design.get("placement_cost", 0))


func set_content(floor: int, col: int, row: int, design_id: String) -> Dictionary:
	var node := Pathing.anchor_of(floors, floor, col, row)
	floor = node.x
	col = node.y
	row = node.z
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
		var room_design := Catalog.design(str(cell.get("design", "room")))
		count += int(room_design.get("group_extra", 0))
		cell["bonus_hp"] = int(room_design.get("bonus_hp", 0))
		cell["bonus_dmg"] = int(room_design.get("bonus_dmg", 0))
	cell["content"] = design_id
	cell["count"] = count
	var seconds := maxf(float(cell.get("build", 0.0)), Economy.build_seconds(design))
	cell["build"] = seconds
	cell["build_total"] = seconds
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	log_line("build", "Started %s. Cost %d. %ds to build." % [str(design.get("name", design_id)), cost, int(seconds)])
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
	var seconds := Economy.build_seconds(Catalog.design(nxt))
	cell["build"] = seconds
	cell["build_total"] = seconds
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	progress_today = true
	log_line("build", "Upgrading to %s. Cost %d." % [str(Catalog.design(nxt).get("name", nxt)), cost])
	_sync_rng()
	return {"ok": true, "cost": cost}


func move_tile(floor: int, col: int, row: int, dest_col: int, dest_row: int) -> Dictionary:
	var node := Pathing.anchor_of(floors, floor, col, row)
	floor = node.x
	col = node.y
	row = node.z
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty() or not _is_player_tile(str(cell.get("kind", ""))):
		return _no("That tile cannot be moved.")
	var span := maxi(1, int(cell.get("span", 1)))
	if span >= 2:
		var problem := Pathing.footprint_problem(floors, floor, dest_col, dest_row, span, Vector3i(floor, col, row))
		if problem != "":
			return _no(problem)
	else:
		if not _in_bounds(floor, dest_col, dest_row):
			return _no("That cell is outside the floor.")
		if not Pathing.cell_of(floors, floor, dest_col, dest_row).is_empty():
			return _no("The destination is occupied.")
		if not Pathing.adjacent_to_network(floors, floor, dest_col, dest_row, Vector3i(floor, col, row)):
			return _no("The destination must stay on the network.")
	var tile_id := str(cell.get("design", "hallway" if str(cell.get("kind", "")) == "hallway" else "room"))
	var cost := Economy.move_cost(int(Catalog.design(tile_id).get("placement_cost", 0)))
	if mana < cost:
		return _no("Not enough mana.")
	mana -= cost
	spent_today += cost
	var extras := {}
	for key in ["content", "count", "stars", "mxp", "bonus_hp", "bonus_dmg", "disarmed_until"]:
		if cell.has(key):
			extras[key] = cell[key]
	var left := float(cell.get("build", 0.0))
	var total := float(cell.get("build_total", 0.0))
	_erase_block(floor, col, row, span)
	if span >= 2:
		_write_block(floor, dest_col, dest_row, span, str(cell.get("kind", "room")), tile_id, 0.0, extras)
		if left > 0.0:
			var moved := Pathing.cell_of(floors, floor, dest_col, dest_row)
			moved["build"] = left
			moved["build_total"] = total
	else:
		if left > 0.0:
			cell["build"] = left
			cell["build_total"] = total
		floors[floor]["cells"][Pathing.key(dest_col, dest_row)] = cell
	_sync_rng()
	return {"ok": true, "cost": cost}


func removal_preview(floor: int, col: int, row: int) -> Dictionary:
	var node := Pathing.anchor_of(floors, floor, col, row)
	floor = node.x
	col = node.y
	row = node.z
	var cell := Pathing.cell_of(floors, floor, col, row)
	if cell.is_empty():
		return _no("Nothing is built there.")
	var kind := str(cell.get("kind", ""))
	if kind == "boss":
		return _no("The Boss Room cannot be removed.")
	if kind == "core":
		return _no("The core cannot be removed.")
	if not _is_player_tile(kind):
		return _no("That tile cannot be removed.")
	if _fight_busy(floor, col, row):
		return _no("Busy")
	var span := maxi(1, int(cell.get("span", 1)))
	var building := float(cell.get("build", 0.0)) > 0.0
	var warning := ""
	if _removal_breaks_path(floor, col, row, span):
		warning = "Parties can't reach the boss until the path is rebuilt."
	return {
		"ok": true,
		"refund": _removal_refund(cell),
		"building": building,
		"name": _removal_name(cell),
		"content": str(cell.get("content", "")),
		"content_name": _content_name(cell),
		"span": span,
		"warning": warning,
		"floor": floor,
		"col": col,
		"row": row,
	}


func remove_tile(floor: int, col: int, row: int) -> Dictionary:
	var preview := removal_preview(floor, col, row)
	if not bool(preview.get("ok", false)):
		return preview
	var back := int(preview.get("refund", 0))
	mana += back
	var verb := "Cancelled" if bool(preview.get("building", false)) else "Removed"
	var label := str(preview.get("name", "tile"))
	var extra := str(preview.get("content_name", ""))
	if extra != "":
		log_line("build", "%s %s and %s. Refund %d." % [verb, label, extra, back])
	else:
		log_line("build", "%s %s. Refund %d." % [verb, label, back])
	_erase_block(int(preview["floor"]), int(preview["col"]), int(preview["row"]), maxi(1, int(preview.get("span", 1))))
	_sync_rng()
	var result := {"ok": true, "refund": back}
	var warning := str(preview.get("warning", ""))
	if warning != "":
		result["warning"] = warning
	return result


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
	if phase != "build" and phase != "live":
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
	if phase != "build" and phase != "live":
		return _no("The halls are not quiet enough to rest.")
	if starvation_days <= 0:
		return _no("The dungeon is not going quiet.")
	starvation_days = 0
	var gift := int(Catalog.econ("daily_trickle"))
	if mana < gift:
		mana = gift
	_sync_rng()
	return {"ok": true, "reason": ""}


func end_day_without_visitors() -> Dictionary:
	if phase != "build" and phase != "live":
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
		var heads := int(result.get("heads", 1))
		mana_earned += Economy.party_income(int(result["mana"]), heads)
		xp_earned += Economy.party_income(int(result["xp"]), heads)
		rep_delta += int(result["rep"])
		danger_delta += int(result["danger"])
		if bool(result["happy"]):
			happy_exits += 1
		if bool(result["veteran_survived"]):
			veteran_survived = true
		kills += int(result["kills"])
		night_kills += int(result["kills"])
		_apply_spoils(result)
		_record_visit(result, int(result["mana"]))
		if str(result["outcome"]) == "fled":
			fled_count += 1
		events.append_array(result["events"])
		absorb_events(result["events"])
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
	var interest_before := interest
	var danger_before := danger
	var grade_before := guild_grade
	var stage_before := str(Economy.village_info(village_days).get("name", ""))
	var starve_before := starvation_days
	day += 1
	core_hp = core_hp_max
	var rival_pay := resolve_challenge(maxi(mana_this_tick, int(night.get("mana_earned", 0))))
	mana += rival_pay
	mana_this_tick += rival_pay
	_settle_interest()
	var bump := mini(int(Catalog.econ("disarm_interest_cap")), disarms_this_tick * int(Catalog.econ("disarm_interest")))
	if bump > 0:
		interest = Economy.clamp_meter(interest + bump)
	var upkeep := Economy.total_upkeep(floors, int(upgrades.get("lean_upkeep", 0)))
	if upkeep > 0:
		log_line("mana", "Upkeep takes %d mana." % upkeep)
	mana = maxi(0, mana - upkeep)
	var visitors := int(night.get("visitors", 0))
	if visitors == 0 and mana == 0:
		starvation_days += 1
	else:
		starvation_days = 0
	if starvation_days >= int(Catalog.econ("starvation_days")):
		log_line("reputation", "Starvation: the halls go dark.")
		phase = "fail"
		fail_reason = "starvation"
		_sync_rng()
		return {"ok": true, "phase": phase}
	if starvation_days > starve_before:
		var hungry := Economy.starvation_warning(starvation_days)
		if hungry != "":
			log_line("reputation", hungry)
	var trickle := int(Catalog.econ("daily_trickle"))
	mana += trickle
	if trickle > 0:
		log_line("mana", "Trickle +%d mana." % trickle)
	var stage := Economy.village_info(village_days)
	var village_pay := int(stage.get("dawn_mana", 0))
	mana += village_pay
	if village_pay > 0:
		log_line("mana", "%s sends +%d mana." % [str(stage.get("name", "The village")), village_pay])
	if interest >= int(Catalog.econ("village_interest")):
		village_days += 1
	danger = Economy.clamp_meter(danger - int(Catalog.econ("danger_decay")))
	var target := Economy.grade_for_score(Economy.guild_score(danger, interest))
	guild_grade = Economy.step_grade(guild_grade, target)
	if interest != interest_before:
		log_line("reputation", "Interest %d → %d." % [interest_before, interest])
	if danger != danger_before:
		log_line("reputation", "Danger %d → %d." % [danger_before, danger])
	if guild_grade != grade_before:
		log_line("reputation", "Guild grade %s → %s." % [Economy.grade_name(grade_before), Economy.grade_name(guild_grade)])
		var watch := Economy.grade_warning(guild_grade)
		if watch != "":
			log_line("reputation", watch)
	var stage_after := str(Economy.village_info(village_days).get("name", ""))
	if stage_after != stage_before:
		log_line("reputation", "Briar Rest becomes %s." % stage_after)
	tick_rival()
	spent_today = 0
	ticks_since_recap += 1
	_maybe_recap()
	visitors_this_tick = 0
	mana_this_tick = 0
	xp_this_tick = 0
	rep_this_tick = 0
	danger_this_tick = 0
	kills_this_tick = 0
	dodges_this_tick = 0
	disarms_this_tick = 0
	happy_this_tick = 0
	fled_this_tick = 0
	dead_this_tick = 0
	raid_this_tick = false
	tick_parties = []
	challenge_earned = 0
	night = {}
	return _offer_or_build()


func _offer_or_build() -> Dictionary:
	var ev := RankRules.evaluate(view())
	if bool(ev["ready"]):
		pending_rank = str(ev["next"])
		pending_offers = RankRules.offers_for(pending_rank, upgrades)
		phase = "rankup"
		log_line("reputation", "Rank %s is ready." % pending_rank)
		_push_fx({"type": "rank", "floor": 0, "col": Pathing.CORE_COL, "row": Pathing.CORE_ROW}, "Rank")
		_sync_rng()
		return {"ok": true, "phase": phase, "rank": pending_rank}
	phase = "live"
	forecast = _make_forecast()
	_sync_rng()
	return {"ok": true, "phase": phase}


func advance(dt: float) -> void:
	if dt < 0.0:
		dt = 0.0
	if banner_life > 0.0:
		banner_life = maxf(0.0, banner_life - dt)
	if sparkle_life > 0.0:
		sparkle_life = maxf(0.0, sparkle_life - dt)
	if recap_life > 0.0:
		recap_life = maxf(0.0, recap_life - dt)
	if phase != "live" or paused or dt <= 0.0:
		return
	clock += dt
	_tick_builds(dt)
	_step_parties(dt)
	var guard := 0
	while clock >= next_tick_at and phase == "live" and guard < 3:
		guard += 1
		next_tick_at += float(Catalog.econ("tick_seconds"))
		advance_tick()
	if phase != "live":
		return
	_maybe_spawn()
	if clock >= mote_tip_at and tips_enabled:
		mote_line = Economy.companion_tip(floors, rival)
		mote_tip_at = clock + float(Catalog.econ("mote_tip_seconds"))


func advance_tick() -> Dictionary:
	_pay_tick_bonus()
	night["visitors"] = visitors_this_tick
	night["mana_earned"] = mana_this_tick
	night["xp_earned"] = xp_this_tick
	night["danger_delta"] = danger_this_tick
	night["kills"] = kills_this_tick
	night["dodges"] = dodges_this_tick
	night["disarms"] = disarms_this_tick
	return _dawn()


func complete_construction() -> void:
	for floor_i in floors.size():
		var cells: Dictionary = floors[floor_i]["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			if float(cell.get("build", 0.0)) > 0.0:
				var bits: PackedStringArray = str(id).split(",")
				_finish_build(cell, floor_i, int(bits[0]), int(bits[1]) if bits.size() > 1 else 0)


func party_countdown() -> float:
	if not Pathing.gates_open(floors):
		return -1.0
	return maxf(0.0, next_party_at - clock)


func _pay_tick_bonus() -> void:
	var difficulty := Economy.dungeon_difficulty(floors, boss_tier, str(promoted.get("design", "")))
	var bonus := Economy.difficulty_bonus(difficulty)
	var pay_m := Economy.scale_income(int(bonus["mana"]), interest)
	var pay_x := Economy.scale_income(int(bonus["xp"]), interest)
	mana += pay_m
	core_xp += pay_x
	danger = Economy.clamp_meter(danger + int(bonus["danger"]))
	if pay_m > 0 or pay_x > 0:
		log_line("mana", "Difficulty pays %d mana and %d XP." % [pay_m, pay_x])
	mana_this_tick += pay_m
	xp_this_tick += pay_x
	danger_this_tick += int(bonus["danger"])


func _tick_builds(dt: float) -> void:
	for floor_i in floors.size():
		var cells: Dictionary = floors[floor_i]["cells"]
		for id in cells.keys():
			var cell: Dictionary = cells[id]
			var left := float(cell.get("build", 0.0))
			if left <= 0.0:
				continue
			left -= dt
			if left <= 0.0:
				var bits: PackedStringArray = str(id).split(",")
				_finish_build(cell, floor_i, int(bits[0]), int(bits[1]) if bits.size() > 1 else 0)
			else:
				cell["build"] = left


func _maybe_spawn() -> void:
	if clock < next_party_at:
		return
	if not Pathing.gates_open(floors):
		return
	if active.size() >= int(Catalog.econ("max_live_parties")):
		return
	var draw := str(rival.get("kind", "")) == "draw" and int(rival.get("days", 0)) > 0
	var stage := Economy.village_info(village_days)
	var band_name := Economy.grade_mix(guild_grade)
	var party: Dictionary
	if guild_grade == "march" and not raid_this_tick:
		party = PartyFactory.make_party(rng, "veteran", 4, true)
		raid_this_tick = true
		log_line("reputation", "Raid warning: a veteran party marches in.")
	else:
		var quality := int(stage.get("quality", 0))
		if chest_renown > 0:
			quality += 1
			chest_renown -= 1
		party = PartyFactory.make_arrival(rng, band_name, interest, int(stage.get("slots", 0)), quality, false)
	tick_parties.append(party.duplicate(true))
	var visit := VisitSim.begin_visit(floors, party, {
		"core_hp": core_hp,
		"boss_tier": boss_tier,
		"siphon": int(upgrades.get("spell_mana", 0)),
		"gentle": int(upgrades.get("gentle_kills", 0)),
		"promoted": promoted.duplicate(true),
		"clock": clock,
	})
	active.append(visit)
	visitors_this_tick += 1
	parties_since_recap += 1
	next_party_at = clock + Economy.party_interval(interest, village_days, draw)
	var entered: Array = visit["events"]
	absorb_events(entered)
	if not entered.is_empty():
		last_event = str(entered[entered.size() - 1].get("text", last_event))
	_maybe_recap()


func _step_parties(dt: float) -> void:
	var still: Array = []
	for item in active:
		var visit: Dictionary = item
		var mods: Dictionary = visit["mods"]
		mods["clock"] = clock
		mods["core_hp"] = core_hp
		visit["wait"] = float(visit.get("wait", 0.0)) - dt
		if float(visit["wait"]) > 0.0 and not bool(visit.get("done", false)):
			still.append(visit)
			continue
		var events: Array = visit["events"]
		var before := events.size()
		VisitSim.step_visit(floors, visit, rng)
		for index in range(before, events.size()):
			var ev: Dictionary = events[index]
			absorb_events([ev])
			var text := str(ev.get("text", ""))
			if text != "":
				last_event = text
			var banner := str(ev.get("banner", ""))
			if banner != "":
				banner_text = banner
				banner_life = 1.6
				banner_at = Vector3i(int(ev.get("floor", 0)), int(ev.get("col", 0)), int(ev.get("row", 0)))
				if bool(ev.get("sparkle", false)):
					sparkle_life = 1.6
		if bool(visit.get("done", false)):
			_apply_visit(visit)
		else:
			still.append(visit)
	active = still


func _apply_visit(visit: Dictionary) -> void:
	var packed := VisitSim._pack_visit(visit)
	var heads := int(packed.get("heads", 1))
	var pay_m := Economy.scale_income(Economy.party_income(int(packed["mana"]), heads), interest)
	var pay_x := Economy.scale_income(Economy.party_income(int(packed["xp"]), heads), interest)
	mana += pay_m
	core_xp += pay_x
	if pay_m != 0 or pay_x != 0:
		log_line("mana", "The core gains %d mana and %d XP from the party." % [pay_m, pay_x])
	mana_this_tick += pay_m
	xp_this_tick += pay_x
	challenge_earned += pay_m
	var rep_delta := int(packed["rep"])
	var danger_delta := int(packed["danger"])
	reputation = Economy.clamp_meter(reputation + rep_delta)
	danger = Economy.clamp_meter(danger + danger_delta)
	if rep_delta != 0:
		log_line("reputation", "Reputation %+d." % rep_delta)
	if danger_delta != 0:
		log_line("reputation", "Danger %+d from the party." % danger_delta)
	rep_this_tick += rep_delta
	danger_this_tick += danger_delta
	kills += int(packed["kills"])
	kills_this_tick += int(packed["kills"])
	dodges_this_tick += int(packed.get("dodges", 0))
	disarms_this_tick += int(packed.get("disarms", 0))
	var outcome := str(packed.get("outcome", ""))
	if bool(packed.get("happy", false)):
		happy_exits += 1
		happy_this_tick += 1
	elif outcome == "dead":
		dead_this_tick += 1
	else:
		fled_count += 1
		fled_this_tick += 1
	if bool(packed.get("veteran_survived", false)):
		veteran_survived = true
	core_hp = maxi(0, int(packed.get("core_hp", core_hp)))
	_apply_spoils(packed)
	_record_visit(packed, pay_m)
	if bool(packed.get("core_destroyed", false)) or core_hp <= 0:
		core_hp = 0
		fail_reason = "core"
		phase = "fail"
		active = []
	_maybe_recap()


func _maybe_recap() -> void:
	var party_cut := int(Catalog.econ("mote_recap_parties"))
	var tick_cut := int(Catalog.econ("mote_recap_ticks"))
	if parties_since_recap < party_cut and ticks_since_recap < tick_cut:
		return
	if tips_enabled:
		recap_text = Economy.companion_recap(mana_this_tick, xp_this_tick, happy_this_tick, fled_this_tick, dead_this_tick, kills_this_tick, danger_this_tick, danger, interest, guild_grade, dodges_this_tick, disarms_this_tick, drops_this_tick, chest_note)
		recap_life = float(Catalog.econ("mote_recap_seconds"))
		drops_this_tick = 0
		chest_note = ""
	parties_since_recap = 0
	ticks_since_recap = 0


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
	log_line("reputation", "Rank up to %s." % rank)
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
		"parties_seen": parties_seen,
		"parties_killed": parties_killed,
		"parties_escaped": parties_escaped,
		"bosses_cleared": bosses_cleared,
		"boss_attempts": boss_attempts,
		"kills_by_class": kills_by_class.duplicate(true),
		"traps_triggered": traps_triggered,
		"traps_dodged": traps_dodged,
		"traps_disarmed": traps_disarmed,
		"rooms_built": rooms_built,
		"big_rooms_built": big_rooms_built,
		"chests_given": chests_given,
		"best_party_mana": best_party_mana,
		"treasury": treasury.duplicate(true),
		"chest_items": chest_items.duplicate(true),
		"chest_gold": chest_gold,
		"chest_renown": chest_renown,
		"event_log": event_log.duplicate(true),
		"tutorial_step": tutorial_step,
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"muted": muted,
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
	floors = _widen_saved_floors(data.get("floors", [_floor_one()]).duplicate(true))
	seed_value = int(data.get("seed_value", 1))
	rng_state = int(str(data.get("rng_state", "0")))
	forecast = data.get("forecast", []).duplicate(true)
	phase = str(data.get("phase", "live"))
	if phase == "build" or phase == "summary" or phase == "visit":
		phase = "live"
	fail_reason = str(data.get("fail_reason", ""))
	v0_complete = bool(data.get("v0_complete", false))
	pending_rank = str(data.get("pending_rank", ""))
	pending_offers = data.get("pending_offers", []).duplicate()
	spent_today = int(data.get("spent_today", 0))
	night = data.get("night", {}).duplicate(true)
	parties_seen = int(data.get("parties_seen", 0))
	parties_killed = int(data.get("parties_killed", 0))
	parties_escaped = int(data.get("parties_escaped", 0))
	bosses_cleared = int(data.get("bosses_cleared", 0))
	boss_attempts = int(data.get("boss_attempts", 0))
	kills_by_class = data.get("kills_by_class", {}).duplicate(true)
	traps_triggered = int(data.get("traps_triggered", 0))
	traps_dodged = int(data.get("traps_dodged", 0))
	traps_disarmed = int(data.get("traps_disarmed", 0))
	rooms_built = int(data.get("rooms_built", 0))
	big_rooms_built = int(data.get("big_rooms_built", 0))
	chests_given = int(data.get("chests_given", 0))
	best_party_mana = int(data.get("best_party_mana", 0))
	treasury = data.get("treasury", []).duplicate(true)
	chest_items = data.get("chest_items", []).duplicate(true)
	chest_gold = int(data.get("chest_gold", 0))
	chest_renown = int(data.get("chest_renown", 0))
	event_log = []
	var saved_log: Array = data.get("event_log", [])
	for entry in saved_log:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = entry
		var line := str(row.get("text", ""))
		if line == "":
			continue
		event_log.append({"t": int(row.get("t", 0)), "kind": str(row.get("kind", "combat")), "text": line})
		if event_log.size() >= LOG_CAP:
			break
	tutorial_step = int(data.get("tutorial_step", 6))
	sfx_volume = clampi(int(data.get("sfx_volume", 70)), 0, 100)
	music_volume = clampi(int(data.get("music_volume", 35)), 0, 100)
	muted = bool(data.get("muted", false))
	rng.seed = seed_value
	rng.state = rng_state


func _settle_interest() -> void:
	var came: Array = tick_parties if not tick_parties.is_empty() else (forecast if int(night.get("visitors", 0)) > 0 else [])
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
	var before_stars := int(cell.get("stars", 0))
	cell["mxp"] = int(cell.get("mxp", 0)) + amount
	cell["stars"] = Economy.stars_for(int(cell["mxp"]))
	floors[floor]["cells"][Pathing.key(col, row)] = cell
	var group := str(Catalog.design(str(cell.get("content", ""))).get("name", "monster"))
	log_line("combat", "The %s group gains %d XP." % [group, amount])
	var after_stars := int(cell.get("stars", 0))
	if after_stars > before_stars:
		var word := "star" if after_stars == 1 else "stars"
		log_line("combat", "The %s group reaches %d %s." % [group, after_stars, word])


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
	var rival_name := str(rival.get("name", "A rival"))
	var goal := int(rival.get("goal", 0))
	if earned < goal:
		log_line("reputation", "%s's mark is missed. It costs nothing." % rival_name)
		return 0
	var reward := int(rival.get("reward", 0))
	log_line("mana", "%s pays %d mana." % [rival_name, reward])
	return reward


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
	if kind == "draw":
		log_line("reputation", "%s draws visitors for %d minutes." % [name, int(rival.get("days", 0))])
	else:
		log_line("reputation", "%s posts a mark: earn %d mana this minute." % [name, int(rival.get("goal", 0))])


func _arm_rival_gap() -> void:
	rival_gap = rng.randi_range(int(Catalog.econ("rival_min_gap")), int(Catalog.econ("rival_max_gap")))


func _add_floor_two() -> void:
	if floors.size() >= 2:
		return
	var cells: Dictionary = floors[0]["cells"]
	var drop: Array = []
	for id in cells.keys():
		var cell: Dictionary = cells[id]
		if str(cell.get("kind", "")) == "boss":
			cell["kind"] = "stairs"
			cells[id] = cell
		elif str(cell.get("kind", "")) == "core":
			drop.append(id)
	for id in drop:
		cells.erase(id)
	var below := {}
	below[Pathing.key(Pathing.ENTRANCE_COL, 0)] = {"kind": "landing"}
	_stamp_block(below, "boss", Pathing.BOSS_COL, Pathing.BOSS_ROW, Pathing.BLOCK)
	below[Pathing.key(Pathing.CORE_COL, Pathing.CORE_ROW)] = {"kind": "core"}
	floors.append({"cells": below})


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
	var cells := {}
	cells[Pathing.key(Pathing.ENTRANCE_COL, 0)] = {"kind": "entrance"}
	_stamp_block(cells, "boss", Pathing.BOSS_COL, Pathing.BOSS_ROW, Pathing.BLOCK)
	cells[Pathing.key(Pathing.CORE_COL, Pathing.CORE_ROW)] = {"kind": "core"}
	return {"cells": cells}


func _widen_saved_floors(saved: Array) -> Array:
	if saved.is_empty():
		return saved
	var first: Dictionary = saved[0]
	var cells: Dictionary = first.get("cells", {})
	var old_key := Pathing.key(Pathing.ENTRANCE_COL - Pathing.MAP_PAD, 0)
	var old_entrance: Dictionary = cells.get(old_key, {})
	if str(old_entrance.get("kind", "")) != "entrance":
		return saved
	var current: Dictionary = cells.get(Pathing.key(Pathing.ENTRANCE_COL, 0), {})
	if str(current.get("kind", "")) == "entrance":
		return saved
	var shifted: Array = []
	for floor in saved:
		var src: Dictionary = floor
		var src_cells: Dictionary = src.get("cells", {})
		var next_cells := {}
		for id in src_cells.keys():
			var bits: PackedStringArray = str(id).split(",")
			if bits.size() < 2:
				continue
			var col := int(bits[0]) + Pathing.MAP_PAD
			var row := int(bits[1])
			var cell: Dictionary = (src_cells[id] as Dictionary).duplicate(true)
			if cell.has("anchor_col"):
				cell["anchor_col"] = int(cell["anchor_col"]) + Pathing.MAP_PAD
			next_cells[Pathing.key(col, row)] = cell
		shifted.append({"cells": next_cells})
	return shifted


func _stamp_block(cells: Dictionary, kind: String, col: int, row: int, span: int) -> void:
	for dc in span:
		for dr in span:
			cells[Pathing.key(col + dc, row + dr)] = {
				"kind": kind,
				"span": span,
				"anchor_col": col,
				"anchor_row": row,
			}


func _write_block(floor: int, col: int, row: int, span: int, kind: String, design_id: String, seconds: float, extras: Dictionary) -> void:
	var cells: Dictionary = floors[floor]["cells"]
	for dc in span:
		for dr in span:
			var body := {
				"kind": kind,
				"span": span,
				"anchor_col": col,
				"anchor_row": row,
				"design": design_id,
			}
			if dc == 0 and dr == 0:
				if seconds > 0.0:
					body["build"] = seconds
					body["build_total"] = seconds
				for key in extras.keys():
					body[key] = extras[key]
			cells[Pathing.key(col + dc, row + dr)] = body


func _erase_block(floor: int, col: int, row: int, span: int) -> void:
	var cells: Dictionary = floors[floor]["cells"]
	for dc in span:
		for dr in span:
			cells.erase(Pathing.key(col + dc, row + dr))


func dungeon_lines() -> PackedStringArray:
	var ev := RankRules.evaluate(view())
	var lines: PackedStringArray = []
	var nxt := str(ev.get("next", ""))
	if nxt == "":
		lines.append("Rank %s · XP %d · v0 complete" % [rank, core_xp])
	else:
		lines.append("Rank %s · XP %d/%d to %s" % [rank, core_xp, int(ev.get("xp_need", 0)), nxt])
	lines.append("Mana %d · income %d / minute" % [mana, mana_per_day])
	lines.append("Danger %d" % danger)
	lines.append("Interest %d" % interest)
	lines.append("Guild grade %s" % Economy.grade_name(guild_grade))
	var stage := Economy.village_info(village_days)
	lines.append("%s · %s · population %d" % [str(Catalog.econ("village_name")), str(stage.get("name", "Camp")), int(stage.get("pop", 0))])
	lines.append("Parties %d · killed %d · escaped %d · bosses cleared %d" % [parties_seen, parties_killed, parties_escaped, bosses_cleared])
	lines.append("Kills by class · warrior %d · mage %d · rogue %d" % [int(kills_by_class.get("warrior", 0)), int(kills_by_class.get("mage", 0)), int(kills_by_class.get("rogue", 0))])
	lines.append("Traps triggered %d · dodged %d · disarmed %d" % [traps_triggered, traps_dodged, traps_disarmed])
	lines.append("Rooms built %d · big rooms built %d" % [rooms_built, big_rooms_built])
	lines.append("Treasury value %d" % Economy.treasury_value(treasury))
	lines.append("Chests given %d" % chests_given)
	lines.append("Best mana from one party %d" % best_party_mana)
	lines.append("Keep difficulty near the visitors. A rich Boss Chest lifts Interest. An empty chest drops it.")
	return lines


func absorb_item(index: int) -> Dictionary:
	if index < 0 or index >= treasury.size():
		return _no("That item is not in the Treasury.")
	var item: Dictionary = treasury[index]
	var gain := int(item.get("value", 0))
	treasury.remove_at(index)
	mana += gain
	_sync_rng()
	return {"ok": true, "mana": gain, "name": str(item.get("name", "Item"))}


func place_in_chest(index: int) -> Dictionary:
	if chest_items.size() >= int(Catalog.econ("chest_slots")):
		return _no("The Boss Chest is full.")
	if index < 0 or index >= treasury.size():
		return _no("That item is not in the Treasury.")
	chest_items.append(treasury[index])
	treasury.remove_at(index)
	_sync_rng()
	return {"ok": true}


func return_from_chest(index: int) -> Dictionary:
	if index < 0 or index >= chest_items.size():
		return _no("That slot is empty.")
	treasury.append(chest_items[index])
	chest_items.remove_at(index)
	_sync_rng()
	return {"ok": true}


func add_chest_gold() -> Dictionary:
	var step := int(Catalog.econ("chest_gold_step"))
	if mana < step:
		return _no("Not enough mana to set aside.")
	mana -= step
	chest_gold += step
	_sync_rng()
	return {"ok": true, "gold": chest_gold}


func take_chest_gold() -> Dictionary:
	var step := int(Catalog.econ("chest_gold_step"))
	var take := mini(step, chest_gold)
	if take <= 0:
		return _no("The chest has no gold.")
	chest_gold -= take
	mana += take
	_sync_rng()
	return {"ok": true, "gold": chest_gold}


func claim_chest() -> Dictionary:
	var value := chest_gold
	var names: PackedStringArray = []
	for entry in chest_items:
		var item: Dictionary = entry
		value += int(item.get("value", 0))
		names.append(str(item.get("name", "Item")))
	var empty := chest_items.is_empty() and chest_gold == 0
	var delta := Economy.chest_interest(value, empty)
	interest = Economy.clamp_meter(interest + delta)
	if value >= int(Catalog.econ("chest_rich_value")):
		chest_renown = maxi(chest_renown, int(Catalog.econ("chest_renown_parties")))
	var result := {
		"items": chest_items.duplicate(true),
		"gold": chest_gold,
		"value": value,
		"empty": empty,
		"interest_delta": delta,
		"names": names,
	}
	chest_items = []
	chest_gold = 0
	chests_given += 1
	bosses_cleared += 1
	var note := "Chest opened empty." if empty else "Chest %+d Interest." % delta
	chest_note = note if chest_note == "" else chest_note + " " + note
	loot_popup = result.duplicate(true)
	if empty:
		log_line("loot", "The chest opens empty.")
	else:
		var listed := ", ".join(names)
		var gold := int(result.get("gold", 0))
		if gold > 0:
			listed = listed + (", " if listed != "" else "") + "%d gold" % gold
		log_line("loot", "The chest opens: %s." % listed)
	if delta != 0:
		log_line("reputation", "Interest %+d from the chest." % delta)
	_push_fx({"type": "chest", "floor": 0, "col": Pathing.BOSS_COL, "row": Pathing.BOSS_ROW, "sparkle": true}, "Chest")
	_sync_rng()
	return result


func _record_visit(packed: Dictionary, mana_gained: int) -> void:
	parties_seen += 1
	if mana_gained > best_party_mana:
		best_party_mana = mana_gained
	var outcome := str(packed.get("outcome", ""))
	if outcome == "dead":
		parties_killed += 1
	elif outcome == "fled":
		parties_escaped += 1
	if bool(packed.get("saw_boss", false)):
		boss_attempts += 1
	traps_triggered += int(packed.get("traps", 0))
	traps_dodged += int(packed.get("dodges", 0))
	traps_disarmed += int(packed.get("disarms", 0))
	for entry in packed.get("drops", []):
		var item: Dictionary = entry
		treasury.append(item.duplicate(true))
		var cls := str(item.get("cls", ""))
		if cls != "":
			kills_by_class[cls] = int(kills_by_class.get(cls, 0)) + 1
		drops_this_tick += 1
	if bool(packed.get("chest_claimed", false)):
		claim_chest()


func log_line(kind: String, text: String) -> void:
	if text == "":
		return
	event_log.push_front({"t": int(clock), "kind": kind, "text": text})
	while event_log.size() > LOG_CAP:
		event_log.pop_back()


func absorb_events(events: Array) -> void:
	for item in events:
		var ev: Dictionary = item
		var line := str(ev.get("text", ""))
		if line == "":
			line = str(ev.get("note", ""))
		if line == "":
			continue
		log_line(_log_kind(str(ev.get("type", "combat"))), line)
		_push_fx(ev, line)


func _log_kind(type: String) -> String:
	match type:
		"cast":
			return "mana"
		"loot":
			return "loot"
		"enter", "exit", "delve":
			return "reputation"
		"build":
			return "build"
		_:
			return "combat"


static func log_stamp(seconds: int) -> String:
	var whole := maxi(0, seconds)
	return "%d:%02d" % [int(whole / 60.0), whole % 60]


static func log_color(kind: String) -> Color:
	match kind:
		"mana":
			return Color("7eb6ff")
		"build":
			return Color("b3a394")
		"loot":
			return Color("8ddea0")
		"reputation":
			return Color("f0c14a")
		_:
			return Color("e07070")


func _push_fx(ev: Dictionary, line: String) -> void:
	var kind := str(ev.get("type", ""))
	if kind == "move" or kind == "delve":
		return
	pending_fx.append({
		"type": kind,
		"floor": int(ev.get("floor", 0)),
		"col": int(ev.get("col", 0)),
		"row": int(ev.get("row", 0)),
		"text": line,
		"mana": int(ev.get("mana", 0)),
		"banner": str(ev.get("banner", "")),
		"sparkle": bool(ev.get("sparkle", false)),
	})
	while pending_fx.size() > 48:
		pending_fx.pop_front()


func _finish_build(cell: Dictionary, floor_i: int = -1, col: int = -1, row: int = -1) -> void:
	log_line("build", "%s finished." % _cell_build_name(cell))
	if floor_i >= 0:
		_push_fx({"type": "build", "floor": floor_i, "col": col, "row": row}, "done")
	cell.erase("build")
	cell.erase("build_total")


func _cell_build_name(cell: Dictionary) -> String:
	var content := str(cell.get("content", ""))
	if content != "":
		return str(Catalog.design(content).get("name", content))
	var tile_id := str(cell.get("design", ""))
	if tile_id != "":
		return str(Catalog.design(tile_id).get("name", tile_id))
	return "Tile"


func _is_player_tile(kind: String) -> bool:
	return kind == "hallway" or kind == "room"


func _fight_busy(floor: int, col: int, row: int) -> bool:
	var here := Vector3i(floor, col, row)
	for item in active:
		var visit: Dictionary = item
		if not bool(visit.get("fighting", false)) or bool(visit.get("done", false)):
			continue
		var pos: Vector3i = visit["pos"]
		if Pathing.anchor_of(floors, pos.x, pos.y, pos.z) == here:
			return true
	return false


func _removal_breaks_path(floor: int, col: int, row: int, span: int) -> bool:
	if not Pathing.gates_open(floors):
		return false
	var cells: Dictionary = floors[floor]["cells"]
	var saved := {}
	for dc in span:
		for dr in span:
			var id := Pathing.key(col + dc, row + dr)
			if cells.has(id):
				saved[id] = cells[id]
				cells.erase(id)
	var open := Pathing.gates_open(floors)
	for id in saved.keys():
		cells[id] = saved[id]
	return not open


func _removal_refund(cell: Dictionary) -> int:
	var tile_id := str(cell.get("design", "hallway" if str(cell.get("kind", "")) == "hallway" else "room"))
	var tile_cost := int(Catalog.design(tile_id).get("placement_cost", 0))
	var content := str(cell.get("content", ""))
	var content_cost := 0
	if content != "":
		content_cost = int(Catalog.design(content).get("placement_cost", 0))
	if float(cell.get("build", 0.0)) > 0.0:
		return tile_cost + content_cost
	var back := Economy.refund(tile_cost)
	if content != "":
		back += Economy.refund(content_cost)
	return back


func _removal_name(cell: Dictionary) -> String:
	var tile_id := str(cell.get("design", ""))
	if tile_id != "":
		return str(Catalog.design(tile_id).get("name", tile_id))
	return "Hallway" if str(cell.get("kind", "")) == "hallway" else "Room"


func _content_name(cell: Dictionary) -> String:
	var content := str(cell.get("content", ""))
	if content == "":
		return ""
	return str(Catalog.design(content).get("name", content))


func _in_bounds(floor: int, col: int, row: int) -> bool:
	return floor >= 0 and floor < floors.size() and col >= 0 and row >= 0 and col < Pathing.COLS and row < Pathing.ROWS


func _sync_rng() -> void:
	rng_state = rng.state


func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
