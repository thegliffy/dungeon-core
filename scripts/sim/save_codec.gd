extends RefCounted
class_name SaveCodec

const SAVE_PATH := "user://save.json"
const CURRENT_VERSION := 1
const BACKUP_NOTICE := "Could not read the save. Kept a backup and started a new run."
const KEPT_NOTICE := "Could not read the save. The old file was left in place."

# migrations[N] rewrites a version-N dictionary into the next version. v1 is current, so this stays empty.
static var migrations: Dictionary = {}


static func write_state(state: GameState, path: String = SAVE_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write save %s" % path)
		return false
	file.store_string(JSON.stringify(state.to_dict()))
	file.close()
	return true


static func read_state(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": "missing", "state": null, "notice": "", "backup": "", "migrated": false}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _unreadable(path)
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _unreadable(path)
	var data: Dictionary = Catalog._ints(parsed)
	var migrated := migrate(data)
	if not bool(migrated.get("ok", false)):
		return _unreadable(path)
	var state := GameState.new()
	state.from_dict(migrated["data"])
	return {
		"status": "ok",
		"state": state,
		"notice": "",
		"backup": "",
		"migrated": bool(migrated.get("migrated", false)),
	}


static func migrate(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", 0))
	if version > CURRENT_VERSION:
		return {"ok": false, "data": data, "migrated": false}
	var migrated := false
	var guard := 0
	while version < CURRENT_VERSION and guard < 16:
		guard += 1
		if not migrations.has(version):
			return {"ok": false, "data": data, "migrated": false}
		var hook = migrations[version]
		if not (hook is Callable) or not (hook as Callable).is_valid():
			return {"ok": false, "data": data, "migrated": false}
		var next = (hook as Callable).call(data)
		if typeof(next) != TYPE_DICTIONARY:
			return {"ok": false, "data": data, "migrated": false}
		data = next
		var stepped := int(data.get("version", version))
		if stepped <= version:
			return {"ok": false, "data": data, "migrated": false}
		version = stepped
		migrated = true
	if version != CURRENT_VERSION:
		return {"ok": false, "data": data, "migrated": false}
	return {"ok": true, "data": data, "migrated": migrated}


static func _unreadable(path: String) -> Dictionary:
	var backup := backup_save(path)
	if backup == "":
		return {"status": "kept", "state": null, "notice": KEPT_NOTICE, "backup": "", "migrated": false}
	return {"status": "backup", "state": null, "notice": BACKUP_NOTICE, "backup": backup, "migrated": false}


static func backup_save(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var stamp := int(Time.get_unix_time_from_system() * 1000.0)
	var dest := _backup_path(path, stamp, 0)
	var extra := 2
	while FileAccess.file_exists(dest) and extra < 100:
		dest = _backup_path(path, stamp, extra)
		extra += 1
	if FileAccess.file_exists(dest):
		return ""
	var err := DirAccess.rename_absolute(path, dest)
	if err != OK:
		return ""
	return dest


static func _backup_path(path: String, stamp: int, extra: int) -> String:
	var dir := path.get_base_dir()
	if not dir.ends_with("/"):
		dir += "/"
	var stem := path.get_file().get_basename()
	if extra > 1:
		return "%s%s.bak-%d-%d.json" % [dir, stem, stamp, extra]
	return "%s%s.bak-%d.json" % [dir, stem, stamp]
