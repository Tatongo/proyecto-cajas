class_name PingMarker
extends Node3D
## Short-lived 3D beacon spawned by [Q] co-op ping to coordinate tasks across warehouses.

var label_text: String = "¡ACÁ!"
var ping_color: Color = Color(0.18, 0.88, 1.0, 1.0)
var lifetime: float = 6.0

var _elapsed: float = 0.0
var _beam_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _label: Label3D
var _ring: MeshInstance3D


func _ready() -> void:
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.albedo_color = Color(ping_color.r, ping_color.g, ping_color.b, 0.42)

	var beam := MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.09
	beam_mesh.bottom_radius = 0.16
	beam_mesh.height = 4.2
	beam_mesh.material = _beam_mat
	beam.mesh = beam_mesh
	beam.position = Vector3(0.0, 2.1, 0.0)
	add_child(beam)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = Color(ping_color.r, ping_color.g, ping_color.b, 0.9)

	_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.42
	ring_mesh.outer_radius = 0.56
	ring_mesh.material = _ring_mat
	_ring.mesh = ring_mesh
	_ring.position = Vector3(0.0, 0.08, 0.0)
	add_child(_ring)

	_label = Label3D.new()
	_label.text = label_text
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.0055
	_label.font_size = 44
	_label.modulate = ping_color.lightened(0.25)
	_label.outline_size = 6
	_label.outline_modulate = Color(0.04, 0.08, 0.14, 0.95)
	_label.position = Vector3(0.0, 2.4, 0.0)
	add_child(_label)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	var fade: float = clampf((lifetime - _elapsed) / 1.5, 0.0, 1.0)
	var pulse: float = 1.0 + sin(_elapsed * 7.0) * 0.14
	if _ring != null:
		_ring.scale = Vector3(pulse, 1.0, pulse)
	if _beam_mat != null:
		_beam_mat.albedo_color.a = 0.42 * fade
	if _ring_mat != null:
		_ring_mat.albedo_color.a = 0.90 * fade
	if _label != null:
		_label.modulate.a = fade
		_label.position.y = 2.4 + sin(_elapsed * 4.0) * 0.12
