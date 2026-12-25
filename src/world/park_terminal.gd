class_name ParkTerminal
extends StaticBody3D
## Control Tower overlook terminal showing live industrial park automation progress.


func get_interaction_prompt(_player: Node) -> String:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	return "[E] Panel de Control — Automatización: %d%% (%d AGV activos)" % [s["completion_pct"], s["agv_count"]]


func interact(_player: Node) -> void:
	var s: Dictionary = ProgressionManager.get_automation_summary()
	var msg: String = "Automatización: %d%% | Mejoras: %d/%d | Total ganado: $%d" % [
		s["completion_pct"],
		s["upgrades_done"],
		s["upgrades_total"],
		EconomyManager.total_earned,
	]
	if s["completion_pct"] >= 100:
		msg = "¡PARQUE 100%% AUTOMATIZADO! Total ganado: $%d" % EconomyManager.total_earned
		AudioManager.play_sfx(&"upgrade_build", -2.0, 0.0)
	else:
		AudioManager.play_sfx(&"scanner_beep", -6.0, 0.02)
	EventBus.hud_toast_requested.emit(msg)
