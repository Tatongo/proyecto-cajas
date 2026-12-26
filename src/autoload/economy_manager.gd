extends Node
## Manages player cash, lifetime earnings, prestige level, and effective payout multipliers (upgrades + prestige + live events).

var money: int = 0
var total_earned: int = 0
var payout_multiplier: float = 1.0
var prestige_level: int = 0


func get_prestige_multiplier() -> float:
	return 1.0 + float(prestige_level) * 0.5


func get_effective_multiplier() -> float:
	return payout_multiplier * get_prestige_multiplier() * DemandEventManager.get_active_multiplier()


func add_money(base_amount: int, apply_multiplier: bool = true) -> int:
	if base_amount <= 0:
		return 0
	var final_amount: int = base_amount
	if apply_multiplier:
		final_amount = int(round(float(base_amount) * get_effective_multiplier()))
	money += final_amount
	total_earned += final_amount
	EventBus.money_changed.emit(money, final_amount)
	return final_amount


func can_afford(cost: int) -> bool:
	return money >= cost


func spend_money(cost: int) -> bool:
	if cost < 0 or money < cost:
		return false
	money -= cost
	EventBus.money_changed.emit(money, -cost)
	return true


func add_payout_bonus(delta: float) -> void:
	payout_multiplier += delta


func get_save_dict() -> Dictionary:
	return {
		"money": money,
		"total_earned": total_earned,
		"payout_multiplier": payout_multiplier,
		"prestige_level": prestige_level,
	}


func reset_progress(keep_prestige: bool = false) -> void:
	money = 0
	total_earned = 0
	payout_multiplier = 1.0
	if not keep_prestige:
		prestige_level = 0
	EventBus.money_changed.emit(money, 0)


func load_save_dict(data: Dictionary) -> void:
	money = int(data.get("money", 0))
	total_earned = int(data.get("total_earned", 0))
	payout_multiplier = float(data.get("payout_multiplier", 1.0))
	prestige_level = maxi(0, int(data.get("prestige_level", 0)))
	EventBus.money_changed.emit(money, 0)
