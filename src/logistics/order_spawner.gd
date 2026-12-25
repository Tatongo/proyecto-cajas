class_name OrderSpawner
extends Node3D
## Spawns incoming orders automatically after zone backlog clears or an upgrade activates.

@export var zone_id: StringName = &"zone_01"
@export var spawn_interval: float = 8.5
@export var max_active_packages: int = 10
@export var package_scene: PackedScene
@export var item_pool: Array[CarryableData] = []
@export var spawn_container_path: NodePath
@export var active_by_default: bool = false
@export var required_upgrade_id: StringName = &""

var _active: bool = false
var _timer: float = 0.0
var _spawn_container: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if not spawn_container_path.is_empty():
		_spawn_container = get_node_or_null(spawn_container_path) as Node3D
	if _spawn_container == null:
		_spawn_container = get_parent() as Node3D
	EventBus.backlog_cleared.connect(_on_backlog_cleared)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.state_loaded.connect(_sync_active_state)
	_sync_active_state()


func _sync_active_state() -> void:
	if required_upgrade_id != &"":
		_active = ProgressionManager.has_upgrade(required_upgrade_id)
	elif active_by_default or ProgressionManager.is_backlog_cleared(zone_id):
		_active = true
	else:
		_active = false


func _process(delta: float) -> void:
	if not _active or package_scene == null or item_pool.is_empty():
		return
	_timer += delta
	if _timer >= spawn_interval:
		_timer = 0.0
		spawn_order_now()


func _on_backlog_cleared(cleared_zone_id: StringName) -> void:
	if required_upgrade_id == &"" and cleared_zone_id == zone_id:
		_active = true
		_timer = spawn_interval * 0.7


func _on_upgrade_purchased(upgrade: UpgradeData) -> void:
	if upgrade != null and required_upgrade_id != &"" and upgrade.id == required_upgrade_id:
		_active = true
		_timer = spawn_interval * 0.9


func spawn_order_now(specific_data: CarryableData = null) -> CarryableItem:
	if package_scene == null or _count_active_spawned_packages() >= max_active_packages:
		return null
	var data: CarryableData = specific_data
	if data == null and not item_pool.is_empty():
		data = item_pool[_rng.randi_range(0, item_pool.size() - 1)]
	if data == null:
		return null
	var inst: CarryableItem = package_scene.instantiate() as CarryableItem
	inst.item_data = data
	inst.zone_id = zone_id
	inst.is_backlog_order = false
	inst.add_to_group(&"spawned_orders")
	_spawn_container.add_child(inst)
	var jitter := Vector3(_rng.randf_range(-0.18, 0.18), 0.15, _rng.randf_range(-0.18, 0.18))
	inst.global_position = global_position + jitter
	return inst


func _count_active_spawned_packages() -> int:
	var count: int = 0
	for node in get_tree().get_nodes_in_group(&"spawned_orders"):
		if is_instance_valid(node) and node is CarryableItem and node.zone_id == zone_id:
			count += 1
	return count
