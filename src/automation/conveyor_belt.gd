class_name ConveyorBelt
extends BaseMachine
## Motorized modular conveyor belt moving CarryableItems along local -Z with gentle centering and scrolling UVs.

@export var belt_speed: float = 2.1
@export var transport_area_path: NodePath

var _transport_area: Area3D
var _belt_mat: StandardMaterial3D


func _ready() -> void:
	if not transport_area_path.is_empty():
		_transport_area = get_node_or_null(transport_area_path) as Area3D
	if _transport_area == null:
		_transport_area = get_node_or_null("TransportArea") as Area3D

	var model_root: Node = get_node_or_null("Model")
	if model_root != null:
		_apply_belt_material(model_root)


func _apply_belt_material(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		if mi.mesh != null and mi.mesh.get_surface_count() > 1:
			var base_mat: StandardMaterial3D = load("res://assets/materials/mat_conveyor_belt.tres") as StandardMaterial3D
			if base_mat != null:
				_belt_mat = base_mat.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(1, _belt_mat)
			return
	for child in node.get_children():
		_apply_belt_material(child)


func _physics_process(delta: float) -> void:
	if not is_powered:
		return
	var effective_speed: float = get_effective_speed(belt_speed)
	if _belt_mat != null:
		_belt_mat.uv1_offset.y = fmod(_belt_mat.uv1_offset.y + effective_speed * 0.45 * delta, 1.0)

	if _transport_area == null:
		return
	var forward_dir: Vector3 = -global_transform.basis.z.normalized()
	var right_dir: Vector3 = global_transform.basis.x.normalized()
	var target_horiz: Vector3 = forward_dir * effective_speed

	for body in _transport_area.get_overlapping_bodies():
		if body is CarryableItem:
			var item: CarryableItem = body
			if not item.is_carried and not item.is_on_cart and not item.freeze:
				var rel: Vector3 = item.global_position - global_position
				var lateral_err: float = rel.dot(right_dir)
				var center_push: Vector3 = -right_dir * clampf(lateral_err * 2.5, -0.9, 0.9)
				var desired := Vector3(target_horiz.x + center_push.x, item.linear_velocity.y, target_horiz.z + center_push.z)
				item.linear_velocity = item.linear_velocity.lerp(desired, clampf(12.0 * delta, 0.0, 1.0))
