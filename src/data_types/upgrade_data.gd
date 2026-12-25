class_name UpgradeData
extends Resource
## Data definition for tools, remodels, automation unlocks, and zone expansions.

enum UpgradeCategory {
	TOOL = 0,
	REMODEL = 1,
	AUTOMATION = 2,
	EXPANSION = 3,
}

@export var id: StringName = &""
@export var display_name: String = "Mejora"
@export_multiline var description: String = ""
@export var category: UpgradeCategory = UpgradeCategory.TOOL
@export var cost: int = 100

@export_group("Requirements")
@export var required_zone_id: StringName = &"zone_01"
@export var requires_backlog_cleared: bool = false
@export var required_upgrades: Array[StringName] = []

@export_group("Effects")
@export var payout_bonus_add: float = 0.0
@export var heavy_speed_bonus_add: float = 0.0
@export var lift_time_multiplier: float = 1.0
