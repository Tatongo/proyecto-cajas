class_name TrashBin
extends StaticBody3D
## Industrial green dumpster accepting TRASH via [E], physical drop, or HandTruck batch.

@export var zone_id: StringName = &"zone_01"

@onready var drop_trigger: Area3D = $DropTrigger


func _ready() -> void:
	drop_trigger.body_entered.connect(_on_drop_body_entered)


func get_interaction_prompt(player: Node) -> String:
	if player.has_method("is_pushing_cart") and player.is_pushing_cart():
		var cart: HandTruck = player.get_pushed_cart()
		var cnt: int = 0
		for it in cart.carried_items:
			if is_instance_valid(it) and it.item_data != null and it.item_data.kind == CarryableData.ItemKind.TRASH:
				cnt += 1
		if cnt > 0:
			return "[E] Vaciar basura de la zorra (%d ítems)" % cnt
		return "Contenedor de basura"

	if not player.has_method("get_held_item"):
		return "Contenedor de basura"
	var held: CarryableItem = player.get_held_item()
	if held == null:
		return "Contenedor de basura (traé cartones o residuos)"
	if held.item_data != null and held.item_data.kind == CarryableData.ItemKind.TRASH:
		return "[E] Tirar %s (+$%d)" % [held.item_data.display_name, held.item_data.payout]
	return "Solo se tira basura acá"


func interact(player: Node) -> void:
	if player.has_method("is_driving_forklift") and player.is_driving_forklift():
		var fl: Forklift = player.get_driven_forklift()
		var batch: Array[CarryableItem] = fl.extract_matching_items(CarryableData.ItemKind.TRASH)
		for item in batch:
			var d: CarryableData = item.item_data
			var z: StringName = item.zone_id
			item.notify_consumed()
			item.queue_free()
			_award_trash(d, z)
		return

	if player.has_method("is_pushing_cart") and player.is_pushing_cart():
		var cart: HandTruck = player.get_pushed_cart()
		var batch: Array[CarryableItem] = cart.extract_matching_items(CarryableData.ItemKind.TRASH)
		if batch.is_empty():
			EventBus.hud_toast_requested.emit("La zorra no tiene basura para tirar.")
			return
		for item in batch:
			var d: CarryableData = item.item_data
			var z: StringName = item.zone_id
			item.notify_consumed()
			item.queue_free()
			_award_trash(d, z)
		return

	if not player.has_method("get_held_item"):
		return
	var held: CarryableItem = player.get_held_item()
	if held == null or held.item_data == null:
		EventBus.hud_toast_requested.emit("Agarrá basura o cartones rotos para tirar acá.")
		return
	if held.item_data.kind != CarryableData.ItemKind.TRASH:
		EventBus.hud_toast_requested.emit("¡Eso no es basura! Llevá los envíos al despacho.")
		return
	var data: CarryableData = held.item_data
	var item_zone: StringName = held.zone_id
	held.notify_consumed()
	player.consume_held_item()
	_award_trash(data, item_zone)


func _on_drop_body_entered(body: Node3D) -> void:
	if not (body is CarryableItem):
		return
	var item: CarryableItem = body
	if item.is_carried or item.is_on_cart or item.item_data == null:
		return
	if item.item_data.kind != CarryableData.ItemKind.TRASH:
		return
	var data: CarryableData = item.item_data
	var item_zone: StringName = item.zone_id
	item.notify_consumed()
	item.queue_free()
	_award_trash(data, item_zone)


func _award_trash(data: CarryableData, item_zone: StringName) -> void:
	var earned: int = EconomyManager.add_money(data.payout, false)
	var target_zone: StringName = item_zone if item_zone != &"" else zone_id
	ProgressionManager.increment_stat("trash_cleared", 1)
	EventBus.trash_disposed.emit(earned, target_zone)
	EventBus.hud_toast_requested.emit("+$%d Limpieza (%s)" % [earned, data.display_name])
