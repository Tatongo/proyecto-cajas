class_name PlayerController
extends CharacterBody3D
## First-person controller with weight-sensitive carrying, charged throw, hand scanner [R],
## 3D co-op ping [Q], usable HandTruck pushing, and MP-ready peer_id ownership.

signal prompt_changed(prompt_text: String)
signal lift_state_changed(progress: float, label: String)
signal throw_charge_changed(progress: float, label: String)
signal held_item_updated(item_name: String, weight_kg: float, is_slow: bool)
signal cart_state_changed(is_pushing: bool, count: int, cap: int)
signal vehicle_state_changed(is_driving: bool, count: int, cap: int)

@export var peer_id: int = 1
@export var walk_speed: float = 4.6
@export var sprint_speed: float = 6.9
@export var jump_velocity: float = 4.6
@export var mouse_sensitivity: float = 0.0022
@export var gravity_scale: float = 1.0

var pushed_cart: HandTruck = null
var driven_forklift: Forklift = null
var _mouse_captured: bool = true
var _bob_time: float = 0.0
var _step_accum: float = 0.0
var _base_camera_y: float = 0.0
var _last_prompt: String = ""
var _drop_held_time: float = 0.0
var _is_charging_throw: bool = false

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


func apply_fov(fov_deg: float) -> void:
	if camera != null:
		camera.fov = clampf(fov_deg, 65.0, 100.0)


func apply_mouse_sensitivity(scale_mult: float) -> void:
	mouse_sensitivity = 0.0022 * clampf(scale_mult, 0.4, 2.2)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return

	if not _mouse_captured and event is InputEventMouseButton and event.pressed:
		_capture_mouse(true)
		return

	if _mouse_captured and event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		rotate_y(-motion.relative.x * mouse_sensitivity)
		head.rotate_x(-motion.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))

	if event.is_action_pressed(&"hand_scanner"):
		try_manual_scan()

	if event.is_action_pressed(&"coop_ping"):
		place_coop_ping()

	if event.is_action_pressed(&"drop_item"):
		if is_driving_forklift():
			exit_forklift()
		elif is_pushing_cart():
			stop_pushing_cart()
		elif carry_component.has_item():
			var held: CarryableItem = carry_component.held_item
			if held.item_data != null and held.item_data.size_tier >= CarryableData.SizeTier.HEAVY:
				carry_component.drop_item(camera, 1.4)
			else:
				_is_charging_throw = true
				_drop_held_time = 0.0
	elif event.is_action_released(&"drop_item") and _is_charging_throw:
		_release_throw()

	if is_driving_forklift():
		if event.is_action_pressed(&"secondary_action"):
			driven_forklift.toggle_mast_lift()
		elif event.is_action_pressed(&"interact"):
			driven_forklift.try_dispatch_nearby()


func _physics_process(delta: float) -> void:
	if is_driving_forklift():
		var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		driven_forklift.drive_step(-input_dir.y, input_dir.x, delta)
		global_position = driven_forklift.driver_seat.global_position
		rotation.y = driven_forklift.rotation.y
		vehicle_state_changed.emit(true, driven_forklift.get_item_count(), driven_forklift.max_slots)
		var p_txt: String = "Autoelevador (%d/%d) — [W/S] Avanzar | [A/D] Girar | [F] Horquilla | [G] Bajar" % [driven_forklift.get_item_count(), driven_forklift.max_slots]
		if p_txt != _last_prompt:
			_last_prompt = p_txt
			prompt_changed.emit(p_txt)
		return
	_apply_movement(delta)
	_update_throw_charge(delta)
	_update_pushed_cart(delta)
	_update_interaction(delta)
	_update_camera_feedback(delta)


func _update_throw_charge(delta: float) -> void:
	if not _is_charging_throw:
		return
	if not carry_component.has_item():
		_is_charging_throw = false
		_drop_held_time = 0.0
		throw_charge_changed.emit(0.0, "")
		return
	_drop_held_time += delta
	var ratio: float = clampf((_drop_held_time - 0.18) / 0.67, 0.0, 1.0)
	if _drop_held_time >= 0.18:
		throw_charge_changed.emit(ratio, "Lanzando (%d%%)..." % int(round(ratio * 100.0)))
	if _drop_held_time >= 0.85:
		_release_throw()


func _release_throw() -> void:
	_is_charging_throw = false
	var held_t: float = _drop_held_time
	_drop_held_time = 0.0
	throw_charge_changed.emit(0.0, "")
	if not carry_component.has_item():
		return
	var held: CarryableItem = carry_component.held_item
	if held_t < 0.18 or held.item_data == null or held.item_data.size_tier >= CarryableData.SizeTier.HEAVY:
		carry_component.drop_item(camera, 1.6)
		return
	var charge: float = clampf((held_t - 0.18) / 0.67, 0.0, 1.0)
	var max_spd: float = 5.2 if held.item_data.size_tier == CarryableData.SizeTier.MEDIUM else 7.8
	var throw_spd: float = lerpf(3.2, max_spd, charge)
	carry_component.drop_item(camera, throw_spd)
	ProgressionManager.increment_stat("boxes_thrown", 1)
	AudioManager.play_sfx(&"pickup_light", -3.0, 0.12)


func try_manual_scan() -> CarryableItem:
	var origin: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z.normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * 3.4, 4)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit.get("collider")
	if not (collider is CarryableItem):
		return null
	var item: CarryableItem = collider as CarryableItem
	if item.item_data == null or item.item_data.kind != CarryableData.ItemKind.SEALED_PACKAGE:
		EventBus.hud_toast_requested.emit("Solo se escanean paquetes sellados.")
		return null
	if item.mark_scanned(1.25):
		ProgressionManager.increment_stat("manual_scans", 1)
		EventBus.scanner_beeped.emit()
		var extra: String = item.get_active_condition_tags()
		EventBus.hud_toast_requested.emit("Escaneado: %s (+25%%) [%s]" % [item.item_data.display_name, extra])
	else:
		AudioManager.play_sfx(&"scanner_beep", -9.0, 0.0)
		EventBus.hud_toast_requested.emit("%s ya escaneado (x%.2f)." % [item.item_data.display_name, item.scan_multiplier])
	return item


func place_coop_ping(custom_label: String = "") -> PingMarker:
	var origin: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z.normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * 28.0, 5)
	query.collide_with_bodies = true
	query.collide_with_areas = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var hit_pos: Vector3 = origin + forward * 8.0
	var lbl: String = custom_label
	if not hit.is_empty():
		hit_pos = hit["position"]
		if lbl.is_empty():
			var col: Object = hit.get("collider")
			if col is CarryableItem and (col as CarryableItem).item_data != null:
				lbl = (col as CarryableItem).item_data.display_name.to_upper()
			elif col is BuildPad and (col as BuildPad).upgrade_data != null:
				lbl = "MEJORA"
			else:
				lbl = "¡ACÁ!"
	elif lbl.is_empty():
		lbl = "¡ACÁ!"

	var marker := PingMarker.new()
	marker.label_text = lbl
	marker.ping_color = NetworkManager.get_peer_color(peer_id) if NetworkManager.is_online else Color(0.18, 0.88, 1.0, 1.0)
	get_tree().current_scene.add_child(marker)
	marker.global_position = hit_pos
	AudioManager.play_sfx(&"scanner_beep", -9.0, 0.0)
	EventBus.ping_placed.emit(hit_pos, lbl, peer_id)
	NetworkManager.send_ping(hit_pos, lbl)
	return marker


func _apply_movement(delta: float) -> void:
	if not is_on_floor():
		var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
		velocity.y -= gravity * gravity_scale * delta

	if Input.is_action_just_pressed(&"jump") and is_on_floor() and carry_component.can_jump() and not is_pushing_cart():
		velocity.y = jump_velocity

	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var is_sprinting: bool = Input.is_action_pressed(&"sprint") and carry_component.can_sprint()
	var base_speed: float = sprint_speed if is_sprinting else walk_speed
	var speed_mult: float = 1.0 if is_pushing_cart() else carry_component.get_speed_multiplier()
	var speed: float = base_speed * speed_mult

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 9.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 9.0 * delta)

	move_and_slide()

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.6:
		_step_accum += horiz_speed * delta
		var step_dist: float = 1.9 if not is_sprinting else 2.2
		if _step_accum >= step_dist:
			_step_accum = 0.0
			AudioManager.play_sfx(&"footstep", -16.0, 0.14)
	else:
		_step_accum = 0.0


func _update_pushed_cart(delta: float) -> void:
	if not is_pushing_cart():
		return
	var forward: Vector3 = -global_transform.basis.z.normalized()
	var origin: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)
	var target_dist: float = 1.25
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * (target_dist + 0.35), 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var target_pos: Vector3 = global_position + forward * target_dist
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		target_pos = Vector3(hit_pos.x, global_position.y, hit_pos.z) - forward * 0.42
	target_pos.y = global_position.y

	var alpha: float = clampf(14.0 * delta, 0.0, 1.0)
	pushed_cart.global_position = pushed_cart.global_position.lerp(target_pos, alpha)
	pushed_cart.global_rotation = Vector3(0.0, lerp_angle(pushed_cart.global_rotation.y, global_rotation.y, alpha), 0.0)
	cart_state_changed.emit(true, pushed_cart.get_item_count(), pushed_cart.max_slots)


func _update_interaction(delta: float) -> void:
	var target: Node = interaction_ray.get_interactable()
	var prompt: String = ""

	if target != null and target.has_method("get_interaction_prompt"):
		prompt = String(target.get_interaction_prompt(self))
	elif is_pushing_cart():
		prompt = "Empujando zorra (%d/%d) — [G] Estacionar" % [pushed_cart.get_item_count(), pushed_cart.max_slots]

	if prompt != _last_prompt:
		_last_prompt = prompt
		prompt_changed.emit(prompt)

	if not _mouse_captured or get_tree().paused:
		carry_component.cancel_lift()
		return

	if target != null and Input.is_action_just_pressed(&"secondary_action"):
		if target.has_method("secondary_interact"):
			target.secondary_interact(self)

	if target is CarryableItem and not carry_component.has_item() and not is_pushing_cart():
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
		var heavy: bool = carry_component.is_holding_heavy() and not is_pushing_cart()
		var bob_freq: float = 9.5 if not heavy else 6.0
		var bob_amp: float = 0.03 if not heavy else 0.048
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


func set_mouse_captured(captured: bool) -> void:
	_capture_mouse(captured)


func is_carrying_item() -> bool:
	return carry_component.has_item()


func is_pushing_cart() -> bool:
	return pushed_cart != null and is_instance_valid(pushed_cart)


func get_pushed_cart() -> HandTruck:
	return pushed_cart


func start_pushing_cart(cart: HandTruck) -> void:
	if cart == null or is_carrying_item() or is_pushing_cart():
		return
	pushed_cart = cart
	pushed_cart.set_pushed_state(true, peer_id)
	AudioManager.play_sfx(&"pickup_light", -4.0, 0.04)
	cart_state_changed.emit(true, pushed_cart.get_item_count(), pushed_cart.max_slots)


func stop_pushing_cart() -> void:
	if not is_pushing_cart():
		return
	pushed_cart.set_pushed_state(false, 0)
	pushed_cart = null
	AudioManager.play_sfx(&"drop_box", -6.0, 0.05)
	cart_state_changed.emit(false, 0, 3)


func is_driving_forklift() -> bool:
	return driven_forklift != null and is_instance_valid(driven_forklift)


func get_driven_forklift() -> Forklift:
	return driven_forklift


func enter_forklift(fl: Forklift) -> void:
	if fl == null or is_carrying_item() or is_pushing_cart() or is_driving_forklift():
		return
	driven_forklift = fl
	driven_forklift.set_driver(peer_id)
	collision_layer = 0
	global_position = driven_forklift.driver_seat.global_position
	rotation.y = driven_forklift.rotation.y
	AudioManager.play_sfx(&"truck_horn", -10.0, 0.08)
	vehicle_state_changed.emit(true, driven_forklift.get_item_count(), driven_forklift.max_slots)


func exit_forklift() -> void:
	if not is_driving_forklift():
		return
	var fl: Forklift = driven_forklift
	driven_forklift = null
	fl.set_driver(0)
	collision_layer = 2
	var side_exit: Vector3 = fl.global_position + fl.global_transform.basis.x * 1.45 + Vector3(0.0, 0.1, 0.0)
	global_position = side_exit
	vehicle_state_changed.emit(false, 0, 4)


func get_held_item() -> CarryableItem:
	return carry_component.held_item


func try_pick_up_item(item: CarryableItem) -> bool:
	if is_pushing_cart() or is_driving_forklift():
		return false
	return carry_component.pick_up(item)


func release_held_item_without_drop() -> CarryableItem:
	if not carry_component.has_item():
		return null
	var item: CarryableItem = carry_component.held_item
	carry_component.held_item = null
	carry_component.held_item_changed.emit(null)
	return item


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
