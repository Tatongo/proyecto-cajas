extends Node
## Periodic timed live demand events boosting shipment payouts (Hot Sale, Cyber Monday, Aduana, Express).

const EVENTS: Array[Dictionary] = [
	{"name": "HOT SALE", "mult": 1.50, "duration": 30.0},
	{"name": "CYBER MONDAY", "mult": 2.00, "duration": 24.0},
	{"name": "INSPECCIÓN ADUANA", "mult": 1.35, "duration": 32.0},
	{"name": "OLA EXPRESS", "mult": 1.65, "duration": 26.0},
]

const COOLDOWN_SECONDS: float = 75.0

var active_event_name: String = ""
var active_multiplier: float = 1.0
var time_left: float = 0.0
var _next_event_timer: float = COOLDOWN_SECONDS
var _event_cursor: int = 0
var _emit_accum: float = 0.0


func _process(delta: float) -> void:
	if NetworkManager.is_online and not NetworkManager.is_host():
		return
	if not active_event_name.is_empty():
		time_left -= delta
		_emit_accum += delta
		if time_left <= 0.0:
			clear_event()
		elif _emit_accum >= 0.5:
			_emit_accum = 0.0
			EventBus.demand_event_changed.emit(active_event_name, active_multiplier, time_left)
	else:
		_next_event_timer -= delta
		if _next_event_timer <= 0.0:
			trigger_next_event()


func get_active_multiplier() -> float:
	return active_multiplier if not active_event_name.is_empty() else 1.0


func is_event_active() -> bool:
	return not active_event_name.is_empty() and time_left > 0.0


func trigger_next_event() -> void:
	var ev: Dictionary = EVENTS[_event_cursor % EVENTS.size()]
	_event_cursor += 1
	force_event(String(ev["name"]), float(ev["mult"]), float(ev["duration"]))


func force_event(event_name: String, multiplier: float, duration_sec: float = 28.0) -> void:
	active_event_name = event_name
	active_multiplier = maxf(1.0, multiplier)
	time_left = maxf(1.0, duration_sec)
	_emit_accum = 0.0
	AudioManager.play_sfx(&"truck_horn", -8.0, 0.05)
	EventBus.demand_event_changed.emit(active_event_name, active_multiplier, time_left)
	EventBus.hud_toast_requested.emit("¡Evento %s activo! x%.2f envíos (%ds)" % [active_event_name, active_multiplier, int(round(time_left))])


func clear_event() -> void:
	active_event_name = ""
	active_multiplier = 1.0
	time_left = 0.0
	_next_event_timer = COOLDOWN_SECONDS
	EventBus.demand_event_changed.emit("", 1.0, 0.0)


func reset() -> void:
	active_event_name = ""
	active_multiplier = 1.0
	time_left = 0.0
	_next_event_timer = COOLDOWN_SECONDS
	EventBus.demand_event_changed.emit("", 1.0, 0.0)
