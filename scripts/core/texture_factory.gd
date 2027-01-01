extends Node
## Generates seamless 128x128 stylized fantasy textures procedurally at startup
## using FastNoiseLite + painted-style surface patterns (gl_compatibility safe).
## Autoload singleton — intentionally omits class_name.

var _materials: Dictionary = {}
var _textures: Dictionary = {}


func _ready() -> void:
	_build_all_materials()


func get_material(mat_name: String) -> StandardMaterial3D:
	if _materials.has(mat_name):
		return _materials[mat_name] as StandardMaterial3D
	return _materials.get("stone_ruin", StandardMaterial3D.new()) as StandardMaterial3D


func get_texture(mat_name: String) -> ImageTexture:
	if _textures.has(mat_name):
		return _textures[mat_name] as ImageTexture
	return _textures.get("stone_ruin", null) as ImageTexture


func _build_all_materials() -> void:
	_materials["grass"] = _make_textured_mat("grass", _gen_noise_img(Color(0.22, 0.37, 0.18), Color(0.36, 0.54, 0.25), 0.09, 11, true), Vector3(0.22, 0.22, 0.22), 0.92, 0.0)
	_materials["cobble"] = _make_textured_mat("cobble", _gen_cobble_img(Color(0.38, 0.36, 0.33), Color(0.56, 0.53, 0.46), Color(0.22, 0.21, 0.2)), Vector3(0.32, 0.32, 0.32), 0.86, 0.04)
	_materials["stone_ruin"] = _make_textured_mat("stone_ruin", _gen_cobble_img(Color(0.32, 0.31, 0.3), Color(0.46, 0.43, 0.39), Color(0.18, 0.17, 0.18)), Vector3(0.25, 0.25, 0.25), 0.92, 0.02)
	_materials["shroud_basalt"] = _make_textured_mat("shroud_basalt", _gen_noise_img(Color(0.14, 0.12, 0.2), Color(0.26, 0.2, 0.34), 0.1, 47, false), Vector3(0.18, 0.18, 0.18), 0.9, 0.08)
	_materials["wood"] = _make_textured_mat("wood", _gen_wood_img(Color(0.31, 0.2, 0.12), Color(0.52, 0.36, 0.22)), Vector3(0.4, 0.4, 0.4), 0.88, 0.0)


func _make_textured_mat(mat_key: String, img: Image, tri_scale: Vector3, roughness: float, metallic: float) -> StandardMaterial3D:
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_textures[mat_key] = tex
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = tri_scale
	mat.roughness = roughness
	mat.metallic = metallic
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat


func _gen_noise_img(col_a: Color, col_b: Color, freq: float, seed_val: int, grass_blades: bool) -> Image:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	noise.fractal_octaves = 3
	for y in range(size):
		for x in range(size):
			var n: float = (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			if grass_blades and ((x * 7 + y * 13) % 19 == 0):
				n = clampf(n + 0.22, 0.0, 1.0)
			img.set_pixel(x, y, col_a.lerp(col_b, n))
	return img


func _gen_cobble_img(col_a: Color, col_b: Color, mortar: Color) -> Image:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = 0.08
	var cell_h: int = 32
	var cell_w: int = 32
	for y in range(size):
		var row: int = int(floor(float(y) / float(cell_h)))
		var off_x: int = 16 if (row % 2 == 1) else 0
		var ly: int = y % cell_h
		for x in range(size):
			var lx: int = (x + off_x) % cell_w
			if ly < 2 or lx < 2:
				img.set_pixel(x, y, mortar)
			else:
				var brick_id: float = fmod(float(row * 17 + int(floor(float(x + off_x) / float(cell_w))) * 31) * 0.13, 1.0)
				var n: float = (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
				var shade: float = clampf(brick_id * 0.55 + n * 0.45, 0.0, 1.0)
				var col: Color = col_a.lerp(col_b, shade)
				if ly == 2 or lx == 2:
					col = col.lightened(0.12)
				img.set_pixel(x, y, col)
	return img


func _gen_wood_img(col_dark: Color, col_light: Color) -> Image:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 71
	noise.frequency = 0.06
	for y in range(size):
		var plank_seam: bool = (y % 32 == 0 or y % 32 == 1)
		for x in range(size):
			if plank_seam:
				img.set_pixel(x, y, col_dark.darkened(0.35))
			else:
				var grain: float = sin((float(y) + noise.get_noise_2d(float(x) * 0.4, float(y) * 2.0) * 6.0) * 0.55) * 0.5 + 0.5
				var tone: float = clampf(grain * 0.7 + (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.15, 0.0, 1.0)
				img.set_pixel(x, y, col_dark.lerp(col_light, tone))
	return img
