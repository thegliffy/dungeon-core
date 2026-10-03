extends SceneTree

func _init() -> void:
	Catalog.load_all()
	var minutes := _arg("--minutes=", 24)
	var seeds := _arg("--seeds=", 12)
	var arrived := 0
	for label in ["kill", "spare"]:
		var pull_spike: bool = str(label) == "spare"
		for seed in range(1, seeds + 1):
			var result := BalanceRun.simulate(seed, minutes, pull_spike)
			arrived += int(result["arrived"])
			var fail := str(result["fail"])
			if fail == "":
				fail = "-"
			print("BALANCE %s seed %d minutes %d rank %s arrived %d killed %d escaped %d boss %d mana %d danger %d interest %d fail %s" % [
				label,
				seed,
				int(result["minutes"]),
				str(result["rank"]),
				int(result["arrived"]),
				int(result["killed"]),
				int(result["escaped"]),
				int(result["boss_attempts"]),
				int(result["mana"]),
				int(result["danger"]),
				int(result["interest"]),
				fail,
			])
	print("BALANCE_TOTAL arrived %d" % arrived)
	if arrived <= 0:
		print("BALANCE_FAIL zero parties arrived")
		quit(1)
		return
	print("BALANCE_OK")
	quit(0)


func _arg(name: String, fallback: int) -> int:
	for arg in OS.get_cmdline_user_args():
		var text := str(arg)
		if text.begins_with(name):
			return int(text.trim_prefix(name))
	return fallback
