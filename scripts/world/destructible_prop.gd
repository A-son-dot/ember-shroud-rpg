class_name DestructibleProp
extends StaticBody3D
## Smashable barrel or crate that drops wood & alchemy herbs when hit with a weapon.

@export var prop_kind: String = "barrel"
@export var respawn_time: float = 60.0

var is_intact: bool = true
var respawn_timer: float = 0.0
var visual_node: Node3D = null
var collider: CollisionShape3D = null


func _ready() -> void:
	add_to_group("destructibles")
	visual_node = Node3D.new()
	add_child(visual_node)

	collider = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.1, 1.2, 1.1)
	collider.shape = box
	collider.position = Vector3(0.0, 0.6, 0.0)
	add_child(collider)

	var path: String = "res://assets/models/props/barrel_large.glb" if prop_kind == "barrel" else "res://assets/models/props/crates_stacked.glb"
	var prop: Node3D = ModelLoader.try_attach_prop(visual_node, path, Vector3(0.85, 0.85, 0.85))
	if prop == null:
		var m: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.95, 1.0, 0.95)
		m.mesh = bm
		m.material_override = TextureFactory.get_material("wood")
		m.position = Vector3(0.0, 0.5, 0.0)
		visual_node.add_child(m)


func _process(delta: float) -> void:
	if not is_intact:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			is_intact = true
			if visual_node != null:
				visual_node.visible = true
			if collider != null:
				collider.disabled = false


func smash(_player: Node3D) -> void:
	if not is_intact:
		return
	is_intact = false
	respawn_timer = respawn_time
	if visual_node != null:
		visual_node.visible = false
	if collider != null:
		collider.disabled = true

	SoundManager.play("gather_hit")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.6, 0.0), Color(0.72, 0.48, 0.24), 14, 5.4)

	var roll: int = randi() % 3
	var mat_key: String = "wood"
	if roll == 1:
		mat_key = "emberbloom"
	elif roll == 2:
		mat_key = "frostmoss"
	SaveManager.add_material(mat_key, 1)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 1.15, 0.0), "+1 %s" % mat_key.capitalize(), Color(0.98, 0.86, 0.48), 38)
