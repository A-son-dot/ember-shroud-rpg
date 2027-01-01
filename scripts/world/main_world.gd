class_name MainWorld
extends Node3D
## Stylized three-tier vertical-slice arena (Sanctuary Ridge, Ruin Overlook, Shroud Basin)
## with MultiMesh grass tufts, stone stepping path, cliff archway, Shadow Anchor Obelisk,
## ambient Shroud motes, compatibility-safe twilight lighting, and save restoration.

const BUILD_PIECE_SCENE: PackedScene = preload("res://scenes/world/build_piece.tscn")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $Player
@onready var hearth: HearthShrine = $HearthShrine
@onready var shroud_zone: ShroudZone = $ShroudZone
@onready var sentinel: ShroudSentinel = $ShroudSentinel

var obelisk_mat: StandardMaterial3D = null


func _ready() -> void:
	_setup_environment()
	_build_terrain()
	_build_scenery()
	_build_grass_tufts()
	_build_cliff_archway()
	_build_shadow_obelisk()
	_build_shroud_motes()
	_connect_world_refs()
	_restore_saved_buildings()
	GameEvents.shroud_cleared.connect(_on_shroud_cleared)
	if shroud_zone != null and shroud_zone.is_cleared:
		_on_shroud_cleared(shroud_zone.zone_id)
	GameEvents.toast_message.emit("Explore shrines, gather mats, build stations, or glide into the Shroud!", Color(1.0, 0.82, 0.42))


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

	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.66, 0.56)
	env.fog_density = 0.0045

	world_env.environment = env


func _build_terrain() -> void:
	var grass_mat: StandardMaterial3D = TextureFactory.get_material("grass")
	var rock_mat: StandardMaterial3D = TextureFactory.get_material("shroud_basalt")
	var ruin_mat: StandardMaterial3D = TextureFactory.get_material("stone_ruin")
	var cobble_mat: StandardMaterial3D = TextureFactory.get_material("cobble")
	var basin_mat: StandardMaterial3D = TextureFactory.get_material("shroud_basalt")
	var wood_mat: StandardMaterial3D = TextureFactory.get_material("wood")

	# 1. Sanctuary Ridge (top y = 6.0)
	_add_block(Vector3(0.0, 3.0, 22.0), Vector3(34.0, 6.0, 22.0), grass_mat)
	_add_block(Vector3(0.0, 6.03, 22.0), Vector3(12.0, 0.08, 12.0), cobble_mat)

	# Stone stepping path leading from Hearth toward cliff archway
	for i in range(4):
		_add_block(Vector3(0.0, 6.04, 15.2 - float(i) * 1.3), Vector3(2.4, 0.09, 0.85), cobble_mat)

	# 2. Ruin Overlook (top y = 3.0)
	_add_block(Vector3(0.0, 1.5, 1.0), Vector3(28.0, 3.0, 14.0), ruin_mat)

	# 3. Shroud Basin (top y = 0.0)
	_add_block(Vector3(0.0, -1.0, -22.0), Vector3(84.0, 2.0, 84.0), basin_mat)

	# Ramps between tiers
	_add_ramp(Vector3(-11.0, 6.0, 11.2), Vector3(-11.0, 3.0, 4.2), 3.6, wood_mat)
	_add_ramp(Vector3(9.5, 3.0, -5.8), Vector3(9.5, 0.0, -12.8), 3.6, ruin_mat)

	# Outer valley boundary cliffs
	_add_block(Vector3(0.0, 5.0, -56.0), Vector3(84.0, 12.0, 6.0), rock_mat)
	_add_block(Vector3(-39.0, 5.0, -22.0), Vector3(6.0, 12.0, 84.0), rock_mat)
	_add_block(Vector3(39.0, 5.0, -22.0), Vector3(6.0, 12.0, 84.0), rock_mat)
	_add_block(Vector3(0.0, 7.5, 34.5), Vector3(38.0, 6.0, 3.0), rock_mat)


func _build_scenery() -> void:
	var pillar_mat: StandardMaterial3D = TextureFactory.get_material("stone_ruin")
	var trunk_mat: StandardMaterial3D = TextureFactory.get_material("wood")
	var leaf_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.36, 0.22), 0.88)
	var crystal_mat: StandardMaterial3D = StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.68, 0.3, 0.96)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.6, 0.22, 0.95)
	crystal_mat.emission_energy_multiplier = 1.4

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

	# Hearth courtyard stone floor slabs, warm flanking torches, and reliquary chest
	for fx in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		for fz in [18.0, 20.0, 22.0, 24.0, 26.0]:
			ModelLoader.try_attach_prop(self, "res://assets/models/props/floor_tile.glb", Vector3(0.5, 0.2, 0.5), Vector3(fx, 6.05, fz))
	for side in [-1.0, 1.0]:
		_add_torch_prop(Vector3(side * 4.8, 6.08, 17.6), Color(1.0, 0.72, 0.34), 1.6)
		_add_torch_prop(Vector3(side * 4.8, 6.08, 25.8), Color(1.0, 0.72, 0.34), 1.5)
	ModelLoader.try_attach_prop(self, "res://assets/models/props/chest_gold.glb", Vector3(0.85, 0.85, 0.85), Vector3(4.2, 6.08, 22.2), Vector3(0.0, -90.0, 0.0))

	# Basin & overlook decorated KayKit ruin pillars + rubble + faction banners
	var pillar_positions: Array[Vector3] = [
		Vector3(-12.0, 0.0, -16.0),
		Vector3(12.0, 0.0, -16.0),
		Vector3(-14.0, 0.0, -32.0),
		Vector3(14.0, 0.0, -32.0),
		Vector3(-10.0, 3.0, -3.5),
		Vector3(4.5, 3.0, -3.5)
	]
	for ppos in pillar_positions:
		var prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/pillar_decorated.glb", Vector3(0.95, 1.25, 0.95), ppos)
		if prop == null:
			var h: float = randf_range(4.2, 6.8)
			_add_block(ppos + Vector3(0.0, h * 0.5, 0.0), Vector3(1.6, h, 1.6), pillar_mat)
		else:
			_add_invisible_collider(ppos + Vector3(0.0, 2.5, 0.0), Vector3(1.4, 5.0, 1.4))

	var rubble_positions: Array[Vector3] = [
		Vector3(-8.5, 0.0, -19.5),
		Vector3(9.2, 0.0, -21.0),
		Vector3(-6.2, 0.0, -30.5),
		Vector3(7.4, 0.0, -29.0),
		Vector3(-5.8, 3.0, -1.5)
	]
	for rpos in rubble_positions:
		ModelLoader.try_attach_prop(self, "res://assets/models/props/rubble.glb", Vector3(1.0, 1.0, 1.0), rpos, Vector3(0.0, randf_range(0.0, 360.0), 0.0))

	ModelLoader.try_attach_prop(self, "res://assets/models/props/banner_red.glb", Vector3(1.2, 1.2, 1.2), Vector3(-11.2, 1.4, -15.2), Vector3(0.0, 20.0, 0.0))
	ModelLoader.try_attach_prop(self, "res://assets/models/props/banner_red.glb", Vector3(1.2, 1.2, 1.2), Vector3(11.2, 1.4, -15.2), Vector3(0.0, -20.0, 0.0))

	var shard_positions: Array[Vector3] = [
		Vector3(-18.0, 0.0, -24.0),
		Vector3(18.0, 0.0, -24.0),
		Vector3(0.0, 0.0, -40.0)
	]
	for spos in shard_positions:
		_add_block(spos + Vector3(0.0, 1.8, 0.0), Vector3(0.9, 3.6, 0.9), crystal_mat)


func _build_grass_tufts() -> void:
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 160
	var blade: BoxMesh = BoxMesh.new()
	blade.size = Vector3(0.14, 0.48, 0.14)
	var gmat: StandardMaterial3D = _make_mat(Color(0.34, 0.52, 0.24), 0.95)
	blade.material = gmat
	mm.mesh = blade

	var placed: int = 0
	var attempts: int = 0
	while placed < 160 and attempts < 600:
		attempts += 1
		var x: float = randf_range(-15.5, 15.5)
		var z: float = randf_range(12.2, 31.5)
		# Keep Hearth stone courtyard clear
		if absf(x) < 6.4 and z > 15.8 and z < 28.2:
			continue
		if absf(x) < 1.8 and z <= 16.0:
			continue
		var t: Transform3D = Transform3D(Basis.from_euler(Vector3(0.0, randf_range(0.0, TAU), randf_range(-0.12, 0.12))), Vector3(x, 6.22, z))
		var s: float = randf_range(0.75, 1.35)
		t = t.scaled_local(Vector3(s, s, s))
		mm.set_instance_transform(placed, t)
		placed += 1
	mm.visible_instance_count = placed
	mmi.multimesh = mm
	add_child(mmi)


func _build_cliff_archway() -> void:
	var arch_prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/wall_arched.glb", Vector3(1.5, 1.35, 1.1), Vector3(0.0, 6.0, 11.4))
	if arch_prop == null:
		var stone_mat: StandardMaterial3D = TextureFactory.get_material("stone_ruin")
		for side in [-1.0, 1.0]:
			_add_block(Vector3(side * 2.8, 8.2, 11.4), Vector3(1.1, 4.4, 1.1), stone_mat)
		_add_block(Vector3(0.0, 10.6, 11.4), Vector3(7.0, 0.9, 1.3), stone_mat)
	else:
		# Keep flanking collision pillars so the archway feels solid
		for side in [-1.0, 1.0]:
			_add_invisible_collider(Vector3(side * 2.8, 8.2, 11.4), Vector3(1.1, 4.4, 1.1))

	for side in [-1.0, 1.0]:
		_add_torch_prop(Vector3(side * 3.1, 6.05, 12.15), Color(1.0, 0.68, 0.24), 1.9)
		ModelLoader.try_attach_prop(self, "res://assets/models/props/banner_blue.glb", Vector3(1.1, 1.1, 1.1), Vector3(side * 3.6, 7.6, 12.05))


func _build_shadow_obelisk() -> void:
	obelisk_mat = StandardMaterial3D.new()
	obelisk_mat.albedo_color = Color(0.28, 0.14, 0.38)
	obelisk_mat.emission_enabled = true
	obelisk_mat.emission = Color(0.62, 0.22, 0.95)
	obelisk_mat.emission_energy_multiplier = 2.0

	var ob: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.15
	cyl.bottom_radius = 1.25
	cyl.height = 8.5
	ob.mesh = cyl
	ob.material_override = obelisk_mat
	ob.position = Vector3(0.0, 4.25, -38.0)
	add_child(ob)


func _on_shroud_cleared(_zone_id: String) -> void:
	if obelisk_mat != null:
		obelisk_mat.albedo_color = Color(0.95, 0.78, 0.32)
		obelisk_mat.emission = Color(1.0, 0.82, 0.35)
		obelisk_mat.emission_energy_multiplier = 2.4


func _build_shroud_motes() -> void:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = Vector3(0.0, 2.2, -24.0)
	p.amount = 36
	p.lifetime = 5.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(20.0, 2.0, 20.0)
	p.direction = Vector3.UP
	p.spread = 45.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.65
	p.gravity = Vector3(0.0, 0.08, 0.0)
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.14)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.76, 0.42, 1.0, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = mat
	p.mesh = bm
	add_child(p)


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


func _add_invisible_collider(center: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	body.global_position = center


func _add_torch_prop(base_pos: Vector3, light_color: Color, energy: float = 1.6) -> void:
	var prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/torch_lit.glb", Vector3(1.0, 1.0, 1.0), base_pos)
	if prop == null:
		var flame_mat: StandardMaterial3D = StandardMaterial3D.new()
		flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame_mat.albedo_color = light_color
		var fire: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.24
		sph.height = 0.44
		fire.mesh = sph
		fire.material_override = flame_mat
		fire.position = base_pos + Vector3(0.0, 1.2, 0.0)
		add_child(fire)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = light_color
	light.light_energy = energy
	light.omni_range = 9.0
	light.position = base_pos + Vector3(0.0, 1.45, 0.0)
	add_child(light)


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
