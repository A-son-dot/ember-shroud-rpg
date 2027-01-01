class_name SettingsPanel
extends PanelContainer
## Dark-fantasy modal for camera sensitivity, master audio volume, and dynamic thumbstick mode.

signal sensitivity_changed(multiplier: float)
signal volume_changed(linear: float)
signal dynamic_stick_toggled(enabled: bool)
signal closed()

var sens_slider: HSlider = null
var sens_val_label: Label = null
var vol_slider: HSlider = null
var vol_val_label: Label = null
var dynamic_check: CheckButton = null


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -210.0
	offset_right = 210.0
	offset_top = -155.0
	offset_bottom = 155.0
	visible = false

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.13, 0.95)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.84, 0.68, 0.34, 0.88)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = Label.new()
	title.text = "SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	header.add_child(title)

	var close_btn: TouchActionButton = TouchActionButton.new()
	close_btn.label_text = "CLOSE"
	close_btn.action_name = ""
	close_btn.accent_color = Color(0.92, 0.38, 0.28)
	close_btn.is_circle = false
	close_btn.custom_minimum_size = Vector2(78, 32)
	close_btn.tapped.connect(func() -> void:
		SoundManager.play("ui_click")
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)
	vbox.add_child(header)

	# Camera sensitivity slider
	var sens_row: HBoxContainer = HBoxContainer.new()
	var sens_lbl: Label = Label.new()
	sens_lbl.text = "Camera Sensitivity"
	sens_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_val_label = Label.new()
	sens_val_label.text = "1.0x"
	sens_row.add_child(sens_lbl)
	sens_row.add_child(sens_val_label)
	vbox.add_child(sens_row)

	sens_slider = HSlider.new()
	sens_slider.min_value = 0.4
	sens_slider.max_value = 2.0
	sens_slider.step = 0.1
	sens_slider.value = 1.0
	sens_slider.value_changed.connect(func(val: float) -> void:
		sens_val_label.text = "%.1fx" % val
		sensitivity_changed.emit(val)
	)
	vbox.add_child(sens_slider)

	# Audio volume slider
	var vol_row: HBoxContainer = HBoxContainer.new()
	var vol_lbl: Label = Label.new()
	vol_lbl.text = "Audio Volume"
	vol_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_val_label = Label.new()
	vol_val_label.text = "85%"
	vol_row.add_child(vol_lbl)
	vol_row.add_child(vol_val_label)
	vbox.add_child(vol_row)

	vol_slider = HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = 0.85
	vol_slider.value_changed.connect(func(val: float) -> void:
		vol_val_label.text = "%d%%" % int(round(val * 100.0))
		volume_changed.emit(val)
	)
	vbox.add_child(vol_slider)

	# Dynamic thumbstick toggle
	dynamic_check = CheckButton.new()
	dynamic_check.text = "Dynamic Touch Thumbstick"
	dynamic_check.button_pressed = true
	dynamic_check.toggled.connect(func(pressed: bool) -> void:
		SoundManager.play("ui_click")
		dynamic_stick_toggled.emit(pressed)
	)
	vbox.add_child(dynamic_check)
