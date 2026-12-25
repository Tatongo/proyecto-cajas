class_name OrderSpawner
extends Node3D
## Spawns incoming orders automatically after the zone's bankrupt backlog is cleared.

@export var zone_id: StringName = &"zone_01"
@export var spawn_interval: float = 8.5
@export var max_active_packages: int = 10
@export var package_scene: PackedScene
@export var item_pool: Array[CarryableData] = []
@export var spawn_container_path: NodePath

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
	if ProgressionManager.is_backlog_cleared(zone_id):
		_active = true


func _process(delta: float) -> void:
	if not _active or package_scene == null or item_pool.is_empty():
		return
	_timer += delta
	if _timer >= spawn_interval:
		_timer = 0.0
		_try_spawn_order()


func _on_backlog_cleared(cleared_zone_id: StringName) -> void:
	if cleared_zone_id == zone_id:
		_active = true
		_timer = spawn_interval * 0.65


func _try_spawn_order() -> void:
	if _count_active_spawned_packages() >= max_active_packages:
		return
	var data: CarryableData = item_pool[_rng.randi_range(0, item_pool.size() - 1)]
	if data == null:
		return
	var inst: CarryableItem = package_scene.instantiate() as CarryableItem
	inst.item_data = data
	inst.zone_id = zone_id
	inst.is_backlog_order = false
	inst.add_to_group(&"spawned_orders")
	_spawn_container.add_child(inst)
	var jitter := Vector3(_rng.randf_range(-0.65, 0.65), 0.35, _rng.randf_range(-0.5, 0.5))
	inst.global_position = global_position + jitter


func _count_active_spawned_packages() -> int:
	var count: int = 0
	for node in get_tree().get_nodes_in_group(&"spawned_orders"):
		if is_instance_valid(node) and node is CarryableItem and node.zone_id == zone_id:
			count += 1
	return count
