extends RefCounted

const PATH := "user://nightkin.save"
const BACKUP_PATH := "user://nightkin.save.bak"
const VERSION := 1

static func read_run(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() <= 4:
		return {}
	var payload_length := file.get_32()
	if payload_length != file.get_length() - 4:
		return {}
	file.seek(0)
	var value: Variant = file.get_var(false)
	if value is Dictionary and value.get("version") == VERSION and value.get("player") is Dictionary:
		return value
	return {}

static func load_run() -> Dictionary:
	var state := read_run(PATH)
	return read_run(BACKUP_PATH) if state.is_empty() else state

static func store_run(state: Dictionary) -> Error:
	var primary := read_run(PATH)
	if not primary.is_empty():
		var backup_result := write_run(BACKUP_PATH, primary)
		if backup_result != OK:
			return backup_result
	return write_run(PATH, state)

static func write_run(path: String, state: Dictionary) -> Error:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var snapshot := state.duplicate()
	snapshot["version"] = VERSION
	var accepted := file.store_var(snapshot)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	if not accepted:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(temporary, path)
