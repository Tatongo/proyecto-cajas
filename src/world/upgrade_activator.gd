class_name UpgradeActivator
extends Node3D
## Shows and enables its subtree only once `required_upgrade_id` is purchased (or loaded from save).

@export var required_upgrade_id: StringName = &""
@export var start_active_if_empty: bool = true

var _orig_layers: Dictionary = {}


func _ready() -> void:
	_cache_collision_layers(self)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.state_loaded.connect(_sync_state)
	_sync_state()


func _on_upgrade_purchased(upgrade: UpgradeData) -> void:
	if upgrade != null and upgrade.id == required_upgrade_id:
		_sync_state()


func _sync_state() -> void:
	var active: bool = start_active_if_empty if required_upgrade_id == &"" else ProgressionManager.has_upgrade(required_upgrade_id)
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	for node in _orig_layers.keys():
		if is_instance_valid(node) and node is CollisionObject3D:
			var co: CollisionObject3D = node
			co.collision_layer = int(_orig_layers[node]) if active else 0


func _cache_collision_layers(node: Node) -> void:
	if node is CollisionObject3D:
		_orig_layers[node] = (node as CollisionObject3D).collision_layer
	for child in node.get_children():
		_cache_collision_layers(child)
