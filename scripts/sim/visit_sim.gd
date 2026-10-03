extends RefCounted
class_name VisitSim


static func simulate(floors: Array, party_in: Dictionary, rng: RandomNumberGenerator, mods: Dictionary) -> Dictionary:
	var visit := begin_visit(floors, party_in, mods)
	var guard := 0
	while not bool(visit.get("done", false)) and guard < 80:
		guard += 1
		step_visit(floors, visit, rng)
	return _pack_visit(visit)


static func begin_visit(floors: Array, party_in: Dictionary, mods: Dictionary) -> Dictionary:
	var party: Dictionary = party_in.duplicate(true)
	var pos := Pathing.entrance_cell(floors)
	var events: Array = []
	_emit(events, party, pos, "enter", 0.35, _arrival_line(party), 0)
	return {
		"party": party,
		"pos": pos,
		"path": [],
		"path_i": 0,
		"done": false,
		"outcome": "fled",
		"flee_kind": "bored",
		"events": events,
		"growth": [],
		"mana": 0,
		"xp": 0,
		"rep": 0,
		"danger": 0,
		"kills": 0,
		"dodges": 0,
		"disarms": 0,
		"core_hp": int(mods.get("core_hp", 90)),
		"saw_boss": false,
		"repelled": false,
		"core_destroyed": false,
		"steps": 0,
		"mods": mods.duplicate(true),
		"explored": {},
		"cleared": {},
		"known_deadly": {},
		"wait": float(Catalog.econ("party_step")),
		"drops": [],
		"traps": 0,
		"chest_claimed": false,
		"_dropped": {},
	}


static func step_visit(floors: Array, visit: Dictionary, rng: RandomNumberGenerator) -> void:
	if bool(visit.get("done", false)):
		return
	var party: Dictionary = visit["party"]
	var pos: Vector3i = visit["pos"]
	var events: Array = visit["events"]
	var mods: Dictionary = visit["mods"]
	var siphon := int(mods.get("siphon", 0))
	var gentle := int(mods.get("gentle", 0))
	var boss_tier := int(mods.get("boss_tier", 1))
	if int(visit["steps"]) >= 42 or bool(visit["core_destroyed"]):
		_close_visit(visit)
		return
	if _living(party).is_empty():
		visit["outcome"] = "dead"
		visit["flee_kind"] = ""
		_close_visit(visit)
		return
	if int(party["satisfaction"]) >= int(Catalog.econ("satisfaction_leave")) and not bool(party["raid"]):
		visit["outcome"] = "happy"
		visit["flee_kind"] = ""
		_emit(events, party, pos, "exit", 0.4, "%s leaves satisfied." % _who(party), 0)
		_close_visit(visit)
		return
	var path: Array = visit["path"]
	var path_i := int(visit["path_i"])
	if path.is_empty() or path_i >= path.size():
		var explored: Dictionary = visit["explored"]
		var cleared: Dictionary = visit["cleared"]
		var known_deadly: Dictionary = visit["known_deadly"]
		var goal := _choose_goal(floors, party, pos, explored, cleared, known_deadly, boss_tier)
		if goal.x < 0:
			visit["outcome"] = "fled"
			visit["flee_kind"] = "bored"
			_emit(events, party, pos, "exit", 0.4, "%s leaves. The dungeon wasn't worth it." % _who(party), 0)
			_close_visit(visit)
			return
		path = Pathing.find_path(floors, pos, goal, _weight_fn(floors, known_deadly, cleared))
		visit["path"] = path
		visit["path_i"] = 1
		if path.size() < 2:
			visit["outcome"] = "fled"
			visit["flee_kind"] = "bored"
			_close_visit(visit)
			return
		path_i = 1
	var step: Vector3i = path[path_i]
	var node := Pathing.anchor_of(floors, step.x, step.y, step.z)
	if node != pos:
		var verdict := judge_tile(party, floors, node, visit["known_deadly"], visit["cleared"], boss_tier, mods.get("promoted", {}), float(mods.get("clock", 0.0)))
		if bool(verdict.get("threat", false)):
			var win := int(verdict.get("win", 0))
			if bool(verdict.get("press", false)):
				_emit(events, party, pos, "delve", 0.2, "%s presses on (win est %d%%)." % [_who(party), win], 0)
			else:
				visit["outcome"] = "fled"
				visit["flee_kind"] = "judged"
				_emit(events, party, pos, "delve", 0.35, "%s retreats (win est %d%%)." % [_who(party), win], 0)
				_close_visit(visit)
				return
	visit["path_i"] = path_i + 1
	visit["pos"] = node
	visit["steps"] = int(visit["steps"]) + 1
	pos = node
	var explored_now: Dictionary = visit["explored"]
	explored_now[_id(pos)] = true
	_emit(events, party, pos, "move", 0.28, "", 0, -1, "", false, "%s enters the %s." % [_who(party), _tile_label(floors, pos)])
	var cell := Pathing.cell_of(floors, pos.x, pos.y, pos.z)
	var kind := str(cell.get("kind", ""))
	var content := Economy.live_content(cell)
	var cleared_now: Dictionary = visit["cleared"]
	visit["fighting"] = false
	visit["wait"] = float(Catalog.econ("party_step"))
	if kind == "hallway" and content != "":
		_grant_visit_xp(party, int(Catalog.econ("visit_xp_trap")))
		var trap_result := _resolve_trap(floors, party, pos, content, rng, siphon, gentle, visit["known_deadly"], float(mods.get("clock", 0.0)))
		visit["mana"] = int(visit["mana"]) + int(trap_result["mana"])
		visit["xp"] = int(visit["xp"]) + int(trap_result["xp"])
		visit["danger"] = int(visit["danger"]) + int(trap_result["danger"])
		visit["kills"] = int(visit["kills"]) + int(trap_result["kills"])
		visit["dodges"] = int(visit["dodges"]) + int(trap_result["dodges"])
		visit["disarms"] = int(visit["disarms"]) + int(trap_result["disarms"])
		visit["traps"] = int(visit["traps"]) + int(trap_result.get("triggered", 0))
		events.append_array(trap_result["events"])
		_collect_drops(visit, party, pos, events)
		if _living(party).is_empty():
			visit["outcome"] = "dead"
			visit["flee_kind"] = ""
			_close_visit(visit)
	elif kind == "room" and content != "" and not cleared_now.has(_id(pos)):
		visit["fighting"] = true
		visit["wait"] = 1.1
		var fight := _resolve_fight(party, pos, content, int(cell.get("count", 1)), rng, siphon, gentle, false, int(cell.get("stars", 0)), int(cell.get("bonus_hp", 0)), int(cell.get("bonus_dmg", 0)))
		visit["mana"] = int(visit["mana"]) + int(fight["mana"])
		visit["xp"] = int(visit["xp"]) + int(fight["xp"])
		visit["danger"] = int(visit["danger"]) + int(fight["danger"])
		visit["kills"] = int(visit["kills"]) + int(fight["kills"])
		events.append_array(fight["events"])
		if int(fight.get("growth_xp", 0)) > 0:
			var growth: Array = visit["growth"]
			growth.append({"floor": pos.x, "col": pos.y, "row": pos.z, "xp": int(fight["growth_xp"])})
		_collect_drops(visit, party, pos, events)
		if bool(fight["win"]):
			_note_absorb(party, Economy.absorb_key(content))
			cleared_now[_id(pos)] = true
			var design := Catalog.design(content)
			party["satisfaction"] = int(party["satisfaction"]) + int(design.get("sat", 10)) + int(design.get("loot", 6))
			_grant_visit_xp(party, int(Catalog.econ("visit_xp_clear")))
			_emit(events, party, pos, "loot", 0.35, "The party cleared the %s room." % design.get("name", "monster"), 0)
		if _living(party).is_empty():
			visit["outcome"] = "dead"
			visit["flee_kind"] = ""
			_close_visit(visit)
		elif bool(fight["fled"]):
			visit["outcome"] = "fled"
			visit["flee_kind"] = "fear"
			_emit(events, party, pos, "exit", 0.4, "%s retreats from the %s room." % [_who(party), Catalog.design(content).get("name", "monster")], 0)
			_close_visit(visit)
	elif kind == "boss":
		visit["fighting"] = true
		visit["wait"] = 1.2
		visit["saw_boss"] = true
		var promoted: Dictionary = mods.get("promoted", {})
		var stats := Economy.boss_stats(boss_tier, promoted)
		var base := Catalog.design(str(stats["id"]))
		var bonus_hp := int(stats["hp"]) - int(base.get("hp", 0))
		var bonus_dmg := int(stats["dmg"]) - int(base.get("dmg", 0))
		var boss := _resolve_fight(party, pos, str(stats["id"]), 1, rng, siphon, gentle, true, 0, bonus_hp, bonus_dmg, str(stats["title"]))
		visit["mana"] = int(visit["mana"]) + int(boss["mana"])
		visit["xp"] = int(visit["xp"]) + int(boss["xp"])
		visit["danger"] = int(visit["danger"]) + int(boss["danger"])
		visit["kills"] = int(visit["kills"]) + int(boss["kills"])
		events.append_array(boss["events"])
		_collect_drops(visit, party, pos, events)
		_grant_visit_xp(party, int(Catalog.econ("visit_xp_boss")))
		if bool(boss["win"]) and not _living(party).is_empty():
			visit["chest_claimed"] = true
			var assault := _assault_core(party, pos, int(visit["core_hp"]), rng, siphon, gentle)
			visit["mana"] = int(visit["mana"]) + int(assault["mana"])
			visit["xp"] = int(visit["xp"]) + int(assault["xp"])
			visit["danger"] = int(visit["danger"]) + int(assault["danger"])
			visit["kills"] = int(visit["kills"]) + int(assault["kills"])
			visit["core_hp"] = int(assault["core_hp"])
			events.append_array(assault["events"])
			_collect_drops(visit, party, pos, events)
			if int(visit["core_hp"]) <= 0 and bool(party.get("raid", false)):
				visit["core_destroyed"] = true
				visit["outcome"] = "dead"
				visit["flee_kind"] = ""
				_emit(events, party, pos, "exit", 0.5, "The core is destroyed.", 0)
			elif int(visit["core_hp"]) <= 0:
				visit["core_hp"] = 1
				visit["outcome"] = "happy"
				visit["flee_kind"] = ""
				visit["rep"] = int(visit["rep"]) + int(Catalog.econ("boss_win_rep"))
				_emit(events, party, pos, "exit", 0.45, "%s strikes the core and withdraws." % _who(party), 0)
			elif _living(party).is_empty():
				visit["outcome"] = "dead"
				visit["flee_kind"] = ""
			else:
				visit["outcome"] = "happy"
				visit["flee_kind"] = ""
				visit["rep"] = int(visit["rep"]) + int(Catalog.econ("boss_win_rep"))
				_emit(events, party, pos, "exit", 0.45, "%s strikes the core and withdraws." % _who(party), 0)
		else:
			visit["repelled"] = true
			visit["xp"] = int(visit["xp"]) + int(Catalog.econ("boss_repel_xp"))
			visit["rep"] = int(visit["rep"]) + int(Catalog.econ("boss_repel_rep"))
			if _living(party).is_empty():
				visit["outcome"] = "dead"
				visit["flee_kind"] = ""
			else:
				visit["outcome"] = "fled"
				visit["flee_kind"] = "fear"
				_emit(events, party, pos, "exit", 0.5, "%s repels %s, +%d core XP." % [str(stats["title"]), _who(party), int(Catalog.econ("boss_repel_xp"))], 0)
		_close_visit(visit)


static func _close_visit(visit: Dictionary) -> void:
	if bool(visit.get("done", false)):
		return
	var party: Dictionary = visit["party"]
	var outcome := str(visit.get("outcome", "fled"))
	var flee_kind := str(visit.get("flee_kind", "bored"))
	var rep := int(visit.get("rep", 0))
	var danger := int(visit.get("danger", 0))
	var xp := int(visit.get("xp", 0))
	var mana := int(visit.get("mana", 0))
	if outcome == "happy":
		rep += int(Catalog.econ("happy_rep"))
	elif outcome == "fled":
		if flee_kind == "fear":
			rep += int(Catalog.econ("flee_fear_rep"))
			danger += int(Catalog.econ("flee_fear_danger"))
		else:
			# A judged retreat, like leaving bored, costs reputation and adds no Danger.
			rep += int(Catalog.econ("flee_bored_rep"))
	xp += Economy.xp_from_mana(mana)
	visit["rep"] = rep
	visit["danger"] = danger
	visit["xp"] = xp
	var absorbed: Dictionary = party.get("_absorbed", {}).duplicate()
	party.erase("_absorbed")
	_sync_mood(party)
	visit["absorbed"] = absorbed
	visit["done"] = true
	visit["wait"] = 0.0


static func _pack_visit(visit: Dictionary) -> Dictionary:
	var party: Dictionary = visit["party"]
	var core_hp := int(visit.get("core_hp", 0))
	var veteran := str(party.get("band", "")) == "veteran" or bool(party.get("raid", false))
	return {
		"events": visit.get("events", []),
		"outcome": str(visit.get("outcome", "fled")),
		"mana": int(visit.get("mana", 0)),
		"xp": int(visit.get("xp", 0)),
		"rep": int(visit.get("rep", 0)),
		"danger": int(visit.get("danger", 0)),
		"kills": int(visit.get("kills", 0)),
		"dodges": int(visit.get("dodges", 0)),
		"disarms": int(visit.get("disarms", 0)),
		"core_hp": core_hp,
		"core_destroyed": bool(visit.get("core_destroyed", false)),
		"happy": str(visit.get("outcome", "")) == "happy",
		"veteran_survived": veteran and core_hp > 0 and not bool(visit.get("core_destroyed", false)),
		"label": str(party.get("label", "A party")),
		"band": str(party.get("band", "novice")),
		"raid": bool(party.get("raid", false)),
		"repelled": bool(visit.get("repelled", false)),
		"saw_boss": bool(visit.get("saw_boss", false)),
		"visit_xp": int(party.get("visit_xp", 0)),
		"sheet": Economy.party_sheet(party),
		"absorbed": visit.get("absorbed", {}),
		"growth": visit.get("growth", []),
		"drops": visit.get("drops", []),
		"traps": int(visit.get("traps", 0)),
		"chest_claimed": bool(visit.get("chest_claimed", false)),
		"heads": int(party.get("members", []).size()),
	}


static func _choose_goal(floors: Array, party: Dictionary, pos: Vector3i, explored: Dictionary, cleared: Dictionary, known_deadly: Dictionary, boss_tier: int) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var best_score := 0
	var seen := {}
	var queue: Array = [pos]
	seen[_id(pos)] = true
	while not queue.is_empty():
		var current: Vector3i = queue.pop_front()
		for nxt in Pathing.neighbors(floors, current.x, current.y, current.z):
			var step: Vector3i = nxt
			if seen.has(_id(step)):
				continue
			seen[_id(step)] = true
			queue.append(step)
			var score := _score(floors, party, pos, step, explored, cleared, known_deadly, boss_tier)
			if score > best_score:
				best_score = score
				best = step
	return best


static func _score(floors: Array, party: Dictionary, origin: Vector3i, cell: Vector3i, explored: Dictionary, cleared: Dictionary, known_deadly: Dictionary, boss_tier: int) -> int:
	var tile := Pathing.cell_of(floors, cell.x, cell.y, cell.z)
	var kind := str(tile.get("kind", ""))
	var content := str(tile.get("content", ""))
	var ident := _id(cell)
	var score := 0
	if kind == "boss":
		score = 160 if bool(party["raid"]) else 110
	elif kind == "room":
		if content != "" and not cleared.has(ident):
			score = 34
		elif not explored.has(ident):
			score = 8
		else:
			score = 1
	elif not explored.has(ident):
		score = 7
	else:
		score = 1
	if known_deadly.has(ident):
		score -= 28
	score -= (absi(cell.y - origin.y) + absi(cell.z - origin.z) + absi(cell.x - origin.x)) * 2
	return score


static func judge_tile(party: Dictionary, floors: Array, pos: Vector3i, known_deadly: Dictionary, cleared: Dictionary, boss_tier: int, promoted: Dictionary, clock: float) -> Dictionary:
	var living := _living(party)
	if living.is_empty():
		return {"win": 0, "press": false, "threat": false}
	var power := 0.0
	var hp_sum := 0
	var hp_max_sum := 0
	var weakest := 999999
	var caution := 0
	for member in living:
		var person: Dictionary = member
		var hp := int(person.get("hp", 0))
		var hp_max := maxi(1, int(person.get("hp_max", hp)))
		var ratio := clampf(float(hp) / float(hp_max), 0.0, 1.0)
		var swing := float(int(person.get("dmg", 1))) * (0.65 + 0.35 * ratio)
		if str(person.get("cls", "")) == "mage":
			var mp := int(person.get("mp", 0))
			var mp_max := maxi(1, int(person.get("mp_max", mp)))
			if mp < 4:
				caution = maxi(caution, 12)
				swing *= 0.8
			elif mp * 2 < mp_max:
				caution = maxi(caution, 6)
		if str(person.get("cls", "")) == "warrior":
			swing *= 1.08
		power += swing
		hp_sum += hp
		hp_max_sum += hp_max
		weakest = mini(weakest, hp)
	var cell := Pathing.cell_of(floors, pos.x, pos.y, pos.z)
	var kind := str(cell.get("kind", ""))
	var content := Economy.live_content(cell)
	var ident := _id(pos)
	var threat := 0.0
	var blow := 0
	var is_threat := false
	if kind == "boss":
		is_threat = true
		var stats := Economy.boss_stats(boss_tier, promoted)
		var boss_hp := int(stats.get("hp", 1))
		var boss_dmg := int(stats.get("dmg", 1))
		threat = float(boss_hp) / 9.0 + float(boss_dmg) * 1.45
		blow = boss_dmg
	elif kind == "room" and content != "" and not cleared.has(ident):
		is_threat = true
		var design := Catalog.design(content)
		var stars := int(cell.get("stars", 0))
		var each_hp := int(design.get("hp", 10))
		var each_dmg := int(design.get("dmg", 4))
		if stars > 0:
			each_hp = Economy.scaled_stat(each_hp, stars)
			each_dmg = Economy.scaled_stat(each_dmg, stars)
		each_hp += int(cell.get("bonus_hp", 0))
		each_dmg += int(cell.get("bonus_dmg", 0))
		var count := maxi(1, int(cell.get("count", 1)))
		var attacks := maxi(1, int(design.get("attacks", 1)))
		threat = float(each_hp) * float(count) / 5.5 + float(each_dmg) * float(attacks) * float(count) * 1.05
		blow = each_dmg * attacks
	elif kind == "hallway" and content != "":
		var design := Catalog.design(content)
		var disarmed := float(cell.get("disarmed_until", 0.0)) > clock
		if not disarmed and bool(design.get("lethal", false)):
			is_threat = true
			var damage := int(design.get("damage", 10))
			threat = float(damage) * 0.22
			if known_deadly.has(ident):
				threat *= 1.25
			var avoid := int(Economy.party_aura(party).get("trap_avoid", 0))
			if avoid > 0:
				threat *= float(100 - mini(80, avoid)) / 100.0
			blow = damage
		elif not disarmed and (bool(design.get("glyph", false)) or bool(design.get("slow", false))):
			is_threat = true
			threat = 3.0
	var win := 92
	if is_threat:
		var denom := power + threat
		win = 50 if denom <= 0.0 else int(round(100.0 * power / denom))
		win -= caution
	win = clampi(win, 4, 96)
	var low_pct := int(Catalog.econ("delve_low_hp_pct"))
	var low := hp_max_sum > 0 and hp_sum * 100 < hp_max_sum * low_pct
	var dying := is_threat and blow > 0 and weakest <= blow
	var press := true
	if is_threat and not bool(party.get("raid", false)):
		press = win >= int(Catalog.econ("delve_press_pct"))
		if low and dying:
			press = false
	return {"win": win, "press": press, "threat": is_threat}


static func _collapsing(party: Dictionary, blow: int) -> bool:
	var living := _living(party)
	if living.is_empty() or blow <= 0:
		return false
	var hp_sum := 0
	var hp_max_sum := 0
	var weakest := 999999
	for member in living:
		var person: Dictionary = member
		var hp := int(person.get("hp", 0))
		hp_sum += hp
		hp_max_sum += maxi(1, int(person.get("hp_max", hp)))
		weakest = mini(weakest, hp)
	var low_pct := int(Catalog.econ("delve_low_hp_pct"))
	var low := hp_max_sum > 0 and hp_sum * 100 < hp_max_sum * low_pct
	return low and weakest <= blow


static func _weight_fn(floors: Array, known_deadly: Dictionary, cleared: Dictionary) -> Callable:
	return func(cell: Vector3i) -> int:
		var cost := 10
		var ident := _id(cell)
		if known_deadly.has(ident):
			cost += 50
		var tile := Pathing.cell_of(floors, cell.x, cell.y, cell.z)
		if str(tile.get("kind", "")) == "room" and str(tile.get("content", "")) != "" and not cleared.has(ident):
			cost = maxi(1, cost - 4)
		return cost


static func _resolve_trap(floors: Array, party: Dictionary, pos: Vector3i, content: String, rng: RandomNumberGenerator, siphon: int, gentle: int, known_deadly: Dictionary, clock: float = 0.0) -> Dictionary:
	var events: Array = []
	var mana := 0
	var xp := 0
	var danger := 0
	var kills := 0
	var dodges := 0
	var disarms := 0
	var design := Catalog.design(content)
	var cell := Pathing.cell_of(floors, pos.x, pos.y, pos.z)
	var aura := Economy.party_aura(party)
	var avoid := int(aura.get("trap_avoid", 0))
	var disarm := int(aura.get("trap_disarm", 0))
	if float(cell.get("disarmed_until", 0.0)) > clock:
		party["satisfaction"] = int(party["satisfaction"]) + 2
		disarms += 1
		_emit(events, party, pos, "trap", 0.4, "The disarmed %s clicks, harmless." % design.get("name", "trap"), 0, -1, "Disarmed")
		return {"events": events, "mana": 0, "xp": 0, "danger": 0, "kills": 0, "dodges": 0, "disarms": disarms, "triggered": 0}
	if disarm > 0 and rng.randi_range(1, 100) <= disarm:
		cell["disarmed_until"] = clock + float(Catalog.econ("disarm_seconds"))
		party["satisfaction"] = int(party["satisfaction"]) + 4
		disarms += 1
		_emit(events, party, pos, "trap", 0.45, "A rogue's aura disarms the %s. It clicks, harmless." % design.get("name", "trap"), 0, -1, "Disarmed")
		return {"events": events, "mana": 0, "xp": 0, "danger": 0, "kills": 0, "dodges": 0, "disarms": disarms, "triggered": 0}
	var triggered := 0
	if bool(design.get("glyph", false)):
		var pulled := false
		for member in _living(party):
			if avoid > 0 and rng.randi_range(1, 100) <= avoid:
				dodges += 1
				_emit(events, party, pos, "trap", 0.3, "%s the %s slips the glyph." % [member["name"], member["cls"]], 0, -1, "Dodged")
				continue
			var forced := str(member["cls"]) != "warrior" or rng.randi_range(1, 100) <= 25
			if not forced or (int(member["mp"]) <= 0 and str(member["cls"]) != "mage"):
				continue
			var leak := Economy.glyph_leak(str(member["band"]), siphon)
			member["mp"] = maxi(0, int(member["mp"]) - 8)
			mana += leak
			pulled = true
			_emit(events, party, pos, "cast", 0.32, "%s the %s is pulled into a glyph, +%d mana." % [member["name"], member["cls"], leak], leak)
		if pulled:
			party["fear"] = int(party["fear"]) + int(design.get("fear", 3))
		party["satisfaction"] = int(party["satisfaction"]) + 4
		return {"events": events, "mana": mana, "xp": 0, "danger": 0, "kills": 0, "dodges": dodges, "disarms": 0, "triggered": 1 if pulled else 0}
	if bool(design.get("lethal", false)):
		var target: Dictionary = _random_living(party, rng)
		if not target.is_empty() and avoid > 0 and rng.randi_range(1, 100) <= avoid:
			dodges += 1
			party["satisfaction"] = int(party["satisfaction"]) + 2
			_emit(events, party, pos, "trap", 0.4, "%s the %s dodges the %s." % [target["name"], target["cls"], design.get("name", "trap")], 0, -1, "Dodged")
		elif not target.is_empty():
			known_deadly[_id(pos)] = true
			triggered = 1
			var blow := int(design.get("damage", 10))
			target["hp"] = int(target["hp"]) - blow
			party["fear"] = int(party["fear"]) + int(design.get("fear", 10))
			if int(target["hp"]) <= 0:
				var burst := _kill(party, target, gentle)
				mana += int(burst["mana"])
				xp += int(burst["xp"])
				danger += int(burst["danger"])
				kills += 1
				_note_absorb(party, str(burst.get("cls", "")))
				_emit(events, party, pos, "trap", 0.5, "The %s hall cuts down %s the %s, +%d mana." % [design.get("name", "Spike"), target["name"], target["cls"], int(burst["mana"])], int(burst["mana"]))
			else:
				party["satisfaction"] = int(party["satisfaction"]) + 2
				_emit(events, party, pos, "trap", 0.4, "%s the %s is caught by the %s for %d." % [target["name"], target["cls"], design.get("name", "trap"), blow], 0)
	else:
		if avoid > 0 and rng.randi_range(1, 100) <= avoid:
			dodges += 1
			party["satisfaction"] = int(party["satisfaction"]) + 2
			_emit(events, party, pos, "trap", 0.4, "%s dodges the %s." % [_who(party), design.get("name", "trap")], 0, -1, "Dodged")
		else:
			triggered = 1
			party["fear"] = int(party["fear"]) + int(design.get("fear", 6))
			party["satisfaction"] = int(party["satisfaction"]) + 4
			_emit(events, party, pos, "trap", 0.45, "A %s slows %s." % [design.get("name", "Net"), _who(party)], 0)
	return {"events": events, "mana": mana, "xp": xp, "danger": danger, "kills": kills, "dodges": dodges, "disarms": disarms, "triggered": triggered}


static func _resolve_fight(party: Dictionary, pos: Vector3i, design_id: String, count: int, rng: RandomNumberGenerator, siphon: int, gentle: int, boss: bool, stars: int = 0, bonus_hp: int = 0, bonus_dmg: int = 0, title_override: String = "") -> Dictionary:
	var events: Array = []
	var design := Catalog.design(design_id)
	var mana := 0
	var xp := 0
	var danger := 0
	var kills := 0
	var hp_each := int(design.get("hp", 10))
	var dmg_each := int(design.get("dmg", 4))
	if stars > 0:
		hp_each = Economy.scaled_stat(hp_each, stars)
		dmg_each = Economy.scaled_stat(dmg_each, stars)
	hp_each += bonus_hp
	dmg_each += bonus_dmg
	var monsters: Array = []
	for _i in maxi(1, count):
		monsters.append({"hp": hp_each, "dmg": dmg_each, "attacks": int(design.get("attacks", 1))})
	var title := title_override if title_override != "" else ("Warden" if boss else str(design.get("name", "monsters")))
	_emit(events, party, pos, "fight", 0.2, "%s faces the %s." % [_who(party), title], 0)
	var fled := false
	var guard := 0
	while guard < 18 and not _living(party).is_empty() and _monsters_alive(monsters):
		guard += 1
		var swing := dmg_each * maxi(1, int(design.get("attacks", 1)))
		if not bool(party["raid"]) and _collapsing(party, swing):
			fled = true
			break
		for member in _living(party):
			var leak := _try_cast(member, rng, siphon, false)
			var dealt := int(member["dmg"])
			if leak > 0:
				mana += leak
				dealt += 4
				_emit(events, party, pos, "cast", 0.22, "%s the %s casts, +%d mana." % [member["name"], member["cls"], leak], leak)
			_hurt_monster(monsters, dealt)
			_emit(events, party, pos, "fight", 0.08, "%s the %s hits the %s for %d." % [member["name"], member["cls"], title, dealt], 0)
			if not _monsters_alive(monsters):
				break
		if not _monsters_alive(monsters) or _living(party).is_empty():
			break
		for mon in monsters:
			if int(mon["hp"]) <= 0:
				continue
			for _a in int(mon["attacks"]):
				var target: Dictionary = _random_living(party, rng)
				if target.is_empty():
					break
				var blow := int(mon["dmg"])
				target["hp"] = int(target["hp"]) - blow
				_emit(events, party, pos, "fight", 0.08, "The %s hits %s the %s for %d." % [title, target["name"], target["cls"], blow], 0)
				party["fear"] = int(party["fear"]) + int(design.get("fear", 4))
				if int(target["hp"]) <= 0:
					var burst := _kill(party, target, gentle)
					mana += int(burst["mana"])
					xp += int(burst["xp"])
					danger += int(burst["danger"])
					kills += 1
					_note_absorb(party, str(burst.get("cls", "")))
					_emit(events, party, pos, "log", 0.3, "The %s cuts down %s the %s, +%d mana." % [title, target["name"], target["cls"], int(burst["mana"])], int(burst["mana"]))
	var win := _monsters_alive(monsters) == false and not _living(party).is_empty() and not fled
	if win:
		_emit(events, party, pos, "fight", 0.35, "%s defeats the %s." % [_who(party), title], 0)
	var growth_xp := 0
	if not boss and not win and _monsters_alive(monsters):
		growth_xp = int(Catalog.econ("evo_xp_survive"))
	return {"events": events, "mana": mana, "xp": xp, "danger": danger, "kills": kills, "win": win, "fled": fled, "growth_xp": growth_xp}


static func _assault_core(party: Dictionary, pos: Vector3i, core_hp: int, rng: RandomNumberGenerator, siphon: int, gentle: int) -> Dictionary:
	var events: Array = []
	var mana := 0
	var xp := 0
	var danger := 0
	var kills := 0
	var rounds := int(Catalog.econ("core_assault_rounds"))
	var damages: Dictionary = Catalog.econ("assault_damage")
	_emit(events, party, pos, "core", 0.4, "%s breaks through and strikes the core." % _who(party), 0)
	for _r in rounds:
		if _living(party).is_empty():
			break
		if not bool(party["raid"]) and int(party["fear"]) > int(party["courage"]):
			break
		for member in _living(party):
			var leak := _try_cast(member, rng, siphon, false)
			if leak > 0:
				mana += leak
				_emit(events, party, pos, "cast", 0.2, "%s the %s casts at the core, +%d mana." % [member["name"], member["cls"], leak], leak)
			core_hp -= int(damages.get(str(member["cls"]), 4))
			if core_hp <= 0:
				break
		if core_hp <= 0:
			break
		var target: Dictionary = _random_living(party, rng)
		if target.is_empty():
			break
		target["hp"] = int(target["hp"]) - 6
		party["fear"] = int(party["fear"]) + 6
		if int(target["hp"]) <= 0:
			var burst := _kill(party, target, gentle)
			mana += int(burst["mana"])
			xp += int(burst["xp"])
			danger += int(burst["danger"])
			kills += 1
			_note_absorb(party, str(burst.get("cls", "")))
	core_hp = maxi(0, core_hp)
	_emit(events, party, pos, "core", 0.35, "Core HP %d." % core_hp, 0, core_hp)
	return {"events": events, "mana": mana, "xp": xp, "danger": danger, "kills": kills, "core_hp": core_hp}


static func _try_cast(member: Dictionary, rng: RandomNumberGenerator, siphon: int, forced: bool) -> int:
	if int(member["hp"]) <= 0:
		return 0
	var classes: Dictionary = Catalog.adventurers["classes"]
	var chance := int(classes[str(member["cls"])]["cast"])
	if not forced and rng.randi_range(1, 100) > chance:
		return 0
	if int(member["mp"]) < 4 and not forced:
		return 0
	member["mp"] = maxi(0, int(member["mp"]) - 6)
	return Economy.spell_leak(str(member["band"]), siphon)


static func _note_absorb(party: Dictionary, key: String) -> void:
	if key == "":
		return
	var bag: Dictionary = party.get("_absorbed", {})
	bag[key] = int(bag.get(key, 0)) + 1
	party["_absorbed"] = bag


static func _kill(party: Dictionary, member: Dictionary, gentle: int) -> Dictionary:
	member["hp"] = 0
	party["fear"] = int(party["fear"]) + 18
	var wiped := _living(party).is_empty()
	return {
		"mana": int(Catalog.econ("death_mana")),
		"xp": int(Catalog.econ("death_xp")),
		"danger": Economy.kill_danger(gentle, wiped),
		"cls": str(member.get("cls", "")),
	}


static func _hurt_monster(monsters: Array, amount: int) -> void:
	for mon in monsters:
		if int(mon["hp"]) > 0:
			mon["hp"] = int(mon["hp"]) - amount
			return


static func _monsters_alive(monsters: Array) -> bool:
	for mon in monsters:
		if int(mon["hp"]) > 0:
			return true
	return false


static func _living(party: Dictionary) -> Array:
	var alive: Array = []
	for member in party["members"]:
		if int(member["hp"]) > 0:
			alive.append(member)
	return alive


static func _random_living(party: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var alive := _living(party)
	if alive.is_empty():
		return {}
	return alive[rng.randi_range(0, alive.size() - 1)]


static func _who(party: Dictionary) -> String:
	return str(party.get("label", "A party"))


static func _id(cell: Vector3i) -> String:
	return "%d:%d,%d" % [cell.x, cell.y, cell.z]


static func _tokens(party: Dictionary) -> Array:
	var tokens: Array = []
	for member in party["members"]:
		if int(member["hp"]) <= 0:
			continue
		tokens.append({
			"cls": str(member["cls"]),
			"hp": float(member["hp"]) / float(maxi(1, int(member["hp_max"]))),
		})
	return tokens


static func _grant_visit_xp(party: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	party["visit_xp"] = int(party.get("visit_xp", 0)) + amount
	var living := _living(party)
	if living.is_empty():
		return
	var share := int(amount / living.size())
	var remainder := amount - share * living.size()
	for i in living.size():
		var member: Dictionary = living[i]
		var add := share
		if i == 0:
			add += remainder
		member["visit_xp"] = int(member.get("visit_xp", 0)) + add


static func _sync_mood(party: Dictionary) -> void:
	for member in party["members"]:
		var person: Dictionary = member
		person["satisfaction"] = int(party.get("satisfaction", 0))
		person["fear"] = int(party.get("fear", 0))


static func _collect_drops(visit: Dictionary, party: Dictionary, pos: Vector3i, events: Array) -> void:
	var seen: Dictionary = visit.get("_dropped", {})
	var drops: Array = visit.get("drops", [])
	for member in party.get("members", []):
		var person: Dictionary = member
		if int(person.get("hp", 0)) > 0:
			continue
		var key := "%s|%s" % [str(person.get("name", "")), str(person.get("cls", ""))]
		if seen.has(key):
			continue
		seen[key] = true
		var item := Gear.drop_for(str(person.get("cls", "")), str(person.get("band", "novice")))
		if item.is_empty():
			continue
		drops.append(item)
		_emit(events, party, pos, "loot", 0.45, "%s drops %s." % [str(person.get("name", "Someone")), str(item.get("name", "gear"))], 0, -1, str(item.get("name", "Loot")), true)
	visit["_dropped"] = seen
	visit["drops"] = drops


static func _arrival_line(party: Dictionary) -> String:
	var names: PackedStringArray = PackedStringArray()
	for member in party.get("members", []):
		var person: Dictionary = member
		names.append("%s the %s" % [str(person.get("name", "Someone")), str(person.get("cls", "adventurer"))])
	var who := ", ".join(names)
	if bool(party.get("raid", false)):
		return "A raid party arrives: %s." % who
	return "A %s party arrives: %s." % [str(party.get("band", "novice")), who]


static func _tile_label(floors: Array, pos: Vector3i) -> String:
	var cell := Pathing.cell_of(floors, pos.x, pos.y, pos.z)
	var kind := str(cell.get("kind", "tile"))
	if kind == "boss":
		return "Boss Room"
	if kind == "entrance":
		return "entrance"
	if kind == "core":
		return "core"
	var design_id := str(cell.get("design", ""))
	var name := kind
	if design_id != "":
		name = str(Catalog.design(design_id).get("name", kind))
	var content := str(cell.get("content", ""))
	if content != "":
		return "%s (%s)" % [name, str(Catalog.design(content).get("name", content))]
	return name


static func _emit(events: Array, party: Dictionary, pos: Vector3i, type: String, pause: float, text: String, mana: int, core_hp: int = -1, banner: String = "", sparkle: bool = false, note: String = "") -> void:
	_sync_mood(party)
	var event := {
		"type": type,
		"floor": pos.x,
		"col": pos.y,
		"row": pos.z,
		"pause": pause,
		"text": text,
		"mana": mana,
		"tokens": _tokens(party),
		"sheet": Economy.party_sheet(party),
	}
	if core_hp >= 0:
		event["core_hp"] = core_hp
	if banner != "":
		event["banner"] = banner
	if sparkle:
		event["sparkle"] = true
	if note != "":
		event["note"] = note
	events.append(event)
