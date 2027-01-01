class_name TitleOverlay
extends Control
## Crafted dark-fantasy title screen hovering over the live 3D sculpted valley.
## Uses bundled Cinzel & Inter fonts with TouchActionButtons for Android + PC.

signal play_pressed()
signal settings_pressed()
signal reset_save_pressed()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.06, 0.44)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dimmer)

	var frame: PanelContainer = PanelContainer.new()
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -280.0
	frame.offset_right = 280.0
	frame.offset_top = -188.0
	frame.offset_bottom = 188.0
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.88, 0.72, 0.34, 0.85), 0.72))
	add_child(frame)

	var center: VBoxContainer = VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 12)
	frame.add_child(center)

	var badge: Label = Label.new()
	badge.text = "v1.0 · CHRONICLES OF THE HEARTH"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_body(badge, 12, Color(0.86, 0.72, 1.0), 2)
	center.add_child(badge)

	var title: Label = Label.new()
	title.text = "EMBER & SHROUD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_heading(title, 40, Color(1.0, 0.84, 0.4), 6)
	center.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "A Classless Discovery Action RPG"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_body(subtitle, 14, Color(0.92, 0.88, 0.8), 2)
	center.add_child(subtitle)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	center.add_child(spacer)

	var play_btn: TouchActionButton = _make_menu_btn("PLAY", Color(1.0, 0.74, 0.24), Vector2(220, 48))
	play_btn.tapped.connect(func() -> void:
		SoundManager.play("ui_click")
		play_pressed.emit()
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.36)
		tw.tween_callback(func() -> void:
			visible = false
			modulate.a = 1.0
		)
	)
	center.add_child(play_btn)

	var settings_btn: TouchActionButton = _make_menu_btn("SETTINGS", Color(0.5, 0.8, 1.0), Vector2(220, 40), "gear")
	settings_btn.tapped.connect(func() -> void:
		SoundManager.play("ui_click")
		settings_pressed.emit()
	)
	center.add_child(settings_btn)

	var reset_btn: TouchActionButton = _make_menu_btn("RESET SAVE", Color(0.92, 0.36, 0.28), Vector2(220, 38), "trash")
	reset_btn.tapped.connect(func() -> void:
		SoundManager.play("ui_click")
		reset_save_pressed.emit()
	)
	center.add_child(reset_btn)


func _make_menu_btn(text: String, accent: Color, min_sz: Vector2, icon: String = "") -> TouchActionButton:
	var btn: TouchActionButton = TouchActionButton.new()
	btn.label_text = text
	btn.action_name = ""
	btn.accent_color = accent
	btn.is_circle = false
	btn.icon_type = icon
	btn.custom_minimum_size = min_sz
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return btn
