class_name TouchActionButton
extends Control
## Multitouch-safe circular/rounded button working with both ScreenTouch (via _input)
## and MouseButton (via _gui_input) even when emulate_mouse_from_touch is disabled.

signal tapped()

@export var label_text: String = "ATK"
@export var action_name: String = ""
@export var accent_color: Color = Color(0.88, 0.72, 0.34)
@export var is_circle: bool = true
@export var icon_type: String = ""

var touch_index: int = -1
var is_down: bool = false
var label_node: Label = null
var cooldown_ratio: float = 0.0:
	set(val):
		var c: float = clampf(val, 0.0, 1.0)
		if absf(c - cooldown_ratio) > 0.01:
			cooldown_ratio = c
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	label_node = Label.new()
	label_node.text = label_text
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_node.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if (icon_type != "" and is_circle) else VERTICAL_ALIGNMENT_CENTER
	label_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if icon_type != "" and is_circle:
		label_node.offset_bottom = -8.0
	elif icon_type != "" and not is_circle:
		label_node.offset_left = 22.0
	label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_body(label_node, 10 if (icon_type != "" and is_circle) else (13 if is_circle else 11), Color(0.98, 0.96, 0.9), 2)
	add_child(label_node)


func _draw() -> void:
	var bg: Color = accent_color if is_down else Color(0.07, 0.08, 0.13, 0.72)
	if is_down:
		bg.a = 0.86
	var border: Color = accent_color
	border.a = 0.96 if is_down else (0.42 if cooldown_ratio > 0.02 else 0.82)
	if is_circle:
		var r: float = minf(size.x, size.y) * 0.48
		draw_circle(size * 0.5, r, bg)
		if cooldown_ratio > 0.01:
			draw_arc(size * 0.5, r * 0.65, -PI * 0.5, -PI * 0.5 + TAU * cooldown_ratio, 24, Color(0.02, 0.02, 0.05, 0.72), r * 0.68)
		draw_arc(size * 0.5, r, 0.0, TAU, 28, border, 2.2)
		if icon_type != "":
			var ic: Vector2 = size * 0.5 + Vector2(0.0, -r * 0.18)
			_draw_icon(ic, r * 0.42, Color(0.99, 0.96, 0.9) if is_down else accent_color.lightened(0.28))
	else:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, bg, true)
		if cooldown_ratio > 0.01:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * cooldown_ratio, size.y)), Color(0.02, 0.02, 0.05, 0.62), true)
		draw_rect(rect, border, false, 1.8)
		if icon_type != "":
			var ic_x: float = size.x * 0.5 if label_text == "" else 14.0
			var ic: Vector2 = Vector2(ic_x, size.y * 0.5)
			_draw_icon(ic, minf(size.y * 0.28, 8.5), Color(0.99, 0.96, 0.9) if is_down else accent_color.lightened(0.28))


func _draw_icon(c: Vector2, r: float, col: Color) -> void:
	var w: float = 2.0
	if icon_type == "sword":
		draw_line(c + Vector2(-r * 0.75, r * 0.75), c + Vector2(r * 0.75, -r * 0.75), col, w + 0.5)
		draw_line(c + Vector2(-r * 0.48, r * 0.02), c + Vector2(r * 0.02, r * 0.48), col, w)
	elif icon_type == "axe":
		draw_line(c + Vector2(-r * 0.6, r * 0.75), c + Vector2(r * 0.55, -r * 0.65), col, w)
		var blade: PackedVector2Array = PackedVector2Array([
			c + Vector2(r * 0.05, -r * 0.75),
			c + Vector2(r * 0.85, -r * 0.35),
			c + Vector2(r * 0.65, r * 0.28),
			c + Vector2(r * 0.15, -r * 0.1)
		])
		draw_colored_polygon(blade, col)
	elif icon_type == "dash":
		draw_line(c + Vector2(-r * 0.85, -r * 0.35), c + Vector2(r * 0.25, -r * 0.35), col, w)
		draw_line(c + Vector2(-r * 0.55, 0.0), c + Vector2(r * 0.7, 0.0), col, w)
		draw_line(c + Vector2(-r * 0.85, r * 0.35), c + Vector2(r * 0.2, r * 0.35), col, w)
		draw_line(c + Vector2(r * 0.32, -r * 0.4), c + Vector2(r * 0.75, 0.0), col, w)
		draw_line(c + Vector2(r * 0.32, r * 0.4), c + Vector2(r * 0.75, 0.0), col, w)
	elif icon_type == "shield":
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(0.0, -r * 0.85),
			c + Vector2(r * 0.72, -r * 0.42),
			c + Vector2(r * 0.55, r * 0.35),
			c + Vector2(0.0, r * 0.88),
			c + Vector2(-r * 0.55, r * 0.35),
			c + Vector2(-r * 0.72, -r * 0.42)
		])
		draw_polyline(pts, col, w)
		draw_line(pts[5], pts[0], col, w)
	elif icon_type == "rune":
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(0.0, -r * 0.88),
			c + Vector2(r * 0.7, 0.0),
			c + Vector2(0.0, r * 0.88),
			c + Vector2(-r * 0.7, 0.0),
			c + Vector2(0.0, -r * 0.88)
		])
		draw_polyline(pts, col, w)
		draw_circle(c, r * 0.22, col)
	elif icon_type == "wing":
		draw_line(c + Vector2(-r * 0.85, r * 0.15), c + Vector2(0.0, -r * 0.6), col, w)
		draw_line(c + Vector2(0.0, -r * 0.6), c + Vector2(r * 0.85, r * 0.15), col, w)
		draw_line(c + Vector2(-r * 0.6, r * 0.55), c + Vector2(0.0, -r * 0.05), col, w)
		draw_line(c + Vector2(0.0, -r * 0.05), c + Vector2(r * 0.6, r * 0.55), col, w)
	elif icon_type == "lock":
		draw_arc(c, r * 0.62, 0.0, TAU, 18, col, w)
		draw_line(c + Vector2(-r * 0.9, 0.0), c + Vector2(-r * 0.35, 0.0), col, w)
		draw_line(c + Vector2(r * 0.35, 0.0), c + Vector2(r * 0.9, 0.0), col, w)
		draw_line(c + Vector2(0.0, -r * 0.9), c + Vector2(0.0, -r * 0.35), col, w)
		draw_line(c + Vector2(0.0, r * 0.35), c + Vector2(0.0, r * 0.9), col, w)
	elif icon_type == "hand":
		draw_circle(c, r * 0.58, Color(col.r, col.g, col.b, 0.25))
		draw_arc(c, r * 0.58, 0.0, TAU, 14, col, w)
		draw_circle(c, r * 0.2, col)
	elif icon_type == "hammer":
		draw_line(c + Vector2(-r * 0.55, r * 0.72), c + Vector2(r * 0.45, -r * 0.48), col, w)
		draw_line(c + Vector2(-r * 0.05, -r * 0.75), c + Vector2(r * 0.78, -r * 0.1), col, w + 1.8)
	elif icon_type == "flask":
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(-r * 0.22, -r * 0.75),
			c + Vector2(r * 0.22, -r * 0.75),
			c + Vector2(r * 0.22, -r * 0.2),
			c + Vector2(r * 0.68, r * 0.68),
			c + Vector2(-r * 0.68, r * 0.68),
			c + Vector2(-r * 0.22, -r * 0.2),
			c + Vector2(-r * 0.22, -r * 0.75)
		])
		draw_polyline(pts, col, w)
	elif icon_type == "flame":
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(0.0, -r * 0.85),
			c + Vector2(r * 0.62, r * 0.12),
			c + Vector2(r * 0.32, r * 0.75),
			c + Vector2(-r * 0.32, r * 0.75),
			c + Vector2(-r * 0.62, r * 0.12)
		])
		draw_colored_polygon(pts, col)
	elif icon_type == "book":
		draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.62), Vector2(r * 1.4, r * 1.24)), col, false, w)
		draw_line(c + Vector2(0.0, -r * 0.62), c + Vector2(0.0, r * 0.62), col, w)
	elif icon_type == "gear":
		draw_arc(c, r * 0.45, 0.0, TAU, 14, col, w)
		for i in range(6):
			var a: float = float(i) * TAU / 6.0
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.52, c + Vector2(cos(a), sin(a)) * r * 0.88, col, w)
	elif icon_type == "rotate":
		draw_arc(c, r * 0.62, 0.4, TAU - 0.5, 16, col, w)
		draw_line(c + Vector2(r * 0.52, -r * 0.25), c + Vector2(r * 0.72, -r * 0.62), col, w)
	elif icon_type == "trash":
		draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.32), Vector2(r, r * 0.98)), col, false, w)
		draw_line(c + Vector2(-r * 0.7, -r * 0.32), c + Vector2(r * 0.7, -r * 0.32), col, w)
		draw_line(c + Vector2(-r * 0.25, -r * 0.6), c + Vector2(r * 0.25, -r * 0.6), col, w)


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
