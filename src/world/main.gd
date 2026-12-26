extends Node3D
## Root gameplay scene entry point: parses --no-save / --seed=N, loads save, builds 9 procedural zones, and binds UI.

@onready var world_manager: WorldManager = $WorldManager
@onready var player: PlayerController = $Player
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	hud.bind_player(player)
	pause_menu.bind_player(player)

	var all_args: PackedStringArray = OS.get_cmdline_user_args()
	all_args.append_array(OS.get_cmdline_args())
	var skip_save: bool = "--no-save" in all_args
	var cli_seed: int = 0
	for a in all_args:
		if a.begins_with("--seed="):
			cli_seed = maxi(0, int(a.substr(7)))

	var loaded: bool = false
	if not skip_save and cli_seed == 0 and SaveManager.has_save():
		loaded = (SaveManager.load_game() == OK)

	if not loaded:
		ProgressionManager.ensure_run_seed(cli_seed)

	world_manager.build_world(ProgressionManager.run_seed)
	player.global_transform = world_manager.get_player_spawn_transform()
	EventBus.state_loaded.emit()

	if loaded:
		EventBus.hud_toast_requested.emit("Progreso cargado (Semilla #%d). [Esc/Tab] Gestión." % ProgressionManager.run_seed)
	else:
		EventBus.hud_toast_requested.emit("Semilla #%d — Rescatá Galpón 1 y expandí las 9 zonas." % ProgressionManager.run_seed)
