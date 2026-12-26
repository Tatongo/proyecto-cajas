class_name AGVRobot
extends BaseMachine
## Autonomous warehouse AGV robot with BFS cell pathfinding around racks/corners and host-authoritative co-op shipping.

enum State { IDLE, MOVING_TO_ITEM, MOVING_TO_DOCK, RETURNING_HOME }

@export var robot_label: String = "AGV-01"
@export var zone_id: StringName = &"zone_01"
@export var target_dock_path: NodePath
@export var items_root_path: NodePath
@export var move_speed: float = 3.2
@export var pickup_range: float = 1.05
@export var dock_range: float = 1.5
@export var search_radius: float = 16.0

var state: State = State.IDLE
var carried_item: CarryableItem = null
var target_item: CarryableItem = null
var home_position: Vector3 = Vector3.ZERO
var nav_zone_node: Node3D = null
var walkable_cells: Dictionary = {}
var all_floor_cells: Dictionary = {}

var _dock: ShippingDock = null
var _items_root: Node = null
var _scan_cooldown: float = 0.0
var _waypoints: Array[Vector3] = []
var _last_goal_pos: Vector3 = Vector3(99999, 0, 99999)

@onready var carry_deck: Marker3D = $CarryDeck
@onready var label_3d: Label3D = $Label3D


func _ready() -> void:
	home_position = global_position
	if not target_dock_path.is_empty():
		_dock = get_node_or_null(target_dock_path) as ShippingDock
	if not items_root_path.is_empty():
		_items_root = get_node_or_null(items_root_path)
	if label_3d != null:
		label_3d.text = robot_label


func configure_navigation(zone_node: Node3D, walkable: Dictionary, floor_cells: Dictionary) -> void:
	nav_zone_node = zone_node
	walkable_cells = walkable
	all_floor_cells = floor_cells


func _physics_process(delta: float) -> void:
	if not is_powered:
		return
	if NetworkManager.is_online and not NetworkManager.is_host():
		return

	if carried_item != null and is_instance_valid(carried_item):
		carried_item.global_position = carry_deck.global_position
		carried_item.global_rotation = Vector3(0.0, global_rotation.y, 0.0)

	match state:
		State.IDLE:
			_scan_cooldown -= delta
			if _scan_cooldown <= 0.0:
				_scan_cooldown = 0.4
				_find_next_item()
		State.MOVING_TO_ITEM:
			if target_item == null or not is_instance_valid(target_item) or target_item.is_carried or target_item.is_on_cart:
				_release_target()
				_clear_path()
				state = State.IDLE
				return
			if _follow_path_toward(target_item.global_position, pickup_range, delta):
				_pick_up_target()
		State.MOVING_TO_DOCK:
			if _dock == null or not is_instance_valid(_dock) or carried_item == null or not is_instance_valid(carried_item):
				carried_item = null
				_clear_path()
				state = State.RETURNING_HOME
				return
			if _follow_path_toward(_dock.global_position, dock_range, delta):
				var item: CarryableItem = carried_item
				carried_item = null
				_dock.ship_item_direct(item, true)
				_clear_path()
				state = State.IDLE
				_scan_cooldown = 0.35
		State.RETURNING_HOME:
			if _follow_path_toward(home_position, 0.35, delta):
				_clear_path()
				state = State.IDLE


func _find_next_item() -> void:
	if _dock == null:
		return
	var best: CarryableItem = null
	var best_score: float = 99999.0

	var candidates: Array[Node] = []
	if _items_root != null:
		candidates.append_array(_items_root.get_children())
	for n in get_tree().get_nodes_in_group(&"spawned_orders"):
		if not candidates.has(n):
			candidates.append(n)

	for node in candidates:
		if not (node is CarryableItem):
			continue
		var item: CarryableItem = node
		if item.zone_id != zone_id or item.is_carried or item.is_on_cart or item.claimed_by_agv != null:
			continue
		if item.item_data == null or item.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
			continue
		var dist: float = Vector2(item.global_position.x - global_position.x, item.global_position.z - global_position.z).length()
		if dist > search_radius:
			continue
		var score: float = dist - (3.0 if item.is_scanned else 0.0)
		if score < best_score:
			best_score = score
			best = item

	if best != null:
		target_item = best
		target_item.claimed_by_agv = self
		_clear_path()
		state = State.MOVING_TO_ITEM


func _pick_up_target() -> void:
	if target_item == null or not is_instance_valid(target_item):
		state = State.IDLE
		return
	carried_item = target_item
	target_item = null
	carried_item.on_placed_on_carrier()
	carried_item.claimed_by_agv = self
	AudioManager.play_sfx(&"pickup_light", -10.0, 0.08)
	_clear_path()
	state = State.MOVING_TO_DOCK


func _release_target() -> void:
	if target_item != null and is_instance_valid(target_item) and target_item.claimed_by_agv == self:
		target_item.claimed_by_agv = null
	target_item = null


func _clear_path() -> void:
	_waypoints.clear()
	_last_goal_pos = Vector3(99999, 0, 99999)


func _follow_path_toward(goal_world: Vector3, stop_dist: float, delta: float) -> bool:
	var flat_goal_dist: float = Vector2(goal_world.x - global_position.x, goal_world.z - global_position.z).length()
	if flat_goal_dist <= stop_dist:
		return true

	if _waypoints.is_empty() or _last_goal_pos.distance_to(goal_world) > 1.25:
		_last_goal_pos = goal_world
		if nav_zone_node != null and not (walkable_cells.is_empty() and all_floor_cells.is_empty()):
			_waypoints = GridPathfinder.find_world_path(nav_zone_node, global_position, goal_world, walkable_cells, all_floor_cells)
		else:
			_waypoints = [goal_world]

	var active_target: Vector3 = _waypoints[0] if not _waypoints.is_empty() else goal_world
	var is_last: bool = _waypoints.size() <= 1
	var reach: float = stop_dist if is_last else 0.45
	if _drive_toward(active_target, reach, delta):
		if is_last:
			return true
		_waypoints.remove_at(0)
	return false


func _drive_toward(world_target: Vector3, stop_dist: float, delta: float) -> bool:
	var flat_diff := Vector3(world_target.x - global_position.x, 0.0, world_target.z - global_position.z)
	var dist: float = flat_diff.length()
	if dist <= stop_dist:
		return true
	var dir: Vector3 = flat_diff / maxf(dist, 0.001)
	var eff_speed: float = get_effective_speed(move_speed)
	global_position += dir * minf(eff_speed * delta, dist)
	global_position.y = home_position.y
	var desired_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(8.0 * delta, 0.0, 1.0))
	return false
