class_name TitleOverlay
extends Control
## Full-screen dark-fantasy title overlay hovering over the live 3D Sanctuary Ridge.
## Uses TouchActionButtons so taps on Android and clicks on PC work identically.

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
	dimmer.color = Color(0.04, 0.03, 0.07, 0.48)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dimmer)

	var center: VBoxContainer = VBoxContainer.new()
	center.anchor_left = 0.5
	center.anchor_right = 0.5
	center.anchor_top = 0.5
	center.anchor_bottom = 0.5
	center.offset_left = -260.0
	center.offset_right = 260.0
	center.offset_top = -170.0
	center.offset_bottom = 170.0
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 12)
	add_child(center)

	var badge: Label = Label.new()
	badge.text = "v0.5 · KAYKIT 3D EDITION"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", Color(0.84, 0.68, 1.0))
	badge.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	badge.add_theme_constant_override("outline_size", 3)
	center.add_child(badge)

	var title: Label = Label.new()
	title.text = "EMBER & SHROUD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.04))
	title.add_theme_constant_override("outline_size", 6)
	center.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Classless Discovery Action RPG"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	subtitle.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	subtitle.add_theme_constant_override("outline_size", 3)
	center.add_child(subtitle)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	center.add_child(spacer)

	var play_btn: TouchActionButton = _make_menu_btn("PLAY", Color(1.0, 0.72, 0.24), Vector2(210, 48))
	play_btn.tapped.connect(func() -> void:
		SoundManager.play("ui_click")
		play_pressed.emit()
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.32)
		tw.tween_callback(func() -> void:
			visible = false
			modulate.a = 1.0
		)
	)
	center.add_child(play_btn)

	var settings_btn: TouchActionButton = _make_menu_btn("SETTINGS", Color(0.5, 0.8, 1.0), Vector2(210, 40), "gear")
	settings_btn.tapped.connect(func() -> void:
		SoundManager.play("ui_click")
		settings_pressed.emit()
	)
	center.add_child(settings_btn)

	var reset_btn: TouchActionButton = _make_menu_btn("RESET SAVE", Color(0.92, 0.36, 0.28), Vector2(210, 38), "trash")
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
