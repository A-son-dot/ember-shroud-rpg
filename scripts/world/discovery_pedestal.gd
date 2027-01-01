class_name DiscoveryPedestal
extends Node3D
## Glowing stone shrine holding a discoverable WeaponData or RuneData resource.

@export var weapon_resource: WeaponData
@export var rune_resource: RuneData
@export var interact_radius: float = 2.8

var crystal_mesh: MeshInstance3D = null
var spin_time: float = 0.0
var is_discovered: bool = false


func _ready() -> void:
	_build_visuals()
	_build_interact_area()


func _build_visuals() -> void:
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.46, 0.44, 0.4)
	stone_mat.roughness = 0.85

	var plinth: MeshInstance3D = MeshInstance3D.new()
	var pbox: BoxMesh = BoxMesh.new()
	pbox.size = Vector3(1.1, 1.05, 1.1)
	plinth.mesh = pbox
	plinth.material_override = stone_mat
	plinth.position = Vector3(0.0, 0.525, 0.0)
	add_child(plinth)

	var col: Color = Color(0.95, 0.8, 0.35)
	if weapon_resource != null:
		col = weapon_resource.blade_color.lightened(0.25)
	elif rune_resource != null:
		col = rune_resource.rune_color

	crystal_mesh = MeshInstance3D.new()
	if weapon_resource != null:
		var wbox: BoxMesh = BoxMesh.new()
		wbox.size = Vector3(weapon_resource.blade_width + 0.06, weapon_resource.blade_length * 0.72, 0.1)
		crystal_mesh.mesh = wbox
	else:
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.32
		sph.height = 0.72
		crystal_mesh.mesh = sph

	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = col
	gmat.emission_enabled = true
	gmat.emission = col
	gmat.emission_energy_multiplier = 2.1
	crystal_mesh.material_override = gmat
	crystal_mesh.position = Vector3(0.0, 1.75, 0.0)
	add_child(crystal_mesh)

	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.25
	light.omni_range = 6.5
	light.position = Vector3(0.0, 1.85, 0.0)
	add_child(light)


func _build_interact_area() -> void:
	var area: Area3D = Area3D.new()
	area.monitoring = true
	area.monitorable = false
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = interact_radius
	cshape.shape = sph
	area.add_child(cshape)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)


func _process(delta: float) -> void:
	spin_time += delta
	if crystal_mesh != null:
		crystal_mesh.rotation.y = spin_time * 1.6
		crystal_mesh.position.y = 1.75 + sin(spin_time * 2.8) * 0.14


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("register_interactable"):
		body.call("register_interactable", self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("unregister_interactable"):
		body.call("unregister_interactable", self)


func get_prompt() -> String:
	if weapon_resource != null:
		return "Claim Weapon: %s" % weapon_resource.display_name
	if rune_resource != null:
		return "Attune Rune: %s" % rune_resource.display_name
	return "Inspect Shrine"


func interact(player: Node3D) -> void:
	if weapon_resource != null and player.has_method("discover_weapon"):
		player.call("discover_weapon", weapon_resource)
		is_discovered = true
	elif rune_resource != null and player.has_method("discover_rune"):
		player.call("discover_rune", rune_resource)
		is_discovered = true
