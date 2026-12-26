class_name ShutterGate
extends Node3D
## Industrial roll-up shutter gate connecting two warehouse zones with a yellow push-button control box.

@export var gate_title: String = "SECTOR B"
@export var unlock_upgrade: UpgradeData
@export var target_zone_id: StringName = &"zone_02"
@export var open_height: float = 3.6
@export var open_duration: float = 2.2
@export var front_material: Material

var _is_open: bool = false
var _is_opening: bool = false
var _closed_y: float = 0.0

@onready var shutter_panel: StaticBody3D = $ShutterPanel
@onready var front_quad: MeshInstance3D = get_node_or_null("ShutterPanel/SectorBFront")
@onready var gate_label: Label3D = get_node_or_null("ShutterPanel/GateLabel")
@onready var status_lamp: MeshInstance3D = $ControlSwitch/StatusLamp


func _ready() -> void:
	_closed_y = shutter_panel.position.y
	if front_material != null and front_quad != null:
		front_quad.material_override = front_material
		front_quad.visible = true
		if gate_label != null:
			gate_label.visible = false
	elif gate_title != "SECTOR B":
		if front_quad != null:
			front_quad.visible = false
		if gate_label != null:
			gate_label.text = gate_title
			gate_label.visible = true
	else:
		if front_quad != null:
			front_quad.visible = true
		if gate_label != null:
			gate_label.visible = false
	EventBus.backlog_cleared.connect(_on_state_changed)
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.state_loaded.connect(_sync_open_state)
	_sync_open_state()


func _sync_open_state() -> void:
	if ProgressionManager.is_zone_unlocked(target_zone_id):
		_is_open = true
		_is_opening = false
		shutter_panel.position.y = _closed_y + 1.8
		shutter_panel.scale.y = 0.06
		shutter_panel.collision_layer = 0
		if gate_label != null:
			gate_label.visible = false
	_update_lamp()


func get_interaction_prompt(_player: Node) -> String:
	if _is_open:
		return "Portón %s abierto" % gate_title
	if _is_opening:
		return "Abriendo portón %s..." % gate_title
	if unlock_upgrade == null:
		return "Portón bloqueado"
	if unlock_upgrade.requires_backlog_cleared and not ProgressionManager.is_backlog_cleared(unlock_upgrade.required_zone_id):
		return "Portón %s — Limpiá el sector anterior primero" % gate_title
	var scaled_cost: int = ProgressionManager.get_upgrade_cost(unlock_upgrade)
	if not EconomyManager.can_afford(scaled_cost):
		return "Portón %s — $%d (faltan $%d)" % [gate_title, scaled_cost, scaled_cost - EconomyManager.money]
	return "[E] Abrir Portón %s ($%d)" % [gate_title, scaled_cost]


func interact(_player: Node) -> void:
	if _is_open or _is_opening or unlock_upgrade == null:
		return
	if unlock_upgrade.requires_backlog_cleared and not ProgressionManager.is_backlog_cleared(unlock_upgrade.required_zone_id):
		EventBus.hud_toast_requested.emit("Terminá el rescate del sector anterior para abrir %s." % gate_title)
		return
	var scaled_cost: int = ProgressionManager.get_upgrade_cost(unlock_upgrade)
	if not EconomyManager.can_afford(scaled_cost):
		EventBus.hud_toast_requested.emit("Necesitás $%d para abrir %s." % [scaled_cost, gate_title])
		return
	if ProgressionManager.purchase_upgrade(unlock_upgrade):
		_open_gate()


func _open_gate() -> void:
	_is_opening = true
	if gate_label != null:
		gate_label.visible = false
	ProgressionManager.unlock_zone(target_zone_id)
	EventBus.shutter_opened.emit(target_zone_id)
	_update_lamp()
	EventBus.hud_toast_requested.emit("¡Abriendo portón %s!" % gate_title)
	var tween: Tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(shutter_panel, "position:y", _closed_y + 1.8, open_duration)
	tween.tween_property(shutter_panel, "scale:y", 0.06, open_duration)
	await tween.finished
	shutter_panel.collision_layer = 0
	_is_opening = false
	_is_open = true
	_update_lamp()


func _on_state_changed(_zone_id: StringName) -> void:
	_update_lamp()


func _on_money_changed(_new_amount: int, _delta: int) -> void:
	_update_lamp()


func _on_upgrade_purchased(upgrade: UpgradeData) -> void:
	if unlock_upgrade != null and upgrade.id == unlock_upgrade.id and not _is_open and not _is_opening:
		_open_gate()


func _update_lamp() -> void:
	if status_lamp == null:
		return
	var mat: StandardMaterial3D = status_lamp.material_override as StandardMaterial3D
	if mat == null and status_lamp.mesh != null:
		mat = status_lamp.mesh.material as StandardMaterial3D
	if mat == null:
		return
	var ready: bool = _is_open or _is_opening or (unlock_upgrade != null and ProgressionManager.can_purchase_upgrade(unlock_upgrade))
	var color: Color = Color(0.2, 0.92, 0.38, 1.0) if ready else Color(0.32, 0.56, 0.38, 1.0)
	mat.albedo_color = color
	mat.emission = color
	mat.emission_energy_multiplier = 2.0 if ready else 0.45
