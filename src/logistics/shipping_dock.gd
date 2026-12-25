class_name ShippingDock
extends Area3D
## Dispatch bay accepting SEALED_PACKAGE items via [E] interact or physical placement/drop.

@export var zone_id: StringName = &"zone_01"


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func get_interaction_prompt(player: Node) -> String:
	if not player.has_method("get_held_item"):
		return "Zona de Despacho"
	var held: CarryableItem = player.get_held_item()
	if held == null:
		return "Zona de Despacho (traé paquetes sellados)"
	if held.item_data != null and held.item_data.kind == CarryableData.ItemKind.SEALED_PACKAGE:
		var preview: int = int(round(float(held.item_data.payout) * EconomyManager.payout_multiplier))
		return "[E] Despachar %s (+$%d)" % [held.item_data.display_name, preview]
	return "Solo se despachan paquetes sellados"


func interact(player: Node) -> void:
	if not player.has_method("get_held_item"):
		return
	var held: CarryableItem = player.get_held_item()
	if held == null or held.item_data == null:
		EventBus.hud_toast_requested.emit("Traé un paquete o caja sellada para despachar.")
		return
	if held.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
		EventBus.hud_toast_requested.emit("Eso todavía no está sellado para envío.")
		return
	var data: CarryableData = held.item_data
	var was_backlog: bool = held.is_backlog_order
	var item_zone: StringName = held.zone_id
	player.consume_held_item()
	_ship_package(data, was_backlog, item_zone)


func _on_body_entered(body: Node3D) -> void:
	if not (body is CarryableItem):
		return
	var item: CarryableItem = body
	if item.is_carried or item.item_data == null:
		return
	if item.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
		return
	var data: CarryableData = item.item_data
	var was_backlog: bool = item.is_backlog_order
	var item_zone: StringName = item.zone_id
	item.queue_free()
	_ship_package(data, was_backlog, item_zone)


func _ship_package(data: CarryableData, was_backlog: bool, item_zone: StringName) -> void:
	var earned: int = EconomyManager.add_money(data.payout, true)
	var target_zone: StringName = item_zone if item_zone != &"" else zone_id
	EventBus.package_shipped.emit(earned, was_backlog, target_zone)
	var tag: String = " [Pendiente]" if was_backlog else ""
	EventBus.hud_toast_requested.emit("+$%d Envío despachado%s" % [earned, tag])
