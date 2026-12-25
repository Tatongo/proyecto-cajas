class_name BaseMachine
extends Node3D
## Base class for modular warehouse automation machines (Phase 2+).

@export var machine_id: StringName = &""
@export var is_powered: bool = true
@export_range(0.1, 5.0, 0.1) var speed_multiplier: float = 1.0


func set_powered(enabled: bool) -> void:
	is_powered = enabled


func get_effective_speed(base_speed: float) -> float:
	if not is_powered:
		return 0.0
	return base_speed * speed_multiplier
