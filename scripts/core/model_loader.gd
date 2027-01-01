class_name ModelLoader
extends RefCounted
## Loader for bundled CC0 KayKit animated characters, bone-socketed weapons, and dungeon props.
## KayKit characters face +Z; Godot forward is -Z, so character instances rotate PI around Y.


static func try_attach_glb(
	parent: Node3D,
	glb_path: String,
	fallback_node: Node3D,
	target_scale: Vector3 = Vector3.ONE
) -> bool:
	var info: Dictionary = attach_character_glb(parent, glb_path, fallback_node, target_scale)
	return not info.is_empty()


static func attach_character_glb(
	parent: Node3D,
	glb_path: String,
	fallback_node: Node3D,
	target_scale: Vector3 = Vector3.ONE
) -> Dictionary:
	if parent == null or not ResourceLoader.exists(glb_path):
		return {}
	var res: Resource = load(glb_path)
	if not (res is PackedScene):
		return {}
	var inst: Node = (res as PackedScene).instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return {}
	var model: Node3D = inst as Node3D
	model.name = "CharacterModel"
	model.scale = target_scale
	model.rotation.y = PI
	parent.add_child(model)
	if fallback_node != null:
		fallback_node.visible = false

	var anim: AnimationPlayer = _find_node_by_type(model, "AnimationPlayer") as AnimationPlayer
	var skeleton: Skeleton3D = _find_node_by_type(model, "Skeleton3D") as Skeleton3D
	return {
		"model": model,
		"anim": anim,
		"skeleton": skeleton
	}


static func try_attach_prop(
	parent: Node3D,
	glb_path: String,
	target_scale: Vector3 = Vector3.ONE,
	local_pos: Vector3 = Vector3.ZERO,
	local_rot_deg: Vector3 = Vector3.ZERO
) -> Node3D:
	if parent == null or not ResourceLoader.exists(glb_path):
		return null
	var res: Resource = load(glb_path)
	if not (res is PackedScene):
		return null
	var inst: Node = (res as PackedScene).instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return null
	var prop: Node3D = inst as Node3D
	prop.scale = target_scale
	prop.position = local_pos
	prop.rotation_degrees = local_rot_deg
	parent.add_child(prop)
	return prop


static func attach_to_bone(
	skeleton: Skeleton3D,
	bone_candidates: Array[String],
	child: Node3D
) -> BoneAttachment3D:
	if skeleton == null or child == null:
		return null
	var bone_name: String = ""
	for candidate in bone_candidates:
		if skeleton.find_bone(candidate) != -1:
			bone_name = candidate
			break
	if bone_name == "":
		return null
	var ba: BoneAttachment3D = BoneAttachment3D.new()
	ba.bone_name = bone_name
	skeleton.add_child(ba)
	ba.add_child(child)
	return ba


static func play_anim(
	anim: AnimationPlayer,
	candidates: Array[String],
	blend: float = 0.14,
	speed: float = 1.0,
	force_restart: bool = false
) -> String:
	if anim == null:
		return ""
	for cand in candidates:
		if anim.has_animation(cand):
			if force_restart or anim.current_animation != cand:
				anim.play(cand, blend, speed)
			else:
				anim.speed_scale = speed
			return cand
	return ""


static func _find_node_by_type(root: Node, type_name: String) -> Node:
	if root.get_class() == type_name:
		return root
	for ch in root.get_children():
		var found: Node = _find_node_by_type(ch, type_name)
		if found != null:
			return found
	return null


static func set_model_emission(root: Node, enabled: bool, color: Color = Color.WHITE, energy: float = 1.2) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root as MeshInstance3D
		if enabled:
			var flash_mat: StandardMaterial3D = StandardMaterial3D.new()
			flash_mat.albedo_color = color
			flash_mat.emission_enabled = true
			flash_mat.emission = color
			flash_mat.emission_energy_multiplier = energy
			mi.material_overlay = flash_mat
		else:
			mi.material_overlay = null
	for ch in root.get_children():
		set_model_emission(ch, enabled, color, energy)
