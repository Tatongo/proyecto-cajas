extends Node
## Tracks unlocked zones, purchased upgrades, cleared backlogs, automation summary, and autosave.

const TOTAL_UPGRADES: int = 12

var unlocked_zones: Dictionary = {&"zone_01": true}
var purchased_upgrades: Dictionary = {}
var cleared_backlogs: Dictionary = {}

var heavy_speed_bonus: float = 0.0
var lift_time_multiplier: float = 1.0
var autosave_enabled: bool = true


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
	if zone_id == &"zone_01":
		EventBus.hud_toast_requested.emit("¡Galpón 1 rescatado! Llegan nuevos pedidos.")
	elif zone_id == &"zone_02":
		EventBus.hud_toast_requested.emit("¡Sector B rescatado! Ya podés abrir el Parque Industrial.")
	else:
		EventBus.hud_toast_requested.emit("¡Sector rescatado!")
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
	if has_upgrade(&"park_robotics_hub"):
		count += 2
	return count


func get_automation_summary() -> Dictionary:
	var up_count: int = purchased_upgrades.size()
	var zones_count: int = unlocked_zones.size()
	var pct: int = clampi(int(round(float(up_count) / float(TOTAL_UPGRADES) * 100.0)), 0, 100)
	return {
		"upgrades_done": up_count,
		"upgrades_total": TOTAL_UPGRADES,
		"zones_open": zones_count,
		"agv_count": get_active_agv_count(),
		"completion_pct": pct,
	}


func get_next_objective_text() -> String:
	if not is_backlog_cleared(&"zone_01"):
		return "Rescatá el Galpón 1 (basura y pendientes)"
	if not is_zone_unlocked(&"zone_02"):
		return "Abrí el Portón SECTOR B ($300)"
	if not is_backlog_cleared(&"zone_02"):
		return "Limpiá y despachá Sector B"
	if not is_zone_unlocked(&"zone_03"):
		return "Abrí el PARQUE EXTERIOR ($1200)"
	if not has_upgrade(&"park_beautify") or not has_upgrade(&"park_express_hub") or not has_upgrade(&"park_robotics_hub"):
		return "Automatizá y embellecé el Parque Industrial"
	return "¡Parque Industrial 100% automatizado! Subí al Mirador"


func reset_progress() -> void:
	unlocked_zones = {&"zone_01": true}
	purchased_upgrades = {}
	cleared_backlogs = {}
	heavy_speed_bonus = 0.0
	lift_time_multiplier = 1.0
	EventBus.automation_stats_changed.emit()


func get_save_dict() -> Dictionary:
	return {
		"unlocked_zones": _string_keys(unlocked_zones),
		"purchased_upgrades": _string_keys(purchased_upgrades),
		"cleared_backlogs": _string_keys(cleared_backlogs),
		"heavy_speed_bonus": heavy_speed_bonus,
		"lift_time_multiplier": lift_time_multiplier,
	}


func load_save_dict(data: Dictionary) -> void:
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
