extends Node3D
## Root gameplay scene entry point wiring Player to HUD.

@onready var player: PlayerController = $Player
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	hud.bind_player(player)
	EventBus.hud_toast_requested.emit("Limpiá la basura y despachá los envíos pendientes.")
