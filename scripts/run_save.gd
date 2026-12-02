extends RefCounted

const PATH := "user://nightkin.save"
const VERSION := 1

static func load_run() -> Dictionary:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if not file:
		return {}
	var value: Variant = file.get_var(false)
	if value is Dictionary and value.get("version") == VERSION and value.get("player") is Dictionary:
		return value
	return {}

static func store_run(state: Dictionary) -> Error:
	var temporary := PATH + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	state["version"] = VERSION
	file.store_var(state)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	return DirAccess.rename_absolute(temporary, PATH)
