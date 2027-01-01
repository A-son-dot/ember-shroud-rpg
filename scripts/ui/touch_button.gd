class_name TouchActionButton
extends Control
## Multitouch-safe circular/rounded button working with both ScreenTouch (via _input)
## and MouseButton (via _gui_input) even when emulate_mouse_from_touch is disabled.

signal tapped()

@export var label_text: String = "ATK"
@export var action_name: String = ""
@export var accent_color: Color = Color(0.88, 0.72, 0.34)
@export var is_circle: bool = true

var touch_index: int = -1
var is_down: bool = false
var label_node: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	label_node = Label.new()
	label_node.text = label_text
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_node.add_theme_font_size_override("font_size", 14 if is_circle else 12)
	label_node.add_theme_color_override("font_color", Color(0.98, 0.96, 0.9))
	add_child(label_node)


func _draw() -> void:
	var bg: Color = accent_color if is_down else Color(0.09, 0.1, 0.15, 0.62)
	if is_down:
		bg.a = 0.82
	var border: Color = accent_color
	border.a = 0.92 if is_down else 0.72
	if is_circle:
		var r: float = minf(size.x, size.y) * 0.48
		draw_circle(size * 0.5, r, bg)
		draw_arc(size * 0.5, r, 0.0, TAU, 28, border, 2.2)
	else:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, bg, true)
		draw_rect(rect, border, false, 1.8)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * st.position
		if st.pressed and touch_index == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
			touch_index = st.index
			_press()
			get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == touch_index:
			touch_index = -1
			_release()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press()
			else:
				_release()
			accept_event()


func _press() -> void:
	is_down = true
	if action_name != "":
		Input.action_press(action_name)
	tapped.emit()
	queue_redraw()


func _release() -> void:
	is_down = false
	if action_name != "" and Input.is_action_pressed(action_name):
		Input.action_release(action_name)
	queue_redraw()


func _exit_tree() -> void:
	if is_down and action_name != "" and Input.is_action_pressed(action_name):
		Input.action_release(action_name)
