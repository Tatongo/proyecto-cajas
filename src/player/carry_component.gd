class_name CarryComponent
extends Node
## Enforces 1-item hand carrying, timed heavy lifting, weight lag, and safe dropping.

signal held_item_changed(item: CarryableItem)
signal lift_progress_changed(progress: float, label: String)

var hold_point: Marker3D
var held_item: CarryableItem

var _lifting_target: CarryableItem
var _lift_elapsed: float = 0.0


func setup(target_hold_point: Marker3D) -> void:
	hold_point = target_hold_point


func _physics_process(delta: float) -> void:
	if held_item == null or hold_point == null or not is_instance_valid(held_item):
		if held_item != null:
			held_item = null
			held_item_changed.emit(null)
		return

	var weight: float = held_item.item_data.weight_kg if held_item.item_data != null else 2.0
	var follow_speed: float = clampf(19.0 - weight * 0.45, 7.0, 19.0)
	var heavy_dip: float = -0.14 if weight >= 15.0 else (-0.05 if weight >= 7.0 else 0.0)
	var target_pos: Vector3 = hold_point.global_position + Vector3(0.0, heavy_dip, 0.0)

	var alpha: float = clampf(follow_speed * delta, 0.0, 1.0)
	held_item.global_position = held_item.global_position.lerp(target_pos, alpha)
	var target_basis: Basis = hold_point.global_basis
	held_item.global_basis = held_item.global_basis.slerp(target_basis, alpha)


func has_item() -> bool:
	return held_item != null and is_instance_valid(held_item)


func get_speed_multiplier() -> float:
	if not has_item() or held_item.item_data == null:
		return 1.0
	var base: float = held_item.item_data.speed_multiplier
	if base >= 1.0:
		return base
	return clampf(base + ProgressionManager.heavy_speed_bonus, 0.35, 1.0)


func can_sprint() -> bool:
	if not has_item() or held_item.item_data == null:
		return true
	return held_item.item_data.allow_sprint


func can_jump() -> bool:
	if not has_item() or held_item.item_data == null:
		return true
	return held_item.item_data.allow_jump


func is_holding_heavy() -> bool:
	if not has_item() or held_item.item_data == null:
		return false
	return held_item.item_data.size_tier >= CarryableData.SizeTier.HEAVY


func pick_up(item: CarryableItem) -> bool:
	if has_item() or item == null or not is_instance_valid(item):
		return false
	cancel_lift()
	held_item = item
	held_item.on_picked_up()
	held_item_changed.emit(held_item)
	EventBus.item_picked_up.emit(held_item)
	return true


func continue_lift(item: CarryableItem, duration: float, delta: float) -> bool:
	if has_item() or item == null or not is_instance_valid(item):
		cancel_lift()
		return false
	if duration <= 0.05:
		return pick_up(item)

	if _lifting_target != item:
		_lifting_target = item
		_lift_elapsed = 0.0

	_lift_elapsed += delta
	var ratio: float = clampf(_lift_elapsed / duration, 0.0, 1.0)
	var item_label: String = item.item_data.display_name if item.item_data != null else "Objeto"
	lift_progress_changed.emit(ratio, "Levantando %s..." % item_label)

	if ratio >= 1.0:
		return pick_up(item)
	return false


func cancel_lift() -> void:
	if _lifting_target != null or _lift_elapsed > 0.0:
		_lifting_target = null
		_lift_elapsed = 0.0
		lift_progress_changed.emit(0.0, "")


func get_lift_progress() -> float:
	if _lifting_target == null or not is_instance_valid(_lifting_target):
		return 0.0
	var duration: float = _lifting_target.get_pickup_duration(get_parent())
	if duration <= 0.05:
		return 0.0
	return clampf(_lift_elapsed / duration, 0.0, 1.0)


func consume_held_item() -> CarryableItem:
	if not has_item():
		return null
	var item: CarryableItem = held_item
	held_item = null
	held_item_changed.emit(null)
	item.queue_free()
	return item


func drop_item(camera: Camera3D, forward_throw_speed: float = 1.6) -> void:
	if not has_item():
		return
	var item: CarryableItem = held_item
	held_item = null

	var origin: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z.normalized()
	var drop_dist: float = 1.15
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * drop_dist, 1)
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)
	var drop_pos: Vector3 = origin + forward * drop_dist
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		drop_pos = hit_pos - forward * 0.42
	drop_pos.y = maxf(drop_pos.y, camera.global_position.y - 0.9)

	var drop_tf := Transform3D(Basis(Vector3.UP, camera.global_rotation.y), drop_pos)
	item.on_dropped(drop_tf, forward * forward_throw_speed)
	held_item_changed.emit(null)
	EventBus.item_dropped.emit(item)
