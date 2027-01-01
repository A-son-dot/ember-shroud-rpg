class_name MainWorld
extends Node3D
## Sculpted 4-landmark valley (Sanctuary Ridge, Whispering Woods, Ruined Watchtower, Shroud Crypt)
## using TerrainBuilder + triplanar splat shader, bundled CC0 KayKit nature/ruin/shroud assets,
## rescuable CampNPCs, hidden LootChests, DestructibleProps, ambient motes, and save restoration.

const BUILD_PIECE_SCENE: PackedScene = preload("res://scenes/world/build_piece.tscn")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $Player
@onready var hearth: HearthShrine = $HearthShrine
@onready var shroud_zone: ShroudZone = $ShroudZone
@onready var sentinel: ShroudSentinel = $ShroudSentinel

var obelisk_mat: StandardMaterial3D = null
var terrain_mat: ShaderMaterial = null


func _ready() -> void:
	_setup_environment()
	terrain_mat = TerrainBuilder.build_terrain_body(self)
	_snap_scene_nodes_to_terrain()
	_build_landmarks_and_nature()
	_build_grass_tufts()
	_build_cliff_archway()
	_build_shadow_obelisk()
	_build_shroud_motes()
	_spawn_rpg_content()
	_connect_world_refs()
	_restore_saved_buildings()

	GameEvents.shroud_cleared.connect(_on_shroud_cleared)
	GameEvents.npc_rescued.connect(_on_npc_rescued)
	if shroud_zone != null and shroud_zone.is_cleared:
		_on_shroud_cleared(shroud_zone.zone_id)
	_update_objective_text()
	GameEvents.toast_message.emit("Explore the valley, rescue survivors, or glide into the Shroud!", Color(1.0, 0.84, 0.42))


func _setup_environment() -> void:
	if world_env == null:
		return
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.25, 0.46)
	sky_mat.sky_horizon_color = Color(0.9, 0.66, 0.44)
	sky_mat.ground_bottom_color = Color(0.16, 0.14, 0.19)
	sky_mat.ground_horizon_color = Color(0.46, 0.36, 0.31)
	sky_mat.sun_angle_max = 32.0
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.76
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.67, 0.56)
	env.fog_density = 0.0042

	world_env.environment = env


func _snap_scene_nodes_to_terrain() -> void:
	for ch in get_children():
		if not (ch is Node3D):
			continue
		if ch.name == "DirectionalLight3D" or ch.name == "ShroudZone" or ch.name == "SculptedValleyTerrain":
			continue
		var n: Node3D = ch as Node3D
		var gy: float = TerrainBuilder.get_height_at(n.position.x, n.position.z)
		if ch is CinderWraith:
			n.position.y = gy + 1.8
		elif ch is PlayerController or ch is ShroudSentinel or ch is ShroudStalker:
			n.position.y = gy + 0.25
		else:
			n.position.y = gy


func _place_ground_prop(
	path: String,
	x: float,
	z: float,
	scale_vec: Vector3 = Vector3.ONE,
	rot_y_deg: float = 0.0,
	y_offset: float = 0.0,
	collider_size: Vector3 = Vector3.ZERO
) -> Node3D:
	var y: float = TerrainBuilder.get_height_at(x, z) + y_offset
	var prop: Node3D = ModelLoader.try_attach_prop(self, path, scale_vec, Vector3(x, y, z), Vector3(0.0, rot_y_deg, 0.0))
	if prop != null and collider_size != Vector3.ZERO:
		_add_invisible_collider(Vector3(x, y + collider_size.y * 0.5, z), collider_size)
	return prop


func _build_landmarks_and_nature() -> void:
	# 1. Hearth Sanctuary Courtyard (stone slabs, warm torches, village well)
	for fx in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		for fz in [18.0, 20.0, 22.0, 24.0, 26.0]:
			_place_ground_prop("res://assets/models/props/floor_tile.glb", fx, fz, Vector3(0.5, 0.2, 0.5), 0.0, -0.02)
	for side in [-1.0, 1.0]:
		_add_torch_prop(Vector3(side * 4.9, TerrainBuilder.get_height_at(side * 4.9, 17.6), 17.6), Color(1.0, 0.72, 0.34), 1.8)
		_add_torch_prop(Vector3(side * 4.9, TerrainBuilder.get_height_at(side * 4.9, 25.8), 25.8), Color(1.0, 0.72, 0.34), 1.6)
	_place_ground_prop("res://assets/models/nature/building_well_blue.gltf", -6.6, 25.4, Vector3(1.5, 1.5, 1.5), 25.0, 0.0, Vector3(1.8, 2.2, 1.8))

	# 2. Ruined Watchtower landmark (East Ridge promontory at x=18, z=14)
	_place_ground_prop("res://assets/models/nature/building_tower_B_blue.gltf", 18.0, 14.0, Vector3(2.8, 2.8, 2.8), -35.0, 0.0, Vector3(3.4, 8.0, 3.4))
	_add_torch_prop(Vector3(15.2, TerrainBuilder.get_height_at(15.2, 15.2), 15.2), Color(1.0, 0.65, 0.24), 1.8)
	_place_ground_prop("res://assets/models/props/rubble.glb", 14.6, 12.2, Vector3(1.1, 1.1, 1.1), 40.0)

	# 3. Whispering Woods & Sanctuary Ridge (real KayKit autumn pines & forest trees)
	var ridge_trees: Array = [
		[-16.5, 29.0, 1.45, "pine_l"], [-14.0, 22.0, 1.25, "pine_m"], [-19.5, 20.5, 1.5, "hex_l"],
		[-18.0, 12.0, 1.35, "pine_l"], [-22.0, 16.5, 1.6, "hex_a"], [-12.0, 31.0, 1.4, "pine_l"],
		[12.0, 30.0, 1.35, "pine_l"], [15.5, 26.0, 1.45, "hex_l"], [22.0, 22.0, 1.55, "pine_l"],
		[23.5, 9.5, 1.3, "pine_m"], [13.5, 22.0, 1.2, "hex_b"], [-24.0, 25.0, 1.6, "pine_l"],
		[-8.5, 33.5, 1.5, "hex_a"], [8.5, 33.5, 1.5, "hex_b"], [-24.0, 7.0, 1.35, "pine_m"],
		[22.5, 2.0, 1.4, "pine_m"], [-17.0, 3.0, 1.25, "hex_a"]
	]
	for t in ridge_trees:
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		var ts: float = float(t[2])
		var kind: String = str(t[3])
		var path: String = "res://assets/models/shroud/tree_pine_orange_large.gltf"
		var sc: Vector3 = Vector3(ts * 1.45, ts * 1.45, ts * 1.45)
		if kind == "pine_m":
			path = "res://assets/models/shroud/tree_pine_orange_medium.gltf"
		elif kind == "hex_l":
			path = "res://assets/models/nature/trees_A_large.gltf"
			sc = Vector3(ts * 2.1, ts * 2.1, ts * 2.1)
		elif kind == "hex_a":
			path = "res://assets/models/nature/tree_single_A.gltf"
			sc = Vector3(ts * 2.4, ts * 2.4, ts * 2.4)
		elif kind == "hex_b":
			path = "res://assets/models/nature/tree_single_B.gltf"
			sc = Vector3(ts * 2.4, ts * 2.4, ts * 2.4)
		_place_ground_prop(path, tx, tz, sc, randf_range(0.0, 360.0), -0.1, Vector3(0.9, 4.0, 0.9))

	# Natural boulders framing paths and cliffs
	var rocks: Array = [
		[-15.5, 17.5, 1.9, "A"], [-14.0, 8.5, 2.1, "B"], [14.0, 8.0, 2.2, "C"],
		[16.0, -2.0, 2.0, "A"], [-16.0, -3.0, 2.4, "B"], [-22.0, -14.0, 2.8, "C"],
		[22.0, -14.0, 2.6, "A"], [-20.0, -35.0, 3.0, "B"], [20.0, -35.0, 2.9, "C"]
	]
	var rock_paths: Dictionary = {
		"A": "res://assets/models/nature/rock_single_A.gltf",
		"B": "res://assets/models/nature/rock_single_B.gltf",
		"C": "res://assets/models/nature/rock_single_C.gltf"
	}
	for r in rocks:
		var rpath: String = str(rock_paths.get(str(r[3]), "res://assets/models/nature/rock_single_A.gltf"))
		var rs: float = float(r[2])
		_place_ground_prop(rpath, float(r[0]), float(r[1]), Vector3(rs, rs, rs), randf_range(0.0, 360.0), -0.15)

	# 4. Basin Ruins, Sunken Crypt & Dead Shroud Forest
	var crypt_y: float = TerrainBuilder.get_height_at(0.0, -45.5)
	ModelLoader.try_attach_prop(self, "res://assets/models/shroud/crypt.gltf", Vector3(2.4, 2.4, 2.4), Vector3(0.0, crypt_y - 0.1, -45.5))
	_add_invisible_collider(Vector3(0.0, crypt_y + 3.0, -45.5), Vector3(6.5, 6.0, 5.0))
	ModelLoader.try_attach_prop(self, "res://assets/models/shroud/arch_gate.gltf", Vector3(1.65, 1.65, 1.65), Vector3(0.0, TerrainBuilder.get_height_at(0.0, -14.5), -14.5))

	var pillar_positions: Array = [
		[-12.0, -16.0], [12.0, -16.0], [-14.0, -32.0], [14.0, -32.0],
		[-10.0, -3.5], [4.5, -3.5]
	]
	for pp in pillar_positions:
		var px: float = float(pp[0])
		var pz: float = float(pp[1])
		_place_ground_prop("res://assets/models/props/pillar_decorated.glb", px, pz, Vector3(0.95, 1.25, 0.95), 0.0, -0.05, Vector3(1.4, 5.0, 1.4))

	for sp in [[-11.2, -15.2, 20.0], [11.2, -15.2, -20.0]]:
		_place_ground_prop("res://assets/models/props/banner_red.glb", float(sp[0]), float(sp[1]), Vector3(1.2, 1.2, 1.2), float(sp[2]), 1.4)

	for lp in [[-4.8, -14.8], [4.8, -14.8], [-7.5, -34.0], [7.5, -34.0]]:
		var lx: float = float(lp[0])
		var lz: float = float(lp[1])
		var ly: float = TerrainBuilder.get_height_at(lx, lz)
		_place_ground_prop("res://assets/models/shroud/lantern_standing.gltf", lx, lz, Vector3(1.3, 1.3, 1.3))
		var pl: OmniLight3D = OmniLight3D.new()
		pl.light_color = Color(0.76, 0.36, 1.0)
		pl.light_energy = 1.9
		pl.omni_range = 9.5
		pl.position = Vector3(lx, ly + 2.4, lz)
		add_child(pl)

	var dead_trees: Array = [
		[-17.5, -20.0, 1.6], [17.5, -20.0, 1.7], [-23.0, -28.0, 1.9], [23.0, -28.0, 1.8],
		[-15.5, -40.0, 1.7], [15.5, -40.0, 1.6], [-25.0, -18.0, 1.5], [25.0, -18.0, 1.65]
	]
	for dt in dead_trees:
		var ds: float = float(dt[2])
		var dpath: String = "res://assets/models/shroud/tree_dead_large.gltf" if ds > 1.7 else "res://assets/models/shroud/tree_dead_medium.gltf"
		_place_ground_prop(dpath, float(dt[0]), float(dt[1]), Vector3(ds * 1.4, ds * 1.4, ds * 1.4), randf_range(0.0, 360.0), -0.1)

	for gp in [[-6.5, -40.5, 12.0], [6.5, -40.5, -18.0], [-10.0, -37.0, 28.0], [10.0, -37.0, -24.0]]:
		_place_ground_prop("res://assets/models/shroud/gravestone.gltf", float(gp[0]), float(gp[1]), Vector3(1.25, 1.25, 1.25), float(gp[2]))

	for rp in [[-8.5, -19.5], [9.2, -21.0], [-6.2, -30.5], [7.4, -29.0], [-5.8, -1.5]]:
		_place_ground_prop("res://assets/models/props/rubble.glb", float(rp[0]), float(rp[1]), Vector3(1.0, 1.0, 1.0), randf_range(0.0, 360.0))

	# 5. Epic Distant Horizon Mountain Ring (LOTR / Warcraft vista)
	var mtn_count: int = 12
	for i in range(mtn_count):
		var ang: float = float(i) * TAU / float(mtn_count)
		var mx: float = cos(ang) * 62.0
		var mz: float = sin(ang) * 64.0 - 8.0
		var mpath: String = "res://assets/models/nature/mountain_A_grass.gltf" if (i % 2 == 0) else "res://assets/models/nature/mountain_B_grass.gltf"
		var ms: float = randf_range(12.0, 17.5)
		ModelLoader.try_attach_prop(self, mpath, Vector3(ms, ms * randf_range(0.95, 1.35), ms), Vector3(mx, 0.5, mz), Vector3(0.0, randf_range(0.0, 360.0), 0.0))


func _spawn_rpg_content() -> void:
	# 2 Rescuable Hearth NPCs (Enshrouded camp progression!)
	var bram: CampNPC = CampNPC.new()
	bram.npc_id = "blacksmith"
	bram.npc_name = "Bram the Forge-Smith"
	bram.model_path = "res://assets/models/npcs/blacksmith.glb"
	bram.home_position = Vector3(-4.4, 6.0, 21.6)
	bram.home_rotation_y = 0.65
	add_child(bram)
	if not bram.is_rescued:
		bram.global_position = Vector3(11.5, TerrainBuilder.get_height_at(11.5, 1.5), 1.5)

	var lyra: CampNPC = CampNPC.new()
	lyra.npc_id = "alchemist"
	lyra.npc_name = "Lyra the Herbalist"
	lyra.model_path = "res://assets/models/npcs/alchemist.glb"
	lyra.home_position = Vector3(4.4, 6.0, 21.6)
	lyra.home_rotation_y = -0.65
	add_child(lyra)
	if not lyra.is_rescued:
		lyra.global_position = Vector3(-16.5, TerrainBuilder.get_height_at(-16.5, 14.5), 14.5)

	# 3 Hidden Discovery Treasure Chests
	_spawn_chest("chest_watchtower", "Ember Crest Talisman", "ember_crest", {"stone": 4, "emberbloom": 2}, 16.0, 16.8, true)
	_spawn_chest("chest_woods", "Woods Stash (+Essence)", "", {"wood": 6, "frostmoss": 3, "shroud_essence": 1}, -20.5, 19.0, false)
	_spawn_chest("chest_crypt", "Warden Signet Talisman", "warden_signet", {"shroud_essence": 2, "stone": 4}, 0.0, -41.5, true)

	# 8 Smashable Barrels & Crates
	var prop_spots: Array = [
		[-3.2, 16.4, "barrel"], [3.4, 16.6, "crate"], [13.8, 14.6, "barrel"], [15.4, 11.4, "crate"],
		[-6.8, -0.8, "barrel"], [6.2, -1.2, "crate"], [-9.5, -18.0, "barrel"], [9.5, -18.5, "crate"]
	]
	for ps in prop_spots:
		var dp: DestructibleProp = DestructibleProp.new()
		dp.prop_kind = str(ps[2])
		add_child(dp)
		var px: float = float(ps[0])
		var pz: float = float(ps[1])
		dp.global_position = Vector3(px, TerrainBuilder.get_height_at(px, pz), pz)


func _spawn_chest(cid: String, label: String, talisman: String, mats: Dictionary, x: float, z: float, gold: bool) -> void:
	var c: LootChest = LootChest.new()
	c.chest_id = cid
	c.reward_label = label
	c.reward_talisman = talisman
	c.reward_materials = mats
	c.is_gold = gold
	add_child(c)
	c.global_position = Vector3(x, TerrainBuilder.get_height_at(x, z), z)


func _build_grass_tufts() -> void:
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 260
	var blade: BoxMesh = BoxMesh.new()
	blade.size = Vector3(0.14, 0.52, 0.14)
	var gmat: StandardMaterial3D = _make_mat(Color(0.32, 0.52, 0.22), 0.94)
	blade.material = gmat
	mm.mesh = blade

	var placed: int = 0
	var attempts: int = 0
	while placed < 260 and attempts < 1000:
		attempts += 1
		var x: float = randf_range(-26.0, 26.0)
		var z: float = randf_range(-3.0, 32.0)
		if Vector2(x, z - 22.0).length() < 6.8:
			continue
		if absf(x) < 2.2 and z > 10.5 and z < 22.0:
			continue
		var gy: float = TerrainBuilder.get_height_at(x, z)
		if gy < 2.2:
			continue
		var t: Transform3D = Transform3D(Basis.from_euler(Vector3(0.0, randf_range(0.0, TAU), randf_range(-0.14, 0.14))), Vector3(x, gy + 0.2, z))
		var s: float = randf_range(0.75, 1.4)
		t = t.scaled_local(Vector3(s, s, s))
		mm.set_instance_transform(placed, t)
		placed += 1
	mm.visible_instance_count = placed
	mmi.multimesh = mm
	add_child(mmi)


func _build_cliff_archway() -> void:
	var arch_y: float = TerrainBuilder.get_height_at(0.0, 11.4)
	var arch_prop: Node3D = ModelLoader.try_attach_prop(self, "res://assets/models/props/wall_arched.glb", Vector3(1.5, 1.35, 1.1), Vector3(0.0, arch_y - 0.1, 11.4))
	if arch_prop == null:
		var stone_mat: StandardMaterial3D = TextureFactory.get_material("stone_ruin")
		for side in [-1.0, 1.0]:
			_add_invisible_collider(Vector3(side * 2.8, arch_y + 2.2, 11.4), Vector3(1.1, 4.4, 1.1))
		var lintel: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(7.0, 0.9, 1.3)
		lintel.mesh = box
		lintel.material_override = stone_mat
		lintel.position = Vector3(0.0, arch_y + 4.6, 11.4)
		add_child(lintel)
	else:
		for side in [-1.0, 1.0]:
			_add_invisible_collider(Vector3(side * 2.8, arch_y + 2.2, 11.4), Vector3(1.1, 4.4, 1.1))

	for side in [-1.0, 1.0]:
		_add_torch_prop(Vector3(side * 3.1, TerrainBuilder.get_height_at(side * 3.1, 12.15), 12.15), Color(1.0, 0.68, 0.24), 1.9)
		ModelLoader.try_attach_prop(self, "res://assets/models/props/banner_blue.glb", Vector3(1.1, 1.1, 1.1), Vector3(side * 3.6, arch_y + 1.6, 12.05))


func _build_shadow_obelisk() -> void:
	obelisk_mat = StandardMaterial3D.new()
	obelisk_mat.albedo_color = Color(0.28, 0.14, 0.38)
	obelisk_mat.emission_enabled = true
	obelisk_mat.emission = Color(0.62, 0.22, 0.95)
	obelisk_mat.emission_energy_multiplier = 2.0

	var oy: float = TerrainBuilder.get_height_at(0.0, -37.0)
	var ob: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.15
	cyl.bottom_radius = 1.25
	cyl.height = 8.5
	ob.mesh = cyl
	ob.material_override = obelisk_mat
	ob.position = Vector3(0.0, oy + 4.25, -37.0)
	add_child(ob)


func _on_shroud_cleared(_zone_id: String) -> void:
	if obelisk_mat != null:
		obelisk_mat.albedo_color = Color(0.95, 0.78, 0.32)
		obelisk_mat.emission = Color(1.0, 0.82, 0.35)
		obelisk_mat.emission_energy_multiplier = 2.4
	if terrain_mat != null:
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			terrain_mat.set_shader_parameter("shroud_purified", v)
		, 0.0, 1.0, 2.2)
	_update_objective_text()


func _on_npc_rescued(_npc_id: String, _npc_name: String) -> void:
	_update_objective_text()


func _update_objective_text() -> void:
	var rescued: Array = SaveManager.world_data.get("rescued_npcs", []) as Array
	var purified: bool = (shroud_zone != null and shroud_zone.is_cleared)
	if purified and rescued.size() >= 2:
		GameEvents.objective_changed.emit("Valley Restored · Explore & Master Weapons")
	elif purified:
		GameEvents.objective_changed.emit("Survivors Rescued (%d/2) · Basin Purified!" % rescued.size())
	else:
		GameEvents.objective_changed.emit("Rescue Survivors (%d/2) · Defeat Shroud Sentinel" % rescued.size())


func _build_shroud_motes() -> void:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = Vector3(0.0, 2.0, -26.0)
	p.amount = 48
	p.lifetime = 5.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(24.0, 2.2, 22.0)
	p.direction = Vector3.UP
	p.spread = 45.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0.0, 0.08, 0.0)
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.16, 0.16, 0.16)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.76, 0.42, 1.0, 0.68)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = mat
	p.mesh = bm
	add_child(p)


func _add_invisible_collider(center: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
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
	light.omni_range = 9.5
	light.position = base_pos + Vector3(0.0, 1.45, 0.0)
	add_child(light)


func _make_mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


func _connect_world_refs() -> void:
	if player != null and hearth != null:
		player.set_hearth_ref(hearth)
		player.respawn_position = Vector3(0.0, TerrainBuilder.get_height_at(0.0, 27.0) + 0.4, 27.0)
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
