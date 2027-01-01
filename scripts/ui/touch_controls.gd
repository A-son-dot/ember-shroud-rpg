class_name TouchControls
extends Control
## Multitouch overlay hosting TouchThumbstick, direct _input camera drag, and
## Souls/Witcher/Build buttons anchored cleanly for phone and tablet screens.

var joystick: TouchThumbstick = null
var cam_touch_index: int = -1
var cam_last_pos: Vector2 = Vector2.ZERO
var player_ref: PlayerController = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_joystick()
	_build_action_buttons()
	call_deferred("_find_player")


func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is PlayerController:
		player_ref = players[0] as PlayerController


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if player_ref == null or not is_instance_valid(player_ref):
		_find_player()
	if player_ref == null:
		return

	# Child buttons and TouchThumbstick receive _input before this parent node
	# and mark their touches handled, so only unclaimed touches reach camera drag.
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * st.position
		if st.pressed and cam_touch_index == -1 and local_pos.x >= size.x * 0.38 and local_pos.y >= 64.0:
			cam_touch_index = st.index
			cam_last_pos = st.position
			get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == cam_touch_index:
			cam_touch_index = -1
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == cam_touch_index:
			var delta_pos: Vector2 = sd.position - cam_last_pos
			cam_last_pos = sd.position
			player_ref.add_camera_look(delta_pos * 0.0068)
			get_viewport().set_input_as_handled()


func _build_joystick() -> void:
	joystick = TouchThumbstick.new()
	joystick.anchor_left = 0.0
	joystick.anchor_right = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 28.0
	joystick.offset_right = 208.0
	joystick.offset_top = -208.0
	joystick.offset_bottom = -28.0
	add_child(joystick)


func _build_action_buttons() -> void:
	# Primary right-thumb combat arc (anchored bottom-right)
	_add_btn("ATK", "attack_light", Color(0.92, 0.36, 0.24), Vector2(-120, -118), Vector2(86, 86), true)
	_add_btn("HVY", "attack_heavy", Color(0.95, 0.56, 0.16), Vector2(-216, -98), Vector2(68, 68), true)
	_add_btn("DODGE", "dodge", Color(0.32, 0.82, 0.48), Vector2(-198, -182), Vector2(68, 68), true)
	_add_btn("PARRY", "parry", Color(0.95, 0.82, 0.26), Vector2(-108, -214), Vector2(66, 66), true)
	_add_btn("RUNE", "cast_rune", Color(0.36, 0.72, 1.0), Vector2(-288, -162), Vector2(66, 66), true)
	_add_btn("JUMP", "jump", Color(0.75, 0.78, 0.88), Vector2(-294, -84), Vector2(62, 62), true)

	# Upper right utility cluster
	_add_btn("LOCK", "lock_on", Color(0.92, 0.76, 0.32), Vector2(-108, -292), Vector2(76, 40), false)
	_add_btn("USE", "interact", Color(0.42, 0.92, 0.62), Vector2(-194, -292), Vector2(76, 40), false)

	# Bottom-center utility rows (Enshrouded build + Witcher prep + classless swaps)
	_add_center_btn("WPN", "swap_weapon", Color(0.78, 0.8, 0.88), Vector2(-154, -96), Vector2(70, 36))
	_add_center_btn("RUNE+", "swap_rune", Color(0.42, 0.72, 1.0), Vector2(-76, -96), Vector2(70, 36))
	_add_center_btn("OIL", "apply_oil", Color(1.0, 0.5, 0.16), Vector2(2, -96), Vector2(70, 36))
	_add_center_btn("HEAL", "use_potion", Color(0.32, 0.9, 0.46), Vector2(80, -96), Vector2(70, 36))
	_add_center_btn("BUILD", "toggle_build", Color(0.88, 0.66, 0.3), Vector2(-96, -50), Vector2(92, 36))
	_add_center_btn("PIECE", "cycle_build_piece", Color(0.76, 0.58, 0.34), Vector2(4, -50), Vector2(92, 36))


func _add_btn(
	text: String,
	action: String,
	accent: Color,
	pos_from_br: Vector2,
	btn_size: Vector2,
	circle: bool
) -> void:
	var btn: TouchActionButton = TouchActionButton.new()
	btn.label_text = text
	btn.action_name = action
	btn.accent_color = accent
	btn.is_circle = circle
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = pos_from_br.x
	btn.offset_top = pos_from_br.y
	btn.offset_right = pos_from_br.x + btn_size.x
	btn.offset_bottom = pos_from_br.y + btn_size.y
	add_child(btn)


func _add_center_btn(
	text: String,
	action: String,
	accent: Color,
	pos_from_bc: Vector2,
	btn_size: Vector2
) -> void:
	var btn: TouchActionButton = TouchActionButton.new()
	btn.label_text = text
	btn.action_name = action
	btn.accent_color = accent
	btn.is_circle = false
	btn.anchor_left = 0.5
	btn.anchor_right = 0.5
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = pos_from_bc.x
	btn.offset_top = pos_from_bc.y
	btn.offset_right = pos_from_bc.x + btn_size.x
	btn.offset_bottom = pos_from_bc.y + btn_size.y
	add_child(btn)
