extends Node

var state: GameState


func _ready() -> void:
	Catalog.load_all()
	var fresh := _flag("--fresh") or _flag("--touch-check") or _flag("--screenshots") or _flag("--selftest")
	if fresh:
		state = GameState.new()
		state.new_run(_seed())
	else:
		var loaded := SaveCodec.read_state()
		var status := str(loaded.get("status", ""))
		if status == "ok":
			state = loaded["state"] as GameState
			if bool(loaded.get("migrated", false)):
				save()
		elif status == "missing":
			state = GameState.new()
			state.new_run(_seed())
			save()
		elif status == "backup":
			state = GameState.new()
			state.new_run(_seed())
			var notice := str(loaded.get("notice", SaveCodec.BACKUP_NOTICE))
			state.save_notice = notice
			state.log_line("reputation", notice)
			save()
		else:
			state = GameState.new()
			state.new_run(_seed())
			state.save_notice = str(loaded.get("notice", SaveCodec.KEPT_NOTICE))
			state.log_line("reputation", state.save_notice)
	if _flag("--selftest"):
		call_deferred("_selftest")


func save() -> void:
	if state == null:
		return
	if _flag("--touch-check") or _flag("--screenshots") or _flag("--selftest"):
		return
	SaveCodec.write_state(state)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func _selftest() -> void:
	var failed := false
	if int(Catalog.design("skeleton_ii").get("placement_cost", 0)) != 25:
		failed = true
	if int(Catalog.design("skeleton_ii").get("design_cost", 0)) != 375:
		failed = true
	var probe := GameState.new()
	probe.new_run(1)
	if Pathing.gates_open(probe.floors):
		failed = true
	for row in range(1, 7):
		if not probe.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway").ok:
			failed = true
	if not Pathing.gates_open(probe.floors):
		failed = true
	print("SELFTEST %s" % ("FAIL" if failed else "OK"))
	get_tree().quit(1 if failed else 0)


func _flag(name: String) -> bool:
	return OS.get_cmdline_user_args().has(name)


func _seed() -> int:
	return int(Time.get_unix_time_from_system()) + (randi() % 100000)
