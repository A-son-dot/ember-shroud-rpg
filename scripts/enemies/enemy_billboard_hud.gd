class_name EnemyBillboardHUD
extends Node3D
## Floating 3D overhead cue bar above enemies showing compact HP/posture bars
## and unmistakable combat telegraph prompts: PARRY (gold), DODGE (red), STAGGERED (amber).

var _bar_label: Label3D = null
var _cue_label: Label3D = null
var _pulse: float = 0.0
var _cue_active: bool = false


func _ready() -> void:
	_bar_label = Label3D.new()
	_bar_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bar_label.no_depth_test = true
	_bar_label.font_size = 34
	_bar_label.outline_size = 8
	_bar_label.outline_modulate = Color(0.04, 0.04, 0.06, 0.95)
	_bar_label.pixel_size = 0.008
	_bar_label.modulate = Color(0.95, 0.3, 0.28)
	add_child(_bar_label)

	_cue_label = Label3D.new()
	_cue_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cue_label.no_depth_test = true
	_cue_label.font_size = 54
	_cue_label.outline_size = 12
	_cue_label.outline_modulate = Color(0.05, 0.04, 0.04, 1.0)
	_cue_label.pixel_size = 0.0095
	_cue_label.position = Vector3(0.0, 0.62, 0.0)
	_cue_label.visible = false
	add_child(_cue_label)


func _process(delta: float) -> void:
	if _cue_active and _cue_label != null:
		_pulse += delta * 14.0
		var s: float = 0.96 + sin(_pulse) * 0.1
		_cue_label.scale = Vector3(s, s, s)


func update_bars(hp: float, max_hp: float, posture: float, max_posture: float) -> void:
	if _bar_label == null:
		return
	var hp_ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var p_ratio: float = clampf(posture / maxf(max_posture, 1.0), 0.0, 1.0)
	var total_segs: int = 8
	var hp_fill: int = int(ceil(hp_ratio * float(total_segs))) if hp > 0.0 else 0
	var p_fill: int = int(round(p_ratio * float(total_segs)))
	var hp_str: String = "█".repeat(hp_fill) + "░".repeat(total_segs - hp_fill)
	var p_str: String = "━".repeat(p_fill) + "┄".repeat(total_segs - p_fill)
	_bar_label.text = "%s\n%s" % [hp_str, p_str]


func set_cue(cue_type: String) -> void:
	if _cue_label == null:
		return
	if cue_type == "parry":
		_cue_label.text = "✦ PARRY ✦"
		_cue_label.modulate = Color(1.0, 0.86, 0.2)
		_cue_label.visible = true
		_cue_active = true
	elif cue_type == "dodge":
		_cue_label.text = "⚠ DODGE ⚠"
		_cue_label.modulate = Color(1.0, 0.24, 0.2)
		_cue_label.visible = true
		_cue_active = true
	elif cue_type == "stagger":
		_cue_label.text = "★ STAGGERED ★"
		_cue_label.modulate = Color(1.0, 0.72, 0.18)
		_cue_label.visible = true
		_cue_active = true
	else:
		_cue_label.visible = false
		_cue_active = false
		_cue_label.scale = Vector3.ONE
