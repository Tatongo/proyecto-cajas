class_name OpenShippingBox
extends StaticBody3D
## Packing station box: holds up to `capacity` LOOSE_PRODUCT items and seals into a shippable package.

@export var capacity: int = 3
@export var zone_id: StringName = &"zone_01"
@export var box_scene: PackedScene
@export var small_parcel_data: CarryableData
@export var medium_parcel_data: CarryableData

var stored_count: int = 0
var _sealed_cooldown: bool = false

@onready var item_slots: Node3D = $ItemSlots
@onready var label_3d: Label3D = $Label3D


func _ready() -> void:
	_update_visuals()


func get_interaction_prompt(player: Node) -> String:
	if _sealed_cooldown:
		return "Preparando nueva caja abierta..."
	var held: CarryableItem = player.get_held_item() if player.has_method("get_held_item") else null
	if held != null and held.item_data != null and held.item_data.kind == CarryableData.ItemKind.LOOSE_PRODUCT:
		if stored_count < capacity:
			return "[E] Guardar %s (%d/%d)" % [held.item_data.display_name, stored_count, capacity]
		return "Caja llena (%d/%d) — tocá [F] para sellar" % [stored_count, capacity]
	if stored_count >= capacity:
		return "[E] o [F] Sellar caja y generar paquete (%d/%d)" % [stored_count, capacity]
	if stored_count > 0:
		return "Caja abierta (%d/%d) — [F] Sellar ahora" % [stored_count, capacity]
	return "Caja abierta (0/%d) — traé productos sueltos" % capacity


func interact(player: Node) -> void:
	if _sealed_cooldown:
		return
	var held: CarryableItem = player.get_held_item() if player.has_method("get_held_item") else null
	if held != null and held.item_data != null and held.item_data.kind == CarryableData.ItemKind.LOOSE_PRODUCT:
		if stored_count >= capacity:
			EventBus.hud_toast_requested.emit("La caja está llena. Tocá [F] para sellarla.")
			return
		var product_color: Color = held.item_data.box_color
		held.notify_consumed()
		player.consume_held_item()
		stored_count += 1
		_spawn_preview_cube(product_color)
		_update_visuals()
		AudioManager.play_sfx(&"pack_item", -4.0, 0.05)
		EventBus.hud_toast_requested.emit("Producto guardado (%d/%d)" % [stored_count, capacity])
		return

	if stored_count >= capacity:
		seal_box()
	elif held != null:
		EventBus.hud_toast_requested.emit("Solo entran productos sueltos en la caja abierta.")


func secondary_interact(_player: Node) -> void:
	if _sealed_cooldown:
		return
	if stored_count > 0:
		seal_box()
	else:
		EventBus.hud_toast_requested.emit("Guardá al menos 1 producto antes de sellar.")


func pack_item_direct(product_color: Color) -> bool:
	if _sealed_cooldown:
		return false
	if stored_count >= capacity:
		seal_box()
		return false
	stored_count += 1
	_spawn_preview_cube(product_color)
	_update_visuals()
	AudioManager.play_sfx(&"pack_item", -6.0, 0.05)
	if stored_count >= capacity:
		seal_box()
	return true


func seal_box() -> void:
	if stored_count <= 0 or box_scene == null:
		return
	var chosen_data: CarryableData = medium_parcel_data if stored_count >= 2 else small_parcel_data
	if chosen_data == null:
		return

	var parcel: CarryableItem = box_scene.instantiate() as CarryableItem
	parcel.item_data = chosen_data
	parcel.zone_id = zone_id
	parcel.is_backlog_order = false
	get_parent().add_child(parcel)
	parcel.global_position = global_position + Vector3(0.0, 0.72, 0.0)

	stored_count = 0
	for child in item_slots.get_children():
		child.queue_free()

	_sealed_cooldown = true
	_update_visuals()
	EventBus.box_sealed.emit()
	EventBus.hud_toast_requested.emit("¡Caja sellada! Lista para despacho.")
	await get_tree().create_timer(0.8).timeout
	_sealed_cooldown = false
	_update_visuals()


func _spawn_preview_cube(color: Color) -> void:
	var mesh_inst := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3(0.2, 0.18, 0.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	cube.material = mat
	mesh_inst.mesh = cube
	var idx: int = stored_count - 1
	var offsets: Array[Vector3] = [
		Vector3(-0.14, 0.15, -0.05),
		Vector3(0.14, 0.15, -0.05),
		Vector3(0.0, 0.15, 0.12),
	]
	mesh_inst.position = offsets[clampi(idx, 0, offsets.size() - 1)]
	item_slots.add_child(mesh_inst)


func _update_visuals() -> void:
	if label_3d == null:
		return
	if _sealed_cooldown:
		label_3d.text = "SELLANDO..."
	else:
		label_3d.text = "EMBALAR (%d/%d)" % [stored_count, capacity]
