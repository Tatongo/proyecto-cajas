class_name ProceduralZoneBuilder
extends RefCounted
## Builds complete Option-3 stylized 3D WarehouseZones procedurally from ZoneData + deterministic seed.
## Guarantees exact fixed surface area, watertight merged perimeter walls, non-overlapping stations,
## randomized initial item placements (exact counts), automation lines, AGVs, and the outdoor park.

const CELL_SIZE: float = ZoneLayoutGenerator.CELL_SIZE
const WALL_HEIGHT: float = 5.2
const WALL_THICK: float = 0.18
const WALL_HALF: float = 0.09

const MAT_DIRTY: Material = preload("res://assets/materials/mat_concrete_dirty.tres")
const MAT_CLEAN: Material = preload("res://assets/materials/mat_concrete_clean.tres")
const MAT_WALL: Material = preload("res://assets/materials/mat_wall_warehouse.tres")
const MAT_ROOF: Material = preload("res://assets/materials/mat_roof_panel.tres")
const MAT_TRUSS: Material = preload("res://assets/materials/mat_truss_steel.tres")
const MAT_GLASS: Material = preload("res://assets/materials/mat_window_glass.tres")
const MAT_HAZ: Material = preload("res://assets/materials/mat_hazard_stripe.tres")
const MAT_WOOD: Material = preload("res://assets/materials/mat_wood_pallet.tres")
const MAT_ASPHALT: Material = preload("res://assets/materials/mat_asphalt.tres")
const MAT_GRASS: Material = preload("res://assets/materials/mat_grass_planter.tres")
const MAT_RAIL_GLASS: Material = preload("res://assets/materials/mat_glass_railing.tres")
const MAT_YELLOW: Material = preload("res://assets/materials/mat_hazard_yellow.tres")
const MAT_BLUE: Material = preload("res://assets/materials/mat_rack_blue.tres")
const MAT_ORANGE: Material = preload("res://assets/materials/mat_rack_orange.tres")
const MAT_SHUTTER_PARK: Material = preload("res://assets/materials/mat_shutter_park.tres")

const SC_TRASH_BIN: PackedScene = preload("res://src/logistics/trash_bin.tscn")
const SC_OPEN_BOX: PackedScene = preload("res://src/logistics/open_shipping_box.tscn")
const SC_DOCK: PackedScene = preload("res://src/logistics/shipping_dock.tscn")
const SC_HAND_TRUCK: PackedScene = preload("res://src/logistics/hand_truck.tscn")
const SC_FORKLIFT: PackedScene = preload("res://src/logistics/forklift.tscn")
const SC_CARRY_BOX: PackedScene = preload("res://src/logistics/carryable_box.tscn")
const SC_BUILD_PAD: PackedScene = preload("res://src/world/build_pad.tscn")
const SC_GATE: PackedScene = preload("res://src/world/shutter_gate.tscn")
const SC_RACK: PackedScene = preload("res://src/world/props/warehouse_rack.tscn")
const SC_PALLET: PackedScene = preload("res://src/world/props/wood_pallet.tscn")
const SC_LAMP: PackedScene = preload("res://assets/models/pendant_lamp.glb")
const SC_JACK: PackedScene = preload("res://assets/models/pallet_jack_prop.glb")
const SC_CONV: PackedScene = preload("res://src/automation/conveyor_belt.tscn")
const SC_SCAN: PackedScene = preload("res://src/automation/auto_scanner.tscn")
const SC_SORT: PackedScene = preload("res://src/automation/sorter_diverter.tscn")
const SC_AGV: PackedScene = preload("res://src/automation/agv_robot.tscn")
const SC_TRUCK: PackedScene = preload("res://src/automation/delivery_truck.tscn")
const SC_TREE: PackedScene = preload("res://assets/models/lowpoly_tree.glb")
const SC_STREET_LAMP: PackedScene = preload("res://assets/models/street_lamp.glb")

const SCR_ORDER_SPAWNER: Script = preload("res://src/logistics/order_spawner.gd")
const SCR_ACTIVATOR: Script = preload("res://src/world/upgrade_activator.gd")
const SCR_PARK_TERMINAL: Script = preload("res://src/world/park_terminal.gd")

const ITEM_TRASH: CarryableData = preload("res://data/items/trash_cardboard.tres")
const ITEM_LOOSE: CarryableData = preload("res://data/items/loose_item_small.tres")
const ITEM_EXPRESS: CarryableData = preload("res://data/items/parcel_express.tres")
const ITEM_FRAGILE: CarryableData = preload("res://data/items/parcel_fragile.tres")
const ITEM_MACHINERY: CarryableData = preload("res://data/items/crate_machinery.tres")

const UP_PARK_BEAU: UpgradeData = preload("res://data/upgrades/park_beautify.tres")
const UP_PARK_EXP: UpgradeData = preload("res://data/upgrades/park_express_hub.tres")
const UP_PARK_ROB: UpgradeData = preload("res://data/upgrades/park_robotics_hub.tres")


static func build_zone(zone_data: ZoneData, run_seed: int, world_origin: Vector3) -> WarehouseZone:
	if zone_data.is_outdoor_park:
		return build_outdoor_park(zone_data, run_seed, world_origin)
	return build_indoor_zone(zone_data, run_seed, world_origin)


static func build_indoor_zone(zone_data: ZoneData, run_seed: int, world_origin: Vector3) -> WarehouseZone:
	var layout: Dictionary = ZoneLayoutGenerator.generate_layout(zone_data, run_seed)
	var rng := RandomNumberGenerator.new()
	var seed_str: String = "%d:%s:place" % [run_seed, String(zone_data.id)]
	rng.seed = int(abs(seed_str.hash())) + 101

	var zone := WarehouseZone.new()
	zone.name = "Zone_%02d_%s" % [zone_data.zone_index + 1, zone_data.short_tag]
	zone.position = world_origin
	zone.zone_data = zone_data
	zone.remodel_upgrade_id = zone_data.remodel_upgrade.id if zone_data.remodel_upgrade != null else &""
	zone.clean_floor_material = MAT_CLEAN
	zone.lights_group_path = NodePath("CeilingLights")

	var exit_local: Vector3 = layout["exit_local_pos"]
	zone.layout_info = {
		"zone_id": zone_data.id,
		"shape_id": layout["shape_id"],
		"shape_name": layout["shape_name"],
		"area_m2": layout["area_m2"],
		"world_origin": world_origin,
		"rects": layout["rects"],
		"exit_world_pos": world_origin + exit_local,
		"min_x": layout["min_x"],
		"max_x": layout["max_x"],
		"min_z": layout["min_z"],
		"max_z": layout["max_z"],
	}

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = zone_data.accent_color
	accent_mat.roughness = 0.48
	accent_mat.metallic = 0.08

	var structure := Node3D.new()
	structure.name = "Structure"
	zone.add_child(structure)

	var lights_root := Node3D.new()
	lights_root.name = "CeilingLights"
	zone.add_child(lights_root)

	var props_root := Node3D.new()
	props_root.name = "Props"
	zone.add_child(props_root)

	var racks_root := Node3D.new()
	racks_root.name = "Racks"
	zone.add_child(racks_root)

	var stations_root := Node3D.new()
	stations_root.name = "Stations"
	zone.add_child(stations_root)

	var items_root := Node3D.new()
	items_root.name = "InitialItems"
	zone.add_child(items_root)

	var cells: Dictionary = layout["cells"]
	var rects: Array[Rect2i] = layout["rects"]
	var corridor: Dictionary = layout["corridor_cells"]
	var min_z: int = int(layout["min_z"])
	var exit_cx: int = int(layout["exit_cx"])

	# 1. Floors, flat corrugated roofs, steel cross-beams, pendant lamps & OmniLights per rect
	var r_idx: int = 0
	for r in rects:
		r_idx += 1
		var rw: float = float(r.size.x) * CELL_SIZE
		var rd: float = float(r.size.y) * CELL_SIZE
		var rcx: float = (float(r.position.x) + float(r.size.x) * 0.5) * CELL_SIZE
		var rcz: float = (float(r.position.y) + float(r.size.y) * 0.5) * CELL_SIZE

		var floor_body := _add_static_box(
			structure,
			"Floor_%d" % r_idx,
			Vector3(rcx, -0.1, rcz),
			Vector3(rw, 0.2, rd),
			MAT_DIRTY,
			1
		)
		var fmesh: MeshInstance3D = floor_body.get_node_or_null("Mesh") as MeshInstance3D
		if fmesh != null:
			zone.remodel_floor_meshes.append(fmesh)

		# Roof deck (slight overlap of 0.16 avoids hairline seams between adjacent rects)
		_add_mesh_box(
			structure,
			"Roof_%d" % r_idx,
			Vector3(rcx, WALL_HEIGHT + 0.08, rcz),
			Vector3(rw + 0.16, 0.16, rd + 0.16),
			MAT_ROOF
		)

		# Cross steel trusses every 4m along Z
		var bz: float = float(r.position.y) * CELL_SIZE + 2.0
		var b_i: int = 0
		while bz < float(r.end.y) * CELL_SIZE - 0.8:
			b_i += 1
			_add_mesh_box(
				structure,
				"Beam_%d_%d" % [r_idx, b_i],
				Vector3(rcx, 4.82, bz),
				Vector3(rw - 0.2, 0.2, 0.18),
				MAT_TRUSS
			)
			bz += 4.0

		# Pendant lamps & OmniLight3Ds spaced cleanly inside each rect
		var cols: int = maxi(1, int(round(rw / 6.5)))
		var rows: int = maxi(1, int(round(rd / 6.5)))
		for lx_i in range(cols):
			for lz_i in range(rows):
				var lx: float = float(r.position.x) * CELL_SIZE + rw * (float(lx_i) + 0.5) / float(cols)
				var lz: float = float(r.position.y) * CELL_SIZE + rd * (float(lz_i) + 0.5) / float(rows)
				var lamp: Node3D = SC_LAMP.instantiate() as Node3D
				lamp.position = Vector3(lx, 4.92, lz)
				props_root.add_child(lamp)

				var omni := OmniLight3D.new()
				omni.name = "Light_%d_%d_%d" % [r_idx, lx_i, lz_i]
				omni.position = Vector3(lx, 3.85, lz)
				omni.light_color = Color(1.0, 0.91, 0.76, 1.0)
				omni.light_energy = 0.95
				omni.omni_range = 12.5
				lights_root.add_child(omni)

	# 2. Watertight perimeter walls with merged collinear edges + accent strip + clerestory glass
	_build_perimeter_walls(structure, cells, accent_mat, min_z, exit_cx, zone_data.zone_index > 0, zone_data.next_zone_id != &"", zone_data.display_name)

	# 3. Subtle hazard walkway stripes along entry-to-exit corridor edges
	var st_i: int = 0
	for cz in range(min_z, 0):
		var c_key_l := Vector2i(-1, cz)
		var c_key_r := Vector2i(0, cz)
		if corridor.has(c_key_l) and corridor.has(c_key_r):
			st_i += 1
			var zp: float = (float(cz) + 0.5) * CELL_SIZE
			_add_mesh_box(structure, "LaneL_%d" % st_i, Vector3(-2.0, 0.009, zp), Vector3(0.18, 0.016, CELL_SIZE), MAT_HAZ)
			_add_mesh_box(structure, "LaneR_%d" % st_i, Vector3(2.0, 0.009, zp), Vector3(0.18, 0.016, CELL_SIZE), MAT_HAZ)

	# 4. Reserve portal clearances & player spawn
	var occupied: Dictionary = {}
	for dx in [-1, 0]:
		occupied[Vector2i(dx, -1)] = true
		occupied[Vector2i(dx, -2)] = true
	if zone_data.next_zone_id != &"":
		for dx in [-1, 0]:
			occupied[Vector2i(exit_cx + dx, min_z)] = true
			occupied[Vector2i(exit_cx + dx, min_z + 1)] = true
		# Keep switch pier cell free for yellow button box
		occupied[Vector2i(exit_cx + 1, min_z)] = true

	# 5. Mount exit ShutterGate on back wall
	if zone_data.next_zone_id != &"" and zone_data.exit_gate_upgrade != null:
		var gate: Node3D = SC_GATE.instantiate() as Node3D
		gate.name = "ShutterGate_%s" % String(zone_data.next_zone_id)
		gate.position = exit_local + Vector3(0.0, 0.0, 0.22)
		gate.set("gate_title", zone_data.exit_gate_title)
		gate.set("unlock_upgrade", zone_data.exit_gate_upgrade)
		gate.set("target_zone_id", zone_data.next_zone_id)
		if zone_data.next_zone_id == &"zone_09":
			gate.set("front_material", MAT_SHUTTER_PARK)
		zone.add_child(gate)

	# 6. Collect free candidate cells for randomized placement
	var free_cells: Array[Vector2i] = []
	for key in cells.keys():
		var c: Vector2i = key
		if not occupied.has(c) and not corridor.has(c):
			free_cells.append(c)
	_shuffle_vec2i(free_cells, rng)

	# 7. Place randomized straight ConveyorLine + AutoScanner (+ optional Express Sorter branch!)
	var desired_len: int = 3 if zone_data.zone_index == 0 else 4
	var conv_placed: Dictionary = _place_conveyor_line(zone, stations_root, items_root, zone_data, cells, occupied, corridor, rng, desired_len)

	# Re-build shuffled free cells excluding conveyor line
	free_cells.clear()
	for key in cells.keys():
		var c: Vector2i = key
		if not occupied.has(c) and not corridor.has(c):
			free_cells.append(c)
	_shuffle_vec2i(free_cells, rng)

	# 8. Place mandatory interactive stations in randomized valid spots
	# ShippingDock (main)
	var dock_cell: Vector2i = _take_free_cell(free_cells, occupied, cells, 1)
	var main_dock: ShippingDock = SC_DOCK.instantiate() as ShippingDock
	main_dock.name = "ShippingDock_Main"
	main_dock.position = ZoneLayoutGenerator.cell_to_local(dock_cell)
	main_dock.zone_id = zone_data.id
	main_dock.dock_label = "DESPACHO " + zone_data.short_tag
	stations_root.add_child(main_dock)
	occupied[dock_cell] = true

	# TrashBin
	var trash_cell: Vector2i = _take_distant_cell(free_cells, occupied, [dock_cell], 2)
	var trash_bin: TrashBin = SC_TRASH_BIN.instantiate() as TrashBin
	trash_bin.name = "TrashBin"
	trash_bin.position = ZoneLayoutGenerator.cell_to_local(trash_cell)
	trash_bin.rotation.y = _face_center_yaw(trash_bin.position, cells)
	trash_bin.zone_id = zone_data.id
	stations_root.add_child(trash_bin)
	occupied[trash_cell] = true

	var used_station_cells: Array[Vector2i] = [dock_cell, trash_cell]

	# PackingTable + OpenShippingBox if zone has loose items
	var open_box: OpenShippingBox = null
	if zone_data.initial_loose_count > 0:
		var pack_cell: Vector2i = _take_distant_cell(free_cells, occupied, used_station_cells, 2)
		var p_pos: Vector3 = ZoneLayoutGenerator.cell_to_local(pack_cell)
		_build_packing_table(stations_root, p_pos)
		open_box = SC_OPEN_BOX.instantiate() as OpenShippingBox
		open_box.name = "OpenShippingBox"
		open_box.position = p_pos + Vector3(0.0, 0.85, 0.0)
		open_box.zone_id = zone_data.id
		stations_root.add_child(open_box)
		occupied[pack_cell] = true
		used_station_cells.append(pack_cell)

	# Physical HandTruck in Zone 1
	if zone_data.has_hand_truck:
		var ht_cell: Vector2i = _take_distant_cell(free_cells, occupied, used_station_cells, 1)
		var ht: HandTruck = SC_HAND_TRUCK.instantiate() as HandTruck
		ht.name = "HandTruck"
		ht.position = ZoneLayoutGenerator.cell_to_local(ht_cell)
		ht.rotation.y = _face_center_yaw(ht.position, cells)
		stations_root.add_child(ht)
		occupied[ht_cell] = true
		used_station_cells.append(ht_cell)

	# Drivable Electric Forklift in Sector E
	if zone_data.has_forklift:
		var fl_cell: Vector2i = _take_interior_cell(free_cells, occupied, cells, used_station_cells, 2)
		var fl: Forklift = SC_FORKLIFT.instantiate() as Forklift
		fl.name = "Forklift"
		fl.position = ZoneLayoutGenerator.cell_to_local(fl_cell) + Vector3(0.0, 0.02, 0.0)
		fl.rotation.y = _face_center_yaw(fl.position, cells) + PI
		stations_root.add_child(fl)
		occupied[fl_cell] = true
		used_station_cells.append(fl_cell)

	# BuildPads for upgrades (well spaced, clear of corridor)
	var pad_upgrades: Array[UpgradeData] = []
	for u in [zone_data.remodel_upgrade, zone_data.tool_upgrade, zone_data.staff_upgrade, zone_data.conveyor_upgrade, zone_data.agv_upgrade]:
		if u != null:
			pad_upgrades.append(u)
	_shuffle_generic(pad_upgrades, rng)

	var pad_cells: Array[Vector2i] = []
	for u in pad_upgrades:
		var pcell: Vector2i = _take_distant_cell(free_cells, occupied, used_station_cells + pad_cells, 2)
		var pad: BuildPad = SC_BUILD_PAD.instantiate() as BuildPad
		pad.name = "BuildPad_%s" % String(u.id)
		pad.position = ZoneLayoutGenerator.cell_to_local(pcell)
		pad.upgrade_data = u
		stations_root.add_child(pad)
		occupied[pcell] = true
		pad_cells.append(pcell)

	# 9. AGV Fleet inside UpgradeActivator
	var spawned_agvs: Array[AGVRobot] = []
	if zone_data.agv_upgrade != null and zone_data.agv_count > 0:
		var agv_group := Node3D.new()
		agv_group.name = "AGVGroup"
		agv_group.set_script(SCR_ACTIVATOR)
		agv_group.set("required_upgrade_id", zone_data.agv_upgrade.id)
		zone.add_child(agv_group)
		for a_i in range(zone_data.agv_count):
			var acell: Vector2i = _take_free_cell(free_cells, occupied, cells, 0)
			var agv: AGVRobot = SC_AGV.instantiate() as AGVRobot
			agv.name = "AGV_%02d" % (zone_data.agv_start_number + a_i)
			agv.position = ZoneLayoutGenerator.cell_to_local(acell)
			agv.robot_label = "AGV-%02d" % (zone_data.agv_start_number + a_i)
			agv.zone_id = zone_data.id
			agv.search_radius = 34.0
			agv.target_dock_path = NodePath("../../Stations/ShippingDock_Main")
			agv.items_root_path = NodePath("../../InitialItems")
			agv_group.add_child(agv)
			spawned_agvs.append(agv)
			occupied[acell] = true

	# 10. If conveyor failed to find a spot (ultra-rare fallback), add standalone OrderSpawner
	if not bool(conv_placed.get("has_spawner", false)):
		var sp_cell: Vector2i = _take_free_cell(free_cells, occupied, cells, 0)
		_add_order_spawner(stations_root, items_root, zone_data, ZoneLayoutGenerator.cell_to_local(sp_cell) + Vector3(0, 0.72, 0))
		occupied[sp_cell] = true

	# 11. Decorative racks along free perimeter edges + pallet jack prop
	var rack_limit: int = clampi(int(round(zone_data.target_area_m2 / 65.0)), 3, 10)
	var rack_candidates: Array[Dictionary] = []
	for key in cells.keys():
		var c: Vector2i = key
		if occupied.has(c) or corridor.has(c):
			continue
		if not cells.has(c + Vector2i(-1, 0)):
			rack_candidates.append({"c": c, "yaw": 0.0, "off": Vector3(-0.32, 0.0, 0.0)})
		elif not cells.has(c + Vector2i(1, 0)):
			rack_candidates.append({"c": c, "yaw": PI, "off": Vector3(0.32, 0.0, 0.0)})
	_shuffle_generic(rack_candidates, rng)
	var placed_racks: Array[Vector2i] = []
	for rc in rack_candidates:
		if placed_racks.size() >= rack_limit:
			break
		var c: Vector2i = rc["c"]
		var too_close: bool = false
		for pr in placed_racks:
			if abs(pr.x - c.x) + abs(pr.y - c.y) < 2:
				too_close = true
				break
		if too_close:
			continue
		var rack: Node3D = SC_RACK.instantiate() as Node3D
		rack.name = "Rack_%d" % (placed_racks.size() + 1)
		rack.position = ZoneLayoutGenerator.cell_to_local(c) + rc["off"]
		rack.rotation.y = float(rc["yaw"])
		racks_root.add_child(rack)
		occupied[c] = true
		placed_racks.append(c)

	# 11b. Build walkable cell map excluding racks and conveyor segments for BFS AGV/NPC pathfinding
	var blocked_nav: Dictionary = {}
	for pr in placed_racks:
		blocked_nav[pr] = true
	for cvc in conv_placed.get("cells", []):
		blocked_nav[cvc] = true
	var walkable_cells: Dictionary = {}
	for key in cells.keys():
		if not blocked_nav.has(key):
			walkable_cells[key] = true
	for agv in spawned_agvs:
		agv.configure_navigation(zone, walkable_cells, cells)

	# 11c. Hireable NPC helper worker inside UpgradeActivator (Zone 1 & Zone 4)
	if zone_data.staff_upgrade != null:
		var staff_group := Node3D.new()
		staff_group.name = "StaffGroup"
		staff_group.set_script(SCR_ACTIVATOR)
		staff_group.set("required_upgrade_id", zone_data.staff_upgrade.id)
		zone.add_child(staff_group)
		var wcell: Vector2i = _take_free_cell(free_cells, occupied, cells, 1)
		var npc := NPCWorker.new()
		npc.name = "NPCWorker_%s" % zone_data.short_tag
		npc.position = ZoneLayoutGenerator.cell_to_local(wcell)
		var w_col := Color(0.18, 0.78, 0.48, 1.0) if zone_data.zone_index == 0 else Color(0.22, 0.62, 0.96, 1.0)
		npc.setup_worker(
			"Operario %s" % zone_data.short_tag,
			zone_data.id,
			items_root,
			trash_bin,
			open_box,
			main_dock,
			zone,
			walkable_cells,
			cells,
			w_col
		)
		staff_group.add_child(npc)
		occupied[wcell] = true

	# 12. Optional pallet jack prop in a spare corner
	var jack_spots: Array[Vector2i] = []
	for key in cells.keys():
		var c: Vector2i = key
		if not occupied.has(c) and not corridor.has(c):
			jack_spots.append(c)
	_shuffle_vec2i(jack_spots, rng)
	if not jack_spots.is_empty():
		var jc: Vector2i = jack_spots.pop_back()
		var jack: Node3D = SC_JACK.instantiate() as Node3D
		jack.name = "PalletJackProp"
		jack.position = ZoneLayoutGenerator.cell_to_local(jc)
		jack.rotation.y = rng.randf_range(0.0, TAU)
		props_root.add_child(jack)
		occupied[jc] = true

	# 12b. Elevated inter-zone transfer conveyor gantry connecting adjacent indoor halls
	if zone_data.next_zone_id != &"" and zone_data.next_zone_id != &"zone_09":
		_build_interzone_bridge(structure, exit_local, accent_mat)

	# 13. Exact-count randomized initial items (scaled 3x in Titanic mode, skipping cleared persistent IDs deterministically)
	var mult: int = ProgressionManager.get_clutter_multiplier()
	var spawn_specs: Array[Dictionary] = []
	var trash_seq: int = 0
	var loose_seq: int = 0
	var backlog_seq: int = 0
	for _m in range(mult):
		for t_i in range(zone_data.initial_trash_count):
			trash_seq += 1
			spawn_specs.append({"data": ITEM_TRASH, "backlog": false, "variant": trash_seq % 2, "tag": "Trash_%d" % trash_seq})
		for l_i in range(zone_data.initial_loose_count):
			loose_seq += 1
			spawn_specs.append({"data": ITEM_LOOSE, "backlog": false, "variant": 0, "tag": "Loose_%d" % loose_seq})
		for b_i in range(zone_data.backlog_items.size()):
			backlog_seq += 1
			spawn_specs.append({"data": zone_data.backlog_items[b_i], "backlog": true, "variant": 0, "tag": "Backlog_%d" % backlog_seq})
	_shuffle_generic(spawn_specs, rng)

	# Include corridor cells EXCEPT spawn clearance for clutter scattering so items feel organic
	var base_clutter_cells: Array[Vector2i] = []
	for key in cells.keys():
		var c: Vector2i = key
		if occupied.has(c):
			continue
		if c.y >= -1 and abs(c.x) <= 1:
			continue
		base_clutter_cells.append(c)
	_shuffle_vec2i(base_clutter_cells, rng)
	var clutter_cells: Array[Vector2i] = base_clutter_cells.duplicate()
	var cycle_idx: int = 0
	var quad_offsets: Array[Vector2] = [
		Vector2(-0.42, -0.42), Vector2(0.42, -0.42), Vector2(-0.42, 0.42), Vector2(0.42, 0.42),
	]

	for spec in spawn_specs:
		var item_data: CarryableData = spec["data"]
		if item_data == null:
			continue
		var cell: Vector2i
		var qoff := Vector2.ZERO
		if not clutter_cells.is_empty():
			cell = clutter_cells.pop_back()
		elif not base_clutter_cells.is_empty():
			cell = base_clutter_cells[cycle_idx % base_clutter_cells.size()]
			qoff = quad_offsets[(cycle_idx / maxi(1, base_clutter_cells.size()) + 1) % quad_offsets.size()]
			cycle_idx += 1
		else:
			cell = Vector2i(0, -3)

		var pos: Vector3 = ZoneLayoutGenerator.cell_to_local(cell) + Vector3(
			qoff.x + rng.randf_range(-0.22, 0.22),
			0.0,
			qoff.y + rng.randf_range(-0.22, 0.22)
		)
		var yaw: float = rng.randf_range(0.0, TAU)
		var pid: String = "%s:%s" % [String(zone_data.id), String(spec["tag"])]

		# Always consume RNG BEFORE checking cleared_item_ids so remaining items never shift on reload!
		if ProgressionManager.is_item_cleared(pid):
			continue

		var drop_y: float = item_data.mesh_size.y * 0.5 + 0.08
		if item_data.kind == CarryableData.ItemKind.SEALED_PACKAGE and item_data.size_tier >= CarryableData.SizeTier.HEAVY:
			var pal: Node3D = SC_PALLET.instantiate() as Node3D
			pal.position = Vector3(pos.x, 0.0, pos.z)
			pal.rotation.y = yaw
			props_root.add_child(pal)
			drop_y = item_data.mesh_size.y * 0.5 + 0.16
		elif item_data.kind == CarryableData.ItemKind.TRASH:
			drop_y = 0.16

		var box: CarryableItem = SC_CARRY_BOX.instantiate() as CarryableItem
		box.name = String(spec["tag"])
		box.item_data = item_data
		box.zone_id = zone_data.id
		box.is_backlog_order = bool(spec["backlog"])
		box.persistent_id = pid
		box.visual_variant = int(spec["variant"])
		box.position = Vector3(pos.x, drop_y, pos.z)
		box.rotation.y = yaw
		items_root.add_child(box)

	return zone


static func _build_interzone_bridge(parent: Node3D, exit_local: Vector3, accent_mat: Material) -> void:
	var bx: float = exit_local.x
	var bz: float = exit_local.z + 0.55
	var gantry := Node3D.new()
	gantry.name = "InterZoneTransferBridge"
	parent.add_child(gantry)
	_add_mesh_box(gantry, "Chute", Vector3(bx, 4.54, bz), Vector3(0.95, 0.22, 2.1), MAT_TRUSS)
	_add_mesh_box(gantry, "BeltTop", Vector3(bx, 4.67, bz), Vector3(0.76, 0.06, 2.14), MAT_ASPHALT)
	_add_mesh_box(gantry, "AccentL", Vector3(bx - 0.50, 4.58, bz), Vector3(0.06, 0.12, 2.12), accent_mat)
	_add_mesh_box(gantry, "AccentR", Vector3(bx + 0.50, 4.58, bz), Vector3(0.06, 0.12, 2.12), accent_mat)
	_add_mesh_box(gantry, "HangerL", Vector3(bx - 0.42, 4.92, bz + 0.55), Vector3(0.08, 0.58, 0.08), MAT_TRUSS)
	_add_mesh_box(gantry, "HangerR", Vector3(bx + 0.42, 4.92, bz + 0.55), Vector3(0.08, 0.58, 0.08), MAT_TRUSS)
	var b_lbl := Label3D.new()
	b_lbl.position = Vector3(bx, 4.92, bz + 1.08)
	b_lbl.text = "TRANSFER →"
	b_lbl.font_size = 24
	b_lbl.pixel_size = 0.004
	b_lbl.modulate = Color(0.95, 0.92, 0.68, 1)
	b_lbl.outline_size = 4
	b_lbl.outline_modulate = Color(0.08, 0.1, 0.14, 0.95)
	gantry.add_child(b_lbl)


static func build_outdoor_park(zone_data: ZoneData, run_seed: int, world_origin: Vector3) -> WarehouseZone:
	var layout: Dictionary = ZoneLayoutGenerator.generate_layout(zone_data, run_seed)
	var variant: String = String(layout.get("park_variant", "CLASSIC"))
	var rng := RandomNumberGenerator.new()
	var seed_str: String = "%d:%s:park" % [run_seed, String(zone_data.id)]
	rng.seed = int(abs(seed_str.hash())) + 707

	var zone := WarehouseZone.new()
	zone.name = "Zone_09_PK"
	zone.position = world_origin
	zone.zone_data = zone_data
	zone.remodel_upgrade_id = &""
	zone.layout_info = {
		"zone_id": zone_data.id,
		"shape_id": layout["shape_id"],
		"shape_name": layout["shape_name"],
		"area_m2": layout["area_m2"],
		"world_origin": world_origin,
		"rects": layout["rects"],
		"exit_world_pos": world_origin + Vector3(0.0, 0.0, -38.0),
		"min_x": -13,
		"max_x": 13,
		"min_z": -19,
		"max_z": 0,
	}

	var flip: float = -1.0 if variant == "MIRRORED" else 1.0
	var exp_z: float = -12.5 if variant == "STAGGERED" else -14.0
	var rob_z: float = -16.5 if variant == "STAGGERED" else -14.0
	var exp_x: float = -15.0 * flip
	var rob_x: float = 15.0 * flip

	# Exact 52m x 38m = 1976 m² asphalt ground
	_add_static_box(zone, "Ground", Vector3(0.0, -0.1, -19.0), Vector3(52.0, 0.2, 38.0), MAT_ASPHALT, 1)
	_add_static_box(zone, "FenceBack", Vector3(0.0, 1.1, -38.0), Vector3(52.0, 2.2, 0.35), MAT_WALL, 1)
	_add_static_box(zone, "FenceLeft", Vector3(-26.0, 1.1, -19.0), Vector3(0.35, 2.2, 38.0), MAT_WALL, 1)
	_add_static_box(zone, "FenceRight", Vector3(26.0, 1.1, -19.0), Vector3(0.35, 2.2, 38.0), MAT_WALL, 1)

	_add_mesh_box(zone, "RoadLineL", Vector3(-2.6, 0.015, -14.0), Vector3(0.22, 0.02, 28.0), MAT_YELLOW)
	_add_mesh_box(zone, "RoadLineR", Vector3(2.6, 0.015, -14.0), Vector3(0.22, 0.02, 28.0), MAT_YELLOW)

	# Street lamps
	var lamp_spots: Array = [
		Vector3(-6.5, 0, -4.0), Vector3(6.5, 0, -4.0),
		Vector3(-6.5, 0, -22.0), Vector3(6.5, 0, -22.0),
		Vector3(-20.0, 0, -27.0), Vector3(20.0, 0, -27.0),
	]
	for i in range(lamp_spots.size()):
		var sl: Node3D = SC_STREET_LAMP.instantiate() as Node3D
		var p: Vector3 = lamp_spots[i]
		sl.position = p
		sl.rotation.y = deg_to_rad(-90.0 if p.x < 0.0 else 90.0)
		zone.add_child(sl)

	# Exterior Hub Buildings with crisp fascia signage
	_build_park_hub(zone, "Hub_Express", Vector3(exp_x, 0.0, exp_z), MAT_BLUE, "NAVE EXPRESS", 5.5 * flip)
	_build_park_hub(zone, "Hub_Robotics", Vector3(rob_x, 0.0, rob_z), MAT_ORANGE, "CENTRO ROBÓTICO", -5.5 * flip)

	# BuildPads
	for pair in [
		["BuildPad_ParkBeautify", Vector3(0.0, 0.0, -5.5), UP_PARK_BEAU],
		["BuildPad_ParkExpress", Vector3(-6.8 * flip, 0.0, -7.5), UP_PARK_EXP],
		["BuildPad_ParkRobotics", Vector3(6.8 * flip, 0.0, -7.5), UP_PARK_ROB],
	]:
		var pad: BuildPad = SC_BUILD_PAD.instantiate() as BuildPad
		pad.name = String(pair[0])
		pad.position = pair[1]
		pad.upgrade_data = pair[2]
		zone.add_child(pad)

	# Park Beautify Group
	var beau := Node3D.new()
	beau.name = "ParkBeautify_Group"
	beau.set_script(SCR_ACTIVATOR)
	beau.set("required_upgrade_id", &"park_beautify")
	zone.add_child(beau)

	var tree_spots: Array = [
		Vector2(-11.5, -5.0), Vector2(11.5, -5.0), Vector2(-20.5, -6.0), Vector2(20.5, -6.0),
		Vector2(-19.5, -23.0), Vector2(19.5, -23.0), Vector2(-8.5, -25.0), Vector2(8.5, -25.0),
	]
	for i in range(tree_spots.size()):
		var tp: Vector2 = tree_spots[i]
		_add_mesh_box(beau, "Planter_%d" % i, Vector3(tp.x, 0.16, tp.y), Vector3(2.8, 0.32, 2.8), MAT_CLEAN)
		_add_mesh_box(beau, "Grass_%d" % i, Vector3(tp.x, 0.18, tp.y), Vector3(2.4, 0.36, 2.4), MAT_GRASS)
		var tr: Node3D = SC_TREE.instantiate() as Node3D
		tr.position = Vector3(tp.x, 0.32, tp.y)
		tr.rotation.y = rng.randf_range(0.0, TAU)
		beau.add_child(tr)

	_add_mesh_box(beau, "ArchL", Vector3(-4.5, 2.4, -3.2), Vector3(0.45, 4.8, 0.45), MAT_BLUE)
	_add_mesh_box(beau, "ArchR", Vector3(4.5, 2.4, -3.2), Vector3(0.45, 4.8, 0.45), MAT_BLUE)
	_add_mesh_box(beau, "ArchTop", Vector3(0.0, 4.9, -3.2), Vector3(9.4, 0.9, 0.55), MAT_ORANGE)
	var arch_sign := Label3D.new()
	arch_sign.position = Vector3(0.0, 4.9, -2.9)
	arch_sign.text = "PROYECTO CAJAS — PARQUE LOGÍSTICO"
	arch_sign.font_size = 52
	arch_sign.pixel_size = 0.007
	arch_sign.modulate = Color(1, 1, 1, 1)
	arch_sign.outline_size = 8
	arch_sign.outline_modulate = Color(0.16, 0.08, 0.02, 0.95)
	beau.add_child(arch_sign)

	# Park Express Hub Group
	var pexp := Node3D.new()
	pexp.name = "ParkExpress_Group"
	pexp.set_script(SCR_ACTIVATOR)
	pexp.set("required_upgrade_id", &"park_express_hub")
	zone.add_child(pexp)

	var exp_items := Node3D.new()
	exp_items.name = "ExpItems"
	pexp.add_child(exp_items)

	var sp_exp := Node3D.new()
	sp_exp.name = "OrderSpawner_Express"
	sp_exp.position = Vector3(-8.6 * flip, 0.72, exp_z)
	sp_exp.set_script(SCR_ORDER_SPAWNER)
	sp_exp.set("zone_id", &"zone_09_express")
	sp_exp.set("spawn_interval", 4.2)
	sp_exp.set("max_active_packages", 8)
	sp_exp.set("package_scene", SC_CARRY_BOX)
	var epool: Array[CarryableData] = [ITEM_EXPRESS]
	sp_exp.set("item_pool", epool)
	sp_exp.set("spawn_container_path", NodePath("../ExpItems"))
	sp_exp.set("required_upgrade_id", &"park_express_hub")
	pexp.add_child(sp_exp)

	var conv_yaw: float = deg_to_rad(-90.0 * flip)
	for cx in [-7.8, -5.8]:
		var cv: Node3D = SC_CONV.instantiate() as Node3D
		cv.position = Vector3(cx * flip, 0.0, exp_z)
		cv.rotation.y = conv_yaw
		pexp.add_child(cv)
	var sc_e: Node3D = SC_SCAN.instantiate() as Node3D
	sc_e.position = Vector3(-6.9 * flip, 0.0, exp_z)
	sc_e.rotation.y = deg_to_rad(90.0)
	pexp.add_child(sc_e)

	var dock_e: ShippingDock = SC_DOCK.instantiate() as ShippingDock
	dock_e.name = "ShippingDock_ExpressHub"
	dock_e.position = Vector3(-3.9 * flip, 0.0, exp_z)
	dock_e.zone_id = &"zone_09_express"
	dock_e.dock_label = "MUELLE EXPRESS"
	dock_e.express_bonus_multiplier = 1.5
	pexp.add_child(dock_e)

	var trk_e: DeliveryTruck = SC_TRUCK.instantiate() as DeliveryTruck
	trk_e.name = "DeliveryTruck_Express"
	trk_e.position = Vector3(-4.6 * flip, 0.0, exp_z - 6.2)
	trk_e.rotation.y = PI
	trk_e.zone_id = &"zone_09_express"
	trk_e.truck_title = "EXPRESS"
	trk_e.batch_size = 4
	trk_e.batch_bonus = 600
	pexp.add_child(trk_e)

	# Park Robotics Hub Group
	var prob := Node3D.new()
	prob.name = "ParkRobotics_Group"
	prob.set_script(SCR_ACTIVATOR)
	prob.set("required_upgrade_id", &"park_robotics_hub")
	zone.add_child(prob)

	var rob_items := Node3D.new()
	rob_items.name = "RobItems"
	prob.add_child(rob_items)

	var sp_rob := Node3D.new()
	sp_rob.name = "OrderSpawner_Robotics"
	sp_rob.position = Vector3(8.4 * flip, 0.55, rob_z)
	sp_rob.set_script(SCR_ORDER_SPAWNER)
	sp_rob.set("zone_id", &"zone_09_robotics")
	sp_rob.set("spawn_interval", 4.4)
	sp_rob.set("max_active_packages", 8)
	sp_rob.set("package_scene", SC_CARRY_BOX)
	var rpool: Array[CarryableData] = [ITEM_FRAGILE, ITEM_MACHINERY]
	sp_rob.set("item_pool", rpool)
	sp_rob.set("spawn_container_path", NodePath("../RobItems"))
	sp_rob.set("required_upgrade_id", &"park_robotics_hub")
	prob.add_child(sp_rob)

	var dock_r: ShippingDock = SC_DOCK.instantiate() as ShippingDock
	dock_r.name = "ShippingDock_RoboticsHub"
	dock_r.position = Vector3(3.9 * flip, 0.0, rob_z)
	dock_r.zone_id = &"zone_09_robotics"
	dock_r.dock_label = "MUELLE ROBÓTICO"
	prob.add_child(dock_r)

	for ai in range(2):
		var agv: AGVRobot = SC_AGV.instantiate() as AGVRobot
		agv.name = "AGV_%d" % (17 + ai)
		agv.position = Vector3(6.2 * flip, 0.0, rob_z + (-2.2 if ai == 0 else 2.2))
		agv.robot_label = "AGV-%d" % (17 + ai)
		agv.zone_id = &"zone_09_robotics"
		agv.target_dock_path = NodePath("../ShippingDock_RoboticsHub")
		agv.items_root_path = NodePath("../RobItems")
		prob.add_child(agv)

	var trk_r: DeliveryTruck = SC_TRUCK.instantiate() as DeliveryTruck
	trk_r.name = "DeliveryTruck_Heavy"
	trk_r.position = Vector3(4.6 * flip, 0.0, rob_z - 6.2)
	trk_r.rotation.y = PI
	trk_r.zone_id = &"zone_09_robotics"
	trk_r.truck_title = "CARGA"
	trk_r.batch_size = 4
	trk_r.batch_bonus = 950
	prob.add_child(trk_r)

	# Elevated Panoramic Control Tower / Mirador
	var tower := Node3D.new()
	tower.name = "OverlookTower"
	tower.position = Vector3(1.5 if variant == "STAGGERED" else 0.0, 0.0, -28.5)
	zone.add_child(tower)

	_add_static_box(tower, "Deck", Vector3(0.0, 5.25, 0.0), Vector3(10.0, 0.3, 5.2), MAT_CLEAN, 1)
	for cx in [-4.7, 4.7]:
		for cz in [-2.3, 2.3]:
			_add_mesh_box(tower, "Col", Vector3(cx, 2.7, cz), Vector3(0.32, 5.4, 0.32), MAT_TRUSS)
			_add_mesh_box(tower, "RPost", Vector3(cx, 6.85, cz), Vector3(0.18, 2.9, 0.18), MAT_TRUSS)
	_add_mesh_box(tower, "Canopy", Vector3(0.0, 8.35, 0.0), Vector3(10.6, 0.25, 5.8), MAT_BLUE)
	_add_mesh_box(tower, "GlassFront", Vector3(0.0, 5.82, 2.55), Vector3(9.8, 0.82, 0.08), MAT_RAIL_GLASS)
	_add_mesh_box(tower, "GlassBack", Vector3(0.0, 5.82, -2.55), Vector3(9.8, 0.82, 0.08), MAT_RAIL_GLASS)
	_add_mesh_box(tower, "GlassSide", Vector3(4.95 * flip, 5.82, 0.0), Vector3(0.08, 0.82, 5.0), MAT_RAIL_GLASS)
	_add_mesh_box(tower, "RailFront", Vector3(0.0, 6.26, 2.55), Vector3(10.0, 0.1, 0.12), MAT_YELLOW)
	_add_mesh_box(tower, "RailBack", Vector3(0.0, 6.26, -2.55), Vector3(10.0, 0.1, 0.12), MAT_YELLOW)
	_add_mesh_box(tower, "RailSide", Vector3(4.95 * flip, 6.26, 0.0), Vector3(0.12, 0.1, 5.2), MAT_YELLOW)

	# Walkable ramp climbing up from the opposite side of RailSide
	var ramp_len: float = sqrt(5.4 * 5.4 + 12.0 * 12.0)
	var ramp := _add_static_box(tower, "Ramp", Vector3(-11.0 * flip, 2.62, 0.0), Vector3(ramp_len, 0.26, 2.2), MAT_TRUSS, 1)
	ramp.rotation.z = atan2(5.4, 12.0) * flip

	# Compact side-mounted Control Tower Terminal
	var term := StaticBody3D.new()
	term.name = "ParkTerminal"
	term.position = Vector3(2.8 * flip, 5.875, 1.85)
	term.collision_layer = 5
	term.collision_mask = 0
	term.set_script(SCR_PARK_TERMINAL)
	var t_sh := CollisionShape3D.new()
	var t_bx := BoxShape3D.new()
	t_bx.size = Vector3(0.72, 0.95, 0.42)
	t_sh.shape = t_bx
	term.add_child(t_sh)
	_add_mesh_box(term, "Body", Vector3.ZERO, Vector3(0.72, 0.95, 0.42), MAT_TRUSS)
	var t_lbl := Label3D.new()
	t_lbl.position = Vector3(0.0, 0.92, 0.0)
	t_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t_lbl.pixel_size = 0.0028
	t_lbl.text = "TORRE DE CONTROL"
	t_lbl.font_size = 34
	t_lbl.modulate = Color(0.85, 0.96, 1, 1)
	t_lbl.outline_size = 5
	t_lbl.outline_modulate = Color(0.06, 0.1, 0.14, 0.95)
	term.add_child(t_lbl)
	tower.add_child(term)

	return zone


static func _build_park_hub(parent: Node3D, nm: String, pos: Vector3, fascia_mat: Material, sign_text: String, door_x: float) -> void:
	var hub := StaticBody3D.new()
	hub.name = nm
	hub.position = pos
	hub.collision_layer = 1
	hub.collision_mask = 0
	var sh := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(11.0, 5.8, 12.0)
	sh.shape = bx
	sh.position = Vector3(0.0, 2.9, 0.0)
	hub.add_child(sh)
	_add_mesh_box(hub, "Body", Vector3(0.0, 2.9, 0.0), Vector3(11.0, 5.8, 12.0), MAT_WALL)
	_add_mesh_box(hub, "Roof", Vector3(0.0, 5.95, 0.0), Vector3(11.4, 0.3, 12.4), MAT_ROOF)
	_add_mesh_box(hub, "Fascia", Vector3(0.0, 5.35, 0.0), Vector3(11.2, 0.72, 12.2), fascia_mat)
	_add_mesh_box(hub, "Door", Vector3(door_x, 1.8, 0.0), Vector3(0.2, 3.6, 3.8), MAT_TRUSS)
	var sign_lbl := Label3D.new()
	var side_sign: float = 1.0 if door_x > 0.0 else -1.0
	sign_lbl.position = Vector3(door_x + 0.24 * side_sign, 5.35, 0.0)
	sign_lbl.rotation.y = deg_to_rad(90.0 * side_sign)
	sign_lbl.text = sign_text
	sign_lbl.font_size = 56
	sign_lbl.pixel_size = 0.0072
	sign_lbl.modulate = Color(1, 0.99, 0.96, 1)
	sign_lbl.outline_size = 10
	sign_lbl.outline_modulate = Color(0.05, 0.08, 0.14, 1)
	hub.add_child(sign_lbl)
	parent.add_child(hub)


static func _build_perimeter_walls(
	parent: Node3D,
	cells: Dictionary,
	accent_mat: Material,
	min_z: int,
	exit_cx: int,
	has_entry_portal: bool,
	has_exit_portal: bool,
	zone_title: String
) -> void:
	# Group edge cells into contiguous horizontal/vertical segments for minimal draw calls
	var south_rows: Dictionary = {} # cz -> Array[int cx]
	var north_rows: Dictionary = {}
	var west_cols: Dictionary = {}  # cx -> Array[int cz]
	var east_cols: Dictionary = {}

	for key in cells.keys():
		var c: Vector2i = key
		# South (+Z face)
		if not cells.has(c + Vector2i(0, 1)):
			var is_entry_gap: bool = has_entry_portal and c.y == -1 and (c.x == -1 or c.x == 0)
			if not is_entry_gap:
				if not south_rows.has(c.y):
					south_rows[c.y] = []
				south_rows[c.y].append(c.x)
		# North (-Z face)
		if not cells.has(c + Vector2i(0, -1)):
			var is_exit_gap: bool = has_exit_portal and c.y == min_z and (c.x == exit_cx - 1 or c.x == exit_cx)
			if not is_exit_gap:
				if not north_rows.has(c.y):
					north_rows[c.y] = []
				north_rows[c.y].append(c.x)
		# West (-X face)
		if not cells.has(c + Vector2i(-1, 0)):
			if not west_cols.has(c.x):
				west_cols[c.x] = []
			west_cols[c.x].append(c.y)
		# East (+X face)
		if not cells.has(c + Vector2i(1, 0)):
			if not east_cols.has(c.x):
				east_cols[c.x] = []
			east_cols[c.x].append(c.y)

	# Build merged horizontal walls (South & North) — solid party walls for clean inter-zone sealing
	for cz_key in south_rows.keys():
		var cz: int = int(cz_key)
		for run in _contiguous_runs(south_rows[cz]):
			var x0: float = float(run[0]) * CELL_SIZE
			var x1: float = float(run[1] + 1) * CELL_SIZE
			_add_wall_segment(parent, Vector3((x0 + x1) * 0.5, 0.0, float(cz + 1) * CELL_SIZE - WALL_HALF), x1 - x0, false, false, accent_mat, -1.0)
	for cz_key in north_rows.keys():
		var cz: int = int(cz_key)
		for run in _contiguous_runs(north_rows[cz]):
			var x0: float = float(run[0]) * CELL_SIZE
			var x1: float = float(run[1] + 1) * CELL_SIZE
			_add_wall_segment(parent, Vector3((x0 + x1) * 0.5, 0.0, float(cz) * CELL_SIZE + WALL_HALF), x1 - x0, false, false, accent_mat, 1.0)

	# Build merged vertical walls (West & East) — with clerestory windows!
	for cx_key in west_cols.keys():
		var cx: int = int(cx_key)
		for run in _contiguous_runs(west_cols[cx]):
			var z0: float = float(run[0]) * CELL_SIZE
			var z1: float = float(run[1] + 1) * CELL_SIZE
			_add_wall_segment(parent, Vector3(float(cx) * CELL_SIZE + WALL_HALF, 0.0, (z0 + z1) * 0.5), z1 - z0, true, true, accent_mat, 1.0)
	for cx_key in east_cols.keys():
		var cx: int = int(cx_key)
		for run in _contiguous_runs(east_cols[cx]):
			var z0: float = float(run[0]) * CELL_SIZE
			var z1: float = float(run[1] + 1) * CELL_SIZE
			_add_wall_segment(parent, Vector3(float(cx + 1) * CELL_SIZE - WALL_HALF, 0.0, (z0 + z1) * 0.5), z1 - z0, true, true, accent_mat, -1.0)

	# Doorway transom headers above entry & exit portals + crisp sector title sign above entry
	if has_entry_portal:
		_add_static_box(parent, "EntryHeader", Vector3(0.0, 4.525, -WALL_HALF), Vector3(4.0, 1.35, WALL_THICK), MAT_WALL, 1)
		_add_mesh_box(parent, "EntryHeaderTrim", Vector3(0.0, 3.88, -0.2), Vector3(4.0, 0.14, 0.06), accent_mat)
		var lbl := Label3D.new()
		lbl.position = Vector3(0.0, 4.45, -0.22)
		lbl.rotation.y = PI
		lbl.text = zone_title.to_upper()
		lbl.font_size = 38
		lbl.pixel_size = 0.005
		lbl.modulate = Color(0.96, 0.98, 1, 1)
		lbl.outline_size = 6
		lbl.outline_modulate = Color(0.08, 0.1, 0.14, 0.95)
		parent.add_child(lbl)

	if has_exit_portal:
		var ex: float = float(exit_cx) * CELL_SIZE
		var ez: float = float(min_z) * CELL_SIZE + WALL_HALF
		_add_static_box(parent, "ExitHeader", Vector3(ex, 4.525, ez), Vector3(4.0, 1.35, WALL_THICK), MAT_WALL, 1)
		_add_mesh_box(parent, "ExitHeaderTrim", Vector3(ex, 3.88, ez + 0.11), Vector3(4.0, 0.14, 0.06), accent_mat)


static func _add_wall_segment(parent: Node3D, base_pos: Vector3, length: float, along_z: bool, has_windows: bool, accent_mat: Material, inward_sign: float) -> void:
	var body := StaticBody3D.new()
	body.position = base_pos
	body.collision_layer = 1
	body.collision_mask = 0
	var sh := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(WALL_THICK, WALL_HEIGHT, length) if along_z else Vector3(length, WALL_HEIGHT, WALL_THICK)
	sh.shape = bx
	sh.position = Vector3(0.0, WALL_HEIGHT * 0.5, 0.0)
	body.add_child(sh)

	var make_sz := func(thick: float, h: float, ln: float) -> Vector3:
		return Vector3(thick, h, ln) if along_z else Vector3(ln, h, thick)

	if has_windows:
		_add_mesh_box(body, "Low", Vector3(0.0, 1.73, 0.0), make_sz.call(WALL_THICK, 3.46, length), MAT_WALL)
		_add_mesh_box(body, "Glass", Vector3(0.0, 4.23, 0.0), make_sz.call(0.06, 0.94, length), MAT_GLASS)
		_add_mesh_box(body, "Top", Vector3(0.0, 4.95, 0.0), make_sz.call(WALL_THICK, 0.50, length), MAT_WALL)
		var m_pos: float = -length * 0.5 + 2.0
		while m_pos < length * 0.5 - 0.5:
			_add_mesh_box(body, "Mul", Vector3(0.0, 4.23, m_pos) if along_z else Vector3(m_pos, 4.23, 0.0), make_sz.call(0.14, 0.98, 0.09), MAT_TRUSS)
			m_pos += 2.0
	else:
		_add_mesh_box(body, "Full", Vector3(0.0, WALL_HEIGHT * 0.5, 0.0), make_sz.call(WALL_THICK, WALL_HEIGHT, length), MAT_WALL)

	var trim_off: Vector3 = Vector3(inward_sign * 0.10, 3.58, 0.0) if along_z else Vector3(0.0, 3.58, inward_sign * 0.10)
	_add_mesh_box(body, "Accent", trim_off, make_sz.call(0.05, 0.28, length), accent_mat)
	parent.add_child(body)


static func _place_conveyor_line(
	zone: WarehouseZone,
	stations_root: Node3D,
	items_root: Node3D,
	zone_data: ZoneData,
	cells: Dictionary,
	occupied: Dictionary,
	corridor: Dictionary,
	rng: RandomNumberGenerator,
	desired_len: int
) -> Dictionary:
	var attempts: Array[int] = [desired_len, maxi(3, desired_len - 1)]
	for lane_len in attempts:
		var candidates: Array[Vector2i] = []
		for key in cells.keys():
			var c: Vector2i = key
			var ok: bool = true
			for k in range(lane_len):
				var cc := Vector2i(c.x, c.y - k)
				if not cells.has(cc) or occupied.has(cc) or corridor.has(cc):
					ok = false
					break
			if ok:
				candidates.append(c)
		_shuffle_vec2i(candidates, rng)
		if candidates.is_empty():
			continue

		var start_cell: Vector2i = candidates[0]
		# Check if Express sorter branch fits when requested
		var divert_side: int = 0
		var div_idx: int = mini(2, lane_len - 1)
		if zone_data.has_sorter_express:
			var dc := Vector2i(start_cell.x, start_cell.y - div_idx)
			var sides: Array[int] = [1, -1]
			if rng.randi_range(0, 1) == 1:
				sides = [-1, 1]
			for s in sides:
				var c1 := Vector2i(dc.x + s, dc.y)
				var c2 := Vector2i(dc.x + s * 2, dc.y)
				if cells.has(c1) and cells.has(c2) and not occupied.has(c1) and not occupied.has(c2):
					divert_side = s
					break

		# Reserve main line cells
		var conv_cells: Array[Vector2i] = []
		for k in range(lane_len):
			var rc := Vector2i(start_cell.x, start_cell.y - k)
			occupied[rc] = true
			conv_cells.append(rc)

		# Spawner pad & OrderSpawner at start end
		var sp_pos: Vector3 = ZoneLayoutGenerator.cell_to_local(start_cell)
		_add_mesh_box(stations_root, "SpawnerPad", sp_pos + Vector3(0.0, 0.015, 0.0), Vector3(1.8, 0.03, 1.4), MAT_TRUSS)
		var sp_lbl := Label3D.new()
		sp_lbl.position = sp_pos + Vector3(0.0, 0.95, 0.0)
		sp_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp_lbl.pixel_size = 0.0038
		sp_lbl.text = "ENTRADAS"
		sp_lbl.font_size = 42
		sp_lbl.modulate = Color(1, 0.94, 0.65, 1)
		sp_lbl.outline_size = 5
		sp_lbl.outline_modulate = Color(0.15, 0.12, 0.05, 0.9)
		stations_root.add_child(sp_lbl)

		_add_order_spawner(stations_root, items_root, zone_data, sp_pos + Vector3(0.0, 0.78, 0.0))

		# ConveyorLine wrapped in UpgradeActivator
		if zone_data.conveyor_upgrade != null:
			var line := Node3D.new()
			line.name = "ConveyorLine"
			line.set_script(SCR_ACTIVATOR)
			line.set("required_upgrade_id", zone_data.conveyor_upgrade.id)
			zone.add_child(line)

			for k in range(lane_len):
				var cc := Vector2i(start_cell.x, start_cell.y - k)
				var cp: Vector3 = ZoneLayoutGenerator.cell_to_local(cc)
				if divert_side != 0 and k == div_idx:
					var sd: Node3D = SC_SORT.instantiate() as Node3D
					sd.name = "SorterDiverter"
					sd.position = cp
					sd.set("divert_tag", CarryableData.ZoneTag.EXPRESS)
					sd.set("divert_side", float(divert_side))
					line.add_child(sd)

					var br_cell := Vector2i(cc.x + divert_side, cc.y)
					var dk_cell := Vector2i(cc.x + divert_side * 2, cc.y)
					occupied[br_cell] = true
					occupied[dk_cell] = true
					conv_cells.append(br_cell)
					var br_cv: Node3D = SC_CONV.instantiate() as Node3D
					br_cv.position = ZoneLayoutGenerator.cell_to_local(br_cell)
					br_cv.rotation.y = deg_to_rad(-90.0 * float(divert_side))
					line.add_child(br_cv)

					var exp_dock: ShippingDock = SC_DOCK.instantiate() as ShippingDock
					exp_dock.name = "ShippingDock_Express"
					exp_dock.position = ZoneLayoutGenerator.cell_to_local(dk_cell)
					exp_dock.zone_id = zone_data.id
					exp_dock.dock_label = "EXPRESS (x1.5)"
					exp_dock.express_bonus_multiplier = 1.5
					exp_dock.only_express = true
					stations_root.add_child(exp_dock)
				else:
					var cv: Node3D = SC_CONV.instantiate() as Node3D
					cv.name = "Conv_%d" % k
					cv.position = cp
					line.add_child(cv)
					if k == 1:
						var sc: Node3D = SC_SCAN.instantiate() as Node3D
						sc.name = "AutoScanner"
						sc.position = cp
						line.add_child(sc)

		return {"has_spawner": true, "start_cell": start_cell, "cells": conv_cells}
	return {"has_spawner": false, "cells": []}


static func _add_order_spawner(stations_root: Node3D, items_root: Node3D, zone_data: ZoneData, pos: Vector3) -> void:
	var sp := Node3D.new()
	sp.name = "OrderSpawner"
	sp.position = pos
	sp.set_script(SCR_ORDER_SPAWNER)
	sp.set("zone_id", zone_data.id)
	sp.set("spawn_interval", zone_data.order_spawn_interval)
	sp.set("max_active_packages", 10 if zone_data.zone_index < 3 else 12)
	sp.set("package_scene", SC_CARRY_BOX)
	sp.set("item_pool", zone_data.spawn_pool)
	sp.set("spawn_container_path", NodePath("../../InitialItems"))
	stations_root.add_child(sp)


static func _build_packing_table(parent: Node3D, pos: Vector3) -> void:
	var tab := _add_static_box(parent, "PackingTable", pos + Vector3(0.0, 0.425, 0.0), Vector3(1.4, 0.85, 1.0), null, 1)
	_add_mesh_box(tab, "Top", Vector3(0.0, 0.385, 0.0), Vector3(1.46, 0.08, 1.04), MAT_WOOD)
	for lx in [-0.62, 0.62]:
		for lz in [-0.42, 0.42]:
			_add_mesh_box(tab, "Leg", Vector3(lx, -0.015, lz), Vector3(0.08, 0.82, 0.08), MAT_TRUSS)


static func _add_static_box(parent: Node3D, nm: String, pos: Vector3, sz: Vector3, mat: Material, col_layer: int) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = pos
	sb.collision_layer = col_layer
	sb.collision_mask = 0
	var sh := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	sh.shape = bx
	sb.add_child(sh)
	if mat != null:
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		var bm := BoxMesh.new()
		bm.size = sz
		bm.material = mat
		mi.mesh = bm
		sb.add_child(mi)
	parent.add_child(sb)
	return sb


static func _add_mesh_box(parent: Node3D, nm: String, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.position = pos
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	parent.add_child(mi)
	return mi


static func _take_free_cell(free_cells: Array[Vector2i], occupied: Dictionary, cells: Dictionary, _min_pad: int) -> Vector2i:
	for i in range(free_cells.size()):
		var c: Vector2i = free_cells[i]
		if not occupied.has(c):
			free_cells.remove_at(i)
			return c
	for key in cells.keys():
		if not occupied.has(key):
			return key as Vector2i
	return Vector2i(0, -3)


static func _take_distant_cell(free_cells: Array[Vector2i], occupied: Dictionary, avoid: Array[Vector2i], min_manhattan: int) -> Vector2i:
	for i in range(free_cells.size()):
		var c: Vector2i = free_cells[i]
		if occupied.has(c):
			continue
		var ok: bool = true
		for a in avoid:
			if abs(c.x - a.x) + abs(c.y - a.y) < min_manhattan:
				ok = false
				break
		if ok:
			free_cells.remove_at(i)
			return c
	for i in range(free_cells.size()):
		var c: Vector2i = free_cells[i]
		if not occupied.has(c):
			free_cells.remove_at(i)
			return c
	return Vector2i(1, -3)


static func _take_interior_cell(free_cells: Array[Vector2i], occupied: Dictionary, cells: Dictionary, avoid: Array[Vector2i], min_manhattan: int) -> Vector2i:
	for i in range(free_cells.size()):
		var c: Vector2i = free_cells[i]
		if occupied.has(c):
			continue
		var has_clearance: bool = (
			cells.has(c + Vector2i(1, 0))
			and cells.has(c + Vector2i(-1, 0))
			and cells.has(c + Vector2i(0, 1))
			and cells.has(c + Vector2i(0, -1))
			and not occupied.has(c + Vector2i(1, 0))
			and not occupied.has(c + Vector2i(-1, 0))
			and not occupied.has(c + Vector2i(0, 1))
			and not occupied.has(c + Vector2i(0, -1))
		)
		if not has_clearance:
			continue
		var ok: bool = true
		for a in avoid:
			if abs(c.x - a.x) + abs(c.y - a.y) < min_manhattan:
				ok = false
				break
		if ok:
			free_cells.remove_at(i)
			return c
	return _take_distant_cell(free_cells, occupied, avoid, min_manhattan)


static func _face_center_yaw(pos: Vector3, cells: Dictionary) -> float:
	var sum := Vector3.ZERO
	for key in cells.keys():
		sum += ZoneLayoutGenerator.cell_to_local(key as Vector2i)
	var center: Vector3 = sum / maxf(1.0, float(cells.size()))
	var diff: Vector3 = center - pos
	return atan2(diff.x, diff.z)


static func _contiguous_runs(values: Array) -> Array:
	var sorted: Array[int] = []
	for v in values:
		sorted.append(int(v))
	sorted.sort()
	var runs: Array = []
	if sorted.is_empty():
		return runs
	var start: int = sorted[0]
	var prev: int = sorted[0]
	for i in range(1, sorted.size()):
		if sorted[i] == prev + 1:
			prev = sorted[i]
		else:
			runs.append([start, prev])
			start = sorted[i]
			prev = sorted[i]
	runs.append([start, prev])
	return runs


static func _shuffle_vec2i(arr: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _shuffle_generic(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
