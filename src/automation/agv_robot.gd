class_name AGVRobot
extends BaseMachine
## Autonomous warehouse AGV robot that picks up SEALED_PACKAGEs and ships them at a target ShippingDock.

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
var _dock: ShippingDock = null
var _items_root: Node = null
var _scan_cooldown: float = 0.0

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


func _physics_process(delta: float) -> void:
	if not is_powered:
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
				state = State.IDLE
				return
			if _drive_toward(target_item.global_position, pickup_range, delta):
				_pick_up_target()
		State.MOVING_TO_DOCK:
			if _dock == null or not is_instance_valid(_dock) or carried_item == null or not is_instance_valid(carried_item):
				carried_item = null
				state = State.RETURNING_HOME
				return
			if _drive_toward(_dock.global_position, dock_range, delta):
				var item: CarryableItem = carried_item
				carried_item = null
				_dock.ship_item_direct(item, true)
				state = State.IDLE
				_scan_cooldown = 0.35
		State.RETURNING_HOME:
			if _drive_toward(home_position, 0.35, delta):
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
		# Prefer scanned packages slightly
		var score: float = dist - (3.0 if item.is_scanned else 0.0)
		if score < best_score:
			best_score = score
			best = item

	if best != null:
		target_item = best
		target_item.claimed_by_agv = self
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
	state = State.MOVING_TO_DOCK


func _release_target() -> void:
	if target_item != null and is_instance_valid(target_item) and target_item.claimed_by_agv == self:
		target_item.claimed_by_agv = null
	target_item = null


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
