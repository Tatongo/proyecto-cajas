class_name CarryableItem
extends RigidBody3D
## Reusable physical item (trash, loose product, sealed parcel, express, fragile, cold, customs, heavy crate).
## Supports MP-ready ownership locks, deterministic persistent_id, manual/laser scans, SLA, cold decay, and fragile damage.

const GLB_CRATE_HEAVY: PackedScene = preload("res://assets/models/crate_heavy.glb")
const GLB_CARDBOARD_BOX: PackedScene = preload("res://assets/models/cardboard_box_closed.glb")
const GLB_TRASH_FLAT: PackedScene = preload("res://assets/models/trash_flat_cardboard.glb")
const GLB_TRASH_CRUMPLED: PackedScene = preload("res://assets/models/trash_crumpled.glb")

const MAT_CARDBOARD_PARCEL: Material = preload("res://assets/materials/mat_cardboard_parcel.tres")
const MAT_EXPRESS_PARCEL: Material = preload("res://assets/materials/mat_express_parcel.tres")
const MAT_FRAGILE_PARCEL: Material = preload("res://assets/materials/mat_fragile_parcel.tres")
const MAT_COLD_PARCEL: Material = preload("res://assets/materials/mat_cold_parcel.tres")
const MAT_CUSTOMS_PARCEL: Material = preload("res://assets/materials/mat_customs_parcel.tres")
const MAT_WOOD_CRATE: Material = preload("res://assets/materials/mat_wood_crate.tres")
const MAT_MACHINERY_CRATE: Material = preload("res://assets/materials/mat_machinery_crate.tres")
const MAT_WOOD_PALLET: Material = preload("res://assets/materials/mat_wood_pallet.tres")
const MAT_CARDBOARD_SCRAP: Material = preload("res://assets/materials/mat_cardboard_scrap.tres")
const MAT_PAPER_CRUMPLED: Material = preload("res://assets/materials/mat_paper_crumpled.tres")

@export var item_data: CarryableData
@export var zone_id: StringName = &"zone_01"
@export var is_backlog_order: bool = false
@export var persistent_id: String = ""
## Visual variant selector (e.g. for TRASH: 0 = flat torn cardboard, 1 = crumpled paper wad).
@export var visual_variant: int = 0

var is_carried: bool = false
var is_scanned: bool = false
var scan_multiplier: float = 1.0
var is_on_cart: bool = false
var claimed_by_agv: Node = null

## MP-ready peer ownership locks (0 = unlocked).
var carrier_peer_id: int = 0
var secondary_carrier_peer_id: int = 0

## Active logistics conditions (v0.7.1).
var sla_remaining: float = -1.0
var cold_integrity: float = 1.0
var condition: float = 1.0

var _fragile_warned: bool = false
var _prev_speed: float = 0.0

@onready var visual_root: Node3D = $VisualRoot
@onready var fallback_mesh: MeshInstance3D = $MeshInstance3D
@onready var label_strip: MeshInstance3D = $LabelStrip
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	apply_item_data()
	if item_data != null:
		if item_data.zone_tag == CarryableData.ZoneTag.EXPRESS and not is_backlog_order and sla_remaining < 0.0:
			sla_remaining = 45.0
		if item_data.is_fragile:
			contact_monitor = true
			max_contacts_reported = 2
	if not is_carried and not is_on_cart:
		collision_layer = 4
		collision_mask = 5


func _physics_process(delta: float) -> void:
	if item_data == null:
		return
	if item_data.kind == CarryableData.ItemKind.SEALED_PACKAGE:
		if sla_remaining > 0.0:
			sla_remaining = maxf(0.0, sla_remaining - delta)
		if item_data.zone_tag == CarryableData.ZoneTag.COLD:
			cold_integrity = maxf(0.55, cold_integrity - delta / 65.0)
	if item_data.is_fragile and not freeze:
		var cur_speed: float = linear_velocity.length()
		if _prev_speed > 3.8 and cur_speed < _prev_speed * 0.45 and get_contact_count() > 0:
			apply_fragile_damage(0.25)
		_prev_speed = cur_speed


func apply_fragile_damage(amount: float = 0.25) -> void:
	if item_data == null or not item_data.is_fragile:
		return
	var next_cond: float = maxf(0.40, condition - amount)
	if next_cond < condition:
		condition = next_cond
		AudioManager.play_sfx(&"drop_box", -2.0, 0.08)
		if not _fragile_warned:
			_fragile_warned = true
			EventBus.hud_toast_requested.emit("¡Cuidado! Paquete FRÁGIL golpeado (%d%% estado)." % int(round(condition * 100.0)))


func apply_item_data() -> void:
	if item_data == null:
		return

	mass = clampf(item_data.weight_kg, 0.5, 60.0)
	for child in visual_root.get_children():
		child.queue_free()

	var shape := BoxShape3D.new()
	shape.size = item_data.mesh_size
	collision_shape.shape = shape

	fallback_mesh.visible = false
	label_strip.visible = false

	match item_data.kind:
		CarryableData.ItemKind.TRASH:
			_build_trash_visual(shape)
		CarryableData.ItemKind.LOOSE_PRODUCT:
			_build_loose_product_visual()
		_:
			if item_data.size_tier >= CarryableData.SizeTier.HEAVY:
				_build_heavy_crate_visual()
			else:
				_build_parcel_visual()


func _build_trash_visual(shape: BoxShape3D) -> void:
	if visual_variant % 2 == 1:
		var inst: Node3D = GLB_TRASH_CRUMPLED.instantiate() as Node3D
		visual_root.add_child(inst)
		_apply_material_to_tree(inst, MAT_PAPER_CRUMPLED, 0)
		shape.size = Vector3(0.28, 0.24, 0.28)
	else:
		var inst: Node3D = GLB_TRASH_FLAT.instantiate() as Node3D
		inst.position = Vector3(0.0, -0.02, 0.0)
		visual_root.add_child(inst)
		_apply_material_to_tree(inst, MAT_CARDBOARD_SCRAP, 0)
		shape.size = Vector3(0.62, 0.09, 0.52)


func _build_heavy_crate_visual() -> void:
	var inst: Node3D = GLB_CRATE_HEAVY.instantiate() as Node3D
	var base_sz := Vector3(0.85, 0.72, 0.85)
	inst.scale = Vector3(
		item_data.mesh_size.x / base_sz.x,
		item_data.mesh_size.y / base_sz.y,
		item_data.mesh_size.z / base_sz.z
	)
	visual_root.add_child(inst)
	var crate_mat: Material = MAT_MACHINERY_CRATE if item_data.id == &"crate_machinery" else MAT_WOOD_CRATE
	_apply_material_to_tree(inst, crate_mat, 0)
	_apply_material_to_tree(inst, MAT_WOOD_PALLET, 1)

	label_strip.visible = true
	var tag_mesh := BoxMesh.new()
	tag_mesh.size = Vector3(0.18, 0.12, 0.015)
	var tag_mat := StandardMaterial3D.new()
	tag_mat.albedo_color = item_data.label_color
	tag_mat.roughness = 0.55
	tag_mesh.material = tag_mat
	label_strip.mesh = tag_mesh
	label_strip.position = Vector3(item_data.mesh_size.x * 0.2, item_data.mesh_size.y * 0.18, item_data.mesh_size.z * 0.5 + 0.008)


func _build_parcel_visual() -> void:
	var inst: Node3D = GLB_CARDBOARD_BOX.instantiate() as Node3D
	inst.scale = item_data.mesh_size
	visual_root.add_child(inst)

	var body_mat: Material = MAT_CARDBOARD_PARCEL
	if item_data.zone_tag == CarryableData.ZoneTag.EXPRESS:
		body_mat = MAT_EXPRESS_PARCEL
	elif item_data.zone_tag == CarryableData.ZoneTag.FRAGILE:
		body_mat = MAT_FRAGILE_PARCEL
	elif item_data.zone_tag == CarryableData.ZoneTag.COLD:
		body_mat = MAT_COLD_PARCEL
	elif item_data.zone_tag == CarryableData.ZoneTag.CUSTOMS:
		body_mat = MAT_CUSTOMS_PARCEL
	_apply_material_to_tree(inst, body_mat, 0)

	label_strip.visible = true
	var sticker_mesh := BoxMesh.new()
	sticker_mesh.size = Vector3(item_data.mesh_size.x * 0.24, item_data.mesh_size.y * 0.22, 0.012)
	var sticker_mat := StandardMaterial3D.new()
	sticker_mat.albedo_color = item_data.label_color
	sticker_mat.roughness = 0.45
	sticker_mesh.material = sticker_mat
	label_strip.mesh = sticker_mesh
	label_strip.position = Vector3(
		item_data.mesh_size.x * 0.26,
		-item_data.mesh_size.y * 0.22,
		item_data.mesh_size.z * 0.5 + 0.006
	)


func _build_loose_product_visual() -> void:
	fallback_mesh.visible = true
	var box_mesh := BoxMesh.new()
	box_mesh.size = item_data.mesh_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = item_data.box_color
	mat.roughness = 0.42
	mat.metallic = 0.08
	box_mesh.material = mat
	fallback_mesh.mesh = box_mesh

	label_strip.visible = true
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(item_data.mesh_size.x * 0.56, item_data.mesh_size.y * 0.34, 0.012)
	var strip_mat := StandardMaterial3D.new()
	strip_mat.albedo_color = item_data.label_color
	strip_mat.roughness = 0.45
	strip_mesh.material = strip_mat
	label_strip.mesh = strip_mesh
	label_strip.position = Vector3(0.0, 0.02, item_data.mesh_size.z * 0.5 + 0.007)


func _apply_material_to_tree(node: Node, mat: Material, surface_idx: int) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		if mi.mesh != null and surface_idx < mi.mesh.get_surface_count():
			mi.set_surface_override_material(surface_idx, mat)
	for child in node.get_children():
		_apply_material_to_tree(child, mat, surface_idx)


func mark_scanned(multiplier: float = 1.35) -> bool:
	if is_scanned and multiplier <= scan_multiplier + 0.001:
		return false
	is_scanned = true
	scan_multiplier = maxf(scan_multiplier, multiplier)
	if label_strip != null and label_strip.visible and label_strip.mesh is BoxMesh:
		var mat := (label_strip.mesh as BoxMesh).material as StandardMaterial3D
		if mat != null:
			var col: Color = Color(0.18, 0.88, 0.4, 1.0) if scan_multiplier >= 1.3 else Color(0.24, 0.86, 0.94, 1.0)
			mat.albedo_color = col
			mat.emission_enabled = true
			mat.emission = col
			mat.emission_energy_multiplier = 1.4
	return true


func get_effective_payout() -> int:
	if item_data == null:
		return 0
	var base: float = float(item_data.payout) * scan_multiplier
	if item_data.zone_tag == CarryableData.ZoneTag.EXPRESS and sla_remaining > 0.0:
		base *= 1.30
	if item_data.zone_tag == CarryableData.ZoneTag.COLD and cold_integrity >= 0.75:
		base *= 1.25
	if item_data.is_fragile:
		base *= condition
	return int(round(base))


func get_active_condition_tags() -> String:
	var tags: PackedStringArray = PackedStringArray()
	if is_scanned:
		tags.append("ESC %.0f%%" % ((scan_multiplier - 1.0) * 100.0))
	if item_data != null and item_data.zone_tag == CarryableData.ZoneTag.EXPRESS and sla_remaining >= 0.0:
		tags.append("SLA %ds" % int(ceil(sla_remaining)) if sla_remaining > 0.0 else "SLA VENC.")
	if item_data != null and item_data.zone_tag == CarryableData.ZoneTag.COLD:
		tags.append("FRÍO %d%%" % int(round(cold_integrity * 100.0)))
	if item_data != null and item_data.is_fragile and condition < 0.99:
		tags.append("DAÑO %d%%" % int(round(condition * 100.0)))
	return " · ".join(tags)


func get_pickup_duration(_player: Node) -> float:
	if item_data == null:
		return 0.0
	var mult: float = ProgressionManager.lift_time_multiplier
	if secondary_carrier_peer_id != 0:
		mult *= 0.5
	return maxf(0.0, item_data.pickup_time * mult)


func can_be_claimed_by(peer_id: int) -> bool:
	return carrier_peer_id == 0 or carrier_peer_id == peer_id


func can_team_lift_by(peer_id: int) -> bool:
	if item_data == null or item_data.size_tier < CarryableData.SizeTier.HEAVY:
		return false
	return carrier_peer_id != 0 and carrier_peer_id != peer_id and secondary_carrier_peer_id == 0


func notify_consumed() -> void:
	if not persistent_id.is_empty():
		ProgressionManager.mark_item_cleared(persistent_id)
		EventBus.item_cleared.emit(persistent_id)


func get_interaction_prompt(player: Node) -> String:
	if item_data == null:
		return "[E] Levantar objeto"
	var local_peer: int = player.get("peer_id") if ("peer_id" in player) else 1
	if not can_be_claimed_by(local_peer):
		if can_team_lift_by(local_peer):
			return "[E] Ayudar a cargar %s (Team Lift)" % item_data.display_name
		return "Ocupado por otro jugador"
	if player.has_method("is_pushing_cart") and player.is_pushing_cart():
		return "Soltá la zorra con [G] para agarrar cajas a mano"
	if player.has_method("is_carrying_item") and player.is_carrying_item():
		return "Manos ocupadas (soltá/lanzá con [G] o Click der.)"
	var weight_txt: String = "%.1f kg" % item_data.weight_kg if item_data.weight_kg < 5.0 else "%d kg" % int(round(item_data.weight_kg))
	var extra_tags: String = get_active_condition_tags()
	var tag_suffix: String = " [%s]" % extra_tags if not extra_tags.is_empty() else ""
	var scan_hint: String = " | [R] Escanear" if (item_data.kind == CarryableData.ItemKind.SEALED_PACKAGE and scan_multiplier < 1.24) else ""
	var duration: float = get_pickup_duration(player)
	if duration > 0.05:
		return "Mantené [E] Levantar %s (%s)%s%s" % [item_data.display_name, weight_txt, tag_suffix, scan_hint]
	return "[E] Levantar %s (%s)%s%s" % [item_data.display_name, weight_txt, tag_suffix, scan_hint]


func interact(player: Node) -> void:
	if player.has_method("is_pushing_cart") and player.is_pushing_cart():
		return
	var local_peer: int = player.get("peer_id") if ("peer_id" in player) else 1
	if not can_be_claimed_by(local_peer):
		return
	if player.has_method("try_pick_up_item"):
		player.try_pick_up_item(self)


func on_picked_up(peer_id: int = 1) -> void:
	is_carried = true
	is_on_cart = false
	carrier_peer_id = peer_id
	claimed_by_agv = null
	_prev_speed = 0.0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0


func on_placed_on_carrier() -> void:
	is_carried = false
	is_on_cart = true
	carrier_peer_id = 0
	secondary_carrier_peer_id = 0
	_prev_speed = 0.0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0


func on_dropped(drop_transform: Transform3D, throw_impulse: Vector3) -> void:
	is_carried = false
	is_on_cart = false
	carrier_peer_id = 0
	secondary_carrier_peer_id = 0
	global_transform = drop_transform
	collision_layer = 4
	collision_mask = 5
	freeze = false
	linear_velocity = throw_impulse
	angular_velocity = Vector3.ZERO
	_prev_speed = throw_impulse.length()
	if item_data != null and item_data.is_fragile and throw_impulse.length() > 3.8:
		apply_fragile_damage(0.25)
