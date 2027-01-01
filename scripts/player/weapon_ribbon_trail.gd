class_name WeaponRibbonTrail
extends MeshInstance3D
## Pure GDScript gl_compatibility-safe 3D ribbon trail driven by ImmediateMesh.
## Named WeaponRibbonTrail to avoid colliding with Godot 4.8's native Trail3D node.

@export var max_points: int = 12
@export var point_lifetime: float = 0.22

var emitting: bool = false
var trail_color: Color = Color(0.86, 0.9, 1.0, 0.72)
var base_marker: Node3D = null
var tip_marker: Node3D = null

var _imm: ImmediateMesh = null
var _mat: StandardMaterial3D = null
var _points: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_imm = ImmediateMesh.new()
	mesh = _imm
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material_override = _mat


func set_trail_color(color: Color) -> void:
	trail_color = color


func clear_trail() -> void:
	_points.clear()
	if _imm != null:
		_imm.clear_surfaces()


func _process(delta: float) -> void:
	# Age existing points
	var i: int = _points.size() - 1
	while i >= 0:
		var entry: Dictionary = _points[i]
		var age: float = float(entry["age"]) + delta
		if age >= point_lifetime:
			_points.remove_at(i)
		else:
			entry["age"] = age
			_points[i] = entry
		i -= 1

	# Sample new segment while emitting
	if emitting and base_marker != null and tip_marker != null and is_instance_valid(base_marker) and is_instance_valid(tip_marker):
		_points.append({
			"base": base_marker.global_position,
			"tip": tip_marker.global_position,
			"age": 0.0
		})
		while _points.size() > max_points:
			_points.remove_at(0)

	_rebuild_mesh()


func _rebuild_mesh() -> void:
	if _imm == null:
		return
	_imm.clear_surfaces()
	if _points.size() < 2:
		return

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var count: int = _points.size()
	for i in range(count):
		var entry: Dictionary = _points[i]
		var age: float = float(entry["age"])
		var fade: float = clampf(1.0 - age / maxf(point_lifetime, 0.01), 0.0, 1.0)
		var col_base: Color = Color(trail_color.r, trail_color.g, trail_color.b, trail_color.a * fade * 0.25)
		var col_tip: Color = Color(trail_color.r, trail_color.g, trail_color.b, trail_color.a * fade)
		_imm.surface_set_color(col_base)
		_imm.surface_add_vertex(entry["base"] as Vector3)
		_imm.surface_set_color(col_tip)
		_imm.surface_add_vertex(entry["tip"] as Vector3)
	_imm.surface_end()
