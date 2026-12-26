extends Node
## Pooled procedural SFX + seamless looping indoor/outdoor ambient bed manager wired to EventBus.

const SFX_POOL_SIZE: int = 8

var _streams: Dictionary = {}
var _ambient_streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _ambient_player: AudioStreamPlayer = null
var _next_idx: int = 0
var _master_volume_linear: float = 0.75
var _ambient_volume_linear: float = 0.45
var _current_ambience: StringName = &""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preload_streams()
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = &"Master"
	add_child(_ambient_player)
	set_master_volume_linear(_master_volume_linear)
	set_ambient_volume_linear(_ambient_volume_linear)
	set_ambience(&"ambience_hum")
	_connect_events()


func _preload_streams() -> void:
	var names: Array[StringName] = [
		&"pickup_light",
		&"pickup_heavy",
		&"drop_box",
		&"trash_dispose",
		&"pack_item",
		&"tape_seal",
		&"scanner_beep",
		&"cash_chime",
		&"upgrade_build",
		&"shutter_gate",
		&"footstep",
		&"truck_horn",
	]
	for sname in names:
		var path: String = "res://assets/audio/sfx/%s.wav" % String(sname)
		if ResourceLoader.exists(path):
			_streams[sname] = load(path)

	var amb_names: Array[StringName] = [&"ambience_hum", &"ambience_park"]
	for aname in amb_names:
		var apath: String = "res://assets/audio/ambience/%s.wav" % String(aname)
		if ResourceLoader.exists(apath):
			var st: Resource = load(apath)
			if st is AudioStreamWAV:
				var wav := st as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.data.size() / 2)
			_ambient_streams[aname] = st


func _connect_events() -> void:
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.item_dropped.connect(_on_item_dropped)
	EventBus.trash_disposed.connect(_on_trash_disposed)
	EventBus.package_shipped.connect(_on_package_shipped)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.scanner_beeped.connect(_on_scanner_beeped)
	EventBus.box_sealed.connect(_on_box_sealed)
	EventBus.shutter_opened.connect(_on_shutter_opened)
	EventBus.truck_departed.connect(_on_truck_departed)


func play_sfx(sfx_name: StringName, volume_db: float = -4.0, pitch_jitter: float = 0.05) -> void:
	if not _streams.has(sfx_name) or _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_next_idx]
	_next_idx = (_next_idx + 1) % _pool.size()
	player.stream = _streams[sfx_name]
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func set_ambience(track_name: StringName) -> void:
	if _current_ambience == track_name and _ambient_player != null and _ambient_player.playing:
		return
	_current_ambience = track_name
	if _ambient_player == null or not _ambient_streams.has(track_name):
		return
	_ambient_player.stream = _ambient_streams[track_name]
	if _ambient_volume_linear > 0.01:
		_ambient_player.volume_db = linear_to_db(_ambient_volume_linear) - 10.0
		_ambient_player.play()
	else:
		_ambient_player.stop()


func get_current_ambience() -> StringName:
	return _current_ambience


func has_ambience_track(track_name: StringName) -> bool:
	return _ambient_streams.has(track_name)


func set_ambient_volume_linear(linear_value: float) -> void:
	_ambient_volume_linear = clampf(linear_value, 0.0, 1.0)
	if _ambient_player == null:
		return
	if _ambient_volume_linear <= 0.01:
		_ambient_player.stop()
	else:
		_ambient_player.volume_db = linear_to_db(_ambient_volume_linear) - 10.0
		if _ambient_player.stream != null and not _ambient_player.playing:
			_ambient_player.play()


func get_ambient_volume_linear() -> float:
	return _ambient_volume_linear


func set_master_volume_linear(linear_value: float) -> void:
	_master_volume_linear = clampf(linear_value, 0.0, 1.0)
	var bus_idx: int = AudioServer.get_bus_index(&"Master")
	if bus_idx < 0:
		return
	AudioServer.set_bus_mute(bus_idx, _master_volume_linear <= 0.01)
	if _master_volume_linear > 0.01:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(_master_volume_linear))


func get_master_volume_linear() -> float:
	return _master_volume_linear


func _on_item_picked_up(item: Node) -> void:
	if item is CarryableItem and item.item_data != null and item.item_data.size_tier >= CarryableData.SizeTier.HEAVY:
		play_sfx(&"pickup_heavy", -3.0, 0.04)
	else:
		play_sfx(&"pickup_light", -5.0, 0.07)


func _on_item_dropped(_item: Node) -> void:
	play_sfx(&"drop_box", -5.0, 0.07)


func _on_trash_disposed(_payout: int, _zone_id: StringName) -> void:
	play_sfx(&"trash_dispose", -4.0, 0.06)


func _on_package_shipped(_payout: int, _was_backlog: bool, _zone_id: StringName) -> void:
	play_sfx(&"cash_chime", -6.0, 0.03)


func _on_upgrade_purchased(_upgrade: UpgradeData) -> void:
	play_sfx(&"upgrade_build", -3.0, 0.02)


func _on_scanner_beeped() -> void:
	play_sfx(&"scanner_beep", -8.0, 0.02)


func _on_box_sealed() -> void:
	play_sfx(&"tape_seal", -4.0, 0.04)


func _on_shutter_opened(_zone_id: StringName) -> void:
	play_sfx(&"shutter_gate", -2.0, 0.02)


func _on_truck_departed(_zone_id: StringName, _bonus: int) -> void:
	play_sfx(&"truck_horn", -5.0, 0.03)
