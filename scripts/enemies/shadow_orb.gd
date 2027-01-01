class_name ShadowOrb
extends Area3D
## Ranged projectile fired by CinderWraith. Can be dodged, blocked by Frost Ward,
## or reflected back at the caster with a timed Perfect Parry!

var direction: Vector3 = Vector3.FORWARD
var speed: float = 11.5
var damage: float = 18.0
var lifetime: float = 4.0
var reflected: bool = false
var owner_enemy: Node3D = null

var _mat: StandardMaterial3D = null


func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.42
	col.shape = sph
	add_child(col)

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.68
	mesh_inst.mesh = sm
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.84, 0.36, 1.0)
	mesh_inst.material_override = _mat
	add_child(mesh_inst)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if not reflected and body.is_in_group("player"):
		if body.has_method("is_parry_active") and bool(body.call("is_parry_active")):
			reflected = true
			direction = -direction
			speed = 16.5
			lifetime = 3.0
			if _mat != null:
				_mat.albedo_color = Color(1.0, 0.86, 0.25)
			SoundManager.play("parry_clang", 0.05, -2.0)
			VfxManager.spawn_sparks(global_position, Color(1.0, 0.86, 0.25), 16, 6.2)
			GameEvents.toast_message.emit("ORB REFLECTED!", Color(1.0, 0.86, 0.25))
			return
		if body.has_method("receive_attack"):
			body.call("receive_attack", damage, 12.0, owner_enemy, "shadow", false)
		VfxManager.spawn_sparks(global_position, Color(0.84, 0.36, 1.0), 12, 4.5)
		queue_free()
	elif reflected and body.is_in_group("enemies"):
		if body.has_method("receive_damage"):
			body.call("receive_damage", damage * 2.2, 42.0, "holy", true, "", null)
		VfxManager.spawn_sparks(global_position, Color(1.0, 0.86, 0.25), 18, 6.0)
		queue_free()
	elif body is StaticBody3D:
		VfxManager.spawn_sparks(global_position, Color(0.75, 0.35, 0.95), 8, 3.5)
		queue_free()
