class_name ShippingDock
extends Area3D
## Dispatch bay accepting SEALED_PACKAGE items via [E], physical drop, HandTruck batch, or AGV robot.

@export var zone_id: StringName = &"zone_01"
@export var dock_label: String = "ZONA DE DESPACHO"
@export var express_bonus_multiplier: float = 1.0
@export var only_express: bool = false

@onready var label_3d: Label3D = get_node_or_null("Label3D")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if label_3d != null:
		label_3d.text = dock_label


func get_interaction_prompt(player: Node) -> String:
	if player.has_method("is_driving_forklift") and player.is_driving_forklift():
		var fl: Forklift = player.get_driven_forklift()
		var cnt: int = fl.get_item_count()
		if cnt > 0:
			return "[E] Despachar lote del autoelevador (%d cargas)" % cnt
		return "%s — Cargá pallets/maquinaria en la horquilla" % dock_label

	if player.has_method("is_pushing_cart") and player.is_pushing_cart():
		var cart: HandTruck = player.get_pushed_cart()
		var cnt: int = 0
		for it in cart.carried_items:
			if is_instance_valid(it) and it.item_data != null and it.item_data.kind == CarryableData.ItemKind.SEALED_PACKAGE:
				cnt += 1
		if cnt > 0:
			return "[E] Despachar lote de zorra (%d cajas)" % cnt
		return "%s — Cargá paquetes en la zorra" % dock_label

	if not player.has_method("get_held_item"):
		return dock_label
	var held: CarryableItem = player.get_held_item()
	if held == null:
		return "%s (traé paquetes sellados)" % dock_label
	if held.item_data != null and held.item_data.kind == CarryableData.ItemKind.SEALED_PACKAGE:
		var preview: int = _calc_preview_payout(held)
		return "[E] Despachar %s (+$%d)" % [held.item_data.display_name, preview]
	return "Solo se despachan paquetes sellados"


func interact(player: Node) -> void:
	if player.has_method("is_driving_forklift") and player.is_driving_forklift():
		var fl: Forklift = player.get_driven_forklift()
		var batch: Array[CarryableItem] = fl.extract_matching_items(CarryableData.ItemKind.SEALED_PACKAGE)
		if batch.is_empty():
			return
		var total_earned: int = 0
		for item in batch:
			total_earned += ship_item_direct(item)
		EventBus.hud_toast_requested.emit("+$%d ¡Autoelevador despachó %d cargas!" % [total_earned, batch.size()])
		return

	if player.has_method("is_pushing_cart") and player.is_pushing_cart():
		var cart: HandTruck = player.get_pushed_cart()
		var batch: Array[CarryableItem] = cart.extract_matching_items(CarryableData.ItemKind.SEALED_PACKAGE)
		if batch.is_empty():
			EventBus.hud_toast_requested.emit("La zorra no tiene paquetes sellados para despachar.")
			return
		var total_earned: int = 0
		for item in batch:
			total_earned += ship_item_direct(item)
		EventBus.hud_toast_requested.emit("+$%d ¡Lote de zorra despachado (%d cajas)!" % [total_earned, batch.size()])
		return

	if not player.has_method("get_held_item"):
		return
	var held: CarryableItem = player.get_held_item()
	if held == null or held.item_data == null:
		EventBus.hud_toast_requested.emit("Traé un paquete o caja sellada para despachar.")
		return
	if held.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
		EventBus.hud_toast_requested.emit("Eso todavía no está sellado para envío.")
		return
	var earned: int = ship_item_direct(held, false)
	player.release_held_item_without_drop()
	var tag: String = " [Pendiente]" if held.is_backlog_order else ""
	EventBus.hud_toast_requested.emit("+$%d Envío despachado%s" % [earned, tag])


func ship_item_direct(item: CarryableItem, silent_toast: bool = true) -> int:
	if item == null or not is_instance_valid(item) or item.item_data == null:
		return 0
	var data: CarryableData = item.item_data
	var was_backlog: bool = item.is_backlog_order
	var item_zone: StringName = item.zone_id if item.zone_id != &"" else zone_id
	var cond_tags: String = item.get_active_condition_tags()
	var base_payout: int = _calc_base_for_dock(item)
	item.notify_consumed()
	item.queue_free()

	var earned: int = EconomyManager.add_money(base_payout, true)
	ProgressionManager.increment_stat("packages_shipped", 1)
	EventBus.package_shipped.emit(earned, was_backlog, item_zone)
	if not silent_toast:
		var bonus_tag: String = " [EXPRESS x%.1f]" % express_bonus_multiplier if (only_express and data.zone_tag == CarryableData.ZoneTag.EXPRESS) else ""
		var extra: String = " (%s)" % cond_tags if not cond_tags.is_empty() else ""
		EventBus.hud_toast_requested.emit("+$%d Despachado%s%s" % [earned, bonus_tag, extra])
	return earned


func _on_body_entered(body: Node3D) -> void:
	if not (body is CarryableItem):
		return
	var item: CarryableItem = body
	if item.is_carried or item.is_on_cart or item.claimed_by_agv != null or item.item_data == null:
		return
	if item.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
		return
	ship_item_direct(item, false)


func _calc_base_for_dock(item: CarryableItem) -> int:
	var val: float = float(item.get_effective_payout())
	if item.item_data != null and item.item_data.zone_tag == CarryableData.ZoneTag.EXPRESS:
		val *= express_bonus_multiplier
	elif only_express:
		val *= 0.9
	return int(round(val))


func _calc_preview_payout(item: CarryableItem) -> int:
	return int(round(float(_calc_base_for_dock(item)) * EconomyManager.payout_multiplier))
