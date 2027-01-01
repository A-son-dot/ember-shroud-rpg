class_name CampNPC
extends Node3D
## Rescuable Hearth camp survivor (Enshrouded-style) powered by CC0 KayKit Adventurers.
## Rescuing them brings them back to the Hearth Sanctuary, boosts Comfort (+2), and unlocks crafting/tempering.

@export var npc_id: String = "blacksmith"
@export var npc_name: String = "Bram the Forge-Smith"
@export var model_path: String = "res://assets/models/npcs/blacksmith.glb"
@export var home_position: Vector3 = Vector3(-4.4, 6.0, 21.6)
@export var home_rotation_y: float = 0.65

var is_rescued: bool = false
var char_model: Node3D = null
var char_anim: AnimationPlayer = null
var beacon_mesh: MeshInstance3D = null
var name_label: Label3D = null
var anim_t: float = 0.0


func _ready() -> void:
	add_to_group("camp_npcs")
	is_rescued = SaveManager.is_npc_rescued(npc_id)
	_build_visuals()
	_build_interact_area()
	if is_rescued:
		_move_home()


func _build_visuals() -> void:
	var fallback: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.65
	fallback.mesh = cap
	fallback.position = Vector3(0.0, 0.9, 0.0)
	add_child(fallback)

	var info: Dictionary = ModelLoader.attach_character_glb(self, model_path, fallback, Vector3(0.96, 0.96, 0.96))
	if not info.is_empty():
		char_model = info.get("model") as Node3D
		char_anim = info.get("anim") as AnimationPlayer
		ModelLoader.play_anim(char_anim, ["Idle", "Cheer"], 0.14)

	name_label = Label3D.new()
	name_label.text = npc_name if is_rescued else ("! RESCUE: " + npc_name)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 36
	name_label.pixel_size = 0.0085
	name_label.outline_size = 6
	name_label.modulate = Color(1.0, 0.88, 0.48) if is_rescued else Color(0.45, 0.96, 1.0)
	name_label.position = Vector3(0.0, 2.55, 0.0)
	name_label.no_depth_test = true
	add_child(name_label)

	beacon_mesh = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.1
	cyl.bottom_radius = 0.42
	cyl.height = 15.0
	cyl.radial_segments = 12
	beacon_mesh.mesh = cyl
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat.albedo_color = Color(0.32, 0.9, 1.0, 0.25)
	beacon_mesh.material_override = bmat
	beacon_mesh.position = Vector3(0.0, 7.6, 0.0)
	beacon_mesh.visible = not is_rescued
	beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beacon_mesh)


func _build_interact_area() -> void:
	var area: Area3D = Area3D.new()
	area.monitoring = true
	area.monitorable = false
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 3.2
	cs.shape = sph
	area.add_child(cs)
	area.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("player") and b.has_method("register_interactable"):
			b.call("register_interactable", self)
	)
	area.body_exited.connect(func(b: Node3D) -> void:
		if b.is_in_group("player") and b.has_method("unregister_interactable"):
			b.call("unregister_interactable", self)
	)
	add_child(area)


func _process(delta: float) -> void:
	anim_t += delta
	if beacon_mesh != null and beacon_mesh.visible:
		var mat: StandardMaterial3D = beacon_mesh.material_override as StandardMaterial3D
		if mat != null:
			var c: Color = mat.albedo_color
			c.a = 0.16 + 0.1 * (sin(anim_t * 3.0) * 0.5 + 0.5)
			mat.albedo_color = c


func _move_home() -> void:
	var gy: float = TerrainBuilder.get_height_at(home_position.x, home_position.z)
	global_position = Vector3(home_position.x, gy, home_position.z)
	rotation.y = home_rotation_y
	if beacon_mesh != null:
		beacon_mesh.visible = false
	if name_label != null:
		name_label.text = npc_name
		name_label.modulate = Color(1.0, 0.88, 0.48)
	ModelLoader.play_anim(char_anim, ["Idle"], 0.15)


func get_prompt() -> String:
	if not is_rescued:
		return "Rescue %s" % npc_name
	if npc_id == "blacksmith":
		return "%s: Temper Weapon (2 Stone, 1 Essence)" % npc_name
	if not SaveManager.get_discovered_talismans().has("frost_feather"):
		return "%s: Craft Frost Feather Talisman (1 Frostmoss)" % npc_name
	return "%s: Brew Flask / Flame Oil" % npc_name


func interact(player: Node3D) -> void:
	if not is_rescued:
		is_rescued = true
		SaveManager.mark_npc_rescued(npc_id)
		SoundManager.play("discovery_chime")
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.3, 0.0), Color(0.4, 0.96, 1.0), 4.6, 0.55)
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.3, 0.0), Color(1.0, 0.86, 0.35), 22, 6.0)
		_move_home()
		for h in get_tree().get_nodes_in_group("hearth"):
			if h.has_method("recalculate_comfort"):
				h.call("recalculate_comfort")
		GameEvents.npc_rescued.emit(npc_id, npc_name)
		GameEvents.discovery_unlocked.emit("%s Joined the Hearth!" % npc_name, "Sanctuary Comfort +2")
		if player != null and player.has_method("unregister_interactable"):
			player.call("unregister_interactable", self)
		return

	if npc_id == "blacksmith":
		if player != null and player.has_method("upgrade_at_forge"):
			player.call("upgrade_at_forge")
	else:
		if not SaveManager.get_discovered_talismans().has("frost_feather"):
			if SaveManager.spend_materials({"frostmoss": 1}):
				if player != null and player.has_method("discover_talisman"):
					player.call("discover_talisman", "frost_feather")
			else:
				GameEvents.toast_message.emit("Need 1 Frostmoss to craft Frost Feather", Color(0.55, 0.82, 1.0))
		elif player != null and player.has_method("brew_at_alchemy_table"):
			player.call("brew_at_alchemy_table")
