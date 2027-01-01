class_name GatherNode
extends StaticBody3D
## Harvestable resource node (timber, stone, emberbloom, frostmoss).
## Can be gathered with USE/Interact OR by swinging a weapon at it.

@export var node_type: String = "timber"
@export var respawn_time: float = 45.0
@export var yield_amount: int = 2

var is_available: bool = true
var respawn_timer: float = 0.0
var visual_node: Node3D = null
var collider: CollisionShape3D = null
var interact_area: Area3D = null


func _ready() -> void:
	add_to_group("gatherables")
	_build_visuals()
	_build_interact_area()


func _material_key() -> String:
	if node_type == "timber":
		return "wood"
	return node_type


func _display_name() -> String:
	if node_type == "timber":
		return "Timber (Wood)"
	if node_type == "emberbloom":
		return "Emberbloom"
	if node_type == "frostmoss":
		return "Frostmoss"
	return "Stone Vein"


func _accent_color() -> Color:
	if node_type == "timber":
		return Color(0.58, 0.38, 0.2)
	if node_type == "emberbloom":
		return Color(1.0, 0.45, 0.14)
	if node_type == "frostmoss":
		return Color(0.32, 0.82, 1.0)
	return Color(0.62, 0.62, 0.66)


func _build_visuals() -> void:
	visual_node = Node3D.new()
	add_child(visual_node)

	collider = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(1.1, 1.0, 1.1)
	collider.shape = cbox
	collider.position = Vector3(0.0, 0.5, 0.0)
	add_child(collider)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = _accent_color()
	mat.roughness = 0.78

	if node_type == "timber":
		for i in range(2):
			var log_m: MeshInstance3D = MeshInstance3D.new()
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.22
			cyl.bottom_radius = 0.26
			cyl.height = 1.35
			log_m.mesh = cyl
			log_m.material_override = mat
			log_m.position = Vector3(float(i) * 0.32 - 0.16, 0.24, 0.0)
			log_m.rotation_degrees = Vector3(0.0, 18.0 * float(i), 90.0)
			visual_node.add_child(log_m)
	elif node_type == "emberbloom" or node_type == "frostmoss":
		mat.emission_enabled = true
		mat.emission = _accent_color()
		mat.emission_energy_multiplier = 1.6
		for offset in [Vector3(0.0, 0.35, 0.0), Vector3(-0.28, 0.24, 0.22), Vector3(0.28, 0.26, -0.2)]:
			var bulb: MeshInstance3D = MeshInstance3D.new()
			var sph: SphereMesh = SphereMesh.new()
			sph.radius = 0.22
			sph.height = 0.44
			bulb.mesh = sph
			bulb.material_override = mat
			bulb.position = offset
			visual_node.add_child(bulb)
	else:
		var rock: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(1.1, 0.85, 0.95)
		rock.mesh = box
		rock.material_override = mat
		rock.position = Vector3(0.0, 0.42, 0.0)
		rock.rotation_degrees = Vector3(8.0, 22.0, -6.0)
		visual_node.add_child(rock)


func _build_interact_area() -> void:
	interact_area = Area3D.new()
	interact_area.monitoring = true
	interact_area.monitorable = false
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 2.6
	cshape.shape = sph
	interact_area.add_child(cshape)
	interact_area.body_entered.connect(_on_body_entered)
	interact_area.body_exited.connect(_on_body_exited)
	add_child(interact_area)


func _on_body_entered(body: Node3D) -> void:
	if is_available and body.is_in_group("player") and body.has_method("register_interactable"):
		body.call("register_interactable", self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("unregister_interactable"):
		body.call("unregister_interactable", self)


func _process(delta: float) -> void:
	if not is_available:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			is_available = true
			if visual_node != null:
				visual_node.visible = true
			if collider != null:
				collider.disabled = false


func get_prompt() -> String:
	if not is_available:
		return ""
	return "Gather %s (+%d)" % [_display_name(), yield_amount]


func interact(player: Node3D) -> void:
	harvest(player)


func harvest(player: Node3D) -> void:
	if not is_available:
		return
	is_available = false
	respawn_timer = respawn_time
	if visual_node != null:
		visual_node.visible = false
	if collider != null:
		collider.disabled = true
	if player != null and player.has_method("unregister_interactable"):
		player.call("unregister_interactable", self)

	var mat_key: String = _material_key()
	SaveManager.add_material(mat_key, yield_amount)
	SoundManager.play("gather_hit")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.5, 0.0), _accent_color(), 12, 4.8)
	VfxManager.spawn_damage_number(
		global_position + Vector3(0.0, 1.1, 0.0),
		"+%d %s" % [yield_amount, mat_key.capitalize()],
		_accent_color().lightened(0.25),
		38
	)
