class_name Forklift
extends CharacterBody3D
## Drivable 4-slot electric forklift unlocked by `tool_forklift` in Sector E.
## Carries heavy pallets and machinery crates without speed penalty, lifts mast with [F], and batch-dispatches.

@export var max_slots: int = 4
@export var required_upgrade_id: StringName = &"tool_forklift"
@export var drive_speed: float = 8.6
@export var reverse_speed: float = 4.6
@export var turn_speed: float = 2.0

var carried_items: Array[CarryableItem] = []
var driver_peer_id: int = 0
var mast_raised: bool = false
var _mast_tween: Tween

@onready var driver_seat: Marker3D = $DriverSeat
@onready var fork_carriage: Node3D = $ForkCarriage
@onready var delivery_sensor: Area3D = $ForkCarriage/DeliverySensor
@onready var slot_markers: Array[Marker3D] = [
	$ForkCarriage/Slots/Slot0,
	$ForkCarriage/Slots/Slot1,
	$ForkCarriage/Slots/Slot2,
	$ForkCarriage/Slots/Slot3,
]
@onready var label_3d: Label3D = $Label3D


func _ready() -> void:
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.state_loaded.connect(_refresh_label)
	if delivery_sensor != null:
		delivery_sensor.area_entered.connect(_on_delivery_area_entered)
	_refresh_label()


func _physics_process(delta: float) -> void:
	if driver_peer_id == 0:
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
	_sync_carried_items()


func _sync_carried_items() -> void:
	_prune_invalid()
	for i in range(carried_items.size()):
		var item: CarryableItem = carried_items[i]
		if is_instance_valid(item) and i < slot_markers.size():
			item.global_transform = slot_markers[i].global_transform


func is_unlocked() -> bool:
	return required_upgrade_id == &"" or ProgressionManager.has_upgrade(required_upgrade_id)


func _get_unlock_cost() -> int:
	return int(round(3200.0 * ProgressionManager.get_cost_multiplier()))


func get_item_count() -> int:
	_prune_invalid()
	return carried_items.size()


func get_interaction_prompt(player: Node) -> String:
	if not is_unlocked():
		return "Autoelevador Eléctrico — Comprá la mejora ($%d) para conducir" % _get_unlock_cost()
	var local_peer: int = player.get("peer_id") if ("peer_id" in player) else 1
	if driver_peer_id != 0 and driver_peer_id != local_peer:
		return "Autoelevador ocupado por otro jugador"
	var held: CarryableItem = player.get_held_item() if player.has_method("get_held_item") else null
	if held != null:
		if get_item_count() < max_slots:
			return "[E] Cargar %s en horquilla (%d/%d)" % [held.item_data.display_name if held.item_data != null else "carga", get_item_count(), max_slots]
		return "Horquilla llena (%d/%d) — soltá la mano y subite con [E]" % [get_item_count(), max_slots]
	if get_item_count() > 0:
		return "[E] Conducir Autoelevador (%d/%d)  |  [F] Bajar carga" % [get_item_count(), max_slots]
	return "[E] Conducir Autoelevador (0/%d)" % max_slots


func interact(player: Node) -> void:
	if not is_unlocked():
		EventBus.hud_toast_requested.emit("Comprá 'Autoelevador Eléctrico' ($%d) para conducirlo." % _get_unlock_cost())
		return
	var local_peer: int = player.get("peer_id") if ("peer_id" in player) else 1
	if driver_peer_id != 0 and driver_peer_id != local_peer:
		return
	var held: CarryableItem = player.get_held_item() if player.has_method("get_held_item") else null
	if held != null:
		if get_item_count() >= max_slots:
			EventBus.hud_toast_requested.emit("La horquilla ya lleva %d/%d cargas." % [max_slots, max_slots])
			return
		var detached: CarryableItem = player.release_held_item_without_drop()
		if detached != null:
			load_item(detached)
		return
	if player.has_method("enter_forklift"):
		player.enter_forklift(self)


func secondary_interact(player: Node) -> void:
	if not is_unlocked() or driver_peer_id != 0:
		return
	if player.has_method("is_carrying_item") and player.is_carrying_item():
		return
	var top: CarryableItem = pop_top_item()
	if top != null and player.has_method("try_pick_up_item"):
		player.try_pick_up_item(top)


func set_driver(peer_id: int) -> void:
	driver_peer_id = peer_id
	_refresh_label()


func drive_step(throttle: float, steer: float, delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	if absf(steer) > 0.01:
		var turn_sign: float = -1.0 if throttle >= -0.05 else 1.0
		rotate_y(steer * turn_speed * turn_sign * delta)
	var spd: float = drive_speed if throttle >= 0.0 else reverse_speed
	var fwd: Vector3 = -global_transform.basis.z.normalized()
	if absf(throttle) > 0.01:
		velocity.x = fwd.x * throttle * spd
		velocity.z = fwd.z * throttle * spd
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	move_and_slide()
	_sync_carried_items()


func toggle_mast_lift() -> void:
	mast_raised = not mast_raised
	if _mast_tween != null and _mast_tween.is_valid():
		_mast_tween.kill()
	var target_y: float = 1.08 if mast_raised else 0.14
	_mast_tween = create_tween()
	_mast_tween.set_trans(Tween.TRANS_SINE)
	_mast_tween.set_ease(Tween.EASE_IN_OUT)
	_mast_tween.tween_property(fork_carriage, "position:y", target_y, 0.45)
	AudioManager.play_sfx(&"shutter_gate", -12.0, 0.15)


func load_item(item: CarryableItem) -> bool:
	_prune_invalid()
	if item == null or carried_items.size() >= max_slots:
		return false
	item.on_placed_on_carrier()
	carried_items.append(item)
	AudioManager.play_sfx(&"pack_item", -4.0, 0.05)
	_refresh_label()
	EventBus.hud_toast_requested.emit("Cargado en autoelevador (%d/%d)" % [carried_items.size(), max_slots])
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


func try_dispatch_nearby() -> bool:
	if delivery_sensor == null or get_item_count() == 0:
		return false
	for area in delivery_sensor.get_overlapping_areas():
		if area is ShippingDock:
			return _dispatch_at_dock(area as ShippingDock)
	return false


func _on_delivery_area_entered(area: Area3D) -> void:
	if driver_peer_id == 0 or get_item_count() == 0:
		return
	if area is ShippingDock:
		_dispatch_at_dock(area as ShippingDock)


func _dispatch_at_dock(dock: ShippingDock) -> bool:
	var batch: Array[CarryableItem] = extract_matching_items(CarryableData.ItemKind.SEALED_PACKAGE)
	if batch.is_empty():
		return false
	var earned_total: int = 0
	for it in batch:
		earned_total += dock.ship_item_direct(it)
	EventBus.hud_toast_requested.emit("+$%d ¡Autoelevador despachó %d cargas!" % [earned_total, batch.size()])
	return true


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
	if driver_peer_id != 0:
		label_3d.visible = false
		return
	label_3d.visible = true
	if is_unlocked():
		label_3d.text = "AUTOELEVADOR (%d/%d)" % [get_item_count(), max_slots]
		label_3d.modulate = Color(0.75, 1.0, 0.78, 1.0)
	else:
		label_3d.text = "AUTOELEVADOR ($%d)" % _get_unlock_cost()
		label_3d.modulate = Color(1.0, 0.88, 0.56, 1.0)
