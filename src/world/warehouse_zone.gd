class_name WarehouseZone
extends Node3D
## Tracks a zone's bankrupt rescue backlog, applies multi-slab remodel upgrades, and manages lighting.

@export var zone_data: ZoneData
@export var remodel_upgrade_id: StringName = &"remodel_lights_floor"
@export var clean_floor_material: Material
@export var floor_mesh_path: NodePath
@export var lights_group_path: NodePath

var remodel_floor_meshes: Array[MeshInstance3D] = []
var layout_info: Dictionary = {}

var _zone_id: StringName = &"zone_01"
var _trash_total: int = 0
var _trash_done: int = 0
var _orders_total: int = 0
var _orders_done: int = 0


func _ready() -> void:
	if zone_data != null:
		_zone_id = zone_data.id
		var mult: int = ProgressionManager.get_clutter_multiplier()
		_trash_total = zone_data.initial_trash_count * mult
		_orders_total = zone_data.initial_backlog_count * mult
	EventBus.trash_disposed.connect(_on_trash_disposed)
	EventBus.package_shipped.connect(_on_package_shipped)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.state_loaded.connect(_sync_loaded_state)
	call_deferred("_emit_progress")
	_sync_loaded_state()


func get_backlog_counts() -> Dictionary:
	return {
		"trash_done": _trash_done,
		"trash_total": _trash_total,
		"orders_done": _orders_done,
		"orders_total": _orders_total,
	}


func set_zone_lights_active(active: bool) -> void:
	if lights_group_path.is_empty():
		return
	var lights_root: Node = get_node_or_null(lights_group_path)
	if lights_root == null:
		return
	for child in lights_root.get_children():
		if child is OmniLight3D:
			(child as OmniLight3D).visible = active


func _sync_loaded_state() -> void:
	if zone_data != null:
		var mult: int = ProgressionManager.get_clutter_multiplier()
		_trash_total = zone_data.initial_trash_count * mult
		_orders_total = zone_data.initial_backlog_count * mult
	if ProgressionManager.has_upgrade(remodel_upgrade_id):
		_apply_remodel()
	if ProgressionManager.is_backlog_cleared(_zone_id):
		_trash_done = _trash_total
		_orders_done = _orders_total
		_emit_progress()
	else:
		var part: Dictionary = ProgressionManager.get_zone_progress(_zone_id)
		_trash_done = mini(int(part.get("trash_done", 0)), _trash_total)
		_orders_done = mini(int(part.get("orders_done", 0)), _orders_total)
		_emit_progress()


func _on_trash_disposed(_payout: int, target_zone: StringName) -> void:
	if target_zone != _zone_id:
		return
	_trash_done = mini(_trash_done + 1, _trash_total)
	ProgressionManager.record_zone_progress(_zone_id, _trash_done, _orders_done)
	_emit_progress()
	_check_backlog_complete()


func _on_package_shipped(_payout: int, was_backlog: bool, target_zone: StringName) -> void:
	if target_zone != _zone_id or not was_backlog:
		return
	_orders_done = mini(_orders_done + 1, _orders_total)
	ProgressionManager.record_zone_progress(_zone_id, _trash_done, _orders_done)
	_emit_progress()
	_check_backlog_complete()


func _on_upgrade_purchased(upgrade: UpgradeData) -> void:
	if upgrade != null and upgrade.id == remodel_upgrade_id:
		_apply_remodel()


func _emit_progress() -> void:
	EventBus.backlog_progress_changed.emit(_zone_id, _trash_done, _trash_total, _orders_done, _orders_total)


func _check_backlog_complete() -> void:
	if _trash_total == 0 and _orders_total == 0:
		return
	if _trash_done >= _trash_total and _orders_done >= _orders_total:
		ProgressionManager.mark_backlog_cleared(_zone_id)


func _apply_remodel() -> void:
	if clean_floor_material != null:
		if not floor_mesh_path.is_empty():
			var floor_mesh: MeshInstance3D = get_node_or_null(floor_mesh_path) as MeshInstance3D
			if floor_mesh != null:
				floor_mesh.material_override = clean_floor_material
		for fm in remodel_floor_meshes:
			if is_instance_valid(fm):
				fm.material_override = clean_floor_material

	if not lights_group_path.is_empty():
		var lights_root: Node = get_node_or_null(lights_group_path)
		if lights_root != null:
			for child in lights_root.get_children():
				if child is OmniLight3D:
					var light: OmniLight3D = child
					light.light_color = Color(1.0, 0.98, 0.94, 1.0)
					light.light_energy = 1.45
					light.omni_range = 14.0
