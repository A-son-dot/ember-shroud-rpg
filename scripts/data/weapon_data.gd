class_name WeaponData
extends Resource
## Data-driven weapon definition enabling classless discovery builds.
## Duplicate any .tres under res://resources/weapons/ and tweak fields in the Inspector.

@export var id: String = "iron_longsword"
@export var display_name: String = "Iron Longsword"
@export_multiline var description: String = "A balanced blade forged for wandering wardens."
@export var damage: float = 24.0
@export var poise_damage: float = 18.0
@export var stamina_cost: float = 16.0
@export var attack_duration: float = 0.42
@export var combo_count: int = 3
@export var reach: float = 2.6
@export var blade_color: Color = Color(0.76, 0.8, 0.86, 1.0)
@export var blade_length: float = 1.45
@export var blade_width: float = 0.14
@export var element_tag: String = "physical"
