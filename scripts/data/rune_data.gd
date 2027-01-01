class_name RuneData
extends Resource
## Data-driven Rune/Sign definition inspired by Witcher signs and elemental synergies.
## Duplicate any .tres under res://resources/runes/ and tweak fields in the Inspector.

@export var id: String = "flame_brand"
@export var display_name: String = "Flame Brand"
@export_multiline var description: String = "Unleashes an arc of ember fire that burns foes."
@export var mana_cost: float = 24.0
@export var cooldown: float = 2.6
@export var power: float = 34.0
@export var poise_damage: float = 22.0
@export var element_tag: String = "fire"
@export var effect_type: String = "flame_wave"
@export var synergy_trigger_status: String = "chilled"
@export var synergy_name: String = "Thermal Shatter"
@export var synergy_bonus_damage: float = 42.0
@export var rune_color: Color = Color(1.0, 0.42, 0.14, 1.0)
