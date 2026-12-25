extends Node
## JSON save/load persistence for economy and progression state.
## Extensible to store placed automation machines and loose world items later.

const SAVE_PATH: String = "user://save_data.json"
const SAVE_VERSION: int = 1


func save_game() -> Error:
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"economy": EconomyManager.get_save_dict(),
		"progression": ProgressionManager.get_save_dict(),
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return OK


func load_game() -> Error:
	if not FileAccess.file_exists(SAVE_PATH):
		return ERR_FILE_NOT_FOUND
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var text: String = file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_err: Error = json.parse(text)
	if parse_err != OK:
		return parse_err
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY:
		return ERR_INVALID_DATA

	var dict: Dictionary = data
	EconomyManager.load_save_dict(dict.get("economy", {}))
	ProgressionManager.load_save_dict(dict.get("progression", {}))
	return OK


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
