class_name GridPathfinder
extends RefCounted
## Lightweight BFS pathfinder on the 2m x 2m ZoneLayoutGenerator cell grid.
## Used by AGVRobot and NPCWorker to steer around corners and racks in L/T/Cross/Z layouts.

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]


static func find_world_path(
	zone_node: Node3D,
	start_world: Vector3,
	goal_world: Vector3,
	walkable_cells: Dictionary,
	fallback_cells: Dictionary = {}
) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if zone_node == null or (walkable_cells.is_empty() and fallback_cells.is_empty()):
		out.append(goal_world)
		return out

	var nav: Dictionary = walkable_cells if not walkable_cells.is_empty() else fallback_cells
	var start_local: Vector3 = zone_node.to_local(start_world)
	var goal_local: Vector3 = zone_node.to_local(goal_world)
	var start_cell: Vector2i = _world_local_to_cell(start_local)
	var goal_cell: Vector2i = _world_local_to_cell(goal_local)

	if not nav.has(start_cell):
		start_cell = _nearest_cell(start_cell, nav)
	if not nav.has(goal_cell):
		goal_cell = _nearest_cell(goal_cell, nav)

	if start_cell == goal_cell:
		out.append(goal_world)
		return out

	var came_from: Dictionary = {start_cell: start_cell}
	var queue: Array[Vector2i] = [start_cell]
	var head: int = 0
	var found: bool = false
	var max_visit: int = 360

	while head < queue.size() and head < max_visit:
		var curr: Vector2i = queue[head]
		head += 1
		if curr == goal_cell:
			found = true
			break
		for d in DIRS:
			var nxt: Vector2i = curr + d
			if not came_from.has(nxt) and nav.has(nxt):
				came_from[nxt] = curr
				queue.append(nxt)

	if not found:
		if not fallback_cells.is_empty() and nav != fallback_cells:
			return find_world_path(zone_node, start_world, goal_world, fallback_cells, {})
		out.append(goal_world)
		return out

	var rev: Array[Vector2i] = []
	var step: Vector2i = goal_cell
	while step != start_cell:
		rev.append(step)
		step = came_from[step]
	rev.reverse()

	for i in range(rev.size()):
		if i == rev.size() - 1:
			out.append(goal_world)
		else:
			var lp: Vector3 = ZoneLayoutGenerator.cell_to_local(rev[i])
			var wp: Vector3 = zone_node.to_global(lp)
			wp.y = goal_world.y
			out.append(wp)
	return out


static func _world_local_to_cell(local_pos: Vector3) -> Vector2i:
	var cs: float = ZoneLayoutGenerator.CELL_SIZE
	return Vector2i(int(round(local_pos.x / cs)), int(round(local_pos.z / cs)))


static func _nearest_cell(target: Vector2i, cells: Dictionary) -> Vector2i:
	var best: Vector2i = target
	var best_d: int = 999999
	for key in cells.keys():
		var c: Vector2i = key
		var d: int = abs(c.x - target.x) + abs(c.y - target.y)
		if d < best_d:
			best_d = d
			best = c
	return best
