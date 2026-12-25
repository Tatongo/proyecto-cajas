class_name DeliveryTruck
extends Node3D
## Stylized delivery truck that fills up per shipped batch, pays bonus cash, drives out, and returns.

const MAT_TRUCK_BODY: Material = preload("res://assets/materials/mat_truck_body.tres")

@export var zone_id: StringName = &"zone_03"
@export var batch_size: int = 4
@export var batch_bonus: int = 180
@export var depart_distance: float = 18.0
@export var truck_title: String = "CAMIÓN"

var loaded_count: int = 0
var _parked_pos: Vector3 = Vector3.ZERO
var _is_departing: bool = false

@onready var model_root: Node3D = $Model
@onready var status_label: Label3D = $StatusLabel


func _ready() -> void:
	_parked_pos = position
	if model_root != null:
		_apply_cargo_branding(model_root)
	EventBus.package_shipped.connect(_on_package_shipped)
	_refresh_label()


func _apply_cargo_branding(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mi.set_surface_override_material(0, MAT_TRUCK_BODY)
			return
	for child in node.get_children():
		_apply_cargo_branding(child)


func _on_package_shipped(_payout: int, _was_backlog: bool, ship_zone_id: StringName) -> void:
	if not visible or _is_departing:
		return
	if ship_zone_id != zone_id:
		return
	loaded_count += 1
	_refresh_label()
	if loaded_count >= batch_size:
		depart_batch()


func depart_batch() -> void:
	if _is_departing:
		return
	_is_departing = true
	loaded_count = 0
	var bonus: int = EconomyManager.add_money(batch_bonus, true)
	EventBus.truck_departed.emit(zone_id, bonus)
	EventBus.hud_toast_requested.emit("+$%d ¡%s salió completo!" % [bonus, truck_title])
	_refresh_label()

	var forward_vec: Vector3 = -transform.basis.z.normalized()
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", _parked_pos + forward_vec * depart_distance, 2.2)
	tw.tween_interval(1.2)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", _parked_pos, 2.2)
	await tw.finished
	_is_departing = false
	_refresh_label()


func _refresh_label() -> void:
	if status_label == null:
		return
	if _is_departing:
		status_label.text = "%s EN RUTA" % truck_title
	else:
		status_label.text = "%s %d/%d" % [truck_title, loaded_count, batch_size]
