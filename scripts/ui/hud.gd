class_name HUDController
extends CanvasLayer
## Dark-fantasy HUD displaying player stats, satchel materials, boss posture/status,
## Shroud timer, loadout/comfort badges, Codex overlay, discovery toasts, and Touch UI toggle.

var ui_root: Control = null
var hp_bar: ProgressBar = null
var stamina_bar: ProgressBar = null
var focus_bar: ProgressBar = null
var shroud_panel: PanelContainer = null
var shroud_bar: ProgressBar = null
var shroud_label: Label = null

var boss_panel: PanelContainer = null
var boss_name_label: Label = null
var boss_hp_bar: ProgressBar = null
var boss_posture_bar: ProgressBar = null
var boss_status_label: Label = null

var loadout_label: Label = null
var comfort_label: Label = null
var satchel_label: Label = null
var interact_label: Label = null
var build_label: Label = null
var toast_label: Label = null
var toast_timer: float = 0.0

var touch_controls: TouchControls = null
var touch_toggle_btn: TouchActionButton = null
var codex_btn: TouchActionButton = null
var settings_btn: TouchActionButton = null
var compass_bar: CompassBar = null
var codex_panel: CodexPanel = null
var settings_panel: SettingsPanel = null
var title_overlay: TitleOverlay = null
var user_hid_touch_ui: bool = false


func _ready() -> void:
	layer = 10
	_build_hud()
	_connect_signals()
	var is_touch: bool = (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
	)
	touch_controls.visible = is_touch


func _build_hud() -> void:
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_root)

	touch_controls = TouchControls.new()
	ui_root.add_child(touch_controls)

	# Top-center compass ribbon
	compass_bar = CompassBar.new()
	ui_root.add_child(compass_bar)

	# Top-left player vitals
	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.position = Vector2(20, 18)
	stats_box.custom_minimum_size = Vector2(280, 0)
	stats_box.add_theme_constant_override("separation", 4)
	ui_root.add_child(stats_box)

	hp_bar = _make_bar(Color(0.84, 0.2, 0.22), 18.0)
	stamina_bar = _make_bar(Color(0.24, 0.78, 0.36), 13.0)
	focus_bar = _make_bar(Color(0.24, 0.58, 0.94), 12.0)
	stats_box.add_child(hp_bar)
	stats_box.add_child(stamina_bar)
	stats_box.add_child(focus_bar)

	loadout_label = Label.new()
	loadout_label.text = "Iron Longsword | Flame Brand"
	loadout_label.add_theme_font_size_override("font_size", 13)
	loadout_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	loadout_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	loadout_label.add_theme_constant_override("outline_size", 3)
	stats_box.add_child(loadout_label)

	comfort_label = Label.new()
	comfort_label.text = "Comfort Lv.1"
	comfort_label.add_theme_font_size_override("font_size", 12)
	comfort_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	comfort_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	comfort_label.add_theme_constant_override("outline_size", 3)
	stats_box.add_child(comfort_label)

	satchel_label = Label.new()
	satchel_label.text = "Wood:6 Stone:6 Ember:2 Frost:2 Ess:0"
	satchel_label.add_theme_font_size_override("font_size", 11)
	satchel_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.78))
	satchel_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	satchel_label.add_theme_constant_override("outline_size", 3)
	stats_box.add_child(satchel_label)

	# Shroud timer panel
	shroud_panel = PanelContainer.new()
	shroud_panel.position = Vector2(20, 146)
	shroud_panel.custom_minimum_size = Vector2(260, 0)
	shroud_panel.visible = false
	var sv: VBoxContainer = VBoxContainer.new()
	shroud_label = Label.new()
	shroud_label.text = "SHROUD TIMER"
	shroud_label.add_theme_font_size_override("font_size", 12)
	shroud_label.add_theme_color_override("font_color", Color(0.84, 0.56, 1.0))
	shroud_bar = _make_bar(Color(0.62, 0.24, 0.92), 12.0)
	sv.add_child(shroud_label)
	sv.add_child(shroud_bar)
	shroud_panel.add_child(sv)
	ui_root.add_child(shroud_panel)

	# Top-center boss/enemy health & posture panel (below compass bar)
	boss_panel = PanelContainer.new()
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -220
	boss_panel.offset_right = 220
	boss_panel.offset_top = 48
	boss_panel.visible = false
	var bv: VBoxContainer = VBoxContainer.new()
	boss_name_label = Label.new()
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_label.add_theme_font_size_override("font_size", 15)
	boss_name_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	boss_hp_bar = _make_bar(Color(0.76, 0.16, 0.2), 16.0)
	boss_posture_bar = _make_bar(Color(0.96, 0.78, 0.22), 9.0)
	boss_status_label = Label.new()
	boss_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_status_label.add_theme_font_size_override("font_size", 12)
	boss_status_label.add_theme_color_override("font_color", Color(0.96, 0.72, 0.34))
	bv.add_child(boss_name_label)
	bv.add_child(boss_hp_bar)
	bv.add_child(boss_posture_bar)
	bv.add_child(boss_status_label)
	boss_panel.add_child(bv)
	ui_root.add_child(boss_panel)

	# Top-right Settings, Codex & Touch UI toggle buttons
	settings_btn = TouchActionButton.new()
	settings_btn.label_text = ""
	settings_btn.action_name = ""
	settings_btn.accent_color = Color(0.78, 0.82, 0.92)
	settings_btn.is_circle = false
	settings_btn.icon_type = "gear"
	settings_btn.anchor_left = 1.0
	settings_btn.anchor_right = 1.0
	settings_btn.offset_left = -244
	settings_btn.offset_right = -210
	settings_btn.offset_top = 18
	settings_btn.offset_bottom = 52
	settings_btn.tapped.connect(_toggle_settings)
	ui_root.add_child(settings_btn)

	codex_btn = TouchActionButton.new()
	codex_btn.label_text = "Codex"
	codex_btn.action_name = ""
	codex_btn.accent_color = Color(0.48, 0.82, 1.0)
	codex_btn.is_circle = false
	codex_btn.icon_type = "book"
	codex_btn.anchor_left = 1.0
	codex_btn.anchor_right = 1.0
	codex_btn.offset_left = -202
	codex_btn.offset_right = -114
	codex_btn.offset_top = 18
	codex_btn.offset_bottom = 52
	codex_btn.tapped.connect(_toggle_codex)
	ui_root.add_child(codex_btn)

	touch_toggle_btn = TouchActionButton.new()
	touch_toggle_btn.label_text = "Touch UI"
	touch_toggle_btn.action_name = ""
	touch_toggle_btn.accent_color = Color(0.86, 0.72, 0.36)
	touch_toggle_btn.is_circle = false
	touch_toggle_btn.anchor_left = 1.0
	touch_toggle_btn.anchor_right = 1.0
	touch_toggle_btn.offset_left = -106
	touch_toggle_btn.offset_right = -16
	touch_toggle_btn.offset_top = 18
	touch_toggle_btn.offset_bottom = 52
	touch_toggle_btn.tapped.connect(_toggle_touch_ui)
	ui_root.add_child(touch_toggle_btn)

	# Center toast banner
	toast_label = Label.new()
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.offset_left = -320
	toast_label.offset_right = 320
	toast_label.offset_top = 138
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 18)
	toast_label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06))
	toast_label.add_theme_constant_override("outline_size", 4)
	toast_label.visible = false
	ui_root.add_child(toast_label)

	# Build mode badge
	build_label = Label.new()
	build_label.anchor_left = 0.5
	build_label.anchor_right = 0.5
	build_label.offset_left = -220
	build_label.offset_right = 220
	build_label.offset_top = 176
	build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_label.add_theme_font_size_override("font_size", 14)
	build_label.add_theme_color_override("font_color", Color(0.46, 0.96, 0.62))
	build_label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06))
	build_label.add_theme_constant_override("outline_size", 3)
	build_label.visible = false
	ui_root.add_child(build_label)

	# Bottom-center interact prompt
	interact_label = Label.new()
	interact_label.anchor_left = 0.5
	interact_label.anchor_right = 0.5
	interact_label.anchor_top = 1.0
	interact_label.anchor_bottom = 1.0
	interact_label.offset_left = -280
	interact_label.offset_right = 280
	interact_label.offset_top = -152
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.add_theme_font_size_override("font_size", 15)
	interact_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
	interact_label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06))
	interact_label.add_theme_constant_override("outline_size", 4)
	interact_label.visible = false
	ui_root.add_child(interact_label)

	# Modal overlays (Codex, Title, Settings last so Settings stays accessible over Title)
	codex_panel = CodexPanel.new()
	ui_root.add_child(codex_panel)

	title_overlay = TitleOverlay.new()
	title_overlay.settings_pressed.connect(_toggle_settings)
	title_overlay.reset_save_pressed.connect(_on_reset_save_pressed)
	ui_root.add_child(title_overlay)

	settings_panel = SettingsPanel.new()
	settings_panel.sensitivity_changed.connect(_on_sensitivity_changed)
	settings_panel.volume_changed.connect(_on_volume_changed)
	settings_panel.dynamic_stick_toggled.connect(_on_dynamic_stick_toggled)
	ui_root.add_child(settings_panel)


func _make_bar(fill_color: Color, height_px: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height_px)
	bar.max_value = 100.0
	bar.value = 100.0

	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.12, 0.78)
	bg.border_width_left = 1
	bg.border_width_right = 1
	bg.border_width_top = 1
	bg.border_width_bottom = 1
	bg.border_color = Color(0.68, 0.56, 0.3, 0.65)
	bar.add_theme_stylebox_override("background", bg)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _connect_signals() -> void:
	GameEvents.player_stats_changed.connect(_on_player_stats_changed)
	GameEvents.loadout_changed.connect(_on_loadout_changed)
	GameEvents.discovery_unlocked.connect(_on_discovery_unlocked)
	GameEvents.synergy_triggered.connect(_on_synergy_triggered)
	GameEvents.shroud_state_changed.connect(_on_shroud_state_changed)
	GameEvents.comfort_changed.connect(_on_comfort_changed)
	GameEvents.enemy_targeted.connect(_on_enemy_targeted)
	GameEvents.enemy_target_cleared.connect(_on_enemy_target_cleared)
	GameEvents.build_mode_changed.connect(_on_build_mode_changed)
	GameEvents.interact_prompt_changed.connect(_on_interact_prompt_changed)
	GameEvents.toast_message.connect(_on_toast_message)
	GameEvents.materials_changed.connect(_on_materials_changed)
	GameEvents.codex_toggle_requested.connect(_toggle_codex)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and touch_controls != null and not touch_controls.visible and not user_hid_touch_ui:
		touch_controls.visible = true


func _toggle_touch_ui() -> void:
	if touch_controls == null:
		return
	touch_controls.visible = not touch_controls.visible
	user_hid_touch_ui = not touch_controls.visible


func _toggle_codex() -> void:
	if codex_panel == null:
		return
	codex_panel.visible = not codex_panel.visible
	if codex_panel.visible:
		if settings_panel != null:
			settings_panel.visible = false
		codex_panel.refresh()
		SoundManager.play("ui_click")


func _toggle_settings() -> void:
	if settings_panel == null:
		return
	settings_panel.visible = not settings_panel.visible
	if settings_panel.visible and codex_panel != null:
		codex_panel.visible = false
	SoundManager.play("ui_click")


func _on_reset_save_pressed() -> void:
	SaveManager.reset_saves()
	_show_toast("Save data reset — press PLAY to begin fresh!", Color(1.0, 0.78, 0.36), 2.8)


func _on_sensitivity_changed(multiplier: float) -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is PlayerController:
		(players[0] as PlayerController).camera_sensitivity_multiplier = multiplier


func _on_volume_changed(linear: float) -> void:
	SoundManager.set_master_volume_linear(linear)


func _on_dynamic_stick_toggled(enabled: bool) -> void:
	if touch_controls != null and touch_controls.joystick != null:
		touch_controls.joystick.dynamic_mode = enabled


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_touch_ui"):
		_toggle_touch_ui()

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_label != null:
			toast_label.visible = false


func _on_player_stats_changed(stats: Dictionary) -> void:
	hp_bar.max_value = float(stats.get("max_hp", 100.0))
	hp_bar.value = float(stats.get("hp", 100.0))
	stamina_bar.max_value = float(stats.get("max_stamina", 100.0))
	stamina_bar.value = float(stats.get("stamina", 100.0))
	focus_bar.max_value = float(stats.get("max_focus", 100.0))
	focus_bar.value = float(stats.get("focus", 100.0))


func _on_loadout_changed(weapon_name: String, rune_name: String, oil_active: bool, flasks: int, oils: int) -> void:
	var oil_tag: String = " [OIL]" if oil_active else ""
	loadout_label.text = "%s%s | %s · Flask:%d Oil:%d" % [weapon_name, oil_tag, rune_name, flasks, oils]


func _on_comfort_changed(level: int, rested_timer: float) -> void:
	if rested_timer > 0.0:
		comfort_label.text = "Comfort Lv.%d · Rested %.0fs" % [level, rested_timer]
	else:
		comfort_label.text = "Comfort Lv.%d" % level


func _on_materials_changed(mats: Dictionary) -> void:
	if satchel_label == null:
		return
	satchel_label.text = "Wood:%d Stone:%d Ember:%d Frost:%d Ess:%d" % [
		int(mats.get("wood", 0)),
		int(mats.get("stone", 0)),
		int(mats.get("emberbloom", 0)),
		int(mats.get("frostmoss", 0)),
		int(mats.get("shroud_essence", 0))
	]
	if codex_panel != null and codex_panel.visible:
		codex_panel.refresh()


func _on_shroud_state_changed(in_shroud: bool, time_left: float, max_time: float) -> void:
	shroud_panel.visible = in_shroud
	if in_shroud:
		shroud_bar.max_value = maxf(max_time, 1.0)
		shroud_bar.value = time_left
		shroud_label.text = "SHROUD · %.0fs" % time_left


func _on_enemy_targeted(
	enemy_name: String,
	hp: float,
	max_hp: float,
	posture: float,
	max_posture: float,
	status_text: String
) -> void:
	boss_panel.visible = true
	boss_name_label.text = enemy_name
	boss_hp_bar.max_value = maxf(max_hp, 1.0)
	boss_hp_bar.value = hp
	boss_posture_bar.max_value = maxf(max_posture, 1.0)
	boss_posture_bar.value = posture
	boss_status_label.text = status_text
	boss_status_label.visible = status_text != ""


func _on_enemy_target_cleared() -> void:
	boss_panel.visible = false


func _on_build_mode_changed(active: bool, piece_name: String) -> void:
	build_label.visible = active
	if active:
		build_label.text = "BUILD MODE · %s" % piece_name


func _on_interact_prompt_changed(prompt: String) -> void:
	interact_label.visible = prompt != ""
	interact_label.text = prompt


func _on_discovery_unlocked(title: String, subtitle: String) -> void:
	_show_toast("%s\n%s" % [title, subtitle], Color(1.0, 0.85, 0.34), 3.4)


func _on_synergy_triggered(synergy_name: String, bonus_damage: float) -> void:
	_show_toast("SYNERGY: %s! (+%.0f)" % [synergy_name, bonus_damage], Color(0.45, 0.94, 1.0), 2.5)


func _on_toast_message(text: String, accent_color: Color) -> void:
	_show_toast(text, accent_color, 2.2)


func _show_toast(text: String, color: Color, duration: float) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", color)
	toast_label.visible = true
	toast_timer = duration
