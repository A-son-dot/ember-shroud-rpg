extends Node
## Lightweight gl_compatibility-safe VFX helper for hit sparks, shockwave rings,
## and floating 3D damage numbers.
## Autoload singleton — intentionally omits class_name.


func spawn_sparks(world_pos: Vector3, color: Color, amount: int = 12, speed: float = 5.5) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var p: CPUParticles3D = CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = 0.42
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -11.0, 0.0)
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.15

	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.11, 0.11, 0.11)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	p.mesh = mesh

	root.add_child(p)
	p.global_position = world_pos
	p.emitting = true

	var timer: SceneTreeTimer = get_tree().create_timer(0.85)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func spawn_shockwave(world_pos: Vector3, color: Color, max_radius: float = 4.5, duration: float = 0.42) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var ring: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.72
	tor.outer_radius = 1.0
	ring.mesh = tor

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring.material_override = mat

	root.add_child(ring)
	ring.global_position = world_pos
	ring.scale = Vector3(0.35, 0.35, 0.35)

	var tw: Tween = ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_radius, 0.35, max_radius), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(ring.queue_free)


func spawn_damage_number(world_pos: Vector3, text: String, color: Color, font_size: int = 44) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.font_size = font_size
	lbl.modulate = color
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.04, 0.04, 0.06, 0.95)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.pixel_size = 0.0085

	root.add_child(lbl)
	lbl.global_position = world_pos + Vector3(randf_range(-0.35, 0.35), 0.25, randf_range(-0.35, 0.35))

	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position", lbl.global_position + Vector3(0.0, 1.4, 0.0), 0.85)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85)
	tw.chain().tween_callback(lbl.queue_free)
