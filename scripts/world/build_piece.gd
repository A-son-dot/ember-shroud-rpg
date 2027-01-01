class_name BuildPiece
extends StaticBody3D
## Modular snap-building piece (floor, wall, roof, brazier, alchemy_table, forge_anvil)
## contributing to Hearth Comfort and unlocking crafting stations.

@export var piece_type: String = "floor"

var comfort_value: int = 1


func _ready() -> void:
	add_to_group("build_pieces")
	_build_piece_geometry()


func _build_piece_geometry() -> void:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	var mat: StandardMaterial3D = TextureFactory.get_material("wood")
	var used_prop: bool = false

	if piece_type == "wall":
		shape.size = Vector3(2.0, 2.4, 0.28)
		var prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/wall.glb", Vector3(0.5, 0.6, 0.5), Vector3(0.0, -1.2, 0.0))
		if prop != null:
			used_prop = true
		else:
			var box: BoxMesh = BoxMesh.new()
			box.size = shape.size
			mesh_inst.mesh = box
		comfort_value = 1
	elif piece_type == "roof":
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(2.2, 0.25, 2.2)
		mesh_inst.mesh = box
		shape.size = box.size
		comfort_value = 2
	elif piece_type == "brazier":
		shape.size = Vector3(0.7, 1.3, 0.7)
		var prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/torch_lit.glb", Vector3(1.1, 1.1, 1.1), Vector3(0.0, -0.65, 0.0))
		if prop != null:
			used_prop = true
		else:
			var box: BoxMesh = BoxMesh.new()
			box.size = shape.size
			mesh_inst.mesh = box
			mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.28, 0.26, 0.24)
			mat.roughness = 0.65
			mat.metallic = 0.35
		comfort_value = 2

		var flame: MeshInstance3D = MeshInstance3D.new()
		var fsph: SphereMesh = SphereMesh.new()
		fsph.radius = 0.26
		fsph.height = 0.48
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
		light.light_energy = 1.8
		light.omni_range = 8.5
		light.position = Vector3(0.0, 1.1, 0.0)
		add_child(light)
	elif piece_type == "alchemy_table":
		shape.size = Vector3(1.6, 1.1, 0.9)
		var prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/table_alchemy.glb", Vector3(0.85, 0.85, 0.85), Vector3(0.0, -0.55, 0.0))
		if prop != null:
			used_prop = true
		else:
			var box: BoxMesh = BoxMesh.new()
			box.size = shape.size
			mesh_inst.mesh = box
			for pair in [[Vector3(-0.35, 0.72, 0.0), Color(0.3, 0.9, 0.5)], [Vector3(0.32, 0.72, 0.0), Color(1.0, 0.48, 0.16)]]:
				var v: MeshInstance3D = MeshInstance3D.new()
				var vsph: SphereMesh = SphereMesh.new()
				vsph.radius = 0.16
				vsph.height = 0.34
				v.mesh = vsph
				var vmat: StandardMaterial3D = StandardMaterial3D.new()
				vmat.albedo_color = pair[1] as Color
				vmat.emission_enabled = true
				vmat.emission = pair[1] as Color
				vmat.emission_energy_multiplier = 1.8
				v.material_override = vmat
				v.position = pair[0] as Vector3
				add_child(v)
		comfort_value = 2
		_add_station_interact_area()
	elif piece_type == "forge_anvil":
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(1.2, 1.05, 0.9)
		mesh_inst.mesh = box
		shape.size = box.size
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.24, 0.24, 0.28)
		mat.roughness = 0.42
		mat.metallic = 0.82
		comfort_value = 2

		var ember: MeshInstance3D = MeshInstance3D.new()
		var ebox: BoxMesh = BoxMesh.new()
		ebox.size = Vector3(0.7, 0.18, 0.35)
		ember.mesh = ebox
		var emat: StandardMaterial3D = StandardMaterial3D.new()
		emat.albedo_color = Color(1.0, 0.52, 0.14)
		emat.emission_enabled = true
		emat.emission = Color(1.0, 0.4, 0.08)
		emat.emission_energy_multiplier = 2.2
		ember.material_override = emat
		ember.position = Vector3(0.0, 0.62, 0.0)
		add_child(ember)
		_add_station_interact_area()
	else:
		shape.size = Vector3(2.0, 0.25, 2.0)
		var prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/floor_tile.glb", Vector3(0.5, 0.5, 0.5), Vector3(0.0, -0.1, 0.0))
		if prop != null:
			used_prop = true
		else:
			var box: BoxMesh = BoxMesh.new()
			box.size = shape.size
			mesh_inst.mesh = box
		comfort_value = 1

	col.shape = shape
	add_child(col)
	if not used_prop:
		mesh_inst.material_override = mat
		add_child(mesh_inst)


func _add_station_interact_area() -> void:
	var area: Area3D = Area3D.new()
	area.monitoring = true
	area.monitorable = false
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 2.8
	cshape.shape = sph
	area.add_child(cshape)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("register_interactable"):
		body.call("register_interactable", self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("unregister_interactable"):
		body.call("unregister_interactable", self)


func get_prompt() -> String:
	if piece_type == "alchemy_table":
		return "Brew Flask / Oil at Alchemy Table"
	if piece_type == "forge_anvil":
		return "Upgrade Weapon at Forge (2 Stone, 1 Essence)"
	return ""


func interact(player: Node3D) -> void:
	if piece_type == "alchemy_table" and player.has_method("brew_at_alchemy_table"):
		player.call("brew_at_alchemy_table")
	elif piece_type == "forge_anvil" and player.has_method("upgrade_at_forge"):
		player.call("upgrade_at_forge")
