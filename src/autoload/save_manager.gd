extends Node
## JSON save/load persistence (v4) supporting multi-session partial item clearing, campaign_mode, run_seed, economy, and audio.

const SAVE_PATH: String = "user://save_data.json"
const SAVE_VERSION: int = 4


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> Error:
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"run_seed": ProgressionManager.run_seed,
		"campaign_mode": String(ProgressionManager.campaign_mode),
		"economy": EconomyManager.get_save_dict(),
		"progression": ProgressionManager.get_save_dict(),
		"settings": {
			"master_volume": AudioManager.get_master_volume_linear(),
		},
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
	var prog: Dictionary = dict.get("progression", {})
	if not prog.has("run_seed") and dict.has("run_seed"):
		prog["run_seed"] = dict["run_seed"]
	if not prog.has("campaign_mode") and dict.has("campaign_mode"):
		prog["campaign_mode"] = dict["campaign_mode"]
	ProgressionManager.load_save_dict(prog)
	var settings: Dictionary = dict.get("settings", {})
	if settings.has("master_volume"):
		AudioManager.set_master_volume_linear(float(settings["master_volume"]))
	EventBus.state_loaded.emit()
	return OK


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
