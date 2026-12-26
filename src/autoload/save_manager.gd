extends Node
## JSON save/load persistence (v5) supporting partial item clearing, campaign_mode, prestige, run_seed, economy, and audio/video settings.

const SAVE_PATH: String = "user://save_data.json"
const SAVE_VERSION: int = 5

var loaded_settings: Dictionary = {
	"master_volume": 0.75,
	"ambient_volume": 0.45,
	"fov": 75.0,
	"mouse_sens": 1.0,
	"quality_preset": 2,
}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func set_setting(key: String, value: Variant) -> void:
	loaded_settings[key] = value


func get_setting(key: String, default_val: Variant) -> Variant:
	return loaded_settings.get(key, default_val)


func save_game() -> Error:
	loaded_settings["master_volume"] = AudioManager.get_master_volume_linear()
	loaded_settings["ambient_volume"] = AudioManager.get_ambient_volume_linear()
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"run_seed": ProgressionManager.run_seed,
		"campaign_mode": String(ProgressionManager.campaign_mode),
		"economy": EconomyManager.get_save_dict(),
		"progression": ProgressionManager.get_save_dict(),
		"settings": loaded_settings.duplicate(),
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
	for k in settings.keys():
		loaded_settings[String(k)] = settings[k]
	if loaded_settings.has("master_volume"):
		AudioManager.set_master_volume_linear(float(loaded_settings["master_volume"]))
	if loaded_settings.has("ambient_volume"):
		AudioManager.set_ambient_volume_linear(float(loaded_settings["ambient_volume"]))
	EventBus.state_loaded.emit()
	return OK


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
