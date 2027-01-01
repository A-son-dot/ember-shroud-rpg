extends Node
## Global signal bus decoupling player, enemies, world systems, and HUD.
## Autoload singleton — intentionally omits class_name.

signal player_stats_changed(stats: Dictionary)
signal loadout_changed(weapon_name: String, rune_name: String, oil_active: bool, flasks: int, oils: int)
signal discovery_unlocked(title: String, subtitle: String)
signal synergy_triggered(synergy_name: String, bonus_damage: float)
signal shroud_state_changed(in_shroud: bool, time_left: float, max_time: float)
signal shroud_cleared(zone_id: String)
signal comfort_changed(level: int, rested_timer: float)
signal enemy_targeted(enemy_name: String, hp: float, max_hp: float, posture: float, max_posture: float, status_text: String)
signal enemy_target_cleared()
signal build_mode_changed(active: bool, piece_name: String)
signal interact_prompt_changed(prompt: String)
signal toast_message(text: String, accent_color: Color)
signal materials_changed(materials: Dictionary)
signal synergy_discovered(synergy_name: String)
signal codex_toggle_requested()
signal objective_changed(text: String)
signal npc_rescued(npc_id: String, npc_name: String)
signal talisman_changed(talisman_name: String)
