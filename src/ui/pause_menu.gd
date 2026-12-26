class_name PauseMenu
extends CanvasLayer
## Compact 2-column v0.9.2 Management/Pause overlay: Co-op lobby, Audio/FOV/Sens/Quality settings, Prestige expansion, and Save v5.

signal menu_closed

const QUALITY_LABELS: Array[String] = [
	"Calidad: Bajo (Sin sombras)",
	"Calidad: Medio (Sombras)",
	"Calidad: Alto (SSAO + Sombras)",
]

var _player: PlayerController = null
var _minimap: MinimapOverlay = null
var _main: Node = null

@onready var overlay: ColorRect = $Overlay
@onready var stats_label: Label = $Overlay/Center/Panel/Margin/VBox/StatsLabel
@onready var coop_status: Label = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/CoopPanel/CoopMargin/CoopVBox/CoopStatus
@onready var name_edit: LineEdit = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/CoopPanel/CoopMargin/CoopVBox/CoopInputs/NameEdit
@onready var ip_edit: LineEdit = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/CoopPanel/CoopMargin/CoopVBox/CoopInputs/IpEdit
@onready var btn_host: Button = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/CoopPanel/CoopMargin/CoopVBox/CoopBtns/HostBtn
@onready var btn_join: Button = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/CoopPanel/CoopMargin/CoopVBox/CoopBtns/JoinBtn
@onready var btn_disconnect: Button = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/CoopPanel/CoopMargin/CoopVBox/CoopBtns/DisconnectBtn

@onready var volume_slider: HSlider = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/VolumeRow/VolumeSlider
@onready var volume_value: Label = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/VolumeRow/VolumeValue
@onready var amb_slider: HSlider = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/AmbRow/AmbSlider
@onready var amb_value: Label = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/AmbRow/AmbValue
@onready var fov_slider: HSlider = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/FovRow/FovSlider
@onready var fov_value: Label = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/FovRow/FovValue
@onready var sens_slider: HSlider = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/SensRow/SensSlider
@onready var sens_value: Label = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/SensRow/SensValue
@onready var quality_btn: Button = $Overlay/Center/Panel/Margin/VBox/Columns/LeftCol/SettingsPanel/SetMargin/SetVBox/QualityBtn

@onready var btn_resume: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/ResumeBtn
@onready var btn_map: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/MapBtn
@onready var btn_mode: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/ModeBtn
@onready var btn_prestige: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/PrestigeBtn
@onready var btn_save: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/SaveBtn
@onready var btn_load: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/LoadBtn
@onready var btn_reset: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/ResetBtn
@onready var btn_quit: Button = $Overlay/Center/Panel/Margin/VBox/Columns/RightCol/QuitBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	_sync_sliders_from_state()

	volume_slider.value_changed.connect(_on_volume_changed)
	amb_slider.value_changed.connect(_on_amb_changed)
	fov_slider.value_changed.connect(_on_fov_changed)
	sens_slider.value_changed.connect(_on_sens_changed)
	quality_btn.pressed.connect(_on_quality_pressed)

	btn_host.pressed.connect(_on_host_pressed)
	btn_join.pressed.connect(_on_join_pressed)
	btn_disconnect.pressed.connect(_on_disconnect_pressed)
	btn_resume.pressed.connect(close_menu)
	btn_map.pressed.connect(_on_map_pressed)
	btn_mode.pressed.connect(_on_mode_pressed)
	btn_prestige.pressed.connect(_on_prestige_pressed)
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


func bind_main(main_node: Node) -> void:
	_main = main_node
	_sync_sliders_from_state()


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
	_sync_sliders_from_state()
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


func _sync_sliders_from_state() -> void:
	if volume_slider == null:
		return
	var sfx_pct: float = AudioManager.get_master_volume_linear() * 100.0
	volume_slider.set_value_no_signal(sfx_pct)
	volume_value.text = "%d%%" % int(round(sfx_pct))

	var amb_pct: float = AudioManager.get_ambient_volume_linear() * 100.0
	amb_slider.set_value_no_signal(amb_pct)
	amb_value.text = "%d%%" % int(round(amb_pct))

	var fov_deg: float = float(SaveManager.get_setting("fov", 75.0))
	fov_slider.set_value_no_signal(fov_deg)
	fov_value.text = "%d°" % int(round(fov_deg))

	var sens_pct: float = float(SaveManager.get_setting("mouse_sens", 1.0)) * 100.0
	sens_slider.set_value_no_signal(sens_pct)
	sens_value.text = "%d%%" % int(round(sens_pct))

	var qp: int = clampi(int(SaveManager.get_setting("quality_preset", 2)), 0, QUALITY_LABELS.size() - 1)
	quality_btn.text = QUALITY_LABELS[qp]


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
	btn_prestige.disabled = online or not ProgressionManager.can_prestige()


func _refresh_stats() -> void:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	var st: Dictionary = s["stats"]
	var mode_txt: String = "TITÁNICA (6-10h)" if String(s["campaign_mode"]) == "titanic" else "ESTÁNDAR"
	var next_mode_txt: String = "ESTÁNDAR" if String(s["campaign_mode"]) == "titanic" else "TITÁNICA (6-10h)"
	btn_mode.text = "Reiniciar en Modo %s" % next_mode_txt

	var pct: int = int(s["completion_pct"])
	if ProgressionManager.can_prestige():
		btn_prestige.text = "Abrir Nueva Sucursal (+50% Prestigio)"
	else:
		btn_prestige.text = "Nueva Sucursal (+50% Prestigio) [%d%%]" % pct
	btn_prestige.disabled = NetworkManager.is_online or not ProgressionManager.can_prestige()

	var z1: Dictionary = ProgressionManager.zone_layouts.get(&"zone_01", {})
	var z1_txt: String = "%s (%d m²)" % [String(z1.get("shape_name", "-")), int(round(float(z1.get("area_m2", 0.0))))] if not z1.is_empty() else "-"
	var ev_txt: String = " | ★ %s x%.2f" % [DemandEventManager.active_event_name, DemandEventManager.active_multiplier] if DemandEventManager.is_event_active() else ""
	stats_label.text = (
		"Modo: %s  |  Semilla #%d  |  G1: %s  |  Sucursal P%d (x%.2f)%s\n"
		+ "Dinero: $%d  |  Total: $%d  |  Mult. efectivo: x%.2f  |  Zonas: %d/%d  |  AGV: %d/%d  |  Mejoras: %d/%d (%d%%)\n"
		+ "Basura: %d  |  Envíos: %d  |  Escaneos: %d  |  Lanzamientos: %d"
	) % [
		mode_txt,
		s["run_seed"],
		z1_txt,
		EconomyManager.prestige_level,
		EconomyManager.get_prestige_multiplier(),
		ev_txt,
		EconomyManager.money,
		EconomyManager.total_earned,
		EconomyManager.get_effective_multiplier(),
		s["zones_open"],
		s["zones_total"],
		s["agv_count"],
		s["agv_max"],
		s["upgrades_done"],
		s["upgrades_total"],
		pct,
		int(st.get("trash_cleared", 0)),
		int(st.get("packages_shipped", 0)),
		int(st.get("manual_scans", 0)),
		int(st.get("boxes_thrown", 0)),
	]


func _on_volume_changed(val: float) -> void:
	AudioManager.set_master_volume_linear(val / 100.0)
	SaveManager.set_setting("master_volume", val / 100.0)
	volume_value.text = "%d%%" % int(round(val))


func _on_amb_changed(val: float) -> void:
	AudioManager.set_ambient_volume_linear(val / 100.0)
	SaveManager.set_setting("ambient_volume", val / 100.0)
	amb_value.text = "%d%%" % int(round(val))


func _on_fov_changed(val: float) -> void:
	SaveManager.set_setting("fov", val)
	fov_value.text = "%d°" % int(round(val))
	if _player != null:
		_player.apply_fov(val)


func _on_sens_changed(val: float) -> void:
	var scale_mult: float = val / 100.0
	SaveManager.set_setting("mouse_sens", scale_mult)
	sens_value.text = "%d%%" % int(round(val))
	if _player != null:
		_player.apply_mouse_sensitivity(scale_mult)


func _on_quality_pressed() -> void:
	var next_qp: int = (int(SaveManager.get_setting("quality_preset", 2)) + 1) % QUALITY_LABELS.size()
	SaveManager.set_setting("quality_preset", next_qp)
	quality_btn.text = QUALITY_LABELS[next_qp]
	if _main != null and _main.has_method("apply_quality_preset"):
		_main.apply_quality_preset(next_qp)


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
	EconomyManager.reset_progress(false)
	DemandEventManager.reset()
	ProgressionManager.set_campaign_mode(target_mode)
	ProgressionManager.reset_progress(0, true)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_prestige_pressed() -> void:
	if not ProgressionManager.perform_prestige():
		EventBus.hud_toast_requested.emit("Completá el 100% de las mejoras para abrir una nueva sucursal.")
		return
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_save_pressed() -> void:
	var err: Error = SaveManager.save_game()
	if err == OK:
		AudioManager.play_sfx(&"cash_chime", -8.0, 0.0)
		EventBus.hud_toast_requested.emit("Partida guardada v5 (semilla #%d, P%d)." % [ProgressionManager.run_seed, EconomyManager.prestige_level])
	else:
		EventBus.hud_toast_requested.emit("Error al guardar partida.")


func _on_load_pressed() -> void:
	var prev_seed: int = ProgressionManager.run_seed
	var prev_mode: StringName = ProgressionManager.campaign_mode
	var err: Error = SaveManager.load_game()
	if err == OK:
		if _main != null and _main.has_method("apply_saved_settings"):
			_main.apply_saved_settings()
		_sync_sliders_from_state()
		if ProgressionManager.run_seed != prev_seed or ProgressionManager.campaign_mode != prev_mode:
			get_tree().paused = false
			get_tree().reload_current_scene()
			return
		_refresh_stats()
		AudioManager.play_sfx(&"scanner_beep", -6.0, 0.0)
		EventBus.hud_toast_requested.emit("Partida cargada v5.")
	else:
		EventBus.hud_toast_requested.emit("No se encontró un guardado previo.")


func _on_reset_pressed() -> void:
	SaveManager.reset_save()
	EconomyManager.reset_progress(false)
	DemandEventManager.reset()
	ProgressionManager.reset_progress(0, true)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	SaveManager.save_game()
	NetworkManager.disconnect_session()
	get_tree().quit()
