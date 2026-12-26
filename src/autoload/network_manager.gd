extends Node
## Host-Authoritative ENet Co-op NetworkManager (2-4 players) syncing run_seed, deltas, peers, pings, and removals.

signal session_changed()
signal world_snapshot_received(snapshot: Dictionary)
signal remote_ping_received(world_pos: Vector3, label: String, peer_id: int, color: Color)
signal remote_item_consumed(persistent_id: String)

const DEFAULT_PORT: int = 24567
const MAX_PLAYERS: int = 4
const PLAYER_COLORS: Array[Color] = [
	Color(0.96, 0.78, 0.18, 1.0), # Gold
	Color(0.95, 0.45, 0.16, 1.0), # Safety Orange
	Color(0.18, 0.82, 0.96, 1.0), # Cyan
	Color(0.32, 0.88, 0.44, 1.0), # Emerald
]

var is_online: bool = false
var local_player_name: String = "Operario"
var status_text: String = "Solo (Offline)"
var connected_peers: Dictionary = {} # peer_id (int) -> Dictionary

var _peer: ENetMultiplayerPeer = null
var _tx_accum: float = 0.0
var _applying_network_sync: bool = false
var _last_snapshot_seed: int = 0


func _ready() -> void:
	EventBus.money_changed.connect(_on_host_state_changed)
	EventBus.upgrade_purchased.connect(_on_host_upgrade_changed)
	EventBus.zone_unlocked.connect(_on_host_zone_changed)
	EventBus.backlog_cleared.connect(_on_host_zone_changed)
	EventBus.item_cleared.connect(_on_host_item_cleared)
	EventBus.demand_event_changed.connect(_on_host_demand_event_changed)


func get_local_peer_id() -> int:
	if is_online and multiplayer.has_multiplayer_peer():
		return multiplayer.get_unique_id()
	return 1


func is_host() -> bool:
	return not is_online or (multiplayer.has_multiplayer_peer() and multiplayer.is_server())


func get_peer_color(p_id: int) -> Color:
	var info: Dictionary = connected_peers.get(p_id, {})
	var idx: int = int(info.get("color_idx", 0)) % PLAYER_COLORS.size()
	return PLAYER_COLORS[idx]


func host_game(port: int = DEFAULT_PORT, player_name: String = "Host") -> Error:
	disconnect_session()
	local_player_name = player_name.strip_edges() if not player_name.strip_edges().is_empty() else "Host"
	_peer = ENetMultiplayerPeer.new()
	var err: Error = _peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		_peer = null
		status_text = "Error al crear servidor (%d)" % err
		session_changed.emit()
		return err
	multiplayer.multiplayer_peer = _peer
	is_online = true
	_connect_mp_signals()
	connected_peers = {
		1: {
			"name": local_player_name,
			"color_idx": 0,
			"pos": Vector3.ZERO,
			"yaw": 0.0,
			"held_label": "",
		},
	}
	status_text = "Host activo (puerto %d) — 1/%d" % [port, MAX_PLAYERS]
	EventBus.hud_toast_requested.emit("Servidor Co-op iniciado en puerto %d." % port)
	session_changed.emit()
	return OK


func join_game(address: String, port: int = DEFAULT_PORT, player_name: String = "Amigo") -> Error:
	disconnect_session()
	var clean_ip: String = address.strip_edges()
	if clean_ip.is_empty():
		clean_ip = "127.0.0.1"
	local_player_name = player_name.strip_edges() if not player_name.strip_edges().is_empty() else "Amigo"
	_peer = ENetMultiplayerPeer.new()
	var err: Error = _peer.create_client(clean_ip, port)
	if err != OK:
		_peer = null
		status_text = "Error al conectar (%d)" % err
		session_changed.emit()
		return err
	multiplayer.multiplayer_peer = _peer
	is_online = true
	_connect_mp_signals()
	status_text = "Conectando a %s:%d..." % [clean_ip, port]
	session_changed.emit()
	return OK


func disconnect_session() -> void:
	_disconnect_mp_signals()
	if _peer != null:
		_peer.close()
		_peer = null
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer = null
	is_online = false
	connected_peers.clear()
	status_text = "Solo (Offline)"
	session_changed.emit()


func send_local_player_state(pos: Vector3, yaw: float, held_label: String, delta: float) -> void:
	if not is_online or not multiplayer.has_multiplayer_peer():
		return
	var my_id: int = get_local_peer_id()
	if connected_peers.has(my_id):
		var d: Dictionary = connected_peers[my_id]
		d["pos"] = pos
		d["yaw"] = yaw
		d["held_label"] = held_label
	_tx_accum += delta
	if _tx_accum < 0.066: # ~15 Hz
		return
	_tx_accum = 0.0
	_rpc_update_peer_transform.rpc(pos, yaw, held_label)


func send_ping(world_pos: Vector3, label: String) -> void:
	if not is_online or not multiplayer.has_multiplayer_peer():
		return
	_rpc_remote_ping.rpc(world_pos, label)


func request_purchase_upgrade(upgrade_id: StringName) -> void:
	if not is_online:
		return
	if is_host():
		return
	_rpc_request_purchase_upgrade.rpc_id(1, String(upgrade_id))


func build_world_snapshot() -> Dictionary:
	return {
		"run_seed": ProgressionManager.run_seed,
		"campaign_mode": String(ProgressionManager.campaign_mode),
		"economy": EconomyManager.get_save_dict(),
		"progression": ProgressionManager.get_save_dict(),
		"peers": connected_peers.duplicate(true),
	}


func _connect_mp_signals() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)


func _disconnect_mp_signals() -> void:
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconnected)
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)


func _on_peer_connected(peer_id: int) -> void:
	if is_host():
		print("NET: peer connected %d" % peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if connected_peers.has(peer_id):
		var pname: String = String(connected_peers[peer_id].get("name", "Amigo"))
		connected_peers.erase(peer_id)
		EventBus.hud_toast_requested.emit("%s salió de la partida." % pname)
	if is_host():
		status_text = "Host activo — %d/%d jugadores" % [connected_peers.size(), MAX_PLAYERS]
		_rpc_sync_peer_list.rpc(connected_peers)
	session_changed.emit()


func _on_connected_to_server() -> void:
	status_text = "Conectado — sincronizando semilla..."
	_rpc_register_peer.rpc_id(1, local_player_name)
	session_changed.emit()


func _on_connection_failed() -> void:
	disconnect_session()
	status_text = "No se pudo conectar al Host."
	EventBus.hud_toast_requested.emit(status_text)
	session_changed.emit()


func _on_server_disconnected() -> void:
	disconnect_session()
	status_text = "Host desconectado."
	EventBus.hud_toast_requested.emit(status_text)
	session_changed.emit()


func _pick_free_color_idx() -> int:
	var used: Dictionary = {}
	for k in connected_peers.keys():
		used[int(connected_peers[k].get("color_idx", 0))] = true
	for i in range(PLAYER_COLORS.size()):
		if not used.has(i):
			return i
	return connected_peers.size() % PLAYER_COLORS.size()


func _on_host_state_changed(_a: int, _b: int) -> void:
	_broadcast_state_if_host()


func _on_host_upgrade_changed(_up: UpgradeData) -> void:
	_broadcast_state_if_host()


func _on_host_zone_changed(_zid: StringName) -> void:
	_broadcast_state_if_host()


func _on_host_item_cleared(pid: String) -> void:
	if is_online and is_host() and not _applying_network_sync and connected_peers.size() > 1:
		_rpc_broadcast_item_consumed.rpc(pid)


func _broadcast_state_if_host() -> void:
	if is_online and is_host() and not _applying_network_sync and connected_peers.size() > 1:
		_rpc_broadcast_state_delta.rpc(EconomyManager.get_save_dict(), ProgressionManager.get_save_dict())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_register_peer(player_name: String) -> void:
	if not is_host():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	connected_peers[sender] = {
		"name": player_name if not player_name.is_empty() else "Operario",
		"color_idx": _pick_free_color_idx(),
		"pos": Vector3(0.0, 0.05, -1.35),
		"yaw": 0.0,
		"held_label": "",
	}
	status_text = "Host activo — %d/%d jugadores" % [connected_peers.size(), MAX_PLAYERS]
	_rpc_sync_peer_list.rpc(connected_peers)
	_rpc_receive_world_snapshot.rpc_id(sender, build_world_snapshot())
	EventBus.hud_toast_requested.emit("¡%s se unió al depósito!" % connected_peers[sender]["name"])
	session_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_peer_list(peers: Dictionary) -> void:
	connected_peers = peers.duplicate(true)
	status_text = "Co-op conectado — %d/%d" % [connected_peers.size(), MAX_PLAYERS]
	session_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_receive_world_snapshot(snapshot: Dictionary) -> void:
	_applying_network_sync = true
	EconomyManager.load_save_dict(snapshot.get("economy", {}))
	ProgressionManager.load_save_dict(snapshot.get("progression", {}))
	connected_peers = (snapshot.get("peers", {}) as Dictionary).duplicate(true)
	_last_snapshot_seed = ProgressionManager.run_seed
	_applying_network_sync = false
	status_text = "Co-op conectado (Semilla #%d) — %d/%d" % [ProgressionManager.run_seed, connected_peers.size(), MAX_PLAYERS]
	world_snapshot_received.emit(snapshot)
	session_changed.emit()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_update_peer_transform(pos: Vector3, yaw: float, held_label: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	if not connected_peers.has(sender):
		connected_peers[sender] = {"name": "Operario", "color_idx": sender % PLAYER_COLORS.size()}
	var d: Dictionary = connected_peers[sender]
	d["pos"] = pos
	d["yaw"] = yaw
	d["held_label"] = held_label


@rpc("any_peer", "call_remote", "reliable")
func _rpc_remote_ping(world_pos: Vector3, label: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	var col: Color = get_peer_color(sender)
	remote_ping_received.emit(world_pos, label, sender, col)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_purchase_upgrade(upgrade_id_str: String) -> void:
	if not is_host():
		return
	var target_id := StringName(upgrade_id_str)
	# Search known upgrades across all ZoneData definitions
	for zd in WorldManager.ZONE_DATA_LIST:
		for u in [zd.remodel_upgrade, zd.tool_upgrade, zd.staff_upgrade, zd.conveyor_upgrade, zd.agv_upgrade, zd.exit_gate_upgrade]:
			if u != null and u.id == target_id:
				ProgressionManager.purchase_upgrade(u)
				return
	for p in ["res://data/upgrades/park_beautify.tres", "res://data/upgrades/park_express_hub.tres", "res://data/upgrades/park_robotics_hub.tres"]:
		var up: UpgradeData = load(p) as UpgradeData
		if up != null and up.id == target_id:
			ProgressionManager.purchase_upgrade(up)
			return


func _on_host_demand_event_changed(ev_name: String, mult: float, time_left: float) -> void:
	if is_online and is_host() and not _applying_network_sync and connected_peers.size() > 1:
		_rpc_sync_demand_event.rpc(ev_name, mult, time_left)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_demand_event(ev_name: String, mult: float, time_left: float) -> void:
	_applying_network_sync = true
	if ev_name.is_empty() or time_left <= 0.0:
		DemandEventManager.clear_event()
	else:
		DemandEventManager.active_event_name = ev_name
		DemandEventManager.active_multiplier = mult
		DemandEventManager.time_left = time_left
		EventBus.demand_event_changed.emit(ev_name, mult, time_left)
	_applying_network_sync = false


@rpc("authority", "call_remote", "reliable")
func _rpc_broadcast_state_delta(eco_dict: Dictionary, prog_dict: Dictionary) -> void:
	_applying_network_sync = true
	EconomyManager.load_save_dict(eco_dict)
	ProgressionManager.load_save_dict(prog_dict)
	_applying_network_sync = false
	EventBus.state_loaded.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_broadcast_item_consumed(pid: String) -> void:
	ProgressionManager.mark_item_cleared(pid)
	remote_item_consumed.emit(pid)
