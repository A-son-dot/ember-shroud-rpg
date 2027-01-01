class_name TouchThumbstick
extends Control
## Pure GDScript multitouch analog thumbstick driving shared InputMap movement actions.
## Handles ScreenTouch/ScreenDrag in _input so sliding outside bounds always updates/releases.

@export var max_radius: float = 68.0
@export var deadzone: float = 0.14

var touch_index: int = -1
var mouse_active: bool = false
var knob_offset: Vector2 = Vector2.ZERO
var output: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(180.0, 180.0)


func _exit_tree() -> void:
	_release_actions()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	draw_circle(center, max_radius, Color(0.1, 0.11, 0.16, 0.42))
	draw_arc(center, max_radius, 0.0, TAU, 36, Color(0.86, 0.72, 0.36, 0.65), 2.5)
	draw_circle(center + knob_offset, max_radius * 0.42, Color(0.9, 0.76, 0.4, 0.78))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * st.position
		if st.pressed and touch_index == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
			touch_index = st.index
			_update_stick(local_pos)
			get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == touch_index:
			touch_index = -1
			_reset_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == touch_index:
			var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * sd.position
			_update_stick(local_pos)
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				mouse_active = true
				_update_stick(mb.position)
			else:
				mouse_active = false
				_reset_stick()
			accept_event()
	elif event is InputEventMouseMotion and mouse_active:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_stick(mm.position)
		accept_event()


func _update_stick(local_pos: Vector2) -> void:
	var center: Vector2 = size * 0.5
	var raw: Vector2 = local_pos - center
	if raw.length() > max_radius:
		raw = raw.normalized() * max_radius
	knob_offset = raw
	output = raw / maxf(max_radius, 1.0)
	if output.length() < deadzone:
		output = Vector2.ZERO
	_apply_actions()
	queue_redraw()


func _reset_stick() -> void:
	knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	_release_actions()
	queue_redraw()


func _apply_actions() -> void:
	_set_axis_action("move_left", maxf(0.0, -output.x))
	_set_axis_action("move_right", maxf(0.0, output.x))
	_set_axis_action("move_forward", maxf(0.0, -output.y))
	_set_axis_action("move_back", maxf(0.0, output.y))


func _set_axis_action(action_name: String, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action_name, clampf(strength, 0.0, 1.0))
	else:
		if Input.is_action_pressed(action_name):
			Input.action_release(action_name)


func _release_actions() -> void:
	for act in ["move_left", "move_right", "move_forward", "move_back"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)
