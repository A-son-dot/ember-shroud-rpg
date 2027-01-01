class_name TerrainBuilder
extends RefCounted
## Generates a sculpted, organic 4-landmark valley ArrayMesh + trimesh StaticBody3D
## blended with shaders/terrain_splat.gdshader (road, grass, triplanar cliff rock, Shroud basalt).

const TERRAIN_SHADER_PATH: String = "res://shaders/terrain_splat.gdshader"
const MIN_X: float = -52.0
const MAX_X: float = 52.0
const MIN_Z: float = -60.0
const MAX_Z: float = 48.0
const GRID_X: int = 88
const GRID_Z: int = 96


static func get_height_at(x: float, z: float) -> float:
	# Base terraced valley elevation: Ridge (6.0) -> Overlook (3.0) -> Shroud Basin (0.0)
	var ridge_to_overlook: float = _smoothstep(6.8, 12.2, z)
	var overlook_to_basin: float = _smoothstep(-12.2, -5.8, z)
	var h: float = 3.0 * overlook_to_basin + 3.0 * ridge_to_overlook

	# Gentle organic meadow hills away from flat gameplay hubs
	var organic: float = (
		sin(x * 0.14) * cos(z * 0.11) * 0.85
		+ sin(x * 0.06 - z * 0.08) * 0.55
		+ cos((x + z) * 0.21) * 0.22
	)

	# Keep key combat & building arenas cleanly flat
	var hearth_dist: float = Vector2(x, z - 22.0).length()
	var hearth_flat: float = 1.0 - _smoothstep(7.5, 13.5, hearth_dist)

	var overlook_dist: float = Vector2(x * 0.65, z - 1.0).length()
	var overlook_flat: float = 1.0 - _smoothstep(5.5, 9.5, overlook_dist)

	var boss_dist: float = Vector2(x, z + 27.0).length()
	var boss_flat: float = 1.0 - _smoothstep(10.0, 17.0, boss_dist)

	var flat_mask: float = maxf(maxf(hearth_flat, overlook_flat), boss_flat)
	h += organic * (1.0 - flat_mask)

	# Carve smooth walkable West trail ramp: Sanctuary Ridge (6.0) -> Overlook (3.0)
	var west_dist_x: float = absf(x - (-11.5))
	if west_dist_x < 5.5 and z > 1.5 and z < 14.5:
		var t_w: float = clampf((z - 3.0) / 9.5, 0.0, 1.0)
		var ramp_w: float = lerpf(3.0, 6.0, t_w)
		var blend_w: float = (1.0 - _smoothstep(2.0, 5.5, west_dist_x)) * _smoothstep(1.5, 3.2, z) * (1.0 - _smoothstep(12.3, 14.5, z))
		h = lerpf(h, ramp_w, blend_w)

	# Carve smooth walkable East trail ramp: Overlook (3.0) -> Shroud Basin (0.0)
	var east_dist_x: float = absf(x - 10.5)
	if east_dist_x < 5.5 and z > -15.5 and z < -2.5:
		var t_e: float = clampf((z + 14.0) / 9.5, 0.0, 1.0)
		var ramp_e: float = lerpf(0.0, 3.0, t_e)
		var blend_e: float = (1.0 - _smoothstep(2.0, 5.5, east_dist_x)) * _smoothstep(-15.5, -13.5, z) * (1.0 - _smoothstep(-4.5, -2.5, z))
		h = lerpf(h, ramp_e, blend_e)

	# Flatten Watchtower promontory on East Ridge
	var tower_dist: float = Vector2(x - 18.0, z - 14.0).length()
	if tower_dist < 8.0:
		var t_blend: float = 1.0 - _smoothstep(3.5, 8.0, tower_dist)
		h = lerpf(h, 6.75, t_blend)

	# Dramatic natural cliff walls framing the valley perimeter
	var wall_west: float = _smoothstep(-31.0, -48.0, x) * 11.5
	var wall_east: float = _smoothstep(31.0, 48.0, x) * 11.5
	var wall_north: float = _smoothstep(-45.0, -58.0, z) * 13.0
	var wall_south: float = _smoothstep(33.0, 45.0, z) * 8.5
	h += maxf(maxf(wall_west, wall_east), maxf(wall_north, wall_south))

	return h


static func _get_normal(x: float, z: float) -> Vector3:
	var eps: float = 0.65
	var h_l: float = get_height_at(x - eps, z)
	var h_r: float = get_height_at(x + eps, z)
	var h_d: float = get_height_at(x, z - eps)
	var h_u: float = get_height_at(x, z + eps)
	return Vector3(h_l - h_r, 2.0 * eps, h_d - h_u).normalized()


static func _get_splat_color(x: float, z: float, nrm: Vector3) -> Color:
	var slope: float = 1.0 - clampf(nrm.y, 0.0, 1.0)
	var rock_w: float = _smoothstep(0.14, 0.34, slope)

	# Shroud corruption across the northern sunken basin
	var shroud_w: float = (1.0 - _smoothstep(-16.0, -6.5, z)) * (1.0 - rock_w * 0.7)

	# Winding cobble courtyard & trails connecting landmarks
	var road_w: float = 0.0
	var hearth_r: float = Vector2(x, z - 22.0).length()
	road_w = maxf(road_w, 1.0 - _smoothstep(4.8, 7.6, hearth_r))
	# Path from Hearth to Cliff Archway
	if z >= 11.0 and z <= 22.0:
		road_w = maxf(road_w, 1.0 - _smoothstep(1.3, 2.9, absf(x)))
	# West trail path (Hearth -> West ramp -> Overlook)
	if z >= 1.5 and z <= 18.0:
		var target_x_w: float = lerpf(-11.5, -1.5, clampf((z - 12.0) / 6.0, 0.0, 1.0)) if z > 12.0 else -11.5
		if z < 4.0:
			target_x_w = lerpf(-3.0, -11.5, clampf((z - 1.5) / 2.5, 0.0, 1.0))
		road_w = maxf(road_w, (1.0 - _smoothstep(1.5, 3.2, absf(x - target_x_w))) * 0.92)
	# East trail path (Overlook -> East ramp -> Shroud Basin)
	if z >= -15.5 and z <= 2.0:
		var target_x_e: float = 10.5
		if z > -4.0:
			target_x_e = lerpf(10.5, 2.5, clampf((z + 4.0) / 5.5, 0.0, 1.0))
		road_w = maxf(road_w, (1.0 - _smoothstep(1.5, 3.2, absf(x - target_x_e))) * 0.9)
	# East spur to Watchtower
	if x >= 4.0 and x <= 18.5 and z >= 11.0 and z <= 20.0:
		var tz: float = lerpf(19.0, 14.0, clampf((x - 4.0) / 14.0, 0.0, 1.0))
		road_w = maxf(road_w, (1.0 - _smoothstep(1.3, 2.8, absf(z - tz))) * 0.85)
	# Crypt approach path in Basin
	if z <= -18.0 and z >= -44.0:
		road_w = maxf(road_w, (1.0 - _smoothstep(1.4, 3.2, absf(x))) * 0.72)

	road_w *= (1.0 - rock_w)
	var grass_w: float = maxf(0.0, 1.0 - rock_w - shroud_w - road_w)
	var sum_w: float = maxf(0.001, road_w + grass_w + rock_w + shroud_w)
	return Color(road_w / sum_w, grass_w / sum_w, rock_w / sum_w, shroud_w / sum_w)


static func build_terrain_body(parent: Node3D) -> ShaderMaterial:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var dx: float = (MAX_X - MIN_X) / float(GRID_X)
	var dz: float = (MAX_Z - MIN_Z) / float(GRID_Z)

	var verts: Array[Vector3] = []
	var nrms: Array[Vector3] = []
	var cols: Array[Color] = []

	for gz in range(GRID_Z + 1):
		var z: float = MIN_Z + float(gz) * dz
		for gx in range(GRID_X + 1):
			var x: float = MIN_X + float(gx) * dx
			var y: float = get_height_at(x, z)
			var n: Vector3 = _get_normal(x, z)
			verts.append(Vector3(x, y, z))
			nrms.append(n)
			cols.append(_get_splat_color(x, z, n))

	var row_w: int = GRID_X + 1
	for gz in range(GRID_Z):
		for gx in range(GRID_X):
			var i00: int = gz * row_w + gx
			var i10: int = i00 + 1
			var i01: int = (gz + 1) * row_w + gx
			var i11: int = i01 + 1
			# CCW winding facing +Y
			for idx in [i00, i10, i11, i00, i11, i01]:
				st.set_color(cols[idx])
				st.set_normal(nrms[idx])
				st.add_vertex(verts[idx])

	var mesh: ArrayMesh = st.commit()
	var smat: ShaderMaterial = ShaderMaterial.new()
	if ResourceLoader.exists(TERRAIN_SHADER_PATH):
		var sh: Resource = load(TERRAIN_SHADER_PATH)
		if sh is Shader:
			smat.shader = sh as Shader
	smat.set_shader_parameter("tex_road", TextureFactory.get_texture("cobble"))
	smat.set_shader_parameter("tex_grass", TextureFactory.get_texture("grass"))
	smat.set_shader_parameter("tex_rock", TextureFactory.get_texture("stone_ruin"))
	smat.set_shader_parameter("tex_shroud", TextureFactory.get_texture("shroud_basalt"))
	smat.set_shader_parameter("uv_scale", 0.2)
	smat.set_shader_parameter("shroud_purified", 0.0)

	var body: StaticBody3D = StaticBody3D.new()
	body.name = "SculptedValleyTerrain"
	body.collision_layer = 1
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = smat
	body.add_child(mi)

	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)

	parent.add_child(body)
	return smat


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge0 == edge1:
		return 0.0
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
