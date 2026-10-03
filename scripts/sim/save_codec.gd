extends RefCounted
class_name SaveCodec

const SAVE_PATH := "user://save.json"


static func write_state(state: GameState, path: String = SAVE_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write save %s" % path)
		return false
	file.store_string(JSON.stringify(state.to_dict()))
	file.close()
	return true


static func read_state(path: String = SAVE_PATH):
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var data: Dictionary = Catalog._ints(parsed)
	if int(data.get("version", 0)) != 1:
		return null
	var state := GameState.new()
	state.from_dict(data)
	return state
