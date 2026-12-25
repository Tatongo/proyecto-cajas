extends Node
## Tracks unlocked zones, purchased upgrades, cleared backlogs, and global carry bonuses.

var unlocked_zones: Dictionary = {&"zone_01": true}
var purchased_upgrades: Dictionary = {}
var cleared_backlogs: Dictionary = {}

var heavy_speed_bonus: float = 0.0
var lift_time_multiplier: float = 1.0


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


func mark_backlog_cleared(zone_id: StringName) -> void:
	if is_backlog_cleared(zone_id):
		return
	cleared_backlogs[zone_id] = true
	EventBus.backlog_cleared.emit(zone_id)
	EventBus.hud_toast_requested.emit("¡Galpón rescatado! Llegan nuevos pedidos.")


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
	EventBus.hud_toast_requested.emit("Mejora aplicada: %s" % upgrade.display_name)
	return true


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
