extends RefCounted
class_name VisitSim


static func simulate(floors: Array, party_in: Dictionary, rng: RandomNumberGenerator, mods: Dictionary) -> Dictionary:
	var party: Dictionary = party_in.duplicate(true)
	var events: Array = []
	var growth: Array = []
	var mana := 0
	var xp := 0
	var rep := 0
	var danger := 0
	var kills := 0
	var core_hp := int(mods.get("core_hp", 90))
	var boss_tier := int(mods.get("boss_tier", 1))
	var siphon := int(mods.get("siphon", 0))
	var gentle := int(mods.get("gentle", 0))
	var explored := {}
	var cleared := {}
	var known_deadly := {}
	var pos := Pathing.entrance_cell(floors)
	var outcome := "fled"
	var flee_kind := "bored"
	var saw_boss := false
	var repelled := false
	var core_destroyed := false
	var steps := 0

	_emit(events, party, pos, "enter", 0.35, "%s enters the dungeon." % _who(party), 0)

	while steps < 42 and not core_destroyed:
		steps += 1
		if _living(party).is_empty():
			outcome = "dead"
			break
		if int(party["satisfaction"]) >= int(Catalog.econ("satisfaction_leave")) and not bool(party["raid"]):
			outcome = "happy"
			flee_kind = ""
			_emit(events, party, pos, "exit", 0.4, "%s leaves satisfied." % _who(party), 0)
			break
		if int(party["fear"]) > int(party["courage"]) and not bool(party["raid"]):
			outcome = "fled"
			flee_kind = "fear"
			var gained := _panic_cast(party, events, pos, siphon, rng)
			mana += gained
			var where := _place_name(floors, pos)
			_emit(events, party, pos, "exit", 0.45, "%s fled the %s, +%d mana." % [_who(party), where, gained], gained)
			break
		var goal := _choose_goal(floors, party, pos, explored, cleared, known_deadly, boss_tier)
		if goal.x < 0:
			outcome = "fled"
			flee_kind = "bored"
			_emit(events, party, pos, "exit", 0.4, "%s leaves. The dungeon wasn't worth it." % _who(party), 0)
			break
		var weight := _weight_fn(floors, known_deadly, cleared)
		var path: Array = Pathing.find_path(floors, pos, goal, weight)
		if path.is_empty():
			outcome = "fled"
			flee_kind = "bored"
			break
		var stop := false
		for index in range(1, path.size()):
			var step: Vector3i = path[index]
			pos = step
			explored[_id(pos)] = true
			_emit(events, party, pos, "move", 0.28, "", 0)
			var cell := Pathing.cell_of(floors, pos.x, pos.y, pos.z)
			var kind := str(cell.get("kind", ""))
			var content := str(cell.get("content", ""))
			if kind == "hallway" and content != "":
				_grant_visit_xp(party, int(Catalog.econ("visit_xp_trap")))
				var trap_result := _resolve_trap(floors, party, pos, content, rng, siphon, gentle, known_deadly)
				mana += int(trap_result["mana"])
				xp += int(trap_result["xp"])
				danger += int(trap_result["danger"])
				kills += int(trap_result["kills"])
				events.append_array(trap_result["events"])
				if _living(party).is_empty():
					outcome = "dead"
					stop = true
					break
				if int(party["fear"]) > int(party["courage"]) and not bool(party["raid"]):
					outcome = "fled"
					flee_kind = "fear"
					var gained2 := _panic_cast(party, events, pos, siphon, rng)
					mana += gained2
					_emit(events, party, pos, "exit", 0.45, "%s fled the %s, +%d mana." % [_who(party), _content_hall(content), gained2], gained2)
					stop = true
					break
			elif kind == "room" and content != "" and not cleared.has(_id(pos)):
				var fight := _resolve_fight(party, pos, content, int(cell.get("count", 1)), rng, siphon, gentle, false, int(cell.get("stars", 0)))
				mana += int(fight["mana"])
				xp += int(fight["xp"])
				danger += int(fight["danger"])
				kills += int(fight["kills"])
				events.append_array(fight["events"])
				if int(fight.get("growth_xp", 0)) > 0:
					growth.append({"floor": pos.x, "col": pos.y, "row": pos.z, "xp": int(fight["growth_xp"])})
				if bool(fight["win"]):
					_note_absorb(party, Economy.absorb_key(content))
					cleared[_id(pos)] = true
					var design := Catalog.design(content)
					party["satisfaction"] = int(party["satisfaction"]) + int(design.get("sat", 10)) + int(design.get("loot", 6))
					_grant_visit_xp(party, int(Catalog.econ("visit_xp_clear")))
					_emit(events, party, pos, "loot", 0.35, "The party cleared the %s room." % design.get("name", "monster"), 0)
				if _living(party).is_empty():
					outcome = "dead"
					stop = true
					break
				if bool(fight["fled"]):
					outcome = "fled"
					flee_kind = "fear"
					_emit(events, party, pos, "exit", 0.4, "%s retreats from the %s room." % [_who(party), Catalog.design(content).get("name", "monster")], 0)
					stop = true
					break
			elif kind == "boss":
				saw_boss = true
				var promoted: Dictionary = mods.get("promoted", {})
				var stats := Economy.boss_stats(boss_tier, promoted)
				var base := Catalog.design(str(stats["id"]))
				var bonus_hp := int(stats["hp"]) - int(base.get("hp", 0))
				var bonus_dmg := int(stats["dmg"]) - int(base.get("dmg", 0))
				var boss := _resolve_fight(party, pos, str(stats["id"]), 1, rng, siphon, gentle, true, 0, bonus_hp, bonus_dmg, str(stats["title"]))
				mana += int(boss["mana"])
				xp += int(boss["xp"])
				danger += int(boss["danger"])
				kills += int(boss["kills"])
				events.append_array(boss["events"])
				_grant_visit_xp(party, int(Catalog.econ("visit_xp_boss")))
				if bool(boss["win"]) and not _living(party).is_empty():
					var assault := _assault_core(party, pos, core_hp, rng, siphon, gentle)
					mana += int(assault["mana"])
					xp += int(assault["xp"])
					danger += int(assault["danger"])
					kills += int(assault["kills"])
					core_hp = int(assault["core_hp"])
					events.append_array(assault["events"])
					if core_hp <= 0:
						core_destroyed = true
						outcome = "dead"
						_emit(events, party, pos, "exit", 0.5, "The core is destroyed.", 0)
					elif _living(party).is_empty():
						outcome = "dead"
					else:
						outcome = "happy"
						rep += int(Catalog.econ("boss_win_rep"))
						_emit(events, party, pos, "exit", 0.45, "%s strikes the core and withdraws." % _who(party), 0)
				else:
					repelled = true
					xp += int(Catalog.econ("boss_repel_xp"))
					rep += int(Catalog.econ("boss_repel_rep"))
					if _living(party).is_empty():
						outcome = "dead"
					else:
						outcome = "fled"
						flee_kind = "fear"
						_emit(events, party, pos, "exit", 0.5, "%s repels %s, +%d core XP." % [str(stats["title"]), _who(party), int(Catalog.econ("boss_repel_xp"))], 0)
				stop = true
				break
		if stop:
			break

	if outcome == "happy":
		rep += int(Catalog.econ("happy_rep"))
	elif outcome == "fled":
		if flee_kind == "fear":
			rep += int(Catalog.econ("flee_fear_rep"))
			danger += int(Catalog.econ("flee_fear_danger"))
		else:
			rep += int(Catalog.econ("flee_bored_rep"))
	xp += Economy.xp_from_mana(mana)
	var veteran := str(party.get("band", "")) == "veteran" or bool(party.get("raid", false))
	var absorbed: Dictionary = party.get("_absorbed", {}).duplicate()
	party.erase("_absorbed")
	_sync_mood(party)
	return {
		"events": events,
		"outcome": outcome,
		"mana": mana,
		"xp": xp,
		"rep": rep,
		"danger": danger,
		"kills": kills,
		"core_hp": core_hp,
		"core_destroyed": core_destroyed,
		"happy": outcome == "happy",
		"veteran_survived": veteran and core_hp > 0 and not core_destroyed,
		"label": str(party.get("label", "A party")),
		"band": str(party.get("band", "novice")),
		"raid": bool(party.get("raid", false)),
		"repelled": repelled,
		"saw_boss": saw_boss,
		"visit_xp": int(party.get("visit_xp", 0)),
		"sheet": Economy.party_sheet(party),
		"absorbed": absorbed,
		"growth": growth,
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
		if _wants_boss(party, boss_tier):
			score = 120 if bool(party["raid"]) else 42
		else:
			return -1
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


static func _wants_boss(party: Dictionary, boss_tier: int) -> bool:
	if bool(party.get("raid", false)):
		return true
	var hp := 0
	var hp_max := 0
	for member in _living(party):
		hp += int(member["hp"])
		hp_max += int(member["hp_max"])
	if hp_max <= 0:
		return false
	var ratio := float(hp) / float(hp_max)
	var power := int(party["courage"]) + int(ratio * float(Catalog.econ("hp_courage_bonus")))
	var need := int(Catalog.econ("boss_courage_need")) + (boss_tier - 1) * int(Catalog.econ("boss_courage_need_tier"))
	return power >= need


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


static func _resolve_trap(floors: Array, party: Dictionary, pos: Vector3i, content: String, rng: RandomNumberGenerator, siphon: int, gentle: int, known_deadly: Dictionary) -> Dictionary:
	var events: Array = []
	var mana := 0
	var xp := 0
	var danger := 0
	var kills := 0
	var design := Catalog.design(content)
	var rogue: Dictionary = _first(party, "rogue")
	if not rogue.is_empty() and not bool(design.get("glyph", false)) and rng.randi_range(1, 100) <= 55:
		party["satisfaction"] = int(party["satisfaction"]) + 4
		_emit(events, party, pos, "trap", 0.4, "%s the rogue disarmed a %s." % [rogue["name"], design.get("name", "trap")], 0)
		return {"events": events, "mana": 0, "xp": 0, "danger": 0, "kills": 0}
	if bool(design.get("glyph", false)):
		for member in _living(party):
			var forced := str(member["cls"]) != "warrior" or rng.randi_range(1, 100) <= 25
			if not forced or (int(member["mp"]) <= 0 and str(member["cls"]) != "mage"):
				continue
			var leak := Economy.glyph_leak(str(member["band"]), siphon)
			member["mp"] = maxi(0, int(member["mp"]) - 8)
			mana += leak
			_emit(events, party, pos, "cast", 0.32, "%s the %s is pulled into a glyph, +%d mana." % [member["name"], member["cls"], leak], leak)
		party["fear"] = int(party["fear"]) + int(design.get("fear", 3))
		party["satisfaction"] = int(party["satisfaction"]) + 4
		return {"events": events, "mana": mana, "xp": 0, "danger": 0, "kills": 0}
	if bool(design.get("lethal", false)):
		known_deadly[_id(pos)] = true
		var target: Dictionary = _random_living(party, rng)
		if not target.is_empty():
			target["hp"] = int(target["hp"]) - int(design.get("damage", 10))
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
				_emit(events, party, pos, "trap", 0.4, "%s the %s is caught by the %s." % [target["name"], target["cls"], design.get("name", "trap")], 0)
	else:
		party["fear"] = int(party["fear"]) + int(design.get("fear", 6))
		party["satisfaction"] = int(party["satisfaction"]) + 4
		_emit(events, party, pos, "trap", 0.45, "A %s slows %s." % [design.get("name", "Net"), _who(party)], 0)
	return {"events": events, "mana": mana, "xp": xp, "danger": danger, "kills": kills}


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
		var stubborn := 0 if boss else 10
		var break_chance := 65 if boss else 40
		if not bool(party["raid"]) and int(party["fear"]) > int(party["courage"]) + stubborn and rng.randi_range(1, 100) <= break_chance:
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
				target["hp"] = int(target["hp"]) - int(mon["dmg"])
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


static func _panic_cast(party: Dictionary, events: Array, pos: Vector3i, siphon: int, rng: RandomNumberGenerator) -> int:
	var mage: Dictionary = _first(party, "mage")
	if mage.is_empty() or int(mage["hp"]) <= 0:
		return 0
	var leak := _try_cast(mage, rng, siphon, true)
	if leak > 0:
		_emit(events, party, pos, "cast", 0.25, "%s the mage panics, +%d mana." % [mage["name"], leak], leak)
	return leak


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


static func _first(party: Dictionary, cls: String) -> Dictionary:
	for member in party["members"]:
		var person: Dictionary = member
		if str(person["cls"]) == cls and int(person["hp"]) > 0:
			return person
	return {}


static func _who(party: Dictionary) -> String:
	return str(party.get("label", "A party"))


static func _place_name(floors: Array, pos: Vector3i) -> String:
	var cell := Pathing.cell_of(floors, pos.x, pos.y, pos.z)
	var content := str(cell.get("content", ""))
	if content != "":
		return "%s hall" % Catalog.design(content).get("name", "hall")
	return "hall"


static func _content_hall(content: String) -> String:
	return "%s hall" % Catalog.design(content).get("name", "trap")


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


static func _emit(events: Array, party: Dictionary, pos: Vector3i, type: String, pause: float, text: String, mana: int, core_hp: int = -1) -> void:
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
	events.append(event)
