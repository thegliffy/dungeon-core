extends SceneTree

var _stop := false
var _thread: Thread


func _init() -> void:
	_thread = Thread.new()
	_thread.start(_watch)
	var failed := 0
	var files := [
		"res://tests/test_pathing.gd",
		"res://tests/test_economy.gd",
		"res://tests/test_ranks.gd",
		"res://tests/test_trials.gd",
		"res://tests/test_fails.gd",
		"res://tests/test_save.gd",
		"res://tests/test_pressure.gd",
		"res://tests/test_v02.gd",
		"res://tests/test_live.gd",
		"res://tests/test_features.gd",
		"res://tests/test_log.gd",
		"res://tests/test_party.gd",
		"res://tests/test_delve.gd",
		"res://tests/test_balance.gd",
	]
	for path in files:
		var script = load(path)
		if script == null or not script.can_instantiate():
			failed += 1
			print("%s: FAIL to load" % path)
			continue
		var suite = script.new()
		var count: int = suite.run()
		failed += count
		print("%s: %s" % [path, "FAIL %d" % count if count else "ok"])
	_stop = true
	if _thread.is_started():
		_thread.wait_to_finish()
	print("TEST_RESULT %s" % ("FAIL" if failed else "OK"))
	quit(1 if failed else 0)


func _watch() -> void:
	var waited := 0.0
	while waited < 90.0 and not _stop:
		OS.delay_msec(200)
		waited += 0.2
	if _stop:
		return
	print("WATCHDOG: test run exceeded 90s, forcing exit")
	OS.execute("kill", ["-9", str(OS.get_process_id())])
