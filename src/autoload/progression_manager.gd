extends Node
## Tracks run_seed, campaign_mode (Standard vs Titanic 6-10h), 9 zones, 36 upgrades, partial persistence, stats, and autosave.

const VERSION_STRING: String = "0.9.2-beta"
const TOTAL_ZONES: int = 9
const TOTAL_UPGRADES: int = 39
const MAX_AGVS: int = 18

const ZONE_ORDER: Array[StringName] = [
	&"zone_01", &"zone_02", &"zone_03", &"zone_04", &"zone_05",
	&"zone_06", &"zone_07", &"zone_08", &"zone_09",
]

const ZONE_DISPLAY: Dictionary = {
	&"zone_01": "Galpón 1",
	&"zone_02": "Sector B",
	&"zone_03": "Sector C (Frío)",
	&"zone_04": "Sector D (E-Commerce)",
	&"zone_05": "Sector E (Pesados)",
	&"zone_06": "Sector F (Aduana)",
	&"zone_07": "Sector G (Cross-Dock)",
	&"zone_08": "Sector H (Robótico)",
	&"zone_09": "Parque Industrial",
}

const ZONE_SHORT: Dictionary = {
	&"zone_01": "G1",
	&"zone_02": "SB",
	&"zone_03": "SC",
	&"zone_04": "SD",
	&"zone_05": "SE",
	&"zone_06": "SF",
	&"zone_07": "SG",
	&"zone_08": "SH",
	&"zone_09": "PK",
}

const GATE_BASE_COST: Dictionary = {
	&"zone_02": 300,
	&"zone_03": 1000,
	&"zone_04": 2000,
	&"zone_05": 3600,
	&"zone_06": 6500,
	&"zone_07": 11000,
	&"zone_08": 19500,
	&"zone_09": 35000,
}

const GATE_NAME: Dictionary = {
	&"zone_02": "Portón SECTOR B",
	&"zone_03": "SECTOR C — Frío",
	&"zone_04": "SECTOR D — E-Commerce",
	&"zone_05": "SECTOR E — Pesados",
	&"zone_06": "SECTOR F — Aduana",
	&"zone_07": "SECTOR G — Cross-Dock",
	&"zone_08": "SECTOR H — Robótico",
	&"zone_09": "PARQUE EXTERIOR",
}

var run_seed: int = 0
var campaign_mode: StringName = &"standard"
var zone_layouts: Dictionary = {}

var unlocked_zones: Dictionary = {&"zone_01": true}
var purchased_upgrades: Dictionary = {}
var cleared_backlogs: Dictionary = {}
var cleared_item_ids: Dictionary = {}
var zone_partial_progress: Dictionary = {}
var lifetime_stats: Dictionary = {
	"trash_cleared": 0,
	"packages_shipped": 0,
	"manual_scans": 0,
	"boxes_thrown": 0,
}

var heavy_speed_bonus: float = 0.0
var lift_time_multiplier: float = 1.0
var autosave_enabled: bool = true


func ensure_run_seed(override_seed: int = 0) -> int:
	if override_seed > 0:
		run_seed = override_seed
	elif run_seed <= 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		run_seed = rng.randi_range(100000, 999999)
	return run_seed


func get_clutter_multiplier() -> int:
	return 3 if campaign_mode == &"titanic" else 1


func get_cost_multiplier() -> float:
	return 2.8 if campaign_mode == &"titanic" else 1.0


func get_upgrade_cost(upgrade: UpgradeData) -> int:
	if upgrade == null:
		return 0
	return int(round(float(upgrade.cost) * get_cost_multiplier()))


func set_campaign_mode(mode_id: StringName) -> void:
	var clean_mode: StringName = &"titanic" if mode_id == &"titanic" else &"standard"
	if campaign_mode == clean_mode:
		return
	campaign_mode = clean_mode
	EventBus.campaign_mode_changed.emit(campaign_mode)
	EventBus.automation_stats_changed.emit()


func mark_item_cleared(pid: String) -> void:
	if pid.is_empty():
		return
	if cleared_item_ids.has(pid):
		return
	cleared_item_ids[pid] = true


func is_item_cleared(pid: String) -> bool:
	return not pid.is_empty() and bool(cleared_item_ids.get(pid, false))


func record_zone_progress(zone_id: StringName, trash_done: int, orders_done: int) -> void:
	zone_partial_progress[String(zone_id)] = {
		"trash_done": trash_done,
		"orders_done": orders_done,
	}


func get_zone_progress(zone_id: StringName) -> Dictionary:
	var raw: Variant = zone_partial_progress.get(String(zone_id), {})
	if typeof(raw) == TYPE_DICTIONARY:
		return raw
	return {"trash_done": 0, "orders_done": 0}


func increment_stat(key: String, delta: int = 1) -> void:
	lifetime_stats[key] = int(lifetime_stats.get(key, 0)) + delta


func has_upgrade(id: StringName) -> bool:
	return bool(purchased_upgrades.get(id, false))


func is_zone_unlocked(zone_id: StringName) -> bool:
	return bool(unlocked_zones.get(zone_id, false))


func is_backlog_cleared(zone_id: StringName) -> bool:
	return bool(cleared_backlogs.get(zone_id, false))


func unlock_zone(zone_id: StringName) -> void:
	if is_zone_unlocked(zone_id):
		return
	unlocked_zones[zone_id] = true
	EventBus.zone_unlocked.emit(zone_id)
	EventBus.automation_stats_changed.emit()
	_maybe_autosave()


func mark_backlog_cleared(zone_id: StringName) -> void:
	if is_backlog_cleared(zone_id):
		return
	cleared_backlogs[zone_id] = true
	EventBus.backlog_cleared.emit(zone_id)
	EventBus.automation_stats_changed.emit()
	var zlabel: String = String(ZONE_DISPLAY.get(zone_id, String(zone_id)))
	EventBus.hud_toast_requested.emit("¡%s rescatado! Pedidos activos y siguiente portón listo." % zlabel)
	_maybe_autosave()


func can_purchase_upgrade(upgrade: UpgradeData) -> bool:
	if upgrade == null or upgrade.id == &"":
		return false
	if has_upgrade(upgrade.id):
		return false
	if upgrade.requires_backlog_cleared and not is_backlog_cleared(upgrade.required_zone_id):
		return false
	for req_id in upgrade.required_upgrades:
		if not has_upgrade(req_id):
			return false
	return EconomyManager.can_afford(get_upgrade_cost(upgrade))


func purchase_upgrade(upgrade: UpgradeData) -> bool:
	if upgrade == null:
		return false
	if NetworkManager.is_online and not NetworkManager.is_host():
		NetworkManager.request_purchase_upgrade(upgrade.id)
		return false
	if not can_purchase_upgrade(upgrade):
		return false
	var final_cost: int = get_upgrade_cost(upgrade)
	if not EconomyManager.spend_money(final_cost):
		return false

	purchased_upgrades[upgrade.id] = true
	if upgrade.payout_bonus_add != 0.0:
		EconomyManager.add_payout_bonus(upgrade.payout_bonus_add)
	if upgrade.heavy_speed_bonus_add != 0.0:
		heavy_speed_bonus += upgrade.heavy_speed_bonus_add
	if upgrade.lift_time_multiplier != 1.0:
		lift_time_multiplier *= upgrade.lift_time_multiplier

	EventBus.upgrade_purchased.emit(upgrade)
	EventBus.automation_stats_changed.emit()
	EventBus.hud_toast_requested.emit("Mejora aplicada: %s" % upgrade.display_name)
	_maybe_autosave()
	return true


func get_active_agv_count() -> int:
	var count: int = 0
	if has_upgrade(&"auto_z1_agv"):
		count += 1
	if has_upgrade(&"auto_z2_agv_fleet"):
		count += 2
	if has_upgrade(&"auto_z3_agv_fleet"):
		count += 2
	if has_upgrade(&"auto_z4_agv_fleet"):
		count += 2
	if has_upgrade(&"auto_z5_agv_fleet"):
		count += 2
	if has_upgrade(&"auto_z6_agv_fleet"):
		count += 2
	if has_upgrade(&"auto_z7_agv_fleet"):
		count += 2
	if has_upgrade(&"auto_z8_agv_fleet"):
		count += 3
	if has_upgrade(&"park_robotics_hub"):
		count += 2
	return count


func get_active_zone_id() -> StringName:
	var active: StringName = &"zone_01"
	for zid in ZONE_ORDER:
		if is_zone_unlocked(zid):
			active = zid
			if zid != &"zone_09" and not is_backlog_cleared(zid):
				return zid
	return active


func get_automation_summary() -> Dictionary:
	var up_count: int = purchased_upgrades.size()
	var zones_count: int = unlocked_zones.size()
	var pct: int = clampi(int(round(float(up_count) / float(TOTAL_UPGRADES) * 100.0)), 0, 100)
	return {
		"version": VERSION_STRING,
		"run_seed": run_seed,
		"campaign_mode": String(campaign_mode),
		"upgrades_done": up_count,
		"upgrades_total": TOTAL_UPGRADES,
		"zones_open": zones_count,
		"zones_total": TOTAL_ZONES,
		"agv_count": get_active_agv_count(),
		"agv_max": MAX_AGVS,
		"completion_pct": pct,
		"stats": lifetime_stats.duplicate(),
	}


func get_next_objective_text() -> String:
	for i in range(ZONE_ORDER.size() - 1):
		var zid: StringName = ZONE_ORDER[i]
		var next_zid: StringName = ZONE_ORDER[i + 1]
		if not is_zone_unlocked(zid):
			break
		if not is_backlog_cleared(zid):
			return "Rescatá %s (basura y pendientes)" % String(ZONE_DISPLAY.get(zid, String(zid)))
		if not is_zone_unlocked(next_zid):
			var base_cost: int = int(GATE_BASE_COST.get(next_zid, 0))
			var scaled_cost: int = int(round(float(base_cost) * get_cost_multiplier()))
			var gname: String = String(GATE_NAME.get(next_zid, String(next_zid)))
			return "Abrí %s ($%d)" % [gname, scaled_cost]
	if not has_upgrade(&"park_beautify") or not has_upgrade(&"park_express_hub") or not has_upgrade(&"park_robotics_hub"):
		return "Automatizá y embellecé el Parque Industrial"
	if purchased_upgrades.size() < TOTAL_UPGRADES:
		return "Completá las mejoras restantes (%d/%d)" % [purchased_upgrades.size(), TOTAL_UPGRADES]
	return "¡Parque Industrial (9 zonas) 100% automatizado! Nueva Sucursal lista en [Tab]"


func can_prestige() -> bool:
	return purchased_upgrades.size() >= TOTAL_UPGRADES


func perform_prestige() -> bool:
	if not can_prestige():
		return false
	EconomyManager.prestige_level += 1
	EconomyManager.reset_progress(true)
	DemandEventManager.reset()
	var saved_stats: Dictionary = lifetime_stats.duplicate()
	reset_progress(0, true)
	lifetime_stats = saved_stats
	_maybe_autosave()
	EventBus.automation_stats_changed.emit()
	EventBus.hud_toast_requested.emit("¡Nueva Sucursal #%d abierta! Bono permanente x%.2f" % [EconomyManager.prestige_level, EconomyManager.get_prestige_multiplier()])
	return true


func reset_progress(new_seed: int = 0, keep_mode: bool = true) -> void:
	unlocked_zones = {&"zone_01": true}
	purchased_upgrades = {}
	cleared_backlogs = {}
	cleared_item_ids = {}
	zone_partial_progress = {}
	lifetime_stats = {
		"trash_cleared": 0,
		"packages_shipped": 0,
		"manual_scans": 0,
		"boxes_thrown": 0,
	}
	if not keep_mode:
		campaign_mode = &"standard"
	heavy_speed_bonus = 0.0
	lift_time_multiplier = 1.0
	run_seed = 0
	ensure_run_seed(new_seed)
	EventBus.automation_stats_changed.emit()


func get_save_dict() -> Dictionary:
	return {
		"run_seed": run_seed,
		"campaign_mode": String(campaign_mode),
		"unlocked_zones": _string_keys(unlocked_zones),
		"purchased_upgrades": _string_keys(purchased_upgrades),
		"cleared_backlogs": _string_keys(cleared_backlogs),
		"cleared_item_ids": cleared_item_ids.duplicate(),
		"zone_partial_progress": zone_partial_progress.duplicate(true),
		"lifetime_stats": lifetime_stats.duplicate(),
		"heavy_speed_bonus": heavy_speed_bonus,
		"lift_time_multiplier": lift_time_multiplier,
	}


func load_save_dict(data: Dictionary) -> void:
	var loaded_seed: int = int(data.get("run_seed", 0))
	if loaded_seed > 0:
		run_seed = loaded_seed
	else:
		ensure_run_seed(0)
	var loaded_mode: String = String(data.get("campaign_mode", "standard"))
	campaign_mode = &"titanic" if loaded_mode == "titanic" else &"standard"
	unlocked_zones = _to_string_name_keys(data.get("unlocked_zones", {"zone_01": true}))
	purchased_upgrades = _to_string_name_keys(data.get("purchased_upgrades", {}))
	cleared_backlogs = _to_string_name_keys(data.get("cleared_backlogs", {}))
	var raw_cleared: Variant = data.get("cleared_item_ids", {})
	cleared_item_ids = (raw_cleared as Dictionary).duplicate() if typeof(raw_cleared) == TYPE_DICTIONARY else {}
	var raw_prog: Variant = data.get("zone_partial_progress", {})
	zone_partial_progress = (raw_prog as Dictionary).duplicate(true) if typeof(raw_prog) == TYPE_DICTIONARY else {}
	var raw_stats: Variant = data.get("lifetime_stats", {})
	if typeof(raw_stats) == TYPE_DICTIONARY:
		var st: Dictionary = raw_stats
		lifetime_stats = {
			"trash_cleared": int(st.get("trash_cleared", 0)),
			"packages_shipped": int(st.get("packages_shipped", 0)),
			"manual_scans": int(st.get("manual_scans", 0)),
			"boxes_thrown": int(st.get("boxes_thrown", 0)),
		}
	heavy_speed_bonus = float(data.get("heavy_speed_bonus", 0.0))
	lift_time_multiplier = float(data.get("lift_time_multiplier", 1.0))
	EventBus.automation_stats_changed.emit()


func _maybe_autosave() -> void:
	if autosave_enabled:
		SaveManager.save_game()


func _string_keys(source: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in source.keys():
		out[String(k)] = source[k]
	return out


func _to_string_name_keys(source: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in source.keys():
		out[StringName(k)] = source[k]
	return out
