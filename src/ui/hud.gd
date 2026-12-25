extends CanvasLayer
## Minimal crisp HUD displaying cash, rescue checklist, prompts, heavy lift bar, and toasts.

var _toast_tween: Tween

@onready var money_label: Label = $TopLeft/Panel/Margin/VBox/MoneyLabel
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

	EventBus.money_changed.connect(_update_money)
	EventBus.backlog_progress_changed.connect(_on_backlog_progress_changed)
	EventBus.backlog_cleared.connect(_on_backlog_cleared)
	EventBus.hud_toast_requested.connect(_show_toast)


func bind_player(player: PlayerController) -> void:
	if player == null:
		return
	player.prompt_changed.connect(_on_prompt_changed)
	player.lift_state_changed.connect(_on_lift_state_changed)
	player.held_item_updated.connect(_on_held_item_updated)


func _update_money(new_amount: int, _delta: int) -> void:
	money_label.text = "$ %d" % new_amount


func _on_backlog_progress_changed(_zone_id: StringName, trash_done: int, trash_total: int, orders_done: int, orders_total: int) -> void:
	trash_label.text = "Basura: %d/%d" % [trash_done, trash_total]
	orders_label.text = "Envíos pendientes: %d/%d" % [orders_done, orders_total]
	if trash_done >= trash_total and orders_done >= orders_total:
		_on_backlog_cleared(_zone_id)


func _on_backlog_cleared(_zone_id: StringName) -> void:
	trash_label.text = "Rescate completado ✓"
	orders_label.text = "Operación activa"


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


func _show_toast(message: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.text = message
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.55)
