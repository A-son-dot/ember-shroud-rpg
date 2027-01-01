class_name CodexPanel
extends PanelContainer
## Crafted dark-fantasy Warden Codex displaying Weapons, Runes, Talismans (+ Swap button),
## Elemental Synergies, Hearth Survivors rescue checklist, Bestiary, and Satchel.

signal closed()

var content_label: RichTextLabel = null


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -305.0
	offset_right = 305.0
	offset_top = -245.0
	offset_bottom = 245.0
	visible = false

	add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.86, 0.7, 0.34, 0.9), 0.95))

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	var title: Label = Label.new()
	title.text = "WARDEN CODEX"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_heading(title, 20, Color(1.0, 0.84, 0.42), 2)
	header.add_child(title)

	var swap_tal_btn: TouchActionButton = TouchActionButton.new()
	swap_tal_btn.label_text = "SWAP TALISMAN"
	swap_tal_btn.action_name = ""
	swap_tal_btn.accent_color = Color(1.0, 0.78, 0.28)
	swap_tal_btn.is_circle = false
	swap_tal_btn.custom_minimum_size = Vector2(126, 32)
	swap_tal_btn.tapped.connect(func() -> void:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0].has_method("cycle_talisman"):
			players[0].call("cycle_talisman")
		refresh()
	)
	header.add_child(swap_tal_btn)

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
	content_label.add_theme_font_override("normal_font", UITheme.body_font())
	content_label.add_theme_font_size_override("normal_font_size", 13)
	content_label.add_theme_color_override("default_color", Color(0.92, 0.9, 0.84))
	vbox.add_child(content_label)


func refresh() -> void:
	if content_label == null:
		return
	var data: Dictionary = SaveManager.character_data
	var lines: Array[String] = []

	lines.append("[color=#ffd266][b]EQUIPPED TALISMAN[/b][/color]")
	var eq_t: String = SaveManager.get_equipped_talisman()
	var t_list: Array = SaveManager.get_discovered_talismans()
	if eq_t == "":
		lines.append("  • [color=#9999aa]None yet — loot chests (Watchtower / Crypt) or rescue Lyra![/color]")
	else:
		var desc_map: Dictionary = {
			"ember_crest": "Ember Crest — Parry ignites blade (10s) & restores +25 Focus",
			"frost_feather": "Frost Feather — Glider -50% stamina & landing Frost Nova",
			"warden_signet": "Warden Signet — Heavy hits & Ripostes heal +10 HP & +15 Stam"
		}
		lines.append("  • [color=#ffe07a]%s[/color]  (%d/3 found)" % [str(desc_map.get(eq_t, eq_t)), t_list.size()])

	lines.append("")
	lines.append("[color=#66f2ff][b]HEARTH SURVIVORS[/b][/color]")
	var rescued: Array = SaveManager.world_data.get("rescued_npcs", []) as Array
	for pair in [["blacksmith", "Bram the Forge-Smith", "Near East Overlook · Tempers weapons"], ["alchemist", "Lyra the Herbalist", "Whispering Woods · Crafts Frost Feather & brews"]]:
		var nid: String = str(pair[0])
		var nname: String = str(pair[1])
		var nhint: String = str(pair[2])
		var tag: String = "[color=#66ff88][RESCUED][/color]" if rescued.has(nid) else "[color=#aaaaaa][MISSING][/color]"
		lines.append("  %s %s — %s" % [tag, nname, nhint])

	lines.append("")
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
		["shroud_sentinel", "Shroud Sentinel", "2-Phase Boss · Dodge RED slams/spikes · Parry GOLD cleaves"],
		["shroud_stalker", "Shroud Stalker", "Flanking prowler · Parry GOLD lunge · Drops Emberbloom"],
		["cinder_wraith", "Cinder Wraith", "Blinking caster · Parry Shadow Orbs back · Drops Frostmoss"]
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
