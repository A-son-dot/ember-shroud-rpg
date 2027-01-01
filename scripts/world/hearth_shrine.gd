class_name HearthShrine
extends Node3D
## Enshrouded-style Hearth sanctuary: rest, refill flasks & oils, save game, build radius, and rising embers.

@export var build_radius: float = 14.0
@export var interact_radius: float = 3.4

var comfort_level: int = 1
var flame_mesh: MeshInstance3D = null
var flame_light: OmniLight3D = null
var interact_area: Area3D = null
var pulse_time: float = 0.0


func _ready() -> void:
	add_to_group("hearth")
	_build_visuals()
	_build_embers()
	_build_interact_area()
	recalculate_comfort()


func _build_visuals() -> void:
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.42, 0.4, 0.38)
	stone_mat.roughness = 0.9

	var base: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.4
	cyl.bottom_radius = 1.75
	cyl.height = 0.55
	base.mesh = cyl
	base.material_override = stone_mat
	base.position = Vector3(0.0, 0.275, 0.0)
	add_child(base)

	flame_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.58
	sph.height = 1.35
	flame_mesh.mesh = sph
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.62, 0.16)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.5, 0.12)
	fmat.emission_energy_multiplier = 2.6
	flame_mesh.material_override = fmat
	flame_mesh.position = Vector3(0.0, 1.1, 0.0)
	add_child(flame_mesh)

	flame_light = OmniLight3D.new()
	flame_light.light_color = Color(1.0, 0.72, 0.36)
	flame_light.light_energy = 2.4
	flame_light.omni_range = 16.0
	flame_light.position = Vector3(0.0, 2.0, 0.0)
	add_child(flame_light)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = build_radius - 0.12
	tor.outer_radius = build_radius + 0.08
	ring.mesh = tor
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.78, 0.32, 0.28)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.72, 0.25)
	rmat.emission_energy_multiplier = 0.6
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	ring.position = Vector3(0.0, 0.06, 0.0)
	add_child(ring)


func _build_embers() -> void:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = Vector3(0.0, 1.2, 0.0)
	p.amount = 18
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.65
	p.direction = Vector3.UP
	p.spread = 22.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0.0, 0.35, 0.0)
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.68, 0.22)
	bm.material = mat
	p.mesh = bm
	add_child(p)


func _build_interact_area() -> void:
	interact_area = Area3D.new()
	interact_area.monitoring = true
	interact_area.monitorable = false
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = interact_radius
	col.shape = sph
	interact_area.add_child(col)
	interact_area.body_entered.connect(_on_body_entered)
	interact_area.body_exited.connect(_on_body_exited)
	add_child(interact_area)


func _process(delta: float) -> void:
	pulse_time += delta
	if flame_mesh != null:
		var s: float = 0.94 + sin(pulse_time * 5.2) * 0.08
		flame_mesh.scale = Vector3(s, 0.96 + cos(pulse_time * 4.1) * 0.1, s)
	if flame_light != null:
		flame_light.light_energy = 2.2 + sin(pulse_time * 6.5) * 0.35


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		if body.has_method("register_interactable"):
			body.call("register_interactable", self)
		if body.has_method("set_hearth_ref"):
			body.call("set_hearth_ref", self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("unregister_interactable"):
		body.call("unregister_interactable", self)


func recalculate_comfort() -> void:
	var score: int = 1
	for node in get_tree().get_nodes_in_group("build_pieces"):
		if node is Node3D:
			var d: float = global_position.distance_to((node as Node3D).global_position)
			if d <= build_radius:
				var bonus: int = 1
				if "comfort_value" in node:
					bonus = int(node.get("comfort_value"))
				score += bonus
	var rescued: Array = SaveManager.world_data.get("rescued_npcs", []) as Array
	score += rescued.size() * 2
	comfort_level = mini(7, score)
	GameEvents.comfort_changed.emit(comfort_level, 0.0)


func get_prompt() -> String:
	return "Rest at Hearth (Comfort Lv.%d) · Refill & Save" % comfort_level


func interact(player: Node3D) -> void:
	recalculate_comfort()
	if player.has_method("rest_at_hearth"):
		player.call("rest_at_hearth", comfort_level)
