class_name PauseMenu
extends CanvasLayer
## Management/Pause overlay opened with Esc or Tab showing v0.6.1 9-zone stats, seed, volume, and Save/Load.

signal menu_closed

var _player: PlayerController = null

@onready var overlay: ColorRect = $Overlay
@onready var stats_label: Label = $Overlay/Center/Panel/Margin/VBox/StatsLabel
@onready var volume_slider: HSlider = $Overlay/Center/Panel/Margin/VBox/VolumeRow/VolumeSlider
@onready var volume_value: Label = $Overlay/Center/Panel/Margin/VBox/VolumeRow/VolumeValue
@onready var btn_resume: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/ResumeBtn
@onready var btn_save: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/SaveBtn
@onready var btn_load: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/LoadBtn
@onready var btn_reset: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/ResetBtn
@onready var btn_quit: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/QuitBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	volume_slider.value = AudioManager.get_master_volume_linear() * 100.0
	_update_volume_label(volume_slider.value)

	volume_slider.value_changed.connect(_on_volume_changed)
	btn_resume.pressed.connect(close_menu)
	btn_save.pressed.connect(_on_save_pressed)
	btn_load.pressed.connect(_on_load_pressed)
	btn_reset.pressed.connect(_on_reset_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)


func bind_player(player: PlayerController) -> void:
	_player = player


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_mouse") or event.is_action_pressed(&"toggle_menu"):
		if overlay.visible:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()


func open_menu() -> void:
	_refresh_stats()
	overlay.visible = true
	get_tree().paused = true
	if _player != null:
		_player.set_mouse_captured(false)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_menu() -> void:
	overlay.visible = false
	get_tree().paused = false
	if _player != null:
		_player.set_mouse_captured(true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_closed.emit()


func _refresh_stats() -> void:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	var z1: Dictionary = ProgressionManager.zone_layouts.get(&"zone_01", {})
	var z1_txt: String = "%s (%d m²)" % [String(z1.get("shape_name", "-")), int(round(float(z1.get("area_m2", 0.0))))] if not z1.is_empty() else "-"
	stats_label.text = (
		"Semilla #%d   |   G1: %s\n"
		+ "Dinero: $%d   |   Total ganado: $%d   |   Mult.: x%.2f\n"
		+ "Zonas: %d/%d   |   AGV: %d/%d   |   Mejoras: %d/%d (%d%%)"
	) % [
		s["run_seed"],
		z1_txt,
		EconomyManager.money,
		EconomyManager.total_earned,
		EconomyManager.payout_multiplier,
		s["zones_open"],
		s["zones_total"],
		s["agv_count"],
		s["agv_max"],
		s["upgrades_done"],
		s["upgrades_total"],
		s["completion_pct"],
	]


func _on_volume_changed(val: float) -> void:
	AudioManager.set_master_volume_linear(val / 100.0)
	_update_volume_label(val)


func _update_volume_label(val: float) -> void:
	volume_value.text = "%d%%" % int(round(val))


func _on_save_pressed() -> void:
	var err: Error = SaveManager.save_game()
	if err == OK:
		AudioManager.play_sfx(&"cash_chime", -8.0, 0.0)
		EventBus.hud_toast_requested.emit("Partida guardada correctamente (semilla #%d)." % ProgressionManager.run_seed)
	else:
		EventBus.hud_toast_requested.emit("Error al guardar partida.")


func _on_load_pressed() -> void:
	var prev_seed: int = ProgressionManager.run_seed
	var err: Error = SaveManager.load_game()
	if err == OK:
		if ProgressionManager.run_seed != prev_seed:
			get_tree().paused = false
			get_tree().reload_current_scene()
			return
		_refresh_stats()
		AudioManager.play_sfx(&"scanner_beep", -6.0, 0.0)
		EventBus.hud_toast_requested.emit("Partida cargada.")
	else:
		EventBus.hud_toast_requested.emit("No se encontró un guardado previo.")


func _on_reset_pressed() -> void:
	SaveManager.reset_save()
	EconomyManager.reset_progress()
	ProgressionManager.reset_progress(0)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	SaveManager.save_game()
	get_tree().quit()
