extends Node
## Tracks run_seed, 9 unlocked zones, 36 purchased upgrades, backlogs, 18 AGVs, and autosave.

const VERSION_STRING: String = "0.6.1-alpha"
const TOTAL_ZONES: int = 9
const TOTAL_UPGRADES: int = 36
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

const GATE_HINT: Dictionary = {
	&"zone_02": "Abrí el Portón SECTOR B ($300)",
	&"zone_03": "Abrí SECTOR C — Frío ($1000)",
	&"zone_04": "Abrí SECTOR D — E-Commerce ($2000)",
	&"zone_05": "Abrí SECTOR E — Pesados ($3600)",
	&"zone_06": "Abrí SECTOR F — Aduana ($6500)",
	&"zone_07": "Abrí SECTOR G — Cross-Dock ($11000)",
	&"zone_08": "Abrí SECTOR H — Robótico ($19500)",
	&"zone_09": "Abrí el PARQUE EXTERIOR ($35000)",
}

var run_seed: int = 0
var zone_layouts: Dictionary = {}

var unlocked_zones: Dictionary = {&"zone_01": true}
var purchased_upgrades: Dictionary = {}
var cleared_backlogs: Dictionary = {}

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
	return EconomyManager.can_afford(upgrade.cost)


func purchase_upgrade(upgrade: UpgradeData) -> bool:
	if not can_purchase_upgrade(upgrade):
		return false
	if not EconomyManager.spend_money(upgrade.cost):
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
		"upgrades_done": up_count,
		"upgrades_total": TOTAL_UPGRADES,
		"zones_open": zones_count,
		"zones_total": TOTAL_ZONES,
		"agv_count": get_active_agv_count(),
		"agv_max": MAX_AGVS,
		"completion_pct": pct,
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
			return String(GATE_HINT.get(next_zid, "Abrí el siguiente portón"))
	if not has_upgrade(&"park_beautify") or not has_upgrade(&"park_express_hub") or not has_upgrade(&"park_robotics_hub"):
		return "Automatizá y embellecé el Parque Industrial"
	if purchased_upgrades.size() < TOTAL_UPGRADES:
		return "Completá las mejoras restantes (%d/%d)" % [purchased_upgrades.size(), TOTAL_UPGRADES]
	return "¡Parque Industrial (9 zonas) 100% automatizado! Subí al Mirador"


func reset_progress(new_seed: int = 0) -> void:
	unlocked_zones = {&"zone_01": true}
	purchased_upgrades = {}
	cleared_backlogs = {}
	heavy_speed_bonus = 0.0
	lift_time_multiplier = 1.0
	run_seed = 0
	ensure_run_seed(new_seed)
	EventBus.automation_stats_changed.emit()


func get_save_dict() -> Dictionary:
	return {
		"run_seed": run_seed,
		"unlocked_zones": _string_keys(unlocked_zones),
		"purchased_upgrades": _string_keys(purchased_upgrades),
		"cleared_backlogs": _string_keys(cleared_backlogs),
		"heavy_speed_bonus": heavy_speed_bonus,
		"lift_time_multiplier": lift_time_multiplier,
	}


func load_save_dict(data: Dictionary) -> void:
	var loaded_seed: int = int(data.get("run_seed", 0))
	if loaded_seed > 0:
		run_seed = loaded_seed
	else:
		ensure_run_seed(0)
	unlocked_zones = _to_string_name_keys(data.get("unlocked_zones", {"zone_01": true}))
	purchased_upgrades = _to_string_name_keys(data.get("purchased_upgrades", {}))
	cleared_backlogs = _to_string_name_keys(data.get("cleared_backlogs", {}))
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
