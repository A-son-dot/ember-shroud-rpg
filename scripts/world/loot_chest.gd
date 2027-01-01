class_name LootChest
extends StaticBody3D
## Hidden discovery chest granting materials and build-defining passive Talismans.

@export var chest_id: String = "chest_watchtower"
@export var reward_label: String = "Ember Crest"
@export var reward_talisman: String = ""
@export var reward_materials: Dictionary = {"stone": 4, "shroud_essence": 1}
@export var is_gold: bool = true

var is_opened: bool = false
var beacon_mesh: MeshInstance3D = null
var glow_light: OmniLight3D = null
var pulse_t: float = 0.0


func _ready() -> void:
	add_to_group("loot_chests")
	is_opened = SaveManager.is_chest_opened(chest_id)
	_build_visuals()
	_build_interact_area()


func _build_visuals() -> void:
	var cs: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.1, 0.85, 0.85)
	cs.shape = box
	cs.position = Vector3(0.0, 0.425, 0.0)
	add_child(cs)

	var path: String = "res://assets/models/props/chest_gold.glb" if is_gold else "res://assets/models/props/chest.glb"
	var prop: Node3D = ModelLoader.try_attach_prop(self, path, Vector3(0.95, 0.95, 0.95))
	if prop == null:
		var m: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = box.size
		m.mesh = bm
		m.position = Vector3(0.0, 0.425, 0.0)
		add_child(m)

	glow_light = OmniLight3D.new()
	glow_light.light_color = Color(1.0, 0.82, 0.28)
	glow_light.light_energy = 1.6
	glow_light.omni_range = 5.5
	glow_light.position = Vector3(0.0, 1.0, 0.0)
	glow_light.visible = not is_opened
	add_child(glow_light)

	beacon_mesh = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.28
	cyl.height = 10.0
	cyl.radial_segments = 10
	beacon_mesh.mesh = cyl
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat.albedo_color = Color(1.0, 0.84, 0.26, 0.2)
	beacon_mesh.material_override = bmat
	beacon_mesh.position = Vector3(0.0, 5.2, 0.0)
	beacon_mesh.visible = not is_opened
	beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beacon_mesh)


func _build_interact_area() -> void:
	var area: Area3D = Area3D.new()
	area.monitoring = true
	area.monitorable = false
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 2.8
	cs.shape = sph
	area.add_child(cs)
	area.body_entered.connect(func(b: Node3D) -> void:
		if not is_opened and b.is_in_group("player") and b.has_method("register_interactable"):
			b.call("register_interactable", self)
	)
	area.body_exited.connect(func(b: Node3D) -> void:
		if b.is_in_group("player") and b.has_method("unregister_interactable"):
			b.call("unregister_interactable", self)
	)
	add_child(area)


func _process(delta: float) -> void:
	if is_opened or beacon_mesh == null:
		return
	pulse_t += delta
	var mat: StandardMaterial3D = beacon_mesh.material_override as StandardMaterial3D
	if mat != null:
		var c: Color = mat.albedo_color
		c.a = 0.14 + 0.08 * (sin(pulse_t * 2.8) * 0.5 + 0.5)
		mat.albedo_color = c


func get_prompt() -> String:
	if is_opened:
		return ""
	return "Open Treasure Chest (%s)" % reward_label


func interact(player: Node3D) -> void:
	if is_opened:
		return
	is_opened = true
	SaveManager.mark_chest_opened(chest_id)
	if beacon_mesh != null:
		beacon_mesh.visible = false
	if glow_light != null:
		glow_light.visible = false
	if player != null and player.has_method("unregister_interactable"):
		player.call("unregister_interactable", self)

	SoundManager.play("loot_coins")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.85, 0.0), Color(1.0, 0.86, 0.3), 24, 6.2)
	VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.84, 0.28), 3.6, 0.42)

	for mk in reward_materials.keys():
		SaveManager.add_material(str(mk), int(reward_materials[mk]))

	if reward_talisman != "" and player != null and player.has_method("discover_talisman"):
		player.call("discover_talisman", reward_talisman)
	else:
		SoundManager.play("discovery_chime")
		GameEvents.discovery_unlocked.emit("Chest Opened!", reward_label)
