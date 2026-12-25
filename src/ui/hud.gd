extends CanvasLayer
## Minimal crisp HUD displaying cash, dynamic objective, automation stats, prompts, and cart/item badge.

var _toast_tween: Tween

@onready var money_label: Label = $TopLeft/Panel/Margin/VBox/MoneyLabel
@onready var objective_label: Label = $TopLeft/Panel/Margin/VBox/ObjectiveLabel
@onready var stats_label: Label = $TopLeft/Panel/Margin/VBox/StatsLabel
@onready var trash_label: Label = $TopLeft/Panel/Margin/VBox/TrashLabel
@onready var orders_label: Label = $TopLeft/Panel/Margin/VBox/OrdersLabel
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
	toast_label.modulate.a = 0.0
	_update_money(EconomyManager.money, 0)
	_refresh_empire_hud()

	EventBus.money_changed.connect(_update_money)
	EventBus.backlog_progress_changed.connect(_on_backlog_progress_changed)
	EventBus.backlog_cleared.connect(_on_backlog_cleared)
	EventBus.automation_stats_changed.connect(_refresh_empire_hud)
	EventBus.state_loaded.connect(_refresh_empire_hud)
	EventBus.hud_toast_requested.connect(_show_toast)


func bind_player(player: PlayerController) -> void:
	if player == null:
		return
	player.prompt_changed.connect(_on_prompt_changed)
	player.lift_state_changed.connect(_on_lift_state_changed)
	player.held_item_updated.connect(_on_held_item_updated)
	player.cart_state_changed.connect(_on_cart_state_changed)


func _update_money(new_amount: int, _delta: int) -> void:
	money_label.text = "$ %d" % new_amount


func _refresh_empire_hud() -> void:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	objective_label.text = ProgressionManager.get_next_objective_text()
	stats_label.text = "x%.2f  |  AGV: %d  |  %d%% auto" % [
		EconomyManager.payout_multiplier,
		s["agv_count"],
		s["completion_pct"],
	]
	if s["completion_pct"] >= 100:
		trash_label.text = "Parque al 100% ✓"
		orders_label.text = "Todo automatizado"
	elif ProgressionManager.is_backlog_cleared(&"zone_02"):
		trash_label.text = "Sector B rescatado ✓"
		orders_label.text = "Operación activa"
	elif ProgressionManager.is_backlog_cleared(&"zone_01") and not ProgressionManager.is_zone_unlocked(&"zone_02"):
		trash_label.text = "G1 rescatado ✓"
		orders_label.text = "Operación activa"


func _on_backlog_progress_changed(zone_id: StringName, trash_done: int, trash_total: int, orders_done: int, orders_total: int) -> void:
	if trash_total == 0 and orders_total == 0:
		return
	var active_zone: StringName = &"zone_01"
	if ProgressionManager.is_backlog_cleared(&"zone_01") and ProgressionManager.is_zone_unlocked(&"zone_02"):
		active_zone = &"zone_02"
	if zone_id != active_zone:
		return
	if ProgressionManager.is_backlog_cleared(zone_id):
		_on_backlog_cleared(zone_id)
		return
	var ztag: String = "G1" if zone_id == &"zone_01" else "Sector B"
	if trash_done >= trash_total and orders_done >= orders_total:
		trash_label.text = "%s rescatado ✓" % ztag
		orders_label.text = "Operación activa"
	else:
		trash_label.text = "%s Basura: %d/%d" % [ztag, trash_done, trash_total]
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


func _show_toast(message: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.text = message
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.55)
