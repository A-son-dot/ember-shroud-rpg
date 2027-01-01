class_name TouchThumbstick
extends Control
## Pure GDScript multitouch analog thumbstick driving shared InputMap movement actions.
## Supports dynamic placement: jumps under your left thumb anywhere in its left-screen zone
## and returns smoothly to its resting corner on release.

@export var max_radius: float = 68.0
@export var deadzone: float = 0.14
@export var dynamic_mode: bool = true

var touch_index: int = -1
var mouse_active: bool = false
var base_pos: Vector2 = Vector2.ZERO
var knob_offset: Vector2 = Vector2.ZERO
var output: Vector2 = Vector2.ZERO
var is_engaged: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_update_rest_position()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not is_engaged:
		_update_rest_position()


func _exit_tree() -> void:
	_release_actions()


func _update_rest_position() -> void:
	base_pos = Vector2(118.0, maxf(118.0, size.y - 118.0))
	queue_redraw()


func _draw() -> void:
	var ring_alpha: float = 0.68 if is_engaged else 0.36
	var knob_alpha: float = 0.88 if is_engaged else 0.56
	draw_circle(base_pos, max_radius, Color(0.1, 0.11, 0.16, ring_alpha * 0.68))
	draw_arc(base_pos, max_radius, 0.0, TAU, 36, Color(0.86, 0.72, 0.36, ring_alpha), 2.5)
	draw_circle(base_pos + knob_offset, max_radius * 0.42, Color(0.92, 0.78, 0.42, knob_alpha))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * st.position
		if st.pressed and touch_index == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
			touch_index = st.index
			is_engaged = true
			if dynamic_mode:
				base_pos = local_pos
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
				is_engaged = true
				if dynamic_mode:
					base_pos = mb.position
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
	var raw: Vector2 = local_pos - base_pos
	if raw.length() > max_radius:
		raw = raw.normalized() * max_radius
	knob_offset = raw
	output = raw / maxf(max_radius, 1.0)
	if output.length() < deadzone:
		output = Vector2.ZERO
	_apply_actions()
	queue_redraw()


func _reset_stick() -> void:
	is_engaged = false
	knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	_update_rest_position()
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
