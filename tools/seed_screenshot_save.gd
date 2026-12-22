extends SceneTree

# Seeds a photogenic save for README screenshots: a built dungeon with rooms,
# traps, monsters, a short visit history, and HUD meters at legible values.
# Writes the live save (user://save.json), so launch the game normally after.

func _init() -> void:
	Catalog.load_all()
	var state := GameState.new()
	state.new_run(7)
	state.mana = 1000
	for extra in ["net", "glyph", "skeleton", "goblin", "golem"]:
		state.owned[extra] = true
	var plan := [
		[4, 1, "hallway", "spike"], [4, 2, "room", "slime"], [4, 3, "hallway", "net"],
		[3, 3, "hallway", ""], [2, 3, "room", "goblin"], [1, 3, "hallway", "glyph"],
		[1, 2, "room", "skeleton"], [5, 2, "hallway", ""], [6, 2, "room", "golem"],
		[7, 2, "room", ""], [6, 3, "hallway", ""], [4, 4, "room", ""],
		[4, 5, "hallway", ""], [4, 6, "hallway", ""], [5, 6, "room", ""],
	]
	for step in plan:
		var r: Dictionary = state.place_tile(0, int(step[0]), int(step[1]), str(step[2]))
		if not bool(r.get("ok", true)):
			print("SEED WARN place ", step, " -> ", r)
	state.complete_construction()
	for step in plan:
		if str(step[3]) != "":
			var r2: Dictionary = state.set_content(0, int(step[0]), int(step[1]), str(step[3]))
			if not bool(r2.get("ok", true)):
				print("SEED WARN content ", step, " -> ", r2)
	# let a few parties walk in so the log has life
	for i in 200:
		state.advance(1.0)
	# pose the meters for the screenshot
	state.interest = clampi(state.interest, 55, 80)
	state.danger = clampi(state.danger, 20, 45)
	state.core_xp = maxi(state.core_xp, 96)
	state.mana = maxi(state.mana, 180)
	var ok := SaveCodec.write_state(state)
	print("SEED saved=", ok, " clock=", state.clock, " mana=", state.mana,
		" interest=", state.interest, " danger=", state.danger,
		" xp=", state.core_xp, " log=", state.event_log.size())
	quit(0 if ok else 1)
