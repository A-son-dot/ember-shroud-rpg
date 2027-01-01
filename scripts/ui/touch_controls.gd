class_name TouchControls
extends Control
## Multitouch overlay hosting TouchThumbstick, camera drag area, and Souls/Witcher/Build buttons.

var joystick: TouchThumbstick = null
var cam_drag_zone: Control = null
var cam_touch_index: int = -1
var cam_last_pos: Vector2 = Vector2.ZERO
var player_ref: PlayerController = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_camera_zone()
	_build_joystick()
	_build_action_buttons()
	call_deferred("_find_player")


func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is PlayerController:
		player_ref = players[0] as PlayerController


func _build_camera_zone() -> void:
	cam_drag_zone = Control.new()
	cam_drag_zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	cam_drag_zone.anchor_left = 0.42
	cam_drag_zone.offset_top = 64.0
	cam_drag_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	cam_drag_zone.gui_input.connect(_on_cam_zone_input)
	add_child(cam_drag_zone)


func _on_cam_zone_input(event: InputEvent) -> void:
	if player_ref == null or not is_instance_valid(player_ref):
		_find_player()
	if player_ref == null:
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and cam_touch_index == -1:
			cam_touch_index = st.index
			cam_last_pos = st.position
		elif not st.pressed and st.index == cam_touch_index:
			cam_touch_index = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == cam_touch_index:
			var delta_pos: Vector2 = sd.position - cam_last_pos
			cam_last_pos = sd.position
			player_ref.add_camera_look(delta_pos * 0.0068)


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

	# Lower center utility row (Enshrouded build + Witcher prep + classless swaps)
	_add_btn("BUILD", "toggle_build", Color(0.88, 0.66, 0.3), Vector2(-438, -56), Vector2(72, 38), false)
	_add_btn("PIECE", "cycle_build_piece", Color(0.76, 0.58, 0.34), Vector2(-516, -56), Vector2(70, 38), false)
	_add_btn("WPN", "swap_weapon", Color(0.78, 0.8, 0.88), Vector2(-438, -102), Vector2(72, 38), false)
	_add_btn("RUNE+", "swap_rune", Color(0.42, 0.72, 1.0), Vector2(-516, -102), Vector2(70, 38), false)
	_add_btn("OIL", "apply_oil", Color(1.0, 0.5, 0.16), Vector2(-594, -102), Vector2(70, 38), false)
	_add_btn("HEAL", "use_potion", Color(0.32, 0.9, 0.46), Vector2(-594, -56), Vector2(70, 38), false)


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
