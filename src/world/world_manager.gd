class_name WorldManager
extends Node3D
## Instantiates and links all 9 procedural fixed-area zones sequentially from run_seed.

const ZONE_DATA_LIST: Array[ZoneData] = [
	preload("res://data/zones/zone_01_small_warehouse.tres"),
	preload("res://data/zones/zone_02_main_hall.tres"),
	preload("res://data/zones/zone_03_cold_chain.tres"),
	preload("res://data/zones/zone_04_ecommerce_pack.tres"),
	preload("res://data/zones/zone_05_heavy_freight.tres"),
	preload("res://data/zones/zone_06_customs_returns.tres"),
	preload("res://data/zones/zone_07_cross_dock.tres"),
	preload("res://data/zones/zone_08_robotics_hub.tres"),
	preload("res://data/zones/zone_09_industrial_park.tres"),
]

var zones_by_id: Dictionary = {}
var ordered_zones: Array[WarehouseZone] = []


func _ready() -> void:
	EventBus.zone_unlocked.connect(_on_zone_state_changed)
	EventBus.state_loaded.connect(_sync_zone_lighting)


func build_world(seed_val: int) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	zones_by_id.clear()
	ordered_zones.clear()
	ProgressionManager.zone_layouts.clear()

	var cursor_pos := Vector3.ZERO
	for zd in ZONE_DATA_LIST:
		var z: WarehouseZone = ProceduralZoneBuilder.build_zone(zd, seed_val, cursor_pos)
		add_child(z)
		zones_by_id[zd.id] = z
		ordered_zones.append(z)
		ProgressionManager.zone_layouts[zd.id] = z.layout_info
		cursor_pos = z.layout_info.get("exit_world_pos", cursor_pos)

	_sync_zone_lighting()


func get_zone(zone_id: StringName) -> WarehouseZone:
	return zones_by_id.get(zone_id, null) as WarehouseZone


func get_player_spawn_transform() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -1.35))


func _on_zone_state_changed(_zone_id: StringName) -> void:
	_sync_zone_lighting()


func _sync_zone_lighting() -> void:
	var highest_unlocked: int = 0
	for i in range(ZONE_DATA_LIST.size()):
		if ProgressionManager.is_zone_unlocked(ZONE_DATA_LIST[i].id):
			highest_unlocked = i
	# Keep lights active in all unlocked zones plus the immediate next zone behind the shutter.
	for i in range(ordered_zones.size()):
		if is_instance_valid(ordered_zones[i]):
			ordered_zones[i].set_zone_lights_active(i <= highest_unlocked + 1)
