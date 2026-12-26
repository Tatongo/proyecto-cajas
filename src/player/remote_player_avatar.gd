class_name RemotePlayerAvatar
extends Node3D
## Stylized Option-3 low-poly co-op worker avatar with color-coded helmet, hi-vis vest, nametag, and held box.

var peer_id: int = 0
var player_name: String = "Operario"
var vest_color: Color = Color(0.96, 0.78, 0.18, 1.0)
var target_pos: Vector3 = Vector3.ZERO
var target_yaw: float = 0.0
var held_label: String = ""

var _name_label: Label3D
var _held_box: MeshInstance3D


func setup(p_id: int, p_name: String, color: Color) -> void:
	peer_id = p_id
	player_name = p_name
	vest_color = color
	if _name_label != null:
		_name_label.text = p_name
		_name_label.modulate = color.lightened(0.35)


func _ready() -> void:
	var pants_mat := _mat(Color(0.14, 0.19, 0.28, 1.0), 0.78)
	var vest_mat := _mat(vest_color, 0.52)
	var strip_mat := _mat(Color(0.92, 0.96, 0.98, 1.0), 0.25, 0.35)
	var skin_mat := _mat(Color(0.88, 0.72, 0.58, 1.0), 0.65)
	var boot_mat := _mat(Color(0.12, 0.11, 0.10, 1.0), 0.85)
	var box_mat := _mat(Color(0.78, 0.60, 0.38, 1.0), 0.82)

	# Boots & legs
	for sx in [-0.12, 0.12]:
		_box(Vector3(0.15, 0.14, 0.26), Vector3(sx, 0.07, -0.03), boot_mat)
		_box(Vector3(0.16, 0.68, 0.18), Vector3(sx, 0.48, 0.0), pants_mat)

	# Torso hi-vis vest + reflective safety stripe
	_box(Vector3(0.46, 0.56, 0.28), Vector3(0.0, 1.08, 0.0), vest_mat)
	_box(Vector3(0.48, 0.08, 0.30), Vector3(0.0, 1.02, 0.0), strip_mat)
	_box(Vector3(0.48, 0.06, 0.30), Vector3(0.0, 1.22, 0.0), strip_mat)

	# Arms reaching slightly forward
	for sx in [-0.30, 0.30]:
		_box(Vector3(0.14, 0.48, 0.16), Vector3(sx, 1.06, -0.10), vest_mat)

	# Head + matching hard-hat helmet with brim
	_box(Vector3(0.28, 0.28, 0.28), Vector3(0.0, 1.50, 0.0), skin_mat)
	_box(Vector3(0.32, 0.16, 0.32), Vector3(0.0, 1.66, 0.0), vest_mat)
	_box(Vector3(0.34, 0.04, 0.42), Vector3(0.0, 1.60, -0.04), vest_mat)

	# Held box placeholder visible when carrying something
	_held_box = _box(Vector3(0.42, 0.32, 0.38), Vector3(0.0, 1.08, -0.44), box_mat)
	_held_box.visible = false

	# Floating nametag
	_name_label = Label3D.new()
	_name_label.position = Vector3(0.0, 2.02, 0.0)
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.pixel_size = 0.0045
	_name_label.font_size = 38
	_name_label.text = player_name
	_name_label.modulate = vest_color.lightened(0.35)
	_name_label.outline_size = 6
	_name_label.outline_modulate = Color(0.05, 0.08, 0.12, 0.95)
	add_child(_name_label)


func _process(delta: float) -> void:
	var a: float = clampf(12.0 * delta, 0.0, 1.0)
	global_position = global_position.lerp(target_pos, a)
	rotation.y = lerp_angle(rotation.y, target_yaw, a)
	if _held_box != null:
		_held_box.visible = not held_label.is_empty()


func _box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	add_child(mi)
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
