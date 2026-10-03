extends Node

var _stop := false
var _thread: Thread


func _ready() -> void:
	Engine.max_fps = 60
	if OS.has_feature("headless"):
		_thread = Thread.new()
		_thread.start(_watch)


func _watch() -> void:
	var waited := 0.0
	while waited < 120.0 and not _stop:
		OS.delay_msec(200)
		waited += 0.2
	if _stop:
		return
	print("WATCHDOG: headless run exceeded 120s, forcing exit")
	OS.execute("kill", ["-9", str(OS.get_process_id())])


func _exit_tree() -> void:
	_stop = true
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
