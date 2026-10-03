extends RefCounted

var fails := 0


func run() -> int:
	Catalog.load_all()
	fails = 0
	var built := GameState.new()
	built.new_run(1)
	BalanceRun.build(built, false)
	check(Pathing.gates_open(built.floors), "the balance build connects the entrance to the boss")
	var boss := Pathing.cell_of(built.floors, 0, Pathing.ENTRANCE_COL, Pathing.BOSS_ROW)
	check(str(boss.get("kind", "")) == "boss", "the spine stops on the boss room instead of overwriting it")
	var result := BalanceRun.simulate(1, 2, false)
	check(int(result["arrived"]) > 0, "two simulated minutes produce a party")
	check(int(result["minutes"]) >= 1, "the live clock advances")
	check(str(result["phase"]) != "visit", "the harness stays on the live clock")
	return fails


func check(cond: bool, message: String) -> void:
	if cond:
		return
	fails += 1
	print("  FAIL ", message)
