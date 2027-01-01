class_name BuildPiece
extends StaticBody3D
## Modular snap-building piece (floor, wall, brazier) contributing to Hearth Comfort.

@export var piece_type: String = "floor"

var comfort_value: int = 1


func _ready() -> void:
	add_to_group("build_pieces")
	_build_piece_geometry()


func _build_piece_geometry() -> void:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()

	if piece_type == "wall":
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(2.0, 2.4, 0.28)
		mesh_inst.mesh = box
		shape.size = box.size
		mat.albedo_color = Color(0.46, 0.34, 0.22)
		mat.roughness = 0.85
		comfort_value = 1
	elif piece_type == "brazier":
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.7, 1.3, 0.7)
		mesh_inst.mesh = box
		shape.size = box.size
		mat.albedo_color = Color(0.28, 0.26, 0.24)
		mat.roughness = 0.65
		mat.metallic = 0.35
		comfort_value = 2

		# Flame top + lightweight omni light
		var flame: MeshInstance3D = MeshInstance3D.new()
		var fsph: SphereMesh = SphereMesh.new()
		fsph.radius = 0.32
		fsph.height = 0.56
		flame.mesh = fsph
		var fmat: StandardMaterial3D = StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.55, 0.14)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.45, 0.1)
		fmat.emission_energy_multiplier = 2.6
		flame.material_override = fmat
		flame.position = Vector3(0.0, 0.85, 0.0)
		add_child(flame)

		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.68, 0.32)
		light.light_energy = 1.6
		light.omni_range = 8.0
		light.position = Vector3(0.0, 1.1, 0.0)
		add_child(light)
	else:
		# floor
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(2.0, 0.25, 2.0)
		mesh_inst.mesh = box
		shape.size = box.size
		mat.albedo_color = Color(0.5, 0.37, 0.24)
		mat.roughness = 0.88
		comfort_value = 1

	mesh_inst.material_override = mat
	col.shape = shape
	add_child(mesh_inst)
	add_child(col)
