class_name HandTruck
extends StaticBody3D
## Physical usable 3-slot hand truck unlocked by `tool_hand_truck`.
## Players load up to 3 items onto the slots, push it at 1.0x walk speed, and batch-dispatch or dispose.

@export var max_slots: int = 3
@export var required_upgrade_id: StringName = &"tool_hand_truck"

var carried_items: Array[CarryableItem] = []
var is_pushed: bool = false
var driver_peer_id: int = 0

@onready var slot_markers: Array[Marker3D] = [
	$Slots/Slot0,
	$Slots/Slot1,
	$Slots/Slot2,
]
@onready var label_3d: Label3D = $Label3D


func _ready() -> void:
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.state_loaded.connect(_refresh_label)
	_refresh_label()


func _physics_process(_delta: float) -> void:
	for i in range(carried_items.size()):
		var item: CarryableItem = carried_items[i]
		if is_instance_valid(item) and i < slot_markers.size():
			item.global_transform = slot_markers[i].global_transform


func is_unlocked() -> bool:
	return required_upgrade_id == &"" or ProgressionManager.has_upgrade(required_upgrade_id)


func _get_unlock_cost() -> int:
	return int(round(180.0 * ProgressionManager.get_cost_multiplier()))


func get_item_count() -> int:
	_prune_invalid()
	return carried_items.size()


func get_interaction_prompt(player: Node) -> String:
	if not is_unlocked():
		return "Zorra de carga — Comprá la mejora ($%d) para usarla" % _get_unlock_cost()
	var local_peer: int = player.get("peer_id") if ("peer_id" in player) else 1
	if driver_peer_id != 0 and driver_peer_id != local_peer:
		return "Zorra en uso por otro jugador"
	if is_pushed:
		return "Zorra (%d/%d) — [G] Estacionar" % [get_item_count(), max_slots]
	var held: CarryableItem = player.get_held_item() if player.has_method("get_held_item") else null
	if held != null:
		if get_item_count() < max_slots:
			return "[E] Cargar %s en zorra (%d/%d)" % [held.item_data.display_name if held.item_data != null else "ítem", get_item_count(), max_slots]
		return "Zorra llena (%d/%d) — soltá la mano y empujala con [E]" % [get_item_count(), max_slots]
	if get_item_count() > 0:
		return "[E] Empujar zorra (%d/%d)  |  [F] Sacar caja" % [get_item_count(), max_slots]
	return "[E] Agarrar y empujar zorra (0/%d)" % max_slots


func interact(player: Node) -> void:
	if not is_unlocked():
		EventBus.hud_toast_requested.emit("Comprá 'Zorra / asistencia de carga' ($%d) en el piso para usarla." % _get_unlock_cost())
		return
	var local_peer: int = player.get("peer_id") if ("peer_id" in player) else 1
	if driver_peer_id != 0 and driver_peer_id != local_peer:
		return
	if is_pushed:
		return
	var held: CarryableItem = player.get_held_item() if player.has_method("get_held_item") else null
	if held != null:
		if get_item_count() >= max_slots:
			EventBus.hud_toast_requested.emit("La zorra ya tiene %d/%d cajas." % [max_slots, max_slots])
			return
		var detached: CarryableItem = player.release_held_item_without_drop()
		if detached != null:
			load_item(detached)
		return
	if player.has_method("start_pushing_cart"):
		player.start_pushing_cart(self)


func secondary_interact(player: Node) -> void:
	if not is_unlocked() or is_pushed:
		return
	if player.has_method("is_carrying_item") and player.is_carrying_item():
		return
	var top: CarryableItem = pop_top_item()
	if top != null and player.has_method("try_pick_up_item"):
		player.try_pick_up_item(top)


func load_item(item: CarryableItem) -> bool:
	_prune_invalid()
	if item == null or carried_items.size() >= max_slots:
		return false
	item.on_placed_on_carrier()
	carried_items.append(item)
	AudioManager.play_sfx(&"pack_item", -5.0, 0.05)
	_refresh_label()
	EventBus.hud_toast_requested.emit("Cargado en zorra (%d/%d)" % [carried_items.size(), max_slots])
	return true


func pop_top_item() -> CarryableItem:
	_prune_invalid()
	if carried_items.is_empty():
		return null
	var item: CarryableItem = carried_items.pop_back()
	_refresh_label()
	return item


func extract_matching_items(kind: CarryableData.ItemKind) -> Array[CarryableItem]:
	_prune_invalid()
	var matched: Array[CarryableItem] = []
	var remaining: Array[CarryableItem] = []
	for item in carried_items:
		if item.item_data != null and item.item_data.kind == kind:
			matched.append(item)
		else:
			remaining.append(item)
	carried_items = remaining
	_refresh_label()
	return matched


func set_pushed_state(pushed: bool, peer_id: int = 1) -> void:
	is_pushed = pushed
	driver_peer_id = peer_id if pushed else 0
	collision_layer = 0 if pushed else 5
	_refresh_label()


func _on_upgrade_purchased(upgrade: UpgradeData) -> void:
	if upgrade != null and upgrade.id == required_upgrade_id:
		_refresh_label()


func _prune_invalid() -> void:
	var valid: Array[CarryableItem] = []
	for item in carried_items:
		if is_instance_valid(item):
			valid.append(item)
	carried_items = valid


func _refresh_label() -> void:
	if label_3d == null:
		return
	if is_pushed:
		label_3d.visible = false
		return
	label_3d.visible = true
	if is_unlocked():
		label_3d.text = "ZORRA (%d/%d)" % [get_item_count(), max_slots]
		label_3d.modulate = Color(0.75, 1.0, 0.78, 1.0)
	else:
		label_3d.text = "ZORRA ($%d)" % _get_unlock_cost()
		label_3d.modulate = Color(1.0, 0.9, 0.7, 1.0)
