class_name PlayerController
extends CharacterBody3D
## First-person controller with weight-sensitive movement, bobbing, and tactile interaction.

signal prompt_changed(prompt_text: String)
signal lift_state_changed(progress: float, label: String)
signal held_item_updated(item_name: String, weight_kg: float, is_slow: bool)

@export var walk_speed: float = 4.6
@export var sprint_speed: float = 6.9
@export var jump_velocity: float = 4.6
@export var mouse_sensitivity: float = 0.0022
@export var gravity_scale: float = 1.0

var _mouse_captured: bool = true
var _bob_time: float = 0.0
var _base_camera_y: float = 0.0
var _last_prompt: String = ""

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: InteractionRay = $Head/Camera3D/InteractionRay
@onready var hold_point: Marker3D = $Head/Camera3D/HoldPoint
@onready var carry_component: CarryComponent = $CarryComponent


func _ready() -> void:
	_base_camera_y = camera.position.y
	carry_component.setup(hold_point)
	carry_component.held_item_changed.connect(_on_held_item_changed)
	carry_component.lift_progress_changed.connect(_on_lift_progress_changed)
	_capture_mouse(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_mouse"):
		_capture_mouse(false)
		return

	if not _mouse_captured and event is InputEventMouseButton and event.pressed:
		_capture_mouse(true)
		return

	if _mouse_captured and event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		rotate_y(-motion.relative.x * mouse_sensitivity)
		head.rotate_x(-motion.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))

	if event.is_action_pressed(&"drop_item") and carry_component.has_item():
		carry_component.drop_item(camera)


func _physics_process(delta: float) -> void:
	_apply_movement(delta)
	_update_interaction(delta)
	_update_camera_feedback(delta)


func _apply_movement(delta: float) -> void:
	if not is_on_floor():
		var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
		velocity.y -= gravity * gravity_scale * delta

	if Input.is_action_just_pressed(&"jump") and is_on_floor() and carry_component.can_jump():
		velocity.y = jump_velocity

	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var is_sprinting: bool = Input.is_action_pressed(&"sprint") and carry_component.can_sprint()
	var base_speed: float = sprint_speed if is_sprinting else walk_speed
	var speed: float = base_speed * carry_component.get_speed_multiplier()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 9.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 9.0 * delta)

	move_and_slide()


func _update_interaction(delta: float) -> void:
	var target: Node = interaction_ray.get_interactable()
	var prompt: String = ""

	if target != null and target.has_method("get_interaction_prompt"):
		prompt = String(target.get_interaction_prompt(self))

	if prompt != _last_prompt:
		_last_prompt = prompt
		prompt_changed.emit(prompt)

	if not _mouse_captured:
		carry_component.cancel_lift()
		return

	if target != null and Input.is_action_just_pressed(&"secondary_action"):
		if target.has_method("secondary_interact"):
			target.secondary_interact(self)

	if target is CarryableItem and not carry_component.has_item():
		var item: CarryableItem = target
		var lift_duration: float = item.get_pickup_duration(self)
		if lift_duration > 0.05:
			if Input.is_action_pressed(&"interact"):
				carry_component.continue_lift(item, lift_duration, delta)
			else:
				carry_component.cancel_lift()
			return

	carry_component.cancel_lift()

	if target != null and Input.is_action_just_pressed(&"interact"):
		if target.has_method("interact"):
			target.interact(self)


func _update_camera_feedback(delta: float) -> void:
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var target_y: float = _base_camera_y
	if is_on_floor() and horiz_speed > 0.2:
		var bob_freq: float = 9.5 if not carry_component.is_holding_heavy() else 6.0
		var bob_amp: float = 0.032 if not carry_component.is_holding_heavy() else 0.048
		_bob_time += delta * bob_freq
		target_y += sin(_bob_time) * bob_amp
	else:
		_bob_time = 0.0

	var lift_progress: float = carry_component.get_lift_progress()
	if lift_progress > 0.0:
		target_y -= sin(lift_progress * PI) * 0.14

	camera.position.y = lerpf(camera.position.y, target_y, clampf(10.0 * delta, 0.0, 1.0))


func _capture_mouse(capture: bool) -> void:
	_mouse_captured = capture
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


func is_carrying_item() -> bool:
	return carry_component.has_item()


func get_held_item() -> CarryableItem:
	return carry_component.held_item


func try_pick_up_item(item: CarryableItem) -> bool:
	return carry_component.pick_up(item)


func consume_held_item() -> CarryableItem:
	return carry_component.consume_held_item()


func _on_held_item_changed(item: CarryableItem) -> void:
	if item == null or item.item_data == null:
		held_item_updated.emit("", 0.0, false)
		return
	var is_slow: bool = carry_component.get_speed_multiplier() < 0.78
	held_item_updated.emit(item.item_data.display_name, item.item_data.weight_kg, is_slow)


func _on_lift_progress_changed(progress: float, label: String) -> void:
	lift_state_changed.emit(progress, label)
