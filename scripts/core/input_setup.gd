extends Node
## Registers all shared InputMap actions for keyboard, mouse, gamepad, and virtual touch controls.
## Autoload singleton — intentionally omits class_name to avoid Godot 4 name collisions.


func _ready() -> void:
	_register_defaults()


func _register_defaults() -> void:
	# Movement (WASD + Left Stick + TouchThumbstick)
	_ensure_action("move_left", [KEY_A], [], [JOY_AXIS_LEFT_X], [-1.0])
	_ensure_action("move_right", [KEY_D], [], [JOY_AXIS_LEFT_X], [1.0])
	_ensure_action("move_forward", [KEY_W], [], [JOY_AXIS_LEFT_Y], [-1.0])
	_ensure_action("move_back", [KEY_S], [], [JOY_AXIS_LEFT_Y], [1.0])

	# Optional keyboard camera look fallback
	_ensure_action("cam_left", [KEY_LEFT], [], [JOY_AXIS_RIGHT_X], [-1.0])
	_ensure_action("cam_right", [KEY_RIGHT], [], [JOY_AXIS_RIGHT_X], [1.0])
	_ensure_action("cam_up", [KEY_UP], [], [JOY_AXIS_RIGHT_Y], [-1.0])
	_ensure_action("cam_down", [KEY_DOWN], [], [JOY_AXIS_RIGHT_Y], [1.0])

	# Core actions
	_ensure_action("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_ensure_action("attack_light", [KEY_J], [JOY_BUTTON_X], [], [], [MOUSE_BUTTON_LEFT])
	_ensure_action("attack_heavy", [KEY_K], [JOY_BUTTON_Y], [], [], [MOUSE_BUTTON_RIGHT])
	_ensure_action("dodge", [KEY_SHIFT], [JOY_BUTTON_B])
	_ensure_action("parry", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_ensure_action("cast_rune", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])
	_ensure_action("lock_on", [KEY_TAB], [JOY_BUTTON_RIGHT_STICK])
	_ensure_action("interact", [KEY_F], [], [JOY_AXIS_TRIGGER_LEFT], [1.0])

	# Enshrouded building & Witcher loadout
	_ensure_action("toggle_build", [KEY_B], [JOY_BUTTON_DPAD_DOWN])
	_ensure_action("cycle_build_piece", [KEY_R], [JOY_BUTTON_DPAD_UP])
	_ensure_action("swap_weapon", [KEY_1], [JOY_BUTTON_DPAD_LEFT])
	_ensure_action("swap_rune", [KEY_2], [JOY_BUTTON_DPAD_RIGHT])
	_ensure_action("apply_oil", [KEY_3])
	_ensure_action("use_potion", [KEY_4])
	_ensure_action("rotate_build", [KEY_T])
	_ensure_action("dismantle_build", [KEY_X])
	_ensure_action("toggle_codex", [KEY_C])
	_ensure_action("toggle_touch_ui", [KEY_F1])


func _ensure_action(
	action_name: String,
	keys: Array = [],
	joy_buttons: Array = [],
	joy_axes: Array = [],
	joy_axis_values: Array = [],
	mouse_buttons: Array = []
) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)

	if not InputMap.action_get_events(action_name).is_empty():
		return

	for keycode in keys:
		var ev_key: InputEventKey = InputEventKey.new()
		ev_key.physical_keycode = keycode
		InputMap.action_add_event(action_name, ev_key)

	for btn in joy_buttons:
		var ev_btn: InputEventJoypadButton = InputEventJoypadButton.new()
		ev_btn.button_index = btn
		InputMap.action_add_event(action_name, ev_btn)

	for i in range(joy_axes.size()):
		var ev_axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
		ev_axis.axis = joy_axes[i]
		if i < joy_axis_values.size():
			ev_axis.axis_value = float(joy_axis_values[i])
		else:
			ev_axis.axis_value = 1.0
		InputMap.action_add_event(action_name, ev_axis)

	for mbtn in mouse_buttons:
		var ev_mouse: InputEventMouseButton = InputEventMouseButton.new()
		ev_mouse.button_index = mbtn
		InputMap.action_add_event(action_name, ev_mouse)
