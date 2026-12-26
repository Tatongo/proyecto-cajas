class_name AutoScanner
extends BaseMachine
## Overhead barcode scanner arch giving +35% value boost and beep feedback to passing packages.

@onready var scan_area: Area3D = $ScanArea
@onready var status_led: MeshInstance3D = $StatusLED
@onready var laser_plane: MeshInstance3D = $LaserPlane

var _flash_timer: float = 0.0


func _ready() -> void:
	scan_area.body_entered.connect(_on_body_entered)
	_set_led_color(Color(0.95, 0.25, 0.2, 1.0))


func _process(delta: float) -> void:
	if laser_plane != null:
		laser_plane.visible = is_powered
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_led_color(Color(0.95, 0.25, 0.2, 1.0))


func _on_body_entered(body: Node3D) -> void:
	if not is_powered or not (body is CarryableItem):
		return
	var item: CarryableItem = body
	if item.is_carried or item.is_on_cart or item.scan_multiplier >= 1.34 or item.item_data == null:
		return
	if item.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
		return
	if item.mark_scanned(1.35):
		_flash_timer = 0.45
		_set_led_color(Color(0.18, 0.96, 0.42, 1.0))
		EventBus.scanner_beeped.emit()


func _set_led_color(c: Color) -> void:
	if status_led == null:
		return
	var mat: StandardMaterial3D = status_led.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = c
		mat.emission = c
