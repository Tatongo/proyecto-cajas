class_name ZoneLayoutGenerator
extends RefCounted
## Deterministic fixed-area semi-random floorplan generator using 2m x 2m cells (4 m² per cell).
## Produces exact target area across multiple architectural shapes (Rect, Wide, L, T, Cross, Z-Stagger).

const CELL_SIZE: float = 2.0
const CELL_AREA_M2: float = 4.0


static func generate_layout(zone_data: ZoneData, run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var seed_str: String = "%d:%s" % [run_seed, String(zone_data.id)]
	rng.seed = int(abs(seed_str.hash())) + 17

	if zone_data.is_outdoor_park:
		var variants: Array[String] = ["CLASSIC", "MIRRORED", "STAGGERED"]
		var pick: String = variants[rng.randi_range(0, variants.size() - 1)]
		var park_rect := Rect2i(-13, -19, 26, 19) # 52m x 38m = 1976 m²
		return {
			"zone_id": zone_data.id,
			"shape_id": "PARK_" + pick,
			"shape_name": "Parque (%s)" % pick.capitalize(),
			"park_variant": pick,
			"rects": [park_rect],
			"cells": {},
			"area_m2": float(park_rect.size.x * park_rect.size.y) * CELL_AREA_M2,
			"min_x": park_rect.position.x,
			"max_x": park_rect.end.x,
			"min_z": park_rect.position.y,
			"max_z": park_rect.end.y,
			"exit_cx": 0,
			"exit_local_pos": Vector3(0.0, 0.0, float(park_rect.position.y) * CELL_SIZE),
			"corridor_cells": {},
		}

	var target_cells: int = maxi(36, int(round(zone_data.target_area_m2 / CELL_AREA_M2)))
	var candidates: Array[Dictionary] = _build_candidates(target_cells)
	if candidates.is_empty():
		var w: int = maxi(6, int(floor(sqrt(float(target_cells)))))
		while target_cells % w != 0 and w > 4:
			w -= 1
		var d: int = maxi(6, target_cells / w)
		var x0: int = -int(w / 2)
		candidates.append(_make_candidate("RECT_CLASSIC", "Rectángulo", [Rect2i(x0, -d, w, d)], 0))

	# Bias lightly toward non-rectangular shapes for visual variety while allowing all valid shapes.
	var picked: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	return _finalize_layout(zone_data.id, picked)


static func cell_to_local(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * CELL_SIZE, 0.0, (float(c.y) + 0.5) * CELL_SIZE)


static func _build_candidates(target_cells: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen_sigs: Dictionary = {}

	# 1. RECT_CLASSIC & RECT_WIDE
	for w in range(6, 22):
		if target_cells % w != 0:
			continue
		var d: int = target_cells / w
		if d < 5 or d > 22:
			continue
		var x0: int = -int(w / 2)
		var r := Rect2i(x0, -d, w, d)
		if _has_portal_support(r, 0, -1) and _has_portal_support(r, 0, -d):
			var sid: String = "RECT_CLASSIC" if w <= d else "RECT_WIDE"
			var sname: String = "Rectángulo" if w <= d else "Ancho"
			_try_add(out, seen_sigs, _make_candidate(sid, sname, [r], 0), target_cells)

	# 2. L_LEFT & L_RIGHT (front spine + rear side wing)
	var l_left_pool: Array[Dictionary] = []
	var l_right_pool: Array[Dictionary] = []
	for sw in [4, 6, 8, 10]:
		for sd in range(5, 19):
			var rem: int = target_cells - sw * sd
			if rem < 6:
				continue
			for ww in [2, 3, 4, 5]:
				if rem % ww != 0:
					continue
				var wd: int = rem / ww
				if wd < 3 or wd > sd - 1:
					continue
				var sx0: int = -int(sw / 2)
				var spine := Rect2i(sx0, -sd, sw, sd)
				var wing_l := Rect2i(sx0 - ww, -sd, ww, wd)
				var wing_r := Rect2i(sx0 + sw, -sd, ww, wd)
				var exit_l: int = clampi(-1, sx0 - ww + 2, sx0 + sw - 2) if (sx0 - ww + 2 <= sx0 + sw - 2) else 0
				l_left_pool.append(_make_candidate("L_LEFT", "Forma L-Izq", [spine, wing_l], 0))
				l_left_pool.append(_make_candidate("L_LEFT", "Forma L-Izq", [spine, wing_l], exit_l))
				l_right_pool.append(_make_candidate("L_RIGHT", "Forma L-Der", [spine, wing_r], 0))
				var r_mid: int = sx0 + sw + ww
				if r_mid - 2 >= sx0 + 2:
					l_right_pool.append(_make_candidate("L_RIGHT", "Forma L-Der", [spine, wing_r], 1))
	_add_sample(out, seen_sigs, l_left_pool, target_cells, 2)
	_add_sample(out, seen_sigs, l_right_pool, target_cells, 2)

	# 3. T_SHAPE (narrower front stem + wider rear hall)
	var t_pool: Array[Dictionary] = []
	for sw in [4, 6, 8]:
		for sd1 in range(3, 12):
			var rem: int = target_cells - sw * sd1
			if rem < 18:
				continue
			for bw in range(sw + 2, 21, 2):
				if rem % bw != 0:
					continue
				var sd2: int = rem / bw
				if sd2 < 3 or sd2 > 14:
					continue
				var stem := Rect2i(-int(sw / 2), -sd1, sw, sd1)
				var bar := Rect2i(-int(bw / 2), -(sd1 + sd2), bw, sd2)
				t_pool.append(_make_candidate("T_SHAPE", "Forma T", [stem, bar], 0))
	_add_sample(out, seen_sigs, t_pool, target_cells, 2)

	# 4. CROSS_WINGS (central spine + symmetric left & right wings)
	var c_pool: Array[Dictionary] = []
	for sw in [4, 6, 8, 10]:
		for sd in range(6, 20):
			var rem: int = target_cells - sw * sd
			if rem < 12 or rem % 2 != 0:
				continue
			var wing_area: int = rem / 2
			for ww in [2, 3, 4]:
				if wing_area % ww != 0:
					continue
				var wd: int = wing_area / ww
				if wd < 3 or wd > sd - 2:
					continue
				var sx0: int = -int(sw / 2)
				var wz: int = -int((sd + wd) / 2)
				var spine := Rect2i(sx0, -sd, sw, sd)
				var wl := Rect2i(sx0 - ww, wz, ww, wd)
				var wr := Rect2i(sx0 + sw, wz, ww, wd)
				c_pool.append(_make_candidate("CROSS_WINGS", "Alas Dobles", [spine, wl, wr], 0))
	_add_sample(out, seen_sigs, c_pool, target_cells, 2)

	# 5. Z_STAGGER (front hall at x=0, rear hall offset left or right by 2 cells)
	var z_pool: Array[Dictionary] = []
	for w1 in [6, 8, 10]:
		for d1 in range(3, 12):
			var rem: int = target_cells - w1 * d1
			if rem < 18:
				continue
			for w2 in [6, 8, 10, 12]:
				if rem % w2 != 0:
					continue
				var d2: int = rem / w2
				if d2 < 3 or d2 > 14:
					continue
				for shift in [-2, 2]:
					var r1 := Rect2i(-int(w1 / 2), -d1, w1, d1)
					var r2 := Rect2i(shift - int(w2 / 2), -(d1 + d2), w2, d2)
					var overlap_x0: int = maxi(r1.position.x, r2.position.x)
					var overlap_x1: int = mini(r1.end.x, r2.end.x)
					if overlap_x1 - overlap_x0 >= 4:
						z_pool.append(_make_candidate("Z_STAGGER", "Escalonado Z", [r1, r2], shift))
	_add_sample(out, seen_sigs, z_pool, target_cells, 2)

	return out


static func _add_sample(out: Array[Dictionary], seen: Dictionary, pool: Array[Dictionary], target_cells: int, max_take: int) -> void:
	if pool.is_empty():
		return
	var taken: int = 0
	var step: int = maxi(1, int(floor(float(pool.size()) / float(max_take))))
	var idx: int = 0
	while idx < pool.size() and taken < max_take:
		if _try_add(out, seen, pool[idx], target_cells):
			taken += 1
		idx += step


static func _make_candidate(shape_id: String, shape_name: String, rects: Array, exit_cx: int) -> Dictionary:
	return {
		"shape_id": shape_id,
		"shape_name": shape_name,
		"rects": rects,
		"exit_cx": exit_cx,
	}


static func _has_portal_support(r: Rect2i, cx: int, cz: int) -> bool:
	for dx in [-2, -1, 0, 1]:
		if not r.has_point(Vector2i(cx + dx, cz)):
			return false
	return true


static func _try_add(out: Array[Dictionary], seen: Dictionary, cand: Dictionary, target_cells: int) -> bool:
	var cells: Dictionary = {}
	var min_z: int = 99999
	for r_var in cand["rects"]:
		var r: Rect2i = r_var
		if r.position.y < min_z:
			min_z = r.position.y
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				var key := Vector2i(x, z)
				if cells.has(key):
					return false
				cells[key] = true

	if cells.size() != target_cells:
		return false

	# Ensure entry portal at (0, -1) and rear exit portal at (exit_cx, min_z) have solid piers.
	var exit_cx: int = int(cand["exit_cx"])
	for dx in [-2, -1, 0, 1]:
		if not cells.has(Vector2i(dx, -1)) or not cells.has(Vector2i(dx, -2)):
			return false
		if not cells.has(Vector2i(exit_cx + dx, min_z)) or not cells.has(Vector2i(exit_cx + dx, min_z + 1)):
			return false

	var sig: String = "%s:%d:%s" % [cand["shape_id"], exit_cx, str(cand["rects"])]
	if seen.has(sig):
		return false
	seen[sig] = true
	cand["cells"] = cells
	cand["min_z"] = min_z
	out.append(cand)
	return true


static func _finalize_layout(zone_id: StringName, picked: Dictionary) -> Dictionary:
	var cells: Dictionary = picked["cells"]
	var min_x: int = 99999
	var max_x: int = -99999
	var min_z: int = 99999
	var max_z: int = -99999
	for key in cells.keys():
		var c: Vector2i = key
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x + 1)
		min_z = mini(min_z, c.y)
		max_z = maxi(max_z, c.y + 1)

	var exit_cx: int = int(picked["exit_cx"])
	var corridor: Dictionary = {}
	var mid_z: int = int((min_z - 1) / 2)
	for cz in range(min_z, 0):
		var target_x: int = 0 if cz >= mid_z else exit_cx
		corridor[Vector2i(target_x - 1, cz)] = true
		corridor[Vector2i(target_x, cz)] = true
	# Connect entry x=0 and exit x=exit_cx smoothly across mid_z row.
	var x_lo: int = mini(-1, exit_cx - 1)
	var x_hi: int = maxi(0, exit_cx)
	for cx in range(x_lo, x_hi + 1):
		corridor[Vector2i(cx, mid_z)] = true
		if cells.has(Vector2i(cx, mid_z + 1)):
			corridor[Vector2i(cx, mid_z + 1)] = true

	var rects_typed: Array[Rect2i] = []
	for r_var in picked["rects"]:
		rects_typed.append(r_var as Rect2i)

	return {
		"zone_id": zone_id,
		"shape_id": String(picked["shape_id"]),
		"shape_name": String(picked["shape_name"]),
		"park_variant": "",
		"rects": rects_typed,
		"cells": cells,
		"area_m2": float(cells.size()) * CELL_AREA_M2,
		"min_x": min_x,
		"max_x": max_x,
		"min_z": min_z,
		"max_z": max_z,
		"exit_cx": exit_cx,
		"exit_local_pos": Vector3(float(exit_cx) * CELL_SIZE, 0.0, float(min_z) * CELL_SIZE),
		"corridor_cells": corridor,
	}
