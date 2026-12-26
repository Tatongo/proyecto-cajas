class_name CarryableData
extends Resource
## Data definition for any physical item the player can carry, sort, pack, or ship.

enum ItemKind {
	TRASH = 0,
	LOOSE_PRODUCT = 1,
	SEALED_PACKAGE = 2,
	CONTAINER_BOX = 3,
}

enum SizeTier {
	SMALL = 0,
	MEDIUM = 1,
	HEAVY = 2,
	BULKY = 3,
}

enum ZoneTag {
	NONE = 0,
	ZONE_A = 1,
	ZONE_B = 2,
	EXPRESS = 3,
	FRAGILE = 4,
	COLD = 5,
	CUSTOMS = 6,
}

@export var id: StringName = &""
@export var display_name: String = "Objeto"
@export var kind: ItemKind = ItemKind.SEALED_PACKAGE
@export var size_tier: SizeTier = SizeTier.SMALL
@export var zone_tag: ZoneTag = ZoneTag.ZONE_A

@export_group("Physics & Carrying")
@export var weight_kg: float = 2.0
@export var pickup_time: float = 0.0
@export_range(0.2, 1.2, 0.02) var speed_multiplier: float = 1.0
@export var allow_sprint: bool = true
@export var allow_jump: bool = true

@export_group("Economy & Visuals")
@export var payout: int = 10
@export var is_fragile: bool = false
@export var mesh_size: Vector3 = Vector3(0.45, 0.35, 0.4)
@export var box_color: Color = Color(0.812, 0.635, 0.42, 1.0)
@export var label_color: Color = Color(0.169, 0.424, 0.69, 1.0)
