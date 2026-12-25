class_name ConveyorBelt
extends BaseMachine
## Moves loose CarryableItems smoothly along local -Z. Ready for Phase 2 placement.

@export var belt_speed: float = 2.0
@export var transport_area_path: NodePath

var _transport_area: Area3D


func _ready() -> void:
	if not transport_area_path.is_empty():
		_transport_area = get_node_or_null(transport_area_path) as Area3D
	if _transport_area == null:
		_transport_area = get_node_or_null("TransportArea") as Area3D


func _physics_process(delta: float) -> void:
	if not is_powered or _transport_area == null:
		return
	var forward_dir: Vector3 = -global_transform.basis.z.normalized()
	var effective_speed: float = get_effective_speed(belt_speed)
	var target_horiz: Vector3 = forward_dir * effective_speed

	for body in _transport_area.get_overlapping_bodies():
		if body is CarryableItem:
			var item: CarryableItem = body
			if not item.is_carried and not item.freeze:
				var blended: Vector3 = item.linear_velocity.lerp(
					Vector3(target_horiz.x, item.linear_velocity.y, target_horiz.z),
					clampf(10.0 * delta, 0.0, 1.0)
				)
				item.linear_velocity = blended
