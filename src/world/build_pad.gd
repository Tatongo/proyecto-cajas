class_name BuildPad
extends StaticBody3D
## Diegetic floor pad to purchase upgrades directly in the 3D warehouse world.

@export var upgrade_data: UpgradeData

@onready var pad_mesh: MeshInstance3D = $PadMesh
@onready var label_3d: Label3D = $Label3D


func _ready() -> void:
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.backlog_cleared.connect(_on_backlog_cleared)
	EventBus.state_loaded.connect(_refresh_visuals)
	_refresh_visuals()


func get_interaction_prompt(_player: Node) -> String:
	if upgrade_data == null:
		return ""
	if ProgressionManager.has_upgrade(upgrade_data.id):
		return ""
	for req_id in upgrade_data.required_upgrades:
		if not ProgressionManager.has_upgrade(req_id):
			return "%s (requiere mejora previa)" % upgrade_data.display_name
	if upgrade_data.requires_backlog_cleared and not ProgressionManager.is_backlog_cleared(upgrade_data.required_zone_id):
		return "%s (limpiá el sector primero)" % upgrade_data.display_name
	var scaled_cost: int = ProgressionManager.get_upgrade_cost(upgrade_data)
	if not EconomyManager.can_afford(scaled_cost):
		return "%s — $%d (te faltan $%d)" % [upgrade_data.display_name, scaled_cost, scaled_cost - EconomyManager.money]
	return "[E] Comprar: %s ($%d)" % [upgrade_data.display_name, scaled_cost]


func interact(_player: Node) -> void:
	if upgrade_data == null:
		return
	if ProgressionManager.has_upgrade(upgrade_data.id):
		return
	if upgrade_data.requires_backlog_cleared and not ProgressionManager.is_backlog_cleared(upgrade_data.required_zone_id):
		EventBus.hud_toast_requested.emit("Primero terminá de limpiar y despachar este sector.")
		return
	var scaled_cost: int = ProgressionManager.get_upgrade_cost(upgrade_data)
	if not EconomyManager.can_afford(scaled_cost):
		EventBus.hud_toast_requested.emit("Necesitás $%d para esta mejora." % scaled_cost)
		return
	ProgressionManager.purchase_upgrade(upgrade_data)


func _on_upgrade_purchased(upgrade: UpgradeData) -> void:
	if upgrade_data != null and upgrade.id == upgrade_data.id:
		_refresh_visuals()


func _on_money_changed(_new_amount: int, _delta: int) -> void:
	_refresh_visuals()


func _on_backlog_cleared(_zone_id: StringName) -> void:
	_refresh_visuals()


func _refresh_visuals() -> void:
	if upgrade_data == null:
		visible = false
		collision_layer = 0
		return
	if ProgressionManager.has_upgrade(upgrade_data.id):
		visible = false
		collision_layer = 0
		return

	visible = true
	collision_layer = 4
	var ready: bool = ProgressionManager.can_purchase_upgrade(upgrade_data)
	var scaled_cost: int = ProgressionManager.get_upgrade_cost(upgrade_data)
	label_3d.text = "%s\n$%d" % [upgrade_data.display_name.to_upper(), scaled_cost]
	label_3d.modulate = Color(0.55, 1.0, 0.65, 1.0) if ready else Color(0.95, 0.88, 0.65, 1.0)
	if pad_mesh.mesh != null and pad_mesh.mesh.material is StandardMaterial3D:
		var mat: StandardMaterial3D = pad_mesh.mesh.material as StandardMaterial3D
		mat.albedo_color = Color(0.18, 0.72, 0.42, 0.55) if ready else Color(0.18, 0.44, 0.78, 0.45)
		mat.emission = Color(0.18, 0.72, 0.42, 1.0) if ready else Color(0.22, 0.52, 0.88, 1.0)
