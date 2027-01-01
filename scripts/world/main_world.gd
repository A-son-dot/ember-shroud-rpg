class_name MainWorld
extends Node3D
## Constructs the stylized three-tier vertical-slice arena (Sanctuary Ridge,
## Ruin Overlook, Shroud Basin), sets up compatibility-safe twilight lighting,
## restores saved building pieces, and connects the Hearth, Shroud, and Boss.

const BUILD_PIECE_SCENE: PackedScene = preload("res://scenes/world/build_piece.tscn")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $Player
@onready var hearth: HearthShrine = $HearthShrine
@onready var shroud_zone: ShroudZone = $ShroudZone
@onready var sentinel: ShroudSentinel = $ShroudSentinel


func _ready() -> void:
	_setup_environment()
	_build_terrain()
	_build_scenery()
	_connect_world_refs()
	_restore_saved_buildings()
	GameEvents.toast_message.emit("Welcome! Explore pedestals, build at Hearth, or glide into the Shroud.", Color(1.0, 0.82, 0.42))


func _setup_environment() -> void:
	if world_env == null:
		return
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.28, 0.46)
	sky_mat.sky_horizon_color = Color(0.84, 0.62, 0.44)
	sky_mat.ground_bottom_color = Color(0.18, 0.16, 0.2)
	sky_mat.ground_horizon_color = Color(0.45, 0.36, 0.32)
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	# Compatibility-safe distance fog (never use volumetric_fog_enabled on Android)
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.66, 0.56)
	env.fog_density = 0.0045

	world_env.environment = env


func _build_terrain() -> void:
	var grass_mat: StandardMaterial3D = _make_mat(Color(0.28, 0.42, 0.24), 0.92)
	var rock_mat: StandardMaterial3D = _make_mat(Color(0.36, 0.35, 0.33), 0.95)
	var ruin_mat: StandardMaterial3D = _make_mat(Color(0.48, 0.45, 0.4), 0.88)
	var basin_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.25, 0.27), 0.94)
	var wood_mat: StandardMaterial3D = _make_mat(Color(0.44, 0.31, 0.2), 0.9)

	# 1. Sanctuary Ridge (top y = 6.0, z: 11..33, x: -17..17)
	_add_block(Vector3(0.0, 3.0, 22.0), Vector3(34.0, 6.0, 22.0), grass_mat)
	# Stone courtyard border around Hearth
	_add_block(Vector3(0.0, 6.03, 22.0), Vector3(12.0, 0.08, 12.0), ruin_mat)

	# 2. Ruin Overlook (top y = 3.0, z: -6..8, x: -14..14)
	_add_block(Vector3(0.0, 1.5, 1.0), Vector3(28.0, 3.0, 14.0), ruin_mat)

	# 3. Shroud Basin (top y = 0.0, z: -64..20, x: -42..42)
	_add_block(Vector3(0.0, -1.0, -22.0), Vector3(84.0, 2.0, 84.0), basin_mat)

	# West ramp connecting Sanctuary Ridge (y=6, z=11) down to Ruin Overlook (y=3, z=5)
	_add_ramp(Vector3(-11.0, 6.0, 11.2), Vector3(-11.0, 3.0, 4.2), 3.6, wood_mat)

	# East ramp connecting Ruin Overlook (y=3, z=-6) down to Shroud Basin (y=0, z=-13)
	_add_ramp(Vector3(9.5, 3.0, -5.8), Vector3(9.5, 0.0, -12.8), 3.6, rock_mat)

	# Outer valley boundary cliffs so players stay inside the vertical slice
	_add_block(Vector3(0.0, 5.0, -56.0), Vector3(84.0, 12.0, 6.0), rock_mat)
	_add_block(Vector3(-39.0, 5.0, -22.0), Vector3(6.0, 12.0, 84.0), rock_mat)
	_add_block(Vector3(39.0, 5.0, -22.0), Vector3(6.0, 12.0, 84.0), rock_mat)
	_add_block(Vector3(0.0, 7.5, 34.5), Vector3(38.0, 6.0, 3.0), rock_mat)


func _build_scenery() -> void:
	var pillar_mat: StandardMaterial3D = _make_mat(Color(0.42, 0.39, 0.36), 0.9)
	var trunk_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.22, 0.14), 0.95)
	var leaf_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.36, 0.22), 0.88)
	var crystal_mat: StandardMaterial3D = StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.68, 0.3, 0.96)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.6, 0.22, 0.95)
	crystal_mat.emission_energy_multiplier = 1.4

	# Stylized Warcraft/LOTR pine trees along Sanctuary Ridge edges
	var tree_positions: Array[Vector3] = [
		Vector3(-14.0, 6.0, 29.0),
		Vector3(-13.5, 6.0, 21.0),
		Vector3(13.5, 6.0, 29.0),
		Vector3(14.0, 6.0, 22.0),
		Vector3(12.5, 6.0, 15.0),
		Vector3(-10.0, 6.0, 30.5),
		Vector3(10.0, 6.0, 30.5)
	]
	for tpos in tree_positions:
		_add_pine_tree(tpos, trunk_mat, leaf_mat)

	# Ruin pillars framing the boss arena
	var pillar_positions: Array[Vector3] = [
		Vector3(-12.0, 0.0, -16.0),
		Vector3(12.0, 0.0, -16.0),
		Vector3(-14.0, 0.0, -32.0),
		Vector3(14.0, 0.0, -32.0),
		Vector3(-10.0, 3.0, -3.5),
		Vector3(4.5, 3.0, -3.5)
	]
	for ppos in pillar_positions:
		var h: float = randf_range(4.2, 6.8)
		_add_block(ppos + Vector3(0.0, h * 0.5, 0.0), Vector3(1.6, h, 1.6), pillar_mat)

	# Subtle corrupted Shroud crystals around the basin
	var shard_positions: Array[Vector3] = [
		Vector3(-18.0, 0.0, -24.0),
		Vector3(18.0, 0.0, -24.0),
		Vector3(0.0, 0.0, -40.0)
	]
	for spos in shard_positions:
		_add_block(spos + Vector3(0.0, 1.8, 0.0), Vector3(0.9, 3.6, 0.9), crystal_mat)


func _add_block(center: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	body.global_position = center


func _add_ramp(top_pt: Vector3, bot_pt: Vector3, width: float, mat: StandardMaterial3D) -> void:
	var diff: Vector3 = bot_pt - top_pt
	var length: float = diff.length()
	if length < 0.1:
		return
	var mid: Vector3 = (top_pt + bot_pt) * 0.5 - Vector3(0.0, 0.2, 0.0)
	var body: StaticBody3D = StaticBody3D.new()
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, 0.4, length + 0.6)
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	body.global_position = mid
	if diff.length_squared() > 0.001:
		body.look_at(bot_pt - Vector3(0.0, 0.2, 0.0), Vector3.UP)


func _add_pine_tree(base_pos: Vector3, trunk_mat: StandardMaterial3D, leaf_mat: StandardMaterial3D) -> void:
	var root: Node3D = Node3D.new()
	var trunk: MeshInstance3D = MeshInstance3D.new()
	var tcyl: CylinderMesh = CylinderMesh.new()
	tcyl.top_radius = 0.25
	tcyl.bottom_radius = 0.35
	tcyl.height = 2.6
	trunk.mesh = tcyl
	trunk.material_override = trunk_mat
	trunk.position = Vector3(0.0, 1.3, 0.0)
	root.add_child(trunk)

	for i in range(3):
		var cone: MeshInstance3D = MeshInstance3D.new()
		var ccyl: CylinderMesh = CylinderMesh.new()
		ccyl.top_radius = 0.05
		ccyl.bottom_radius = 1.9 - float(i) * 0.42
		ccyl.height = 2.4
		cone.mesh = ccyl
		cone.material_override = leaf_mat
		cone.position = Vector3(0.0, 2.8 + float(i) * 1.45, 0.0)
		root.add_child(cone)

	add_child(root)
	root.global_position = base_pos


func _make_mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


func _connect_world_refs() -> void:
	if player != null and hearth != null:
		player.set_hearth_ref(hearth)
		player.respawn_position = Vector3(0.0, 6.4, 27.0)
	if sentinel != null and shroud_zone != null and shroud_zone.is_cleared:
		sentinel.queue_free()


func _restore_saved_buildings() -> void:
	var pieces: Array = SaveManager.world_data.get("placed_pieces", []) as Array
	for item in pieces:
		if not (item is Dictionary):
			continue
		var d: Dictionary = item as Dictionary
		var ptype: String = str(d.get("type", "floor"))
		var pos_arr: Array = d.get("pos", [0.0, 6.0, 22.0]) as Array
		if pos_arr.size() < 3:
			continue
		var pos: Vector3 = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		var rot_y: float = float(d.get("rot_y", 0.0))
		var piece: Node3D = BUILD_PIECE_SCENE.instantiate() as Node3D
		piece.set("piece_type", ptype)
		add_child(piece)
		piece.global_position = pos
		piece.rotation = Vector3(0.0, rot_y, 0.0)
	if hearth != null:
		hearth.recalculate_comfort()
