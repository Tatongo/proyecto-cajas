extends Node3D
## Root gameplay scene entry point: parses CLI flags, loads Save v5, builds 9 zones, applies settings, and coordinates co-op & ambience.

@onready var world_manager: WorldManager = $WorldManager
@onready var player: PlayerController = $Player
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var minimap: MinimapOverlay = $MinimapOverlay
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $DirectionalLight3D

var quality_preset: int = 2 # 0=Bajo, 1=Medio, 2=Alto
var _remote_root: Node3D
var _remote_avatars: Dictionary = {} # peer_id -> RemotePlayerAvatar
var _amb_check_accum: float = 0.0


func _ready() -> void:
	_remote_root = Node3D.new()
	_remote_root.name = "RemotePlayers"
	add_child(_remote_root)

	hud.bind_player(player)
	minimap.bind_player(player)
	pause_menu.bind_player(player)
	pause_menu.bind_minimap(minimap)
	pause_menu.bind_main(self)

	NetworkManager.world_snapshot_received.connect(_on_world_snapshot_received)
	NetworkManager.session_changed.connect(_sync_remote_avatars)
	NetworkManager.remote_ping_received.connect(_on_remote_ping_received)
	NetworkManager.remote_item_consumed.connect(_on_remote_item_consumed)

	var all_args: PackedStringArray = OS.get_cmdline_user_args()
	all_args.append_array(OS.get_cmdline_args())
	var skip_save: bool = "--no-save" in all_args
	var force_titanic: bool = "--titanic" in all_args
	var cli_seed: int = 0
	for a in all_args:
		if a.begins_with("--seed="):
			cli_seed = maxi(0, int(a.substr(7)))

	var loaded: bool = false
	if not skip_save and cli_seed == 0 and not force_titanic and SaveManager.has_save():
		loaded = (SaveManager.load_game() == OK)

	if not loaded:
		if force_titanic:
			ProgressionManager.set_campaign_mode(&"titanic")
		ProgressionManager.ensure_run_seed(cli_seed)

	apply_saved_settings()

	world_manager.build_world(ProgressionManager.run_seed)
	player.global_transform = world_manager.get_player_spawn_transform()
	EventBus.state_loaded.emit()

	if loaded:
		EventBus.hud_toast_requested.emit("Progreso cargado (Semilla #%d). [M] Plano | [Esc/Tab] Gestión/Co-op." % ProgressionManager.run_seed)
	else:
		var m_lbl: String = "TITÁNICA" if ProgressionManager.campaign_mode == &"titanic" else "ESTÁNDAR"
		EventBus.hud_toast_requested.emit("Semilla #%d (%s) — [R] Escáner | [Q] Ping | [M] Plano | [Tab] Co-op." % [ProgressionManager.run_seed, m_lbl])


func apply_saved_settings() -> void:
	player.apply_fov(float(SaveManager.get_setting("fov", 75.0)))
	player.apply_mouse_sensitivity(float(SaveManager.get_setting("mouse_sens", 1.0)))
	apply_quality_preset(int(SaveManager.get_setting("quality_preset", 2)))


func apply_quality_preset(preset: int) -> void:
	quality_preset = clampi(preset, 0, 2)
	SaveManager.set_setting("quality_preset", quality_preset)
	if world_env != null and world_env.environment != null:
		world_env.environment.ssao_enabled = (quality_preset >= 2)
	if sun_light != null:
		sun_light.shadow_enabled = (quality_preset >= 1)
		sun_light.shadow_blur = 1.5 if quality_preset >= 2 else 0.6


func _process(delta: float) -> void:
	_amb_check_accum += delta
	if _amb_check_accum >= 0.5:
		_amb_check_accum = 0.0
		var z9: WarehouseZone = world_manager.get_zone(&"zone_09")
		if z9 != null and is_instance_valid(z9) and player.global_position.z < z9.global_position.z + 2.0:
			AudioManager.set_ambience(&"ambience_park")
		else:
			AudioManager.set_ambience(&"ambience_hum")

	if not NetworkManager.is_online:
		return
	var held_lbl: String = ""
	var held: CarryableItem = player.get_held_item()
	if held != null and held.item_data != null:
		held_lbl = held.item_data.display_name
	NetworkManager.send_local_player_state(player.global_position, player.rotation.y, held_lbl, delta)

	for p_id in _remote_avatars.keys():
		var av: RemotePlayerAvatar = _remote_avatars[p_id]
		if not is_instance_valid(av):
			continue
		if NetworkManager.connected_peers.has(p_id):
			var info: Dictionary = NetworkManager.connected_peers[p_id]
			av.target_pos = info.get("pos", av.target_pos)
			av.target_yaw = float(info.get("yaw", av.target_yaw))
			av.held_label = String(info.get("held_label", ""))


func _on_world_snapshot_received(_snapshot: Dictionary) -> void:
	world_manager.build_world(ProgressionManager.run_seed)
	player.global_transform = world_manager.get_player_spawn_transform()
	_sync_remote_avatars()
	EventBus.state_loaded.emit()
	EventBus.hud_toast_requested.emit("¡Sincronizado con el Host! Semilla #%d." % ProgressionManager.run_seed)


func _sync_remote_avatars() -> void:
	var my_id: int = NetworkManager.get_local_peer_id()
	player.peer_id = my_id

	var active_remote: Dictionary = {}
	for k in NetworkManager.connected_peers.keys():
		var p_id: int = int(k)
		if p_id == my_id:
			continue
		active_remote[p_id] = true
		var info: Dictionary = NetworkManager.connected_peers[k]
		var pname: String = String(info.get("name", "Amigo"))
		var col: Color = NetworkManager.get_peer_color(p_id)
		if not _remote_avatars.has(p_id):
			var av := RemotePlayerAvatar.new()
			av.name = "Peer_%d" % p_id
			av.setup(p_id, pname, col)
			_remote_root.add_child(av)
			av.global_position = info.get("pos", Vector3(0.8, 0.05, -1.6))
			av.target_pos = av.global_position
			_remote_avatars[p_id] = av
		else:
			(_remote_avatars[p_id] as RemotePlayerAvatar).setup(p_id, pname, col)

	for existing_id in _remote_avatars.keys():
		if not active_remote.has(existing_id):
			var old_av: Node = _remote_avatars[existing_id]
			if is_instance_valid(old_av):
				old_av.queue_free()
			_remote_avatars.erase(existing_id)


func _on_remote_ping_received(world_pos: Vector3, label: String, _peer_id: int, color: Color) -> void:
	var marker := PingMarker.new()
	marker.label_text = label
	marker.ping_color = color
	add_child(marker)
	marker.global_position = world_pos
	AudioManager.play_sfx(&"scanner_beep", -9.0, 0.0)


func _on_remote_item_consumed(pid: String) -> void:
	for z in world_manager.ordered_zones:
		var items_root: Node = z.get_node_or_null("InitialItems")
		if items_root == null:
			continue
		for ch in items_root.get_children():
			if ch is CarryableItem and (ch as CarryableItem).persistent_id == pid:
				ch.queue_free()
				return
