class_name MinimapOverlay
extends CanvasLayer
## Interactive blueprint overlay [M] rendering the exact procedural Rect2i footprints of all 9 zones.

var _player: PlayerController = null
var _is_open: bool = false

@onready var overlay: ColorRect = $Overlay
@onready var title_label: Label = $Overlay/Center/Panel/Margin/VBox/Title
@onready var canvas: Control = $Overlay/Center/Panel/Margin/VBox/MapCanvas
@onready var footer_label: Label = $Overlay/Center/Panel/Margin/VBox/Footer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	canvas.draw.connect(_on_canvas_draw)


func bind_player(player: PlayerController) -> void:
	_player = player


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_map"):
		if _is_open:
			close_map()
		elif not get_tree().paused:
			open_map()
		get_viewport().set_input_as_handled()
	elif _is_open and event.is_action_pressed(&"pause_mouse"):
		close_map()
		get_viewport().set_input_as_handled()


func open_map() -> void:
	_is_open = true
	overlay.visible = true
	if not NetworkManager.is_online:
		get_tree().paused = true
	var mode_tag: String = "TITÁNICA" if ProgressionManager.campaign_mode == &"titanic" else "ESTÁNDAR"
	title_label.text = "PLANO DE 9 ZONAS — SEMILLA #%d (%s)" % [ProgressionManager.run_seed, mode_tag]
	footer_label.text = "Azul: Abierta  |  Verde: Rescatada  |  Gris: Bloqueada  |  Puntos: Jugadores  |  [M / Esc] Cerrar"
	if _player != null:
		_player.set_mouse_captured(false)
	canvas.queue_redraw()


func close_map() -> void:
	_is_open = false
	overlay.visible = false
	if not NetworkManager.is_online:
		get_tree().paused = false
	if _player != null:
		_player.set_mouse_captured(true)


func is_map_open() -> bool:
	return _is_open


func _on_canvas_draw() -> void:
	var size: Vector2 = canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.09, 0.14, 0.96), true)
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.36, 0.52, 0.9), false, 2.0)

	# Blueprint grid lines
	var grid_step: float = 40.0
	var gx: float = grid_step
	while gx < size.x:
		canvas.draw_line(Vector2(gx, 0), Vector2(gx, size.y), Color(0.14, 0.2, 0.28, 0.45), 1.0)
		gx += grid_step
	var gy: float = grid_step
	while gy < size.y:
		canvas.draw_line(Vector2(0, gy), Vector2(size.x, gy), Color(0.14, 0.2, 0.28, 0.45), 1.0)
		gy += grid_step

	var layouts: Dictionary = ProgressionManager.zone_layouts
	if layouts.is_empty():
		return

	var min_wx: float = 99999.0
	var max_wx: float = -99999.0
	var min_wz: float = 99999.0
	var max_wz: float = -99999.0
	for zid in ProgressionManager.ZONE_ORDER:
		if not layouts.has(zid):
			continue
		var lay: Dictionary = layouts[zid]
		var orig: Vector3 = lay.get("world_origin", Vector3.ZERO)
		min_wx = minf(min_wx, orig.x + float(lay.get("min_x", -6)) * 2.0)
		max_wx = maxf(max_wx, orig.x + float(lay.get("max_x", 6)) * 2.0)
		min_wz = minf(min_wz, orig.z + float(lay.get("min_z", -6)) * 2.0)
		max_wz = maxf(max_wz, orig.z + float(lay.get("max_z", 0)) * 2.0)

	var span_x: float = maxf(10.0, max_wx - min_wx)
	var span_z: float = maxf(10.0, max_wz - min_wz)
	var pad: float = 28.0
	# Draw complex HORIZONTALLY (world -Z advances left -> right so all 9 zones fill the widescreen panel!)
	var scale_x: float = (size.x - pad * 2.0) / span_z
	var scale_y: float = (size.y - pad * 2.0) / span_x
	var sc: float = minf(scale_x, scale_y)

	var offset_x: float = (size.x - span_z * sc) * 0.5
	var offset_y: float = (size.y - span_x * sc) * 0.5

	var to_px := func(wx: float, wz: float) -> Vector2:
		var u: float = (max_wz - wz) * sc + offset_x
		var v: float = (wx - min_wx) * sc + offset_y
		return Vector2(u, v)

	var font: Font = ThemeDB.fallback_font
	for zid in ProgressionManager.ZONE_ORDER:
		if not layouts.has(zid):
			continue
		var lay: Dictionary = layouts[zid]
		var orig: Vector3 = lay.get("world_origin", Vector3.ZERO)
		var unlocked: bool = ProgressionManager.is_zone_unlocked(zid)
		var cleared: bool = ProgressionManager.is_backlog_cleared(zid)

		var fill_col: Color = Color(0.18, 0.22, 0.28, 0.72)
		var border_col: Color = Color(0.45, 0.52, 0.62, 0.9)
		if unlocked and cleared:
			fill_col = Color(0.14, 0.48, 0.34, 0.85)
			border_col = Color(0.38, 0.92, 0.64, 1.0)
		elif unlocked:
			fill_col = Color(0.16, 0.36, 0.62, 0.88)
			border_col = Color(0.48, 0.78, 1.0, 1.0)
		elif zid == &"zone_09":
			fill_col = Color(0.16, 0.28, 0.22, 0.65)
			border_col = Color(0.42, 0.72, 0.52, 0.85)

		var rects: Array = lay.get("rects", [])
		var best_rect := Rect2()
		var best_area: float = -1.0
		var box_min_y: float = 99999.0
		var box_max_y: float = -99999.0
		var box_mid_x: float = 0.0
		var box_cnt: int = 0
		for rv in rects:
			var r: Rect2i = rv
			var p1: Vector2 = to_px.call(orig.x + float(r.position.x) * 2.0, orig.z + float(r.end.y) * 2.0)
			var p2: Vector2 = to_px.call(orig.x + float(r.end.x) * 2.0, orig.z + float(r.position.y) * 2.0)
			var rx: float = minf(p1.x, p2.x)
			var ry: float = minf(p1.y, p2.y)
			var rw: float = absf(p2.x - p1.x)
			var rh: float = absf(p2.y - p1.y)
			var rect_px := Rect2(rx, ry, rw, rh)
			canvas.draw_rect(rect_px, fill_col, true)
			canvas.draw_rect(rect_px, border_col, false, 2.0)
			var r_area: float = rw * rh
			if r_area > best_area:
				best_area = r_area
				best_rect = rect_px
			box_min_y = minf(box_min_y, ry)
			box_max_y = maxf(box_max_y, ry + rh)
			box_mid_x += rx + rw * 0.5
			box_cnt += 1

		if box_cnt > 0 and font != null:
			var ctr: Vector2 = best_rect.get_center()
			var tag: String = String(ProgressionManager.ZONE_SHORT.get(zid, String(zid)))
			var area: int = int(round(float(lay.get("area_m2", 0.0))))
			var sname: String = String(lay.get("shape_name", ""))
			canvas.draw_string(font, Vector2(ctr.x - 24, ctr.y - 2), "%s" % tag, HORIZONTAL_ALIGNMENT_CENTER, 48, 14, Color(1, 1, 1, 0.98))
			canvas.draw_string(font, Vector2(ctr.x - 34, ctr.y + 13), "%dm²" % area, HORIZONTAL_ALIGNMENT_CENTER, 68, 10, Color(0.86, 0.94, 1, 0.92))
			if zid == &"zone_01" or zid == &"zone_08" or zid == &"zone_09":
				canvas.draw_string(font, Vector2(best_rect.get_center().x - 58, box_max_y + 16), sname, HORIZONTAL_ALIGNMENT_CENTER, 116, 11, Color(1, 0.92, 0.65, 0.92))

	# Draw remote co-op peers if online
	if NetworkManager.is_online:
		var my_id: int = NetworkManager.get_local_peer_id()
		for k in NetworkManager.connected_peers.keys():
			var pid: int = int(k)
			if pid == my_id:
				continue
			var pinfo: Dictionary = NetworkManager.connected_peers[k]
			var ppos: Vector3 = pinfo.get("pos", Vector3.ZERO)
			var rpx: Vector2 = to_px.call(ppos.x, ppos.z)
			var pcol: Color = NetworkManager.get_peer_color(pid)
			canvas.draw_circle(rpx, 6.0, pcol)
			canvas.draw_circle(rpx, 6.0, Color(0.05, 0.08, 0.12, 1.0), false, 1.5)

	# Draw live player marker
	if _player != null and is_instance_valid(_player):
		var pp: Vector2 = to_px.call(_player.global_position.x, _player.global_position.z)
		canvas.draw_circle(pp, 7.0, Color(1.0, 0.78, 0.18, 1.0))
		canvas.draw_circle(pp, 7.0, Color(0.1, 0.08, 0.04, 1.0), false, 2.0)
		var fwd3: Vector3 = -_player.global_transform.basis.z
		var fwd2: Vector2 = Vector2(-fwd3.z, fwd3.x).normalized()
		canvas.draw_line(pp, pp + fwd2 * 15.0, Color(1.0, 0.94, 0.62, 1.0), 2.5)
