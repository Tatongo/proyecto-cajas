class_name NPCWorker
extends BaseMachine
## Hireable autonomous warehouse helper worker (great solo relief for Titanic 6-10h mode).
## Prioritizes TRASH -> TrashBin, LOOSE_PRODUCT -> OpenShippingBox, SEALED_PACKAGE -> ShippingDock.

enum State { IDLE, MOVING_TO_ITEM, MOVING_TO_STATION, RETURNING_HOME }

@export var worker_label: String = "Operario IA-1"
@export var zone_id: StringName = &"zone_01"
@export var move_speed: float = 3.55
@export var vest_color: Color = Color(0.18, 0.78, 0.48, 1.0)
@export var pickup_range: float = 1.15
@export var station_range: float = 1.65

var state: State = State.IDLE
var carried_item: CarryableItem = null
var target_item: CarryableItem = null
var target_station: Node3D = null
var target_mode: StringName = &"" # &"trash", &"pack", &"ship"
var home_position: Vector3 = Vector3.ZERO
var nav_zone_node: Node3D = null
var walkable_cells: Dictionary = {}
var all_floor_cells: Dictionary = {}

var _items_root: Node = null
var _trash_bin: TrashBin = null
var _open_box: OpenShippingBox = null
var _dock: ShippingDock = null
var _scan_cooldown: float = 0.0
var _waypoints: Array[Vector3] = []
var _last_goal_pos: Vector3 = Vector3(99999, 0, 99999)
var _walk_bob: float = 0.0

var _visual_root: Node3D
var _hold_anchor: Node3D
var _name_label: Label3D


func setup_worker(
	p_label: String,
	p_zone_id: StringName,
	p_items_root: Node,
	p_trash_bin: TrashBin,
	p_open_box: OpenShippingBox,
	p_dock: ShippingDock,
	p_zone_node: Node3D,
	p_walkable: Dictionary,
	p_floor_cells: Dictionary,
	p_color: Color = Color(0.18, 0.78, 0.48, 1.0)
) -> void:
	worker_label = p_label
	zone_id = p_zone_id
	_items_root = p_items_root
	_trash_bin = p_trash_bin
	_open_box = p_open_box
	_dock = p_dock
	nav_zone_node = p_zone_node
	walkable_cells = p_walkable
	all_floor_cells = p_floor_cells
	vest_color = p_color
	if _name_label != null:
		_name_label.text = worker_label


func _ready() -> void:
	home_position = global_position
	_build_visuals()


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var pants_mat := _mat(Color(0.14, 0.19, 0.28, 1.0), 0.78)
	var vest_mat := _mat(vest_color, 0.48)
	var strip_mat := _mat(Color(0.92, 0.96, 0.98, 1.0), 0.22, 0.35)
	var skin_mat := _mat(Color(0.88, 0.72, 0.58, 1.0), 0.65)
	var boot_mat := _mat(Color(0.12, 0.11, 0.10, 1.0), 0.85)
	var hat_mat := _mat(Color(0.96, 0.96, 0.98, 1.0), 0.35)

	for sx in [-0.12, 0.12]:
		_box(Vector3(0.15, 0.14, 0.25), Vector3(sx, 0.07, -0.02), boot_mat)
		_box(Vector3(0.16, 0.68, 0.18), Vector3(sx, 0.48, 0.0), pants_mat)
	_box(Vector3(0.45, 0.56, 0.27), Vector3(0.0, 1.08, 0.0), vest_mat)
	_box(Vector3(0.47, 0.07, 0.29), Vector3(0.0, 1.02, 0.0), strip_mat)
	_box(Vector3(0.47, 0.06, 0.29), Vector3(0.0, 1.22, 0.0), strip_mat)
	for sx in [-0.30, 0.30]:
		_box(Vector3(0.13, 0.46, 0.15), Vector3(sx, 1.05, -0.10), vest_mat)
	_box(Vector3(0.28, 0.28, 0.28), Vector3(0.0, 1.50, 0.0), skin_mat)
	_box(Vector3(0.32, 0.15, 0.32), Vector3(0.0, 1.66, 0.0), hat_mat)
	_box(Vector3(0.34, 0.04, 0.40), Vector3(0.0, 1.60, -0.04), hat_mat)

	_hold_anchor = Node3D.new()
	_hold_anchor.position = Vector3(0.0, 1.08, -0.46)
	_visual_root.add_child(_hold_anchor)

	_name_label = Label3D.new()
	_name_label.position = Vector3(0.0, 2.02, 0.0)
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.pixel_size = 0.0042
	_name_label.font_size = 36
	_name_label.text = worker_label
	_name_label.modulate = Color(0.72, 1.0, 0.84, 1.0)
	_name_label.outline_size = 6
	_name_label.outline_modulate = Color(0.04, 0.10, 0.07, 0.95)
	add_child(_name_label)


func _physics_process(delta: float) -> void:
	if not is_powered:
		return
	if NetworkManager.is_online and not NetworkManager.is_host():
		return

	if carried_item != null and is_instance_valid(carried_item) and _hold_anchor != null:
		carried_item.global_position = _hold_anchor.global_position
		carried_item.global_rotation = Vector3(0.0, global_rotation.y, 0.0)

	var moving: bool = false
	match state:
		State.IDLE:
			_scan_cooldown -= delta
			if _scan_cooldown <= 0.0:
				_scan_cooldown = 0.55
				_find_next_task()
		State.MOVING_TO_ITEM:
			if target_item == null or not is_instance_valid(target_item) or target_item.is_carried or target_item.is_on_cart:
				_release_target()
				_clear_path()
				state = State.IDLE
				return
			moving = true
			if _follow_path_toward(target_item.global_position, pickup_range, delta):
				_pick_up_target()
		State.MOVING_TO_STATION:
			if target_station == null or not is_instance_valid(target_station) or carried_item == null or not is_instance_valid(carried_item):
				carried_item = null
				_clear_path()
				state = State.RETURNING_HOME
				return
			moving = true
			if _follow_path_toward(target_station.global_position, station_range, delta):
				_deliver_item()
		State.RETURNING_HOME:
			moving = true
			if _follow_path_toward(home_position, 0.45, delta):
				_clear_path()
				state = State.IDLE

	if _visual_root != null:
		if moving:
			_walk_bob += delta * 10.0
			_visual_root.position.y = absf(sin(_walk_bob)) * 0.06
		else:
			_visual_root.position.y = move_toward(_visual_root.position.y, 0.0, 1.5 * delta)


func _find_next_task() -> void:
	var candidates: Array[Node] = []
	if _items_root != null and is_instance_valid(_items_root):
		candidates.append_array(_items_root.get_children())
	for n in get_tree().get_nodes_in_group(&"spawned_orders"):
		if not candidates.has(n):
			candidates.append(n)

	# Priority: Trash -> Loose Product -> Sealed Package
	var best_item: CarryableItem = null
	var best_pri: int = 99
	var best_dist: float = 99999.0
	var best_mode: StringName = &""
	var best_station: Node3D = null

	for node in candidates:
		if not (node is CarryableItem):
			continue
		var item: CarryableItem = node
		if item.zone_id != zone_id or item.is_carried or item.is_on_cart or item.claimed_by_agv != null:
			continue
		if item.item_data == null:
			continue
		var pri: int = 99
		var mode: StringName = &""
		var station: Node3D = null
		match item.item_data.kind:
			CarryableData.ItemKind.TRASH:
				if _trash_bin != null and is_instance_valid(_trash_bin):
					pri = 0
					mode = &"trash"
					station = _trash_bin
			CarryableData.ItemKind.LOOSE_PRODUCT:
				if _open_box != null and is_instance_valid(_open_box):
					pri = 1
					mode = &"pack"
					station = _open_box
			CarryableData.ItemKind.SEALED_PACKAGE:
				if _dock != null and is_instance_valid(_dock):
					pri = 2
					mode = &"ship"
					station = _dock
		if station == null:
			continue
		var d: float = Vector2(item.global_position.x - global_position.x, item.global_position.z - global_position.z).length()
		if pri < best_pri or (pri == best_pri and d < best_dist):
			best_pri = pri
			best_dist = d
			best_item = item
			best_mode = mode
			best_station = station

	if best_item != null:
		target_item = best_item
		target_item.claimed_by_agv = self
		target_mode = best_mode
		target_station = best_station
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
	AudioManager.play_sfx(&"pickup_light", -11.0, 0.08)
	_clear_path()
	state = State.MOVING_TO_STATION


func _deliver_item() -> void:
	var item: CarryableItem = carried_item
	carried_item = null
	if item == null or not is_instance_valid(item):
		state = State.IDLE
		return
	match target_mode:
		&"trash":
			var d: CarryableData = item.item_data
			var z: StringName = item.zone_id if item.zone_id != &"" else zone_id
			item.notify_consumed()
			item.queue_free()
			var earned: int = EconomyManager.add_money(d.payout, false)
			ProgressionManager.increment_stat("trash_cleared", 1)
			EventBus.trash_disposed.emit(earned, z)
		&"pack":
			if _open_box != null and is_instance_valid(_open_box):
				var pcol: Color = item.item_data.box_color if item.item_data != null else Color(0.28, 0.56, 0.88)
				item.notify_consumed()
				item.queue_free()
				_open_box.pack_item_direct(pcol)
		&"ship":
			if _dock != null and is_instance_valid(_dock):
				_dock.ship_item_direct(item, true)
	target_station = null
	target_mode = &""
	_clear_path()
	state = State.IDLE
	_scan_cooldown = 0.45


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
	if _drive_toward(active_target, stop_dist if is_last else 0.45, delta):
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
	rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(8.5 * delta, 0.0, 1.0))
	return false


func _box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	_visual_root.add_child(mi)
	return mi


func _mat(c: Color, rough: float, emission_strength: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emission_strength > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission_strength
	return m
