class_name ModelLoader
extends RefCounted
## Automatic drop-in .glb mesh replacement loader for KayKit / Quaternius CC0 assets.
## Place files under res://assets/models/ to override procedural placeholder meshes.


static func try_attach_glb(
	parent: Node3D,
	glb_path: String,
	fallback_node: Node3D,
	target_scale: Vector3 = Vector3.ONE
) -> bool:
	if parent == null or not ResourceLoader.exists(glb_path):
		return false
	var res: Resource = load(glb_path)
	if not (res is PackedScene):
		return false
	var inst: Node = (res as PackedScene).instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return false
	var model: Node3D = inst as Node3D
	model.name = "CustomModel"
	model.scale = target_scale
	parent.add_child(model)
	if fallback_node != null:
		fallback_node.visible = false
	return true
