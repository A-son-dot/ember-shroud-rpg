class_name CodexPanel
extends PanelContainer
## Dark-fantasy Discovery Codex displaying weapons (mastery & forge tier),
## runes, elemental synergy formulas, Bestiary weaknesses, and materials satchel.

signal closed()

var content_label: RichTextLabel = null


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -290.0
	offset_right = 290.0
	offset_top = -230.0
	offset_bottom = 230.0
	visible = false

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.94)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.84, 0.68, 0.32, 0.85)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = Label.new()
	title.text = "WARDEN CODEX"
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

	content_label = RichTextLabel.new()
	content_label.bbcode_enabled = true
	content_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_label.add_theme_font_size_override("normal_font_size", 14)
	content_label.add_theme_color_override("default_color", Color(0.92, 0.9, 0.84))
	vbox.add_child(content_label)


func refresh() -> void:
	if content_label == null:
		return
	var data: Dictionary = SaveManager.character_data
	var lines: Array[String] = []

	lines.append("[color=#ffd266][b]WEAPONS DISCOVERED[/b][/color]")
	var w_list: Array = data.get("discovered_weapons", []) as Array
	for wid in w_list:
		var id_s: String = str(wid)
		var lvl: int = SaveManager.get_weapon_mastery_level(id_s)
		var tier: int = SaveManager.get_weapon_upgrade(id_s)
		var label: String = id_s.replace("_", " ").capitalize()
		var tier_txt: String = (" +%d" % tier) if tier > 0 else ""
		lines.append("  • %s%s  —  Mastery Lv.%d" % [label, tier_txt, lvl])

	lines.append("")
	lines.append("[color=#66c2ff][b]RUNES LEARNED[/b][/color]")
	var r_list: Array = data.get("discovered_runes", []) as Array
	for rid in r_list:
		lines.append("  • %s" % str(rid).replace("_", " ").capitalize())

	lines.append("")
	lines.append("[color=#66f2ff][b]ELEMENTAL SYNERGIES[/b][/color]")
	var syn_disc: Array = data.get("discovered_synergies", []) as Array
	var formulas: Array = [
		["Thermal Shatter", "Frost Ward (Chilled) + Flame Brand"],
		["Frost Shatter", "Frost Ward (Chilled) + Heavy Attack"],
		["Wildfire Detonation", "Flame Brand/Oil (Burning) + Gale Step"]
	]
	for entry in formulas:
		var sname: String = str(entry[0])
		var recipe: String = str(entry[1])
		var tag: String = "[color=#66ff88][DISCOVERED][/color]" if syn_disc.has(sname) else "[color=#aaaaaa][HINT][/color]"
		lines.append("  %s %s — %s" % [tag, sname, recipe])

	lines.append("")
	lines.append("[color=#e599ff][b]BESTIARY[/b][/color]")
	var bestiary: Array = data.get("bestiary", []) as Array
	var monsters: Array = [
		["shroud_sentinel", "Shroud Sentinel", "Dodge RED slams · Parry GOLD cleaves · Weak to synergies"],
		["shroud_stalker", "Shroud Stalker", "Fast prowler · Parry GOLD lunge · Drops Emberbloom"],
		["cinder_wraith", "Cinder Wraith", "Ranged caster · Parry Shadow Orbs back · Drops Frostmoss"]
	]
	for m in monsters:
		var mid: String = str(m[0])
		var mname: String = str(m[1])
		var hint: String = str(m[2])
		if bestiary.has(mid):
			lines.append("  • [color=#ffd266]%s[/color] — %s" % [mname, hint])
		else:
			lines.append("  • [color=#888899]??? (Defeat to log)[/color]")

	lines.append("")
	lines.append("[color=#f0c266][b]SATCHEL[/b][/color]")
	lines.append("  Wood: %d   Stone: %d   Emberbloom: %d   Frostmoss: %d   Shroud Essence: %d" % [
		SaveManager.get_material("wood"),
		SaveManager.get_material("stone"),
		SaveManager.get_material("emberbloom"),
		SaveManager.get_material("frostmoss"),
		SaveManager.get_material("shroud_essence")
	])

	content_label.text = "\n".join(lines)
