extends Node
## Registers default InputMap actions cleanly at startup if not already configured.

func _enter_tree() -> void:
	_ensure_key_action(&"move_forward", [KEY_W])
	_ensure_key_action(&"move_back", [KEY_S])
	_ensure_key_action(&"move_left", [KEY_A])
	_ensure_key_action(&"move_right", [KEY_D])
	_ensure_key_action(&"jump", [KEY_SPACE])
	_ensure_key_action(&"sprint", [KEY_SHIFT])
	_ensure_key_action(&"secondary_action", [KEY_F])
	_ensure_key_action(&"pause_mouse", [KEY_ESCAPE])
	_ensure_key_action(&"toggle_menu", [KEY_TAB])
	_ensure_key_action(&"toggle_map", [KEY_M])
	_ensure_key_action(&"hand_scanner", [KEY_R])
	_ensure_key_action(&"coop_ping", [KEY_Q])

	_ensure_key_action(&"interact", [KEY_E])
	_add_mouse_button(&"interact", MOUSE_BUTTON_LEFT)

	_ensure_key_action(&"drop_item", [KEY_G])
	_add_mouse_button(&"drop_item", MOUSE_BUTTON_RIGHT)


func _ensure_key_action(action_name: StringName, physical_keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var existing: Array[InputEvent] = InputMap.action_get_events(action_name)
	if not existing.is_empty():
		return
	for key_code in physical_keys:
		var ev := InputEventKey.new()
		ev.device = -1
		ev.physical_keycode = key_code
		InputMap.action_add_event(action_name, ev)


func _add_mouse_button(action_name: StringName, button_index: MouseButton) -> void:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventMouseButton and ev.button_index == button_index:
			return
	var mb := InputEventMouseButton.new()
	mb.device = -1
	mb.button_index = button_index
	InputMap.action_add_event(action_name, mb)
