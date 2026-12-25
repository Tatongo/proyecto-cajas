class_name CarryableItem
extends RigidBody3D
## Reusable physical item (trash, loose product, sealed parcel, or heavy crate).
## Configures mesh, collision, mass, and shipping label visuals from CarryableData.

@export var item_data: CarryableData
@export var zone_id: StringName = &"zone_01"
@export var is_backlog_order: bool = false

var is_carried: bool = false

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var label_strip: MeshInstance3D = $LabelStrip
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	apply_item_data()
	if not is_carried:
		collision_layer = 4
		collision_mask = 5


func apply_item_data() -> void:
	if item_data == null:
		return

	mass = clampf(item_data.weight_kg, 0.5, 60.0)

	var box_mesh := BoxMesh.new()
	box_mesh.size = item_data.mesh_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = item_data.box_color
	mat.roughness = 0.88 if item_data.kind != CarryableData.ItemKind.LOOSE_PRODUCT else 0.55
	box_mesh.material = mat
	mesh_instance.mesh = box_mesh

	var shape := BoxShape3D.new()
	shape.size = item_data.mesh_size
	collision_shape.shape = shape

	if item_data.kind == CarryableData.ItemKind.TRASH:
		label_strip.visible = false
	else:
		label_strip.visible = true
		var strip_mesh := BoxMesh.new()
		var sx: float = item_data.mesh_size.x * 0.55
		var sy: float = maxf(0.06, item_data.mesh_size.y * 0.28)
		strip_mesh.size = Vector3(sx, sy, 0.015)
		var strip_mat := StandardMaterial3D.new()
		strip_mat.albedo_color = item_data.label_color
		strip_mat.roughness = 0.45
		strip_mesh.material = strip_mat
		label_strip.mesh = strip_mesh
		label_strip.position = Vector3(0.0, item_data.mesh_size.y * 0.1, item_data.mesh_size.z * 0.5 + 0.008)


func get_pickup_duration(_player: Node) -> float:
	if item_data == null:
		return 0.0
	return maxf(0.0, item_data.pickup_time * ProgressionManager.lift_time_multiplier)


func get_interaction_prompt(player: Node) -> String:
	if item_data == null:
		return "[E] Levantar objeto"
	if player.has_method("is_carrying_item") and player.is_carrying_item():
		return "Manos ocupadas (soltá con [G] o Click der.)"
	var weight_txt: String = "%.1f kg" % item_data.weight_kg if item_data.weight_kg < 5.0 else "%d kg" % int(round(item_data.weight_kg))
	var duration: float = get_pickup_duration(player)
	if duration > 0.05:
		return "Mantené [E] Levantar %s (%s)" % [item_data.display_name, weight_txt]
	return "[E] Levantar %s (%s)" % [item_data.display_name, weight_txt]


func interact(player: Node) -> void:
	if player.has_method("try_pick_up_item"):
		player.try_pick_up_item(self)


func on_picked_up() -> void:
	is_carried = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0


func on_dropped(drop_transform: Transform3D, throw_impulse: Vector3) -> void:
	is_carried = false
	global_transform = drop_transform
	collision_layer = 4
	collision_mask = 5
	freeze = false
	linear_velocity = throw_impulse
	angular_velocity = Vector3.ZERO
