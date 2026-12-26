class_name PauseMenu
extends CanvasLayer
## Management/Pause overlay opened with Esc or Tab showing v0.8.0 stats, Co-op ENet lobby, mode toggle, map, volume, and Save/Load v4.

signal menu_closed

var _player: PlayerController = null
var _minimap: MinimapOverlay = null

@onready var overlay: ColorRect = $Overlay
@onready var stats_label: Label = $Overlay/Center/Panel/Margin/VBox/StatsLabel
@onready var coop_status: Label = $Overlay/Center/Panel/Margin/VBox/CoopPanel/CoopVBox/CoopStatus
@onready var name_edit: LineEdit = $Overlay/Center/Panel/Margin/VBox/CoopPanel/CoopVBox/CoopInputs/NameEdit
@onready var ip_edit: LineEdit = $Overlay/Center/Panel/Margin/VBox/CoopPanel/CoopVBox/CoopInputs/IpEdit
@onready var btn_host: Button = $Overlay/Center/Panel/Margin/VBox/CoopPanel/CoopVBox/CoopBtns/HostBtn
@onready var btn_join: Button = $Overlay/Center/Panel/Margin/VBox/CoopPanel/CoopVBox/CoopBtns/JoinBtn
@onready var btn_disconnect: Button = $Overlay/Center/Panel/Margin/VBox/CoopPanel/CoopVBox/CoopBtns/DisconnectBtn
@onready var volume_slider: HSlider = $Overlay/Center/Panel/Margin/VBox/VolumeRow/VolumeSlider
@onready var volume_value: Label = $Overlay/Center/Panel/Margin/VBox/VolumeRow/VolumeValue
@onready var btn_resume: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/ResumeBtn
@onready var btn_map: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/MapBtn
@onready var btn_mode: Button = $Overlay/Center/Panel/Margin/VBox/Buttons/ModeBtn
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
	btn_host.pressed.connect(_on_host_pressed)
	btn_join.pressed.connect(_on_join_pressed)
	btn_disconnect.pressed.connect(_on_disconnect_pressed)
	btn_resume.pressed.connect(close_menu)
	btn_map.pressed.connect(_on_map_pressed)
	btn_mode.pressed.connect(_on_mode_pressed)
	btn_save.pressed.connect(_on_save_pressed)
	btn_load.pressed.connect(_on_load_pressed)
	btn_reset.pressed.connect(_on_reset_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)
	NetworkManager.session_changed.connect(_refresh_coop_ui)
	_refresh_coop_ui()


func bind_player(player: PlayerController) -> void:
	_player = player


func bind_minimap(minimap: MinimapOverlay) -> void:
	_minimap = minimap


func _input(event: InputEvent) -> void:
	if _minimap != null and _minimap.is_map_open():
		return
	if event.is_action_pressed(&"pause_mouse") or event.is_action_pressed(&"toggle_menu"):
		if overlay.visible:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()


func open_menu() -> void:
	_refresh_stats()
	_refresh_coop_ui()
	overlay.visible = true
	if not NetworkManager.is_online:
		get_tree().paused = true
	if _player != null:
		_player.set_mouse_captured(false)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_menu() -> void:
	overlay.visible = false
	if not NetworkManager.is_online:
		get_tree().paused = false
	if _player != null:
		_player.set_mouse_captured(true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_closed.emit()


func _refresh_coop_ui() -> void:
	if coop_status == null:
		return
	coop_status.text = "Estado Co-op: %s" % NetworkManager.status_text
	var online: bool = NetworkManager.is_online
	btn_host.disabled = online
	btn_join.disabled = online
	btn_disconnect.disabled = not online
	btn_mode.disabled = online
	btn_reset.disabled = online


func _refresh_stats() -> void:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	var st: Dictionary = s["stats"]
	var mode_txt: String = "TITÁNICA (6-10h)" if String(s["campaign_mode"]) == "titanic" else "ESTÁNDAR"
	var next_mode_txt: String = "ESTÁNDAR" if String(s["campaign_mode"]) == "titanic" else "TITÁNICA (6-10h, 3x carga)"
	btn_mode.text = "Reiniciar en Modo %s" % next_mode_txt
	var z1: Dictionary = ProgressionManager.zone_layouts.get(&"zone_01", {})
	var z1_txt: String = "%s (%d m²)" % [String(z1.get("shape_name", "-")), int(round(float(z1.get("area_m2", 0.0))))] if not z1.is_empty() else "-"
	stats_label.text = (
		"Modo: %s   |   Semilla #%d   |   G1: %s\n"
		+ "Dinero: $%d   |   Total: $%d   |   Mult.: x%.2f\n"
		+ "Zonas: %d/%d   |   AGV: %d/%d   |   Mejoras: %d/%d (%d%%)\n"
		+ "Basura: %d  |  Envíos: %d  |  Escaneos: %d  |  Lanz.: %d"
	) % [
		mode_txt,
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
		int(st.get("trash_cleared", 0)),
		int(st.get("packages_shipped", 0)),
		int(st.get("manual_scans", 0)),
		int(st.get("boxes_thrown", 0)),
	]


func _on_host_pressed() -> void:
	get_tree().paused = false
	NetworkManager.host_game(NetworkManager.DEFAULT_PORT, name_edit.text)
	_refresh_coop_ui()


func _on_join_pressed() -> void:
	get_tree().paused = false
	NetworkManager.join_game(ip_edit.text, NetworkManager.DEFAULT_PORT, name_edit.text)
	_refresh_coop_ui()


func _on_disconnect_pressed() -> void:
	NetworkManager.disconnect_session()
	_refresh_coop_ui()


func _on_map_pressed() -> void:
	overlay.visible = false
	if _minimap != null:
		_minimap.open_map()
	else:
		get_tree().paused = false


func _on_mode_pressed() -> void:
	var target_mode: StringName = &"standard" if ProgressionManager.campaign_mode == &"titanic" else &"titanic"
	SaveManager.reset_save()
	EconomyManager.reset_progress()
	ProgressionManager.set_campaign_mode(target_mode)
	ProgressionManager.reset_progress(0, true)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_volume_changed(val: float) -> void:
	AudioManager.set_master_volume_linear(val / 100.0)
	_update_volume_label(val)


func _update_volume_label(val: float) -> void:
	volume_value.text = "%d%%" % int(round(val))


func _on_save_pressed() -> void:
	var err: Error = SaveManager.save_game()
	if err == OK:
		AudioManager.play_sfx(&"cash_chime", -8.0, 0.0)
		EventBus.hud_toast_requested.emit("Partida guardada v4 (semilla #%d)." % ProgressionManager.run_seed)
	else:
		EventBus.hud_toast_requested.emit("Error al guardar partida.")


func _on_load_pressed() -> void:
	var prev_seed: int = ProgressionManager.run_seed
	var prev_mode: StringName = ProgressionManager.campaign_mode
	var err: Error = SaveManager.load_game()
	if err == OK:
		if ProgressionManager.run_seed != prev_seed or ProgressionManager.campaign_mode != prev_mode:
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
	ProgressionManager.reset_progress(0, true)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	SaveManager.save_game()
	NetworkManager.disconnect_session()
	get_tree().quit()
