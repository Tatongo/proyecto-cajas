class_name SorterDiverter
extends BaseMachine
## Animated diverter junction that redirects matching ZoneTag packages onto a side lane.

@export var divert_tag: CarryableData.ZoneTag = CarryableData.ZoneTag.EXPRESS
## +1 pushes toward local +X (right), -1 pushes toward local -X (left).
@export var divert_side: float = 1.0
@export var divert_speed: float = 3.2

@onready var detect_area: Area3D = $DetectArea
@onready var paddle_pivot: Node3D = $PaddlePivot

var _paddle_tween: Tween


func _ready() -> void:
	detect_area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not is_powered or not (body is CarryableItem):
		return
	var item: CarryableItem = body
	if item.is_carried or item.is_on_cart or item.freeze or item.item_data == null:
		return
	if item.item_data.zone_tag == divert_tag:
		var push_dir: Vector3 = global_transform.basis.x.normalized() * divert_side
		item.linear_velocity = Vector3(push_dir.x * divert_speed, item.linear_velocity.y, push_dir.z * divert_speed)
		_swing_paddle(true)
	else:
		_swing_paddle(false)


func _swing_paddle(active: bool) -> void:
	if paddle_pivot == null:
		return
	if _paddle_tween != null and _paddle_tween.is_valid():
		_paddle_tween.kill()
	var target_ang: float = deg_to_rad(-42.0 * divert_side) if active else 0.0
	_paddle_tween = create_tween()
	_paddle_tween.tween_property(paddle_pivot, "rotation:y", target_ang, 0.14)
	if active:
		_paddle_tween.tween_interval(0.35)
		_paddle_tween.tween_property(paddle_pivot, "rotation:y", 0.0, 0.25)
