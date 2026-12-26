class_name ZoneData
extends Resource
## Data definition for a procedural fixed-area warehouse hall or outdoor industrial park zone.

@export var id: StringName = &"zone_01"
@export var zone_index: int = 0
@export var short_tag: String = "G1"
@export var display_name: String = "Galpón"
@export var unlock_cost: int = 0
@export var target_area_m2: float = 168.0
@export var is_outdoor_park: bool = false
@export var accent_color: Color = Color(0.22, 0.48, 0.78, 1.0)
@export var unlocked_by_default: bool = false

@export_group("Balanced Clutter & Spawning")
@export var initial_trash_count: int = 6
@export var initial_loose_count: int = 0
@export var initial_backlog_count: int = 4
@export var order_spawn_interval: float = 9.0
@export var backlog_items: Array[CarryableData] = []
@export var spawn_pool: Array[CarryableData] = []

@export_group("Zone Capabilities")
@export var has_hand_truck: bool = false
@export var has_forklift: bool = false
@export var has_sorter_express: bool = false
@export var agv_count: int = 1
@export var agv_start_number: int = 1

@export_group("Upgrades & Linking")
@export var remodel_upgrade: UpgradeData
@export var tool_upgrade: UpgradeData
@export var staff_upgrade: UpgradeData
@export var conveyor_upgrade: UpgradeData
@export var agv_upgrade: UpgradeData
@export var exit_gate_upgrade: UpgradeData
@export var next_zone_id: StringName = &""
@export var exit_gate_title: String = ""
