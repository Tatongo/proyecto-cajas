extends Node3D
## Root gameplay scene entry point wiring Player, HUD, PauseMenu, and optional auto-load.

@onready var player: PlayerController = $Player
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	hud.bind_player(player)
	pause_menu.bind_player(player)

	var skip_save: bool = "--no-save" in OS.get_cmdline_user_args() or "--no-save" in OS.get_cmdline_args()
	if not skip_save and SaveManager.has_save():
		SaveManager.load_game()
		EventBus.hud_toast_requested.emit("Progreso cargado. [Esc/Tab] para menú de gestión.")
	else:
		EventBus.hud_toast_requested.emit("Limpiá la basura y despachá los envíos pendientes.")
