extends CanvasLayer
## Minimal crisp HUD displaying cash, v0.9.2 mode/seed/prestige/stats, Demand Event pill, objective, and cart/vehicle badge.

var _toast_tween: Tween

@onready var money_label: Label = $TopLeft/Panel/Margin/VBox/MoneyLabel
@onready var objective_label: Label = $TopLeft/Panel/Margin/VBox/ObjectiveLabel
@onready var stats_label: Label = $TopLeft/Panel/Margin/VBox/StatsLabel
@onready var trash_label: Label = $TopLeft/Panel/Margin/VBox/TrashLabel
@onready var orders_label: Label = $TopLeft/Panel/Margin/VBox/OrdersLabel
@onready var event_panel: PanelContainer = $TopRight/EventPanel
@onready var event_label: Label = $TopRight/EventPanel/EventMargin/EventLabel
@onready var prompt_label: Label = $CenterPrompt/PromptLabel
@onready var lift_container: VBoxContainer = $LiftOverlay
@onready var lift_label: Label = $LiftOverlay/LiftLabel
@onready var lift_bar: ProgressBar = $LiftOverlay/LiftBar
@onready var held_panel: PanelContainer = $BottomLeft/HeldPanel
@onready var held_label: Label = $BottomLeft/HeldPanel/HeldMargin/HeldLabel
@onready var toast_label: Label = $TopCenter/ToastLabel


func _ready() -> void:
	lift_container.visible = false
	held_panel.visible = false
	event_panel.visible = DemandEventManager.is_event_active()
	toast_label.modulate.a = 0.0
	_update_money(EconomyManager.money, 0)
	_refresh_empire_hud()

	EventBus.money_changed.connect(_update_money)
	EventBus.backlog_progress_changed.connect(_on_backlog_progress_changed)
	EventBus.backlog_cleared.connect(_on_backlog_cleared)
	EventBus.zone_unlocked.connect(_on_zone_unlocked)
	EventBus.automation_stats_changed.connect(_refresh_empire_hud)
	EventBus.campaign_mode_changed.connect(_on_mode_changed)
	EventBus.state_loaded.connect(_refresh_empire_hud)
	EventBus.hud_toast_requested.connect(_show_toast)
	EventBus.demand_event_changed.connect(_on_demand_event_changed)
	NetworkManager.session_changed.connect(_refresh_empire_hud)
	if DemandEventManager.is_event_active():
		_on_demand_event_changed(DemandEventManager.active_event_name, DemandEventManager.active_multiplier, DemandEventManager.time_left)


func bind_player(player: PlayerController) -> void:
	if player == null:
		return
	player.prompt_changed.connect(_on_prompt_changed)
	player.lift_state_changed.connect(_on_lift_state_changed)
	player.throw_charge_changed.connect(_on_lift_state_changed)
	player.held_item_updated.connect(_on_held_item_updated)
	player.cart_state_changed.connect(_on_cart_state_changed)
	player.vehicle_state_changed.connect(_on_vehicle_state_changed)


func _on_mode_changed(_mode_id: StringName) -> void:
	_refresh_empire_hud()


func _on_demand_event_changed(event_name: String, mult: float, time_left: float) -> void:
	if event_name.is_empty() or time_left <= 0.0:
		event_panel.visible = false
	else:
		event_panel.visible = true
		event_label.text = "★ %s · x%.2f (%ds)" % [event_name, mult, int(ceil(time_left))]
	_refresh_empire_hud()


func _update_money(new_amount: int, _delta: int) -> void:
	money_label.text = "$ %d" % new_amount


func _refresh_empire_hud() -> void:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	objective_label.text = ProgressionManager.get_next_objective_text()
	var active_zid: StringName = ProgressionManager.get_active_zone_id()
	var ztag: String = String(ProgressionManager.ZONE_SHORT.get(active_zid, "G1"))
	var lay: Dictionary = ProgressionManager.zone_layouts.get(active_zid, {})
	var shape_str: String = ""
	if not lay.is_empty():
		shape_str = " · %s (%d m²)" % [String(lay.get("shape_name", "")), int(round(float(lay.get("area_m2", 0.0))))]
	var mode_badge: String = "TITÁN" if String(s["campaign_mode"]) == "titanic" else "STD"
	var p_badge: String = " P%d" % EconomyManager.prestige_level if EconomyManager.prestige_level > 0 else ""
	var coop_badge: String = " | CO-OP %d/4" % NetworkManager.connected_peers.size() if NetworkManager.is_online else ""
	stats_label.text = "v0.9.2 %s%s #%d | x%.2f | AGV %d/%d | %d%% | Z %d/%d%s" % [
		mode_badge,
		p_badge,
		s["run_seed"],
		EconomyManager.get_effective_multiplier(),
		s["agv_count"],
		s["agv_max"],
		s["completion_pct"],
		s["zones_open"],
		s["zones_total"],
		coop_badge,
	]
	if s["completion_pct"] >= 100:
		trash_label.text = "Parque 9/9 al 100% ✓"
		orders_label.text = "Nueva Sucursal disponible en [Tab]"
	elif active_zid == &"zone_09":
		trash_label.text = "PK%s" % shape_str
		orders_label.text = "Activá los 2 hubs y el parque verde"
	elif ProgressionManager.is_backlog_cleared(active_zid):
		trash_label.text = "%s%s — rescatado ✓" % [ztag, shape_str]
		orders_label.text = "Operación activa"


func _on_zone_unlocked(_zone_id: StringName) -> void:
	_refresh_empire_hud()


func _on_backlog_progress_changed(zone_id: StringName, trash_done: int, trash_total: int, orders_done: int, orders_total: int) -> void:
	if trash_total == 0 and orders_total == 0:
		return
	var active_zone: StringName = ProgressionManager.get_active_zone_id()
	if zone_id != active_zone:
		return
	if ProgressionManager.is_backlog_cleared(zone_id):
		_refresh_empire_hud()
		return
	var ztag: String = String(ProgressionManager.ZONE_SHORT.get(zone_id, String(zone_id)))
	var lay: Dictionary = ProgressionManager.zone_layouts.get(zone_id, {})
	var shape_str: String = ""
	if not lay.is_empty():
		shape_str = " · %s (%d m²)" % [String(lay.get("shape_name", "")), int(round(float(lay.get("area_m2", 0.0))))]
	if trash_done >= trash_total and orders_done >= orders_total:
		trash_label.text = "%s%s — rescatado ✓" % [ztag, shape_str]
		orders_label.text = "Operación activa"
	else:
		trash_label.text = "%s%s  Basura: %d/%d" % [ztag, shape_str, trash_done, trash_total]
		orders_label.text = "%s Pendientes: %d/%d" % [ztag, orders_done, orders_total]


func _on_backlog_cleared(_zone_id: StringName) -> void:
	_refresh_empire_hud()


func _on_prompt_changed(prompt_text: String) -> void:
	prompt_label.text = prompt_text


func _on_lift_state_changed(progress: float, label: String) -> void:
	var active: bool = progress > 0.001 and progress < 1.0
	lift_container.visible = active
	if active:
		lift_bar.value = progress * 100.0
		lift_label.text = label


func _on_held_item_updated(item_name: String, weight_kg: float, is_slow: bool) -> void:
	if item_name.is_empty():
		held_panel.visible = false
		return
	held_panel.visible = true
	var weight_txt: String = "%.1f kg" % weight_kg if weight_kg < 5.0 else "%d kg" % int(round(weight_kg))
	var warn: String = "  (PESADO — más lento)" if is_slow else ""
	held_label.text = "En mano: %s (%s)%s" % [item_name, weight_txt, warn]


func _on_cart_state_changed(is_pushing: bool, count: int, cap: int) -> void:
	if not is_pushing:
		held_panel.visible = false
		return
	held_panel.visible = true
	held_label.text = "Empujando zorra: %d/%d cajas  (vel. 100%%)  |  [G] Estacionar" % [count, cap]


func _on_vehicle_state_changed(is_driving: bool, count: int, cap: int) -> void:
	if not is_driving:
		held_panel.visible = false
		return
	held_panel.visible = true
	held_label.text = "Autoelevador: %d/%d cargas  |  [F] Subir/Bajar horquilla  |  [G] Bajar" % [count, cap]


func _show_toast(message: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.text = message
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.55)
