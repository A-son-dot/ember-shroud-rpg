class_name TouchControls
extends Control
## Multitouch overlay hosting dynamic TouchThumbstick, direct _input camera drag,
## rune cooldown sweep, and a clean single-row context-swapping bottom bar.

var joystick: TouchThumbstick = null
var cam_touch_index: int = -1
var cam_last_pos: Vector2 = Vector2.ZERO
var player_ref: PlayerController = null

var rune_btn: TouchActionButton = null
var use_btn: TouchActionButton = null
var normal_row: Array[TouchActionButton] = []
var build_row: Array[TouchActionButton] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_joystick()
	_build_action_buttons()
	GameEvents.build_mode_changed.connect(_on_build_mode_changed)
	GameEvents.interact_prompt_changed.connect(_on_interact_prompt_changed)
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
	joystick.anchor_right = 0.38
	joystick.anchor_top = 0.35
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 0.0
	joystick.offset_right = 0.0
	joystick.offset_top = 0.0
	joystick.offset_bottom = 0.0
	add_child(joystick)


func _build_action_buttons() -> void:
	# Primary right-thumb combat arc (anchored bottom-right)
	_add_btn("ATK", "attack_light", Color(0.92, 0.36, 0.24), Vector2(-120, -118), Vector2(86, 86), true, "sword")
	_add_btn("HVY", "attack_heavy", Color(0.95, 0.56, 0.16), Vector2(-216, -98), Vector2(68, 68), true, "axe")
	_add_btn("DODGE", "dodge", Color(0.32, 0.82, 0.48), Vector2(-198, -182), Vector2(68, 68), true, "dash")
	_add_btn("PARRY", "parry", Color(0.95, 0.82, 0.26), Vector2(-108, -214), Vector2(66, 66), true, "shield")
	rune_btn = _add_btn("RUNE", "cast_rune", Color(0.36, 0.72, 1.0), Vector2(-288, -162), Vector2(66, 66), true, "rune")
	_add_btn("GLIDE", "jump", Color(0.75, 0.78, 0.88), Vector2(-294, -84), Vector2(62, 62), true, "wing")

	# Upper right utility cluster
	_add_btn("LOCK", "lock_on", Color(0.92, 0.76, 0.32), Vector2(-108, -292), Vector2(80, 40), false, "lock")
	use_btn = _add_btn("USE", "interact", Color(0.45, 0.62, 0.52), Vector2(-196, -292), Vector2(80, 40), false, "hand")

	# Single clean bottom-center utility row (swaps cleanly in Build Mode!)
	normal_row.append(_add_center_btn("WPN", "swap_weapon", Color(0.78, 0.8, 0.88), Vector2(-206, -54), Vector2(76, 38), "sword"))
	normal_row.append(_add_center_btn("RUNE+", "swap_rune", Color(0.42, 0.72, 1.0), Vector2(-124, -54), Vector2(84, 38), "rune"))
	normal_row.append(_add_center_btn("OIL", "apply_oil", Color(1.0, 0.5, 0.16), Vector2(-34, -54), Vector2(72, 38), "flame"))
	normal_row.append(_add_center_btn("HEAL", "use_potion", Color(0.32, 0.9, 0.46), Vector2(44, -54), Vector2(78, 38), "flask"))
	normal_row.append(_add_center_btn("BUILD", "toggle_build", Color(0.88, 0.66, 0.3), Vector2(128, -54), Vector2(80, 38), "hammer"))

	build_row.append(_add_center_btn("EXIT", "toggle_build", Color(0.88, 0.66, 0.3), Vector2(-156, -54), Vector2(76, 38), "hammer"))
	build_row.append(_add_center_btn("PIECE", "cycle_build_piece", Color(0.76, 0.58, 0.34), Vector2(-74, -54), Vector2(84, 38), "hammer"))
	build_row.append(_add_center_btn("ROT", "rotate_build", Color(0.55, 0.78, 0.96), Vector2(16, -54), Vector2(68, 38), "rotate"))
	build_row.append(_add_center_btn("DEL", "dismantle_build", Color(0.92, 0.34, 0.28), Vector2(90, -54), Vector2(68, 38), "trash"))
	for b in build_row:
		b.visible = false


func set_rune_cooldown(ratio: float) -> void:
	if rune_btn != null:
		rune_btn.cooldown_ratio = ratio


func _on_build_mode_changed(active: bool, _piece_name: String) -> void:
	for b in normal_row:
		b.visible = not active
	for b in build_row:
		b.visible = active


func _on_interact_prompt_changed(prompt: String) -> void:
	if use_btn == null:
		return
	if prompt != "":
		use_btn.accent_color = Color(0.42, 0.98, 0.58)
	else:
		use_btn.accent_color = Color(0.45, 0.62, 0.52)
	use_btn.queue_redraw()


func _add_btn(
	text: String,
	action: String,
	accent: Color,
	pos_from_br: Vector2,
	btn_size: Vector2,
	circle: bool,
	icon: String = ""
) -> TouchActionButton:
	var btn: TouchActionButton = TouchActionButton.new()
	btn.label_text = text
	btn.action_name = action
	btn.accent_color = accent
	btn.is_circle = circle
	btn.icon_type = icon
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = pos_from_br.x
	btn.offset_top = pos_from_br.y
	btn.offset_right = pos_from_br.x + btn_size.x
	btn.offset_bottom = pos_from_br.y + btn_size.y
	add_child(btn)
	return btn


func _add_center_btn(
	text: String,
	action: String,
	accent: Color,
	pos_from_bc: Vector2,
	btn_size: Vector2,
	icon: String = ""
) -> TouchActionButton:
	var btn: TouchActionButton = TouchActionButton.new()
	btn.label_text = text
	btn.action_name = action
	btn.accent_color = accent
	btn.is_circle = false
	btn.icon_type = icon
	btn.anchor_left = 0.5
	btn.anchor_right = 0.5
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = pos_from_bc.x
	btn.offset_top = pos_from_bc.y
	btn.offset_right = pos_from_bc.x + btn_size.x
	btn.offset_bottom = pos_from_bc.y + btn_size.y
	add_child(btn)
	return btn
