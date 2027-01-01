class_name PlayerController
extends CharacterBody3D
## Classless action-RPG player controller with bundled CC0 KayKit Knight model,
## 76 real skeletal animations, bone-socketed weapons/shield, weapon ribbon trail,
## shockwaves, audio/VFX, Witcher oils/alchemy/runes, glider, and 6-piece building.

enum State {
	LOCOMOTION,
	ATTACK,
	DODGE,
	PARRY,
	CAST_RUNE,
	STAGGERED,
	GLIDE,
	DEAD
}

const BUILD_PIECE_SCENE: PackedScene = preload("res://scenes/world/build_piece.tscn")
const ALL_WEAPONS: Array[String] = [
	"res://resources/weapons/iron_longsword.tres",
	"res://resources/weapons/warden_greataxe.tres",
	"res://resources/weapons/shadow_daggers.tres"
]
const ALL_RUNES: Array[String] = [
	"res://resources/runes/flame_brand.tres",
	"res://resources/runes/frost_ward.tres",
	"res://resources/runes/gale_step.tres"
]
const WEAPON_GLTF_MAP: Dictionary = {
	"iron_longsword": "res://assets/models/weapons/sword_1handed.gltf",
	"warden_greataxe": "res://assets/models/weapons/axe_2handed.gltf",
	"shadow_daggers": "res://assets/models/weapons/dagger.gltf"
}
const SHIELD_GLTF: String = "res://assets/models/weapons/shield_badge.gltf"
const BUILD_TYPES: Array[String] = [
	"floor", "wall", "roof", "brazier", "alchemy_table", "forge_anvil"
]
const BUILD_COSTS: Dictionary = {
	"floor": {"wood": 2},
	"wall": {"wood": 2, "stone": 1},
	"roof": {"wood": 2},
	"brazier": {"stone": 2},
	"alchemy_table": {"wood": 3, "stone": 2},
	"forge_anvil": {"stone": 4, "shroud_essence": 1}
}
const FORGE_UPGRADE_COST: Dictionary = {"stone": 2, "shroud_essence": 1}

@export var move_speed: float = 6.2
@export var dodge_speed: float = 12.8
@export var jump_velocity: float = 7.4
@export var gravity: float = 20.0
@export var camera_sensitivity: float = 0.0055

var camera_sensitivity_multiplier: float = 1.0

var max_hp: float = 120.0
var hp: float = 120.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var max_focus: float = 100.0
var focus: float = 100.0

var flasks: int = 3
var max_flasks: int = 3
var oils: int = 2
var max_oils: int = 2
var oil_timer: float = 0.0
var rested_timer: float = 0.0
var frost_ward_charges: int = 0

var state: State = State.LOCOMOTION
var state_timer: float = 0.0
var hitstop_timer: float = 0.0
var slowmo_timer: float = 0.0
var footstep_timer: float = 0.0
var invulnerable_timer: float = 0.0
var parry_window_timer: float = 0.0
var rune_cooldown_timer: float = 0.0
var stamina_regen_delay: float = 0.0
var anim_time: float = 0.0

const TALISMAN_NAMES: Dictionary = {
	"ember_crest": "Ember Crest (Parry ignites blade + 25 Focus)",
	"frost_feather": "Frost Feather (Glider -50% stam + Frost Nova)",
	"warden_signet": "Warden Signet (Heavy/Riposte heals +10 HP)"
}

# Combat tracking
var combo_step: int = 0
var combo_reset_timer: float = 0.0
var current_attack_is_heavy: bool = false
var current_attack_duration: float = 0.4
var hitbox_active: bool = false
var hit_targets: Array[Node] = []

# Input buffer
var buffered_action: String = ""
var buffer_timer: float = 0.0

# Discovery & loadout
var weapon_catalog: Dictionary = {}
var rune_catalog: Dictionary = {}
var discovered_weapons: Array[WeaponData] = []
var discovered_runes: Array[RuneData] = []
var equipped_weapon: WeaponData = null
var equipped_rune: RuneData = null

# Camera & lock-on
var cam_yaw: float = 0.0
var cam_pitch: float = -0.32
var locked_target: Node3D = null
var mouse_captured: bool = false
var shake_trauma: float = 0.0

# Build mode
var build_mode: bool = false
var build_piece_index: int = 0
var build_rot_y: float = 0.0
var hearth_ref: Node3D = null
var respawn_position: Vector3 = Vector3(0.0, 7.2, 16.0)

# Interactables
var nearby_interactables: Array[Node] = []
var last_prompt_text: String = ""
var stats_emit_timer: float = 0.0

# Nodes
@onready var cam_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

var visual_root: Node3D = null
var fallback_rig: Node3D = null
var char_model: Node3D = null
var char_anim: AnimationPlayer = null
var char_skeleton: Skeleton3D = null
var hand_weapon_holder: Node3D = null
var hand_shield_holder: Node3D = null
var current_weapon_model: Node3D = null
var current_shield_model: Node3D = null
var using_kaykit_model: bool = false

var body_mesh: MeshInstance3D = null
var cloak_mesh: MeshInstance3D = null
var weapon_pivot: Node3D = null
var blade_mesh: MeshInstance3D = null
var blade_mat: StandardMaterial3D = null
var blade_base_marker: Node3D = null
var blade_tip_marker: Node3D = null
var ribbon_trail: WeaponRibbonTrail = null
var glider_mesh: Node3D = null
var ward_mesh: MeshInstance3D = null
var parry_mesh: MeshInstance3D = null
var lock_reticle: MeshInstance3D = null
var hitbox_area: Area3D = null
var hitbox_shape: CollisionShape3D = null
var build_ghost: MeshInstance3D = null
var build_ghost_mat: StandardMaterial3D = null
var rune_flash_mesh: MeshInstance3D = null
var rune_flash_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	respawn_position = global_position
	_load_catalogs()
	_restore_loadout_from_save()
	_build_visuals()
	_build_hitbox()
	_build_ghost_preview()
	_build_lock_reticle()
	_apply_weapon_visuals()
	call_deferred("_emit_initial_hud")


func _emit_initial_hud() -> void:
	_emit_loadout()
	_emit_stats()
	GameEvents.materials_changed.emit(SaveManager.get_all_materials())


func _load_catalogs() -> void:
	for path in ALL_WEAPONS:
		var res: Resource = load(path)
		if res is WeaponData:
			var w: WeaponData = res as WeaponData
			weapon_catalog[w.id] = w
	for path in ALL_RUNES:
		var res: Resource = load(path)
		if res is RuneData:
			var r: RuneData = res as RuneData
			rune_catalog[r.id] = r


func _restore_loadout_from_save() -> void:
	discovered_weapons.clear()
	var w_ids: Array = SaveManager.character_data.get("discovered_weapons", ["iron_longsword"]) as Array
	for wid in w_ids:
		var key: String = str(wid)
		if weapon_catalog.has(key):
			discovered_weapons.append(weapon_catalog[key] as WeaponData)
	if discovered_weapons.is_empty() and weapon_catalog.has("iron_longsword"):
		discovered_weapons.append(weapon_catalog["iron_longsword"] as WeaponData)

	var eq_w: String = str(SaveManager.character_data.get("equipped_weapon", "iron_longsword"))
	equipped_weapon = weapon_catalog.get(eq_w, discovered_weapons[0]) as WeaponData

	discovered_runes.clear()
	var r_ids: Array = SaveManager.character_data.get("discovered_runes", ["flame_brand"]) as Array
	for rid in r_ids:
		var key: String = str(rid)
		if rune_catalog.has(key):
			discovered_runes.append(rune_catalog[key] as RuneData)
	if discovered_runes.is_empty() and rune_catalog.has("flame_brand"):
		discovered_runes.append(rune_catalog["flame_brand"] as RuneData)

	var eq_r: String = str(SaveManager.character_data.get("equipped_rune", "flame_brand"))
	equipped_rune = rune_catalog.get(eq_r, discovered_runes[0]) as RuneData


func _build_visuals() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	fallback_rig = Node3D.new()
	fallback_rig.name = "ProceduralRig"
	visual_root.add_child(fallback_rig)

	var armor_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.34, 0.44), 0.55)
	var cloak_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.28, 0.22), 0.85)
	var gold_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.67, 0.26), 0.35, 0.65)
	var skin_mat: StandardMaterial3D = _make_mat(Color(0.88, 0.72, 0.58), 0.7)

	body_mesh = MeshInstance3D.new()
	var torso: CapsuleMesh = CapsuleMesh.new()
	torso.radius = 0.36
	torso.height = 1.25
	body_mesh.mesh = torso
	body_mesh.material_override = armor_mat
	body_mesh.position = Vector3(0.0, 0.92, 0.0)
	fallback_rig.add_child(body_mesh)

	for side in [-1.0, 1.0]:
		var pauldron: MeshInstance3D = MeshInstance3D.new()
		var pbox: BoxMesh = BoxMesh.new()
		pbox.size = Vector3(0.32, 0.26, 0.34)
		pauldron.mesh = pbox
		pauldron.material_override = gold_mat
		pauldron.position = Vector3(side * 0.42, 1.28, 0.0)
		fallback_rig.add_child(pauldron)

	cloak_mesh = MeshInstance3D.new()
	var cbox: BoxMesh = BoxMesh.new()
	cbox.size = Vector3(0.76, 1.15, 0.12)
	cloak_mesh.mesh = cbox
	cloak_mesh.material_override = cloak_mat
	cloak_mesh.position = Vector3(0.0, 0.92, 0.36)
	cloak_mesh.rotation_degrees = Vector3(10.0, 0.0, 0.0)
	fallback_rig.add_child(cloak_mesh)

	var head: MeshInstance3D = MeshInstance3D.new()
	var hmesh: SphereMesh = SphereMesh.new()
	hmesh.radius = 0.24
	hmesh.height = 0.48
	head.mesh = hmesh
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.68, 0.0)
	fallback_rig.add_child(head)

	# Load bundled CC0 KayKit Knight animated model
	var info: Dictionary = ModelLoader.attach_character_glb(visual_root, "res://assets/models/player.glb", fallback_rig, Vector3(0.95, 0.95, 0.95))
	if not info.is_empty():
		using_kaykit_model = true
		char_model = info.get("model") as Node3D
		char_anim = info.get("anim") as AnimationPlayer
		char_skeleton = info.get("skeleton") as Skeleton3D
		hand_weapon_holder = Node3D.new()
		ModelLoader.attach_to_bone(char_skeleton, ["handslot.r", "hand.r"], hand_weapon_holder)
		hand_shield_holder = Node3D.new()
		ModelLoader.attach_to_bone(char_skeleton, ["handslot.l", "hand.l"], hand_shield_holder)
		current_shield_model = ModelLoader.try_attach_prop(hand_shield_holder, SHIELD_GLTF)
		if current_shield_model != null:
			current_shield_model.visible = false
		ModelLoader.play_anim(char_anim, ["Idle"], 0.1)

	# Weapon pivot & markers (used by fallback mesh AND ribbon trail!)
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0.48, 1.08, -0.15)
	visual_root.add_child(weapon_pivot)

	blade_mat = _make_mat(Color(0.8, 0.84, 0.9), 0.25, 0.8)
	blade_mesh = MeshInstance3D.new()
	var bmesh: BoxMesh = BoxMesh.new()
	bmesh.size = Vector3(0.13, 0.06, 1.45)
	blade_mesh.mesh = bmesh
	blade_mesh.material_override = blade_mat
	blade_mesh.position = Vector3(0.0, 0.0, -0.98)
	blade_mesh.visible = not using_kaykit_model
	weapon_pivot.add_child(blade_mesh)

	blade_base_marker = Node3D.new()
	blade_base_marker.position = Vector3(0.0, 0.0, -0.3)
	weapon_pivot.add_child(blade_base_marker)

	blade_tip_marker = Node3D.new()
	blade_tip_marker.position = Vector3(0.0, 0.0, -1.7)
	weapon_pivot.add_child(blade_tip_marker)

	ribbon_trail = WeaponRibbonTrail.new()
	ribbon_trail.base_marker = blade_base_marker
	ribbon_trail.tip_marker = blade_tip_marker
	add_child(ribbon_trail)

	# Enshrouded-style Glider Wings
	glider_mesh = Node3D.new()
	glider_mesh.position = Vector3(0.0, 2.05, 0.1)
	glider_mesh.visible = false
	var wing_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.74, 0.34), 0.65)
	for side in [-1.0, 1.0]:
		var wing: MeshInstance3D = MeshInstance3D.new()
		var wbox: BoxMesh = BoxMesh.new()
		wbox.size = Vector3(1.65, 0.07, 0.85)
		wing.mesh = wbox
		wing.material_override = wing_mat
		wing.position = Vector3(side * 0.88, 0.0, 0.0)
		wing.rotation_degrees = Vector3(0.0, side * -12.0, side * 8.0)
		glider_mesh.add_child(wing)
	visual_root.add_child(glider_mesh)

	# Frost Ward sphere aura
	ward_mesh = MeshInstance3D.new()
	var wsph: SphereMesh = SphereMesh.new()
	wsph.radius = 1.05
	wsph.height = 2.1
	ward_mesh.mesh = wsph
	var wmat: StandardMaterial3D = StandardMaterial3D.new()
	wmat.albedo_color = Color(0.32, 0.78, 1.0, 0.25)
	wmat.emission_enabled = true
	wmat.emission = Color(0.25, 0.68, 1.0)
	wmat.emission_energy_multiplier = 1.3
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ward_mesh.material_override = wmat
	ward_mesh.position = Vector3(0.0, 1.05, 0.0)
	ward_mesh.visible = false
	visual_root.add_child(ward_mesh)

	# Parry gold ring aura
	parry_mesh = MeshInstance3D.new()
	var ptor: TorusMesh = TorusMesh.new()
	ptor.inner_radius = 0.6
	ptor.outer_radius = 0.78
	parry_mesh.mesh = ptor
	var pmat: StandardMaterial3D = _make_mat(Color(1.0, 0.86, 0.35), 0.25, 0.6)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.78, 0.25)
	pmat.emission_energy_multiplier = 2.2
	parry_mesh.material_override = pmat
	parry_mesh.position = Vector3(0.0, 1.15, -0.75)
	parry_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	parry_mesh.visible = false
	visual_root.add_child(parry_mesh)

	# Brief Rune burst flash
	rune_flash_mesh = MeshInstance3D.new()
	var rtor: TorusMesh = TorusMesh.new()
	rtor.inner_radius = 1.0
	rtor.outer_radius = 2.3
	rune_flash_mesh.mesh = rtor
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.48, 0.16, 0.55)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.42, 0.12)
	rmat.emission_energy_multiplier = 2.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rune_flash_mesh.material_override = rmat
	rune_flash_mesh.position = Vector3(0.0, 0.9, -1.6)
	rune_flash_mesh.visible = false
	visual_root.add_child(rune_flash_mesh)


func _build_lock_reticle() -> void:
	lock_reticle = MeshInstance3D.new()
	lock_reticle.top_level = true
	var diamond: BoxMesh = BoxMesh.new()
	diamond.size = Vector3(0.32, 0.32, 0.32)
	lock_reticle.mesh = diamond
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color(1.0, 0.86, 0.25)
	dmat.no_depth_test = true
	lock_reticle.material_override = dmat
	lock_reticle.visible = false
	add_child(lock_reticle)


func _build_hitbox() -> void:
	hitbox_area = Area3D.new()
	hitbox_area.name = "WeaponHitbox"
	hitbox_area.monitoring = true
	hitbox_area.monitorable = false
	hitbox_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.9, 1.6, 2.5)
	hitbox_shape.shape = box
	hitbox_area.add_child(hitbox_shape)
	hitbox_area.position = Vector3(0.0, 1.0, -1.55)
	visual_root.add_child(hitbox_area)


func _build_ghost_preview() -> void:
	build_ghost = MeshInstance3D.new()
	build_ghost.top_level = true
	build_ghost_mat = StandardMaterial3D.new()
	build_ghost_mat.albedo_color = Color(0.35, 0.95, 0.55, 0.48)
	build_ghost_mat.emission_enabled = true
	build_ghost_mat.emission = Color(0.3, 0.9, 0.5)
	build_ghost_mat.emission_energy_multiplier = 0.8
	build_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	build_ghost.material_override = build_ghost_mat
	build_ghost.visible = false
	add_child(build_ghost)


func _apply_weapon_visuals() -> void:
	if equipped_weapon == null:
		return
	if blade_mesh != null:
		var bmesh: BoxMesh = BoxMesh.new()
		bmesh.size = Vector3(equipped_weapon.blade_width, 0.07, equipped_weapon.blade_length)
		blade_mesh.mesh = bmesh
		blade_mesh.position = Vector3(0.0, 0.0, -0.25 - equipped_weapon.blade_length * 0.5)
	if blade_tip_marker != null:
		blade_tip_marker.position = Vector3(0.0, 0.0, -0.25 - equipped_weapon.blade_length)

	if using_kaykit_model and hand_weapon_holder != null:
		if current_weapon_model != null and is_instance_valid(current_weapon_model):
			current_weapon_model.queue_free()
			current_weapon_model = null
		var gltf_path: String = str(WEAPON_GLTF_MAP.get(equipped_weapon.id, WEAPON_GLTF_MAP["iron_longsword"]))
		current_weapon_model = ModelLoader.try_attach_prop(hand_weapon_holder, gltf_path)

	_update_blade_material()

	if hitbox_shape != null and hitbox_shape.shape is BoxShape3D:
		var box: BoxShape3D = hitbox_shape.shape as BoxShape3D
		box.size = Vector3(1.85, 1.65, equipped_weapon.reach)
		hitbox_area.position = Vector3(0.0, 1.0, -equipped_weapon.reach * 0.55)


func _update_blade_material() -> void:
	if equipped_weapon == null:
		return
	if oil_timer > 0.0:
		if blade_mat != null:
			blade_mat.albedo_color = Color(1.0, 0.55, 0.16)
			blade_mat.emission_enabled = true
			blade_mat.emission = Color(1.0, 0.36, 0.08)
			blade_mat.emission_energy_multiplier = 2.0
		if current_weapon_model != null:
			ModelLoader.set_model_emission(current_weapon_model, true, Color(1.0, 0.45, 0.12), 1.6)
		if ribbon_trail != null:
			ribbon_trail.set_trail_color(Color(1.0, 0.48, 0.12, 0.92))
	else:
		if blade_mat != null:
			blade_mat.albedo_color = equipped_weapon.blade_color
			blade_mat.emission_enabled = false
		if current_weapon_model != null:
			ModelLoader.set_model_emission(current_weapon_model, false)
		if ribbon_trail != null:
			var c: Color = equipped_weapon.blade_color.lightened(0.25)
			if equipped_weapon.element_tag == "shadow":
				c = Color(0.68, 0.36, 1.0)
			ribbon_trail.set_trail_color(Color(c.r, c.g, c.b, 0.78))


func _make_mat(color: Color, roughness: float = 0.7, metallic: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		add_camera_look(mm.relative * camera_sensitivity)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_MIDDLE:
			mouse_captured = not mouse_captured
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_captured else Input.MOUSE_MODE_VISIBLE


func add_camera_look(delta: Vector2) -> void:
	if locked_target != null:
		return
	cam_yaw -= delta.x * camera_sensitivity_multiplier
	cam_pitch = clampf(cam_pitch - delta.y * camera_sensitivity_multiplier, -1.05, 0.35)


func add_camera_shake(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	if slowmo_timer > 0.0:
		slowmo_timer -= delta / maxf(Engine.time_scale, 0.05)
		if slowmo_timer <= 0.0:
			slowmo_timer = 0.0
			Engine.time_scale = 1.0

	anim_time += delta
	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	_update_timers(delta)
	_update_camera(delta)
	_update_procedural_anim(delta)
	_handle_global_actions()

	if build_mode:
		_update_build_ghost()

	if state == State.DEAD:
		velocity = Vector3.ZERO
		if ribbon_trail != null:
			ribbon_trail.emitting = false
		if state_timer <= 0.0:
			_respawn_at_hearth()
		return

	_capture_input_buffer()
	_process_state(delta)
	move_and_slide()

	if ribbon_trail != null:
		ribbon_trail.emitting = (state == State.ATTACK and hitbox_active)

	if hitbox_active:
		_check_melee_hits()

	_update_prompts()
	stats_emit_timer -= delta
	if stats_emit_timer <= 0.0:
		stats_emit_timer = 0.08
		_emit_stats()


func _update_procedural_anim(delta: float) -> void:
	if current_shield_model != null:
		current_shield_model.visible = (state == State.PARRY)

	if not using_kaykit_model:
		if cloak_mesh != null:
			var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
			var target_cloak_x: float = 0.16 + minf(0.45, horiz_speed * 0.06) + sin(anim_time * (8.0 if state == State.GLIDE else 4.2)) * (0.14 if horiz_speed > 0.5 else 0.03)
			if state == State.GLIDE:
				target_cloak_x = 0.92 + sin(anim_time * 10.0) * 0.08
			cloak_mesh.rotation.x = lerpf(cloak_mesh.rotation.x, target_cloak_x, minf(1.0, delta * 10.0))


func _update_timers(delta: float) -> void:
	if state_timer > 0.0:
		state_timer -= delta
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
	if parry_window_timer > 0.0:
		parry_window_timer -= delta
	if rune_cooldown_timer > 0.0:
		rune_cooldown_timer -= delta
	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_step = 0
	if buffer_timer > 0.0:
		buffer_timer -= delta
		if buffer_timer <= 0.0:
			buffered_action = ""
	if oil_timer > 0.0:
		oil_timer -= delta
		if oil_timer <= 0.0:
			oil_timer = 0.0
			_update_blade_material()
			_emit_loadout()
			GameEvents.toast_message.emit("Flame Oil faded", Color(0.85, 0.6, 0.3))
	if rested_timer > 0.0:
		rested_timer -= delta
		if rested_timer < 0.0:
			rested_timer = 0.0
	if rune_flash_timer > 0.0:
		rune_flash_timer -= delta
		if rune_flash_mesh != null:
			rune_flash_mesh.visible = true
			var s: float = 1.0 + (0.28 - rune_flash_timer) * 4.5
			rune_flash_mesh.scale = Vector3(s, 1.0, s)
			if rune_flash_timer <= 0.0:
				rune_flash_mesh.visible = false

	if stamina_regen_delay > 0.0:
		stamina_regen_delay -= delta
	else:
		var regen_mult: float = 1.35 if rested_timer > 0.0 else 1.0
		stamina = minf(max_stamina, stamina + 28.0 * regen_mult * delta)
	focus = minf(max_focus, focus + 11.0 * delta)

	if ward_mesh != null:
		ward_mesh.visible = frost_ward_charges > 0
	if parry_mesh != null:
		parry_mesh.visible = state == State.PARRY
	if glider_mesh != null:
		glider_mesh.visible = state == State.GLIDE


func _update_camera(delta: float) -> void:
	var look_vec: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if look_vec.length_squared() > 0.001 and locked_target == null:
		cam_yaw -= look_vec.x * 2.4 * camera_sensitivity_multiplier * delta
		cam_pitch = clampf(cam_pitch - look_vec.y * 1.8 * camera_sensitivity_multiplier * delta, -1.05, 0.35)

	if locked_target != null:
		if not is_instance_valid(locked_target) or (locked_target.has_method("is_alive") and not bool(locked_target.call("is_alive"))):
			locked_target = null
			GameEvents.enemy_target_cleared.emit()
		else:
			var to_enemy: Vector3 = locked_target.global_position - global_position
			var flat: Vector3 = Vector3(to_enemy.x, 0.0, to_enemy.z)
			if flat.length_squared() > 0.001:
				var target_yaw: float = atan2(-flat.x, -flat.z)
				cam_yaw = lerp_angle(cam_yaw, target_yaw, minf(1.0, delta * 9.0))
			cam_pitch = lerpf(cam_pitch, -0.26, minf(1.0, delta * 6.0))
			if locked_target.has_method("emit_target_hud"):
				locked_target.call("emit_target_hud")

	if lock_reticle != null:
		if locked_target != null and is_instance_valid(locked_target):
			lock_reticle.visible = true
			lock_reticle.global_position = locked_target.global_position + Vector3(0.0, 2.8 + sin(anim_time * 5.0) * 0.14, 0.0)
			lock_reticle.rotation = Vector3(0.7, anim_time * 3.0, 0.7)
		else:
			lock_reticle.visible = false

	if spring_arm != null:
		var target_len: float = 7.6 if (locked_target != null or state == State.GLIDE) else 6.2
		spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, minf(1.0, delta * 4.5))

	if camera != null:
		if shake_trauma > 0.0:
			shake_trauma = maxf(0.0, shake_trauma - delta * 2.4)
			var mag: float = shake_trauma * shake_trauma * 0.34
			camera.h_offset = randf_range(-mag, mag)
			camera.v_offset = randf_range(-mag, mag)
		else:
			camera.h_offset = 0.0
			camera.v_offset = 0.0

	if cam_pivot != null:
		cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0.0)


func _handle_global_actions() -> void:
	if Input.is_action_just_pressed("lock_on"):
		_toggle_lock_on()
	if Input.is_action_just_pressed("toggle_build"):
		_toggle_build_mode()
	if Input.is_action_just_pressed("cycle_build_piece"):
		if build_mode:
			build_piece_index = (build_piece_index + 1) % BUILD_TYPES.size()
			_update_ghost_mesh()
			SoundManager.play("ui_click")
			GameEvents.build_mode_changed.emit(true, _get_build_label(BUILD_TYPES[build_piece_index]))
	if Input.is_action_just_pressed("rotate_build") and build_mode:
		build_rot_y += PI * 0.5
		SoundManager.play("ui_click")
	if Input.is_action_just_pressed("dismantle_build") and build_mode:
		_dismantle_nearest_piece()
	if Input.is_action_just_pressed("toggle_codex"):
		SoundManager.play("ui_click")
		GameEvents.codex_toggle_requested.emit()
	if Input.is_action_just_pressed("swap_weapon"):
		swap_weapon()
	if Input.is_action_just_pressed("swap_rune"):
		swap_rune()
	if Input.is_action_just_pressed("apply_oil"):
		_try_apply_oil()
	if Input.is_action_just_pressed("use_potion"):
		_try_use_potion()
	if Input.is_action_just_pressed("interact"):
		if build_mode:
			_place_build_piece()
		else:
			_try_interact()


func _capture_input_buffer() -> void:
	if build_mode:
		if Input.is_action_just_pressed("attack_light"):
			_place_build_piece()
		return
	if Input.is_action_just_pressed("attack_light"):
		buffered_action = "attack_light"
		buffer_timer = 0.18
	elif Input.is_action_just_pressed("attack_heavy"):
		buffered_action = "attack_heavy"
		buffer_timer = 0.18
	elif Input.is_action_just_pressed("dodge"):
		buffered_action = "dodge"
		buffer_timer = 0.18
	elif Input.is_action_just_pressed("parry"):
		buffered_action = "parry"
		buffer_timer = 0.18
	elif Input.is_action_just_pressed("cast_rune"):
		buffered_action = "cast_rune"
		buffer_timer = 0.18


func _consume_buffer() -> String:
	var act: String = buffered_action
	buffered_action = ""
	buffer_timer = 0.0
	return act


func _get_move_direction() -> Vector3:
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_vec.length_squared() < 0.001:
		return Vector3.ZERO
	var cam_basis: Basis = Basis(Vector3.UP, cam_yaw)
	var forward: Vector3 = -cam_basis.z
	var right: Vector3 = cam_basis.x
	var dir: Vector3 = (right * input_vec.x - forward * input_vec.y)
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
	return dir


func _face_direction(dir: Vector3, delta: float, turn_speed: float = 14.0) -> void:
	if visual_root == null:
		return
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.001:
		var target_yaw: float = atan2(-flat.x, -flat.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, delta * turn_speed))


func _process_state(delta: float) -> void:
	match state:
		State.LOCOMOTION:
			_state_locomotion(delta)
		State.ATTACK:
			_state_attack(delta)
		State.DODGE:
			_state_dodge(delta)
		State.PARRY:
			_state_parry(delta)
		State.CAST_RUNE:
			_state_cast_rune(delta)
		State.STAGGERED:
			_state_staggered(delta)
		State.GLIDE:
			_state_glide(delta)


func _state_locomotion(delta: float) -> void:
	hitbox_active = false
	var dir: Vector3 = _get_move_direction()

	if buffered_action != "":
		if _try_start_buffered_action(dir):
			return

	var horiz_speed: float = move_speed * (1.08 if rested_timer > 0.0 else 1.0)
	velocity.x = lerpf(velocity.x, dir.x * horiz_speed, minf(1.0, delta * 12.0))
	velocity.z = lerpf(velocity.z, dir.z * horiz_speed, minf(1.0, delta * 12.0))

	if locked_target != null and is_instance_valid(locked_target):
		var to_enemy: Vector3 = locked_target.global_position - global_position
		_face_direction(to_enemy, delta, 14.0)
	elif dir.length_squared() > 0.001:
		_face_direction(dir, delta, 12.0)

	if not is_on_floor():
		velocity.y -= gravity * delta
		ModelLoader.play_anim(char_anim, ["Jump_Idle", "Jump_Start"], 0.12)
		if Input.is_action_just_pressed("jump") and velocity.y < 1.5 and stamina > 8.0:
			state = State.GLIDE
			SoundManager.play("dodge_whoosh", 0.05, -6.0)
			GameEvents.toast_message.emit("Glider open", Color(0.95, 0.8, 0.4))
			return
	else:
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
			ModelLoader.play_anim(char_anim, ["Jump_Start"], 0.08, 1.3, true)
		elif Vector2(velocity.x, velocity.z).length() > 0.85:
			ModelLoader.play_anim(char_anim, ["Running_A", "Walking_A"], 0.12, 1.1)
			footstep_timer -= delta
			if footstep_timer <= 0.0 and Vector2(velocity.x, velocity.z).length() > 1.2:
				footstep_timer = 0.34
				var on_stone: bool = (global_position.z < -8.0 or Vector2(global_position.x, global_position.z - 22.0).length() < 6.8)
				SoundManager.play_footstep("stone" if on_stone else "grass")
		else:
			ModelLoader.play_anim(char_anim, ["Idle"], 0.16)
			footstep_timer = 0.08

	if weapon_pivot != null:
		weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3(0.0, 0.0, 0.0), minf(1.0, delta * 12.0))


func _try_start_buffered_action(dir: Vector3) -> bool:
	var act: String = buffered_action
	if act == "dodge":
		if stamina >= 18.0:
			_consume_buffer()
			_start_dodge(dir)
			return true
	elif act == "parry":
		if stamina >= 10.0:
			_consume_buffer()
			_start_parry()
			return true
	elif act == "cast_rune":
		if equipped_rune != null and rune_cooldown_timer <= 0.0 and focus >= equipped_rune.mana_cost:
			_consume_buffer()
			_start_cast_rune(dir)
			return true
		elif rune_cooldown_timer > 0.0:
			_consume_buffer()
			GameEvents.toast_message.emit("Rune recharging...", Color(0.55, 0.72, 1.0))
	elif act == "attack_light":
		if equipped_weapon != null and stamina >= equipped_weapon.stamina_cost:
			_consume_buffer()
			_start_attack(false, dir)
			return true
	elif act == "attack_heavy":
		if equipped_weapon != null and stamina >= equipped_weapon.stamina_cost * 1.45:
			_consume_buffer()
			_start_attack(true, dir)
			return true
	return false


func _start_attack(is_heavy: bool, dir: Vector3) -> void:
	state = State.ATTACK
	current_attack_is_heavy = is_heavy
	hit_targets.clear()
	hitbox_active = false

	var base_cost: float = equipped_weapon.stamina_cost if equipped_weapon != null else 15.0
	var base_dur: float = equipped_weapon.attack_duration if equipped_weapon != null else 0.4
	var max_combo: int = equipped_weapon.combo_count if equipped_weapon != null else 3

	stamina = maxf(0.0, stamina - (base_cost * 1.45 if is_heavy else base_cost))
	stamina_regen_delay = 0.45

	if is_heavy:
		current_attack_duration = base_dur * 1.45
		combo_step = 0
		SoundManager.play("swing_heavy")
		if equipped_weapon != null and equipped_weapon.id == "warden_greataxe":
			ModelLoader.play_anim(char_anim, ["2H_Melee_Attack_Chop"], 0.08, 1.25, true)
		else:
			ModelLoader.play_anim(char_anim, ["2H_Melee_Attack_Chop", "1H_Melee_Attack_Chop"], 0.08, 1.3, true)
	else:
		current_attack_duration = base_dur
		combo_step = (combo_step % max_combo) + 1
		SoundManager.play("swing_light")
		if equipped_weapon != null and equipped_weapon.id == "warden_greataxe":
			ModelLoader.play_anim(char_anim, ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop"], 0.08, 1.45, true)
		elif equipped_weapon != null and equipped_weapon.id == "shadow_daggers":
			ModelLoader.play_anim(char_anim, ["Dualwield_Melee_Attack_Slice", "Dualwield_Melee_Attack_Stab", "1H_Melee_Attack_Stab"], 0.06, 1.75, true)
		else:
			var anim_name: String = "1H_Melee_Attack_Slice_Diagonal" if (combo_step % 2 == 1) else "1H_Melee_Attack_Slice_Horizontal"
			ModelLoader.play_anim(char_anim, [anim_name, "1H_Melee_Attack_Chop"], 0.06, 1.55, true)

	combo_reset_timer = 1.15
	state_timer = current_attack_duration

	if locked_target != null and is_instance_valid(locked_target):
		var to_e: Vector3 = locked_target.global_position - global_position
		var flat: Vector3 = Vector3(to_e.x, 0.0, to_e.z)
		if flat.length_squared() > 0.001:
			visual_root.rotation.y = atan2(-flat.x, -flat.z)
	elif dir.length_squared() > 0.001:
		visual_root.rotation.y = atan2(-dir.x, -dir.z)

	var lunge_dir: Vector3 = -visual_root.global_transform.basis.z
	var lunge_speed: float = 4.8 if is_heavy else 3.4
	if is_heavy and equipped_weapon != null and equipped_weapon.id == "shadow_daggers":
		lunge_speed = 7.8
		invulnerable_timer = maxf(invulnerable_timer, 0.18)
	velocity.x = lunge_dir.x * lunge_speed
	velocity.z = lunge_dir.z * lunge_speed


func _state_attack(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))

	var progress: float = 1.0 - clampf(state_timer / maxf(current_attack_duration, 0.01), 0.0, 1.0)
	hitbox_active = progress >= 0.25 and progress <= 0.72

	if weapon_pivot != null:
		if current_attack_is_heavy:
			var pitch_ang: float = lerpf(1.3, -1.25, clampf((progress - 0.15) / 0.5, 0.0, 1.0))
			weapon_pivot.rotation = Vector3(pitch_ang, 0.0, 0.0)
		else:
			var swing_dir: float = 1.0 if (combo_step % 2 == 1) else -1.0
			var yaw_ang: float = lerpf(1.2 * swing_dir, -1.35 * swing_dir, clampf((progress - 0.12) / 0.55, 0.0, 1.0))
			weapon_pivot.rotation = Vector3(-0.15, yaw_ang, 0.0)

	if progress >= 0.8 and buffered_action != "":
		var dir: Vector3 = _get_move_direction()
		if _try_start_buffered_action(dir):
			hitbox_active = false
			return

	if state_timer <= 0.0:
		hitbox_active = false
		state = State.LOCOMOTION


func _check_melee_hits() -> void:
	if hitbox_area == null or equipped_weapon == null:
		return
	var bodies: Array[Node3D] = hitbox_area.get_overlapping_bodies()
	for body in bodies:
		if body == self or hit_targets.has(body):
			continue

		if body.is_in_group("destructibles") and body.has_method("smash"):
			hit_targets.append(body)
			body.call("smash", self)
			add_camera_shake(0.14)
			continue

		if body.is_in_group("gatherables") and body.has_method("harvest"):
			hit_targets.append(body)
			body.call("harvest", self)
			add_camera_shake(0.16)
			continue

		if not body.is_in_group("enemies"):
			continue
		if body.has_method("is_alive") and not bool(body.call("is_alive")):
			continue
		hit_targets.append(body)

		var mastery_lvl: int = SaveManager.get_weapon_mastery_level(equipped_weapon.id)
		var upgrade_tier: int = SaveManager.get_weapon_upgrade(equipped_weapon.id)
		var dmg: float = equipped_weapon.damage * (1.0 + (mastery_lvl - 1) * 0.08 + float(upgrade_tier) * 0.15)
		var poise: float = equipped_weapon.poise_damage
		if current_attack_is_heavy:
			dmg *= 1.55
			poise *= 1.75
		if oil_timer > 0.0:
			dmg += 8.0

		var is_riposte: bool = (body.has_method("is_staggered") and bool(body.call("is_staggered")))
		if is_riposte:
			dmg *= 2.4
			SoundManager.play("riposte_crit", 0.04, -1.0)
			VfxManager.spawn_shockwave(body.global_position + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.88, 0.28), 4.8, 0.45)
			VfxManager.spawn_damage_number(body.global_position + Vector3(0.0, 3.2, 0.0), "RIPOSTE!", Color(1.0, 0.9, 0.3), 58)
			add_camera_shake(0.55)
			Engine.time_scale = 0.38
			slowmo_timer = 0.15
		else:
			SoundManager.play("hit_impact")
			add_camera_shake(0.28 if current_attack_is_heavy else 0.15)

		if current_attack_is_heavy and equipped_weapon.id == "warden_greataxe":
			VfxManager.spawn_shockwave(body.global_position + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.62, 0.24), 3.4, 0.35)

		if SaveManager.get_equipped_talisman() == "warden_signet" and (current_attack_is_heavy or is_riposte):
			hp = minf(max_hp, hp + 10.0)
			stamina = minf(max_stamina, stamina + 15.0)
			VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.2, 0.0), "+10 HP", Color(0.36, 0.96, 0.52), 34)

		var elem: String = "fire" if oil_timer > 0.0 else equipped_weapon.element_tag
		var status_to_apply: String = "burning" if oil_timer > 0.0 else ""

		if body.has_method("receive_damage"):
			body.call("receive_damage", dmg, poise, elem, current_attack_is_heavy, status_to_apply, self)

		var old_lvl: int = mastery_lvl
		SaveManager.add_weapon_mastery_xp(equipped_weapon.id, 18 if current_attack_is_heavy else 10)
		var new_lvl: int = SaveManager.get_weapon_mastery_level(equipped_weapon.id)
		if new_lvl > old_lvl:
			SaveManager.save_character()
			SoundManager.play("discovery_chime")
			GameEvents.discovery_unlocked.emit(
				"%s Mastery Lv.%d" % [equipped_weapon.display_name, new_lvl],
				"Damage increased +8%"
			)

		hitstop_timer = 0.05 if (current_attack_is_heavy or is_riposte) else 0.025


func _start_dodge(dir: Vector3) -> void:
	state = State.DODGE
	state_timer = 0.34
	invulnerable_timer = 0.28
	stamina = maxf(0.0, stamina - 18.0)
	stamina_regen_delay = 0.4
	SoundManager.play("dodge_whoosh")
	ModelLoader.play_anim(char_anim, ["Dodge_Forward", "Jump_Start"], 0.05, 1.5, true)
	var dodge_dir: Vector3 = dir
	if dodge_dir.length_squared() < 0.001:
		dodge_dir = -visual_root.global_transform.basis.z
	visual_root.rotation.y = atan2(-dodge_dir.x, -dodge_dir.z)
	velocity.x = dodge_dir.x * dodge_speed
	velocity.z = dodge_dir.z * dodge_speed


func _state_dodge(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 3.5))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 3.5))
	if not using_kaykit_model and visual_root != null:
		visual_root.rotation.x = sin((state_timer / 0.34) * PI) * -0.45
	if state_timer <= 0.0:
		if visual_root != null:
			visual_root.rotation.x = 0.0
		state = State.LOCOMOTION


func _start_parry() -> void:
	state = State.PARRY
	state_timer = 0.34
	parry_window_timer = 0.28
	stamina = maxf(0.0, stamina - 10.0)
	stamina_regen_delay = 0.35
	velocity.x = 0.0
	velocity.z = 0.0
	SoundManager.play("swing_light", 0.12, -8.0)
	ModelLoader.play_anim(char_anim, ["Blocking", "Block"], 0.06, 1.4, true)


func _state_parry(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if state_timer <= 0.0:
		state = State.LOCOMOTION


func _start_cast_rune(dir: Vector3) -> void:
	if equipped_rune == null:
		return
	state = State.CAST_RUNE
	state_timer = 0.32
	focus = maxf(0.0, focus - equipped_rune.mana_cost)
	rune_cooldown_timer = equipped_rune.cooldown

	if locked_target != null and is_instance_valid(locked_target):
		var to_e: Vector3 = locked_target.global_position - global_position
		var flat: Vector3 = Vector3(to_e.x, 0.0, to_e.z)
		if flat.length_squared() > 0.001:
			visual_root.rotation.y = atan2(-flat.x, -flat.z)
	elif dir.length_squared() > 0.001:
		visual_root.rotation.y = atan2(-dir.x, -dir.z)

	ModelLoader.play_anim(char_anim, ["Spellcast_Shoot", "Spellcast_Raise"], 0.06, 1.5, true)

	if rune_flash_mesh != null:
		var rmat: StandardMaterial3D = rune_flash_mesh.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color = Color(equipped_rune.rune_color.r, equipped_rune.rune_color.g, equipped_rune.rune_color.b, 0.55)
			rmat.emission = equipped_rune.rune_color
		rune_flash_timer = 0.28

	var effect: String = equipped_rune.effect_type
	var range_dist: float = 5.6
	if effect == "frost_ward":
		frost_ward_charges = 1
		range_dist = 4.6
		SoundManager.play("rune_frost")
		GameEvents.toast_message.emit("Frost Ward active", equipped_rune.rune_color)
	elif effect == "gale_dash":
		var dash_dir: Vector3 = -visual_root.global_transform.basis.z
		velocity.x = dash_dir.x * 13.5
		velocity.z = dash_dir.z * 13.5
		invulnerable_timer = 0.22
		range_dist = 5.0
		SoundManager.play("rune_wind")
	else:
		SoundManager.play("rune_fire")

	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.1, 0.0), equipped_rune.rune_color, 18, 6.4)
	VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.35, 0.0), equipped_rune.rune_color, range_dist * 0.9, 0.42)
	add_camera_shake(0.24)

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for node in enemies:
		if not (node is Node3D):
			continue
		var enemy: Node3D = node as Node3D
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= range_dist:
			var status_apply: String = ""
			if effect == "flame_wave":
				status_apply = "burning"
			elif effect == "frost_ward":
				status_apply = "chilled"
			if enemy.has_method("receive_rune_hit"):
				enemy.call("receive_rune_hit", equipped_rune, status_apply, self)


func _state_cast_rune(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 5.0))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 5.0))
	if state_timer <= 0.0:
		state = State.LOCOMOTION


func _state_staggered(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
	if state_timer <= 0.0:
		state = State.LOCOMOTION


func _state_glide(delta: float) -> void:
	var dir: Vector3 = _get_move_direction()
	var glide_speed: float = 8.6
	var forward_dir: Vector3 = dir
	if forward_dir.length_squared() < 0.001:
		forward_dir = -visual_root.global_transform.basis.z
	_face_direction(forward_dir, delta, 8.0)
	ModelLoader.play_anim(char_anim, ["Jump_Idle"], 0.14)

	velocity.x = lerpf(velocity.x, forward_dir.x * glide_speed, minf(1.0, delta * 4.0))
	velocity.z = lerpf(velocity.z, forward_dir.z * glide_speed, minf(1.0, delta * 4.0))
	velocity.y = maxf(velocity.y - gravity * 0.25 * delta, -2.1)

	var drain: float = 3.25 if SaveManager.get_equipped_talisman() == "frost_feather" else 6.5
	stamina = maxf(0.0, stamina - drain * delta)
	stamina_regen_delay = 0.2

	if is_on_floor() or stamina <= 0.5 or Input.is_action_just_pressed("jump"):
		var landed: bool = is_on_floor()
		state = State.LOCOMOTION
		if landed and SaveManager.get_equipped_talisman() == "frost_feather":
			_trigger_frost_nova()


func _trigger_frost_nova() -> void:
	SoundManager.play("rune_frost")
	VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.25, 0.0), Color(0.38, 0.85, 1.0), 4.2, 0.44)
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.7, 0.0), Color(0.42, 0.88, 1.0), 20, 6.2)
	add_camera_shake(0.28)
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is Node3D and global_position.distance_to((node as Node3D).global_position) <= 4.0:
			if node.has_method("receive_damage"):
				node.call("receive_damage", 24.0, 22.0, "frost", false, "chilled", self)


func is_parry_active() -> bool:
	return state == State.PARRY and parry_window_timer > 0.0


func receive_attack(
	damage: float,
	_poise_damage: float,
	attacker: Node3D,
	_element_tag: String = "physical",
	is_unblockable: bool = false
) -> void:
	if state == State.DEAD:
		return

	if invulnerable_timer > 0.0:
		GameEvents.toast_message.emit("DODGED!", Color(0.5, 0.92, 0.6))
		return

	if is_parry_active():
		if is_unblockable:
			GameEvents.toast_message.emit("UNBLOCKABLE! Dodge red slams!", Color(1.0, 0.28, 0.24))
		else:
			parry_window_timer = 0.0
			hitstop_timer = 0.06
			add_camera_shake(0.45)
			SoundManager.play("parry_clang", 0.04, -2.0)
			VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.2, -0.5), Color(1.0, 0.88, 0.28), 22, 7.8)
			VfxManager.spawn_shockwave(global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.86, 0.22), 3.6, 0.34)
			GameEvents.toast_message.emit("PERFECT PARRY!", Color(1.0, 0.85, 0.28))
			if SaveManager.get_equipped_talisman() == "ember_crest":
				oil_timer = maxf(oil_timer, 10.0)
				focus = minf(max_focus, focus + 25.0)
				_update_blade_material()
				_emit_loadout()
				GameEvents.toast_message.emit("Ember Crest ignited blade! (+25 Focus)", Color(1.0, 0.56, 0.16))
			if attacker != null and attacker.has_method("on_parried"):
				attacker.call("on_parried", 65.0)
			return

	if frost_ward_charges > 0:
		frost_ward_charges -= 1
		SoundManager.play("rune_frost")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.1, 0.0), Color(0.35, 0.84, 1.0), 16, 5.5)
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.8, 0.0), Color(0.35, 0.84, 1.0), 3.2, 0.35)
		GameEvents.toast_message.emit("Frost Ward absorbed hit!", Color(0.35, 0.82, 1.0))
		if attacker != null and attacker.has_method("apply_status"):
			attacker.call("apply_status", "chilled")
		return

	var hyper_armor: bool = (state == State.ATTACK and current_attack_is_heavy and equipped_weapon != null and equipped_weapon.id == "warden_greataxe")
	var final_dmg: float = damage * (0.5 if hyper_armor else 1.0)
	hp = maxf(0.0, hp - final_dmg)
	if not hyper_armor:
		state = State.STAGGERED
		state_timer = 0.26
		ModelLoader.play_anim(char_anim, ["Hit_A", "Hit_B"], 0.05, 1.4, true)
	else:
		GameEvents.toast_message.emit("HYPER-ARMOR!", Color(1.0, 0.72, 0.28))
	hitstop_timer = 0.03
	add_camera_shake(0.4)
	SoundManager.play("player_hurt")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.1, 0.0), Color(0.95, 0.22, 0.2), 10, 4.5)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.0, 0.0), "-%.0f" % final_dmg, Color(1.0, 0.3, 0.26), 46)

	if attacker != null:
		var push: Vector3 = global_position - attacker.global_position
		push.y = 0.0
		if push.length_squared() > 0.001:
			push = push.normalized()
			velocity.x = push.x * 5.0
			velocity.z = push.z * 5.0
	_emit_stats()

	if hp <= 0.0:
		_trigger_death("You fell in battle")


func _trigger_death(reason: String) -> void:
	state = State.DEAD
	state_timer = 2.0
	locked_target = null
	ModelLoader.play_anim(char_anim, ["Death_A", "Death_B"], 0.1, 1.0, true)
	GameEvents.enemy_target_cleared.emit()
	GameEvents.toast_message.emit("%s — returning to Hearth..." % reason, Color(0.95, 0.35, 0.3))


func _respawn_at_hearth() -> void:
	global_position = respawn_position
	velocity = Vector3.ZERO
	hp = max_hp
	stamina = max_stamina
	focus = max_focus
	flasks = maxi(flasks, 1)
	oils = maxi(oils, 1)
	state = State.LOCOMOTION
	ModelLoader.play_anim(char_anim, ["Idle"], 0.12)
	SoundManager.play("heal_chime")
	_emit_loadout()
	_emit_stats()
	GameEvents.toast_message.emit("Awakened at the Hearth", Color(1.0, 0.72, 0.3))


func on_shroud_expired() -> void:
	if state != State.DEAD:
		_trigger_death("Consumed by the Shroud")


func rest_at_hearth(comfort_level: int) -> void:
	hp = max_hp
	stamina = max_stamina
	focus = max_focus
	if comfort_level >= 3:
		flasks = max_flasks
		oils = max_oils
	else:
		flasks = maxi(flasks, 1)
		oils = maxi(oils, 1)
	rested_timer = 60.0 + float(comfort_level) * 30.0
	respawn_position = global_position + Vector3(0.0, 0.4, 0.0)
	SaveManager.save_character()
	SaveManager.save_world()
	SoundManager.play("heal_chime")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.76, 0.28), 16, 4.4)
	VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.3, 0.0), Color(1.0, 0.78, 0.3), 4.0, 0.5)
	GameEvents.comfort_changed.emit(comfort_level, rested_timer)
	_emit_loadout()
	_emit_stats()
	var refill_note: String = "Full Refill" if comfort_level >= 3 else "Comfort 3+ for full refill"
	GameEvents.toast_message.emit("Rested! Comfort Lv.%d · %s" % [comfort_level, refill_note], Color(1.0, 0.78, 0.32))


func brew_at_alchemy_table() -> void:
	var brewed: Array[String] = []
	if oils < max_oils and SaveManager.consume_materials({"emberbloom": 1}):
		oils += 1
		brewed.append("+1 Flame Oil")
	if flasks < max_flasks and SaveManager.consume_materials({"frostmoss": 1}):
		flasks += 1
		brewed.append("+1 Hearth Flask")
	if brewed.is_empty():
		if oils >= max_oils and flasks >= max_flasks:
			GameEvents.toast_message.emit("Flasks & Oils already full!", Color(0.75, 0.9, 0.75))
		else:
			GameEvents.toast_message.emit("Need Emberbloom (oil) or Frostmoss (flask)", Color(0.95, 0.65, 0.35))
		return
	SoundManager.play("heal_chime")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.1, 0.0), Color(0.45, 0.95, 0.68), 14, 4.5)
	_emit_loadout()
	GameEvents.toast_message.emit("Brewed %s!" % " & ".join(brewed), Color(0.45, 0.95, 0.68))


func upgrade_at_forge() -> void:
	if equipped_weapon == null:
		return
	var current_tier: int = SaveManager.get_weapon_upgrade(equipped_weapon.id)
	if current_tier >= 5:
		GameEvents.toast_message.emit("%s is already maxed (+5)!" % equipped_weapon.display_name, Color(1.0, 0.85, 0.35))
		return
	if not SaveManager.consume_materials(FORGE_UPGRADE_COST):
		GameEvents.toast_message.emit("Need 2 Stone & 1 Shroud Essence to forge", Color(0.95, 0.62, 0.32))
		return
	var new_tier: int = SaveManager.upgrade_weapon(equipped_weapon.id)
	SoundManager.play("parry_clang", 0.04, -2.0)
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.2, 0.0), Color(1.0, 0.78, 0.25), 22, 6.5)
	VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.3, 0.0), Color(1.0, 0.82, 0.28), 3.6, 0.42)
	_emit_loadout()
	GameEvents.discovery_unlocked.emit(
		"Forged: %s +%d!" % [equipped_weapon.display_name, new_tier],
		"Base damage increased +15%%"
	)


func _try_use_potion() -> void:
	if state == State.DEAD:
		return
	if flasks <= 0:
		GameEvents.toast_message.emit("No Hearth Flasks — brew at Alchemy Table or rest", Color(0.85, 0.5, 0.4))
		return
	if hp >= max_hp:
		GameEvents.toast_message.emit("HP already full", Color(0.75, 0.85, 0.75))
		return
	flasks -= 1
	hp = minf(max_hp, hp + 52.0)
	SoundManager.play("heal_chime")
	ModelLoader.play_anim(char_anim, ["Use_Item"], 0.08, 1.6, true)
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.0, 0.0), Color(0.35, 0.96, 0.52), 14, 4.2)
	_emit_loadout()
	_emit_stats()
	GameEvents.toast_message.emit("Drank Hearth Flask (+52 HP)", Color(0.35, 0.92, 0.5))


func _try_apply_oil() -> void:
	if state == State.DEAD:
		return
	if oils <= 0:
		GameEvents.toast_message.emit("No Flame Oil — brew at Alchemy Table or rest", Color(0.85, 0.5, 0.4))
		return
	oils -= 1
	oil_timer = 45.0
	_update_blade_material()
	SoundManager.play("oil_coat")
	VfxManager.spawn_sparks(global_position + Vector3(0.4, 1.1, -0.8), Color(1.0, 0.48, 0.14), 14, 4.0)
	_emit_loadout()
	GameEvents.toast_message.emit("Blade coated in Flame Oil (45s)", Color(1.0, 0.5, 0.16))


func _toggle_lock_on() -> void:
	SoundManager.play("ui_click")
	if locked_target != null:
		locked_target = null
		GameEvents.enemy_target_cleared.emit()
		return
	var best: Node3D = null
	var best_dist: float = 26.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D):
			continue
		var enemy: Node3D = node as Node3D
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		var d: float = global_position.distance_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	locked_target = best
	if locked_target != null:
		if locked_target.has_method("emit_target_hud"):
			locked_target.call("emit_target_hud")
	else:
		GameEvents.enemy_target_cleared.emit()


func discover_weapon(res: WeaponData) -> void:
	var is_new: bool = SaveManager.add_discovered_weapon(res.id)
	if not discovered_weapons.any(func(w: WeaponData) -> bool: return w.id == res.id):
		discovered_weapons.append(res)
	equipped_weapon = res
	SaveManager.character_data["equipped_weapon"] = res.id
	SaveManager.save_character()
	_apply_weapon_visuals()
	_emit_loadout()
	if is_new:
		SoundManager.play("discovery_chime")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.2, 0.0), res.blade_color.lightened(0.25), 22, 6.0)
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.3, 0.0), res.blade_color.lightened(0.25), 4.0, 0.45)
		GameEvents.discovery_unlocked.emit("Discovered: %s" % res.display_name, res.description)
	else:
		SoundManager.play("ui_click")
		GameEvents.toast_message.emit("Equipped %s" % res.display_name, Color(0.95, 0.85, 0.45))


func discover_rune(res: RuneData) -> void:
	var is_new: bool = SaveManager.add_discovered_rune(res.id)
	if not discovered_runes.any(func(r: RuneData) -> bool: return r.id == res.id):
		discovered_runes.append(res)
	equipped_rune = res
	SaveManager.character_data["equipped_rune"] = res.id
	SaveManager.save_character()
	_emit_loadout()
	if is_new:
		SoundManager.play("discovery_chime")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.2, 0.0), res.rune_color, 22, 6.0)
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.3, 0.0), res.rune_color, 4.0, 0.45)
		GameEvents.discovery_unlocked.emit("Rune Learned: %s" % res.display_name, res.description)
	else:
		SoundManager.play("ui_click")
		GameEvents.toast_message.emit("Attuned %s" % res.display_name, res.rune_color)


func swap_weapon() -> void:
	if discovered_weapons.size() <= 1:
		GameEvents.toast_message.emit("Find weapon pedestals to unlock more!", Color(0.85, 0.8, 0.6))
		return
	var idx: int = discovered_weapons.find(equipped_weapon)
	idx = (idx + 1) % discovered_weapons.size()
	equipped_weapon = discovered_weapons[idx]
	SaveManager.character_data["equipped_weapon"] = equipped_weapon.id
	SaveManager.save_character()
	_apply_weapon_visuals()
	_emit_loadout()
	SoundManager.play("ui_click")
	GameEvents.toast_message.emit("Equipped %s" % equipped_weapon.display_name, Color(0.95, 0.85, 0.5))


func swap_rune() -> void:
	if discovered_runes.size() <= 1:
		GameEvents.toast_message.emit("Find rune shrines to unlock more!", Color(0.65, 0.8, 1.0))
		return
	var idx: int = discovered_runes.find(equipped_rune)
	idx = (idx + 1) % discovered_runes.size()
	equipped_rune = discovered_runes[idx]
	SaveManager.character_data["equipped_rune"] = equipped_rune.id
	SaveManager.save_character()
	_emit_loadout()
	SoundManager.play("ui_click")
	GameEvents.toast_message.emit("Attuned %s" % equipped_rune.display_name, equipped_rune.rune_color)


# --- Enshrouded Modular Building ---

func set_hearth_ref(hearth: Node3D) -> void:
	hearth_ref = hearth


func _is_in_hearth_radius() -> bool:
	if hearth_ref == null or not is_instance_valid(hearth_ref):
		return false
	var radius: float = 14.0
	if "build_radius" in hearth_ref:
		radius = float(hearth_ref.get("build_radius"))
	return global_position.distance_to(hearth_ref.global_position) <= radius


func _get_build_label(btype: String) -> String:
	var pretty: String = btype.replace("_", " ").capitalize()
	var cost: Dictionary = BUILD_COSTS.get(btype, {}) as Dictionary
	var parts: Array[String] = []
	for k in cost.keys():
		parts.append("%d %s" % [int(cost[k]), str(k).replace("_", " ").capitalize()])
	if parts.is_empty():
		return pretty
	return "%s (%s)" % [pretty, ", ".join(parts)]


func _toggle_build_mode() -> void:
	if not build_mode and not _is_in_hearth_radius():
		GameEvents.toast_message.emit("Return to Hearth ridge to build (14m)", Color(0.95, 0.65, 0.3))
		return
	build_mode = not build_mode
	SoundManager.play("ui_click")
	if build_ghost != null:
		build_ghost.visible = build_mode
	if build_mode:
		_update_ghost_mesh()
	GameEvents.build_mode_changed.emit(build_mode, _get_build_label(BUILD_TYPES[build_piece_index]))


func _update_ghost_mesh() -> void:
	if build_ghost == null:
		return
	var btype: String = BUILD_TYPES[build_piece_index]
	var box: BoxMesh = BoxMesh.new()
	if btype == "floor":
		box.size = Vector3(2.0, 0.25, 2.0)
	elif btype == "wall":
		box.size = Vector3(2.0, 2.4, 0.28)
	elif btype == "roof":
		box.size = Vector3(2.2, 0.25, 2.2)
	elif btype == "brazier":
		box.size = Vector3(0.7, 1.3, 0.7)
	elif btype == "alchemy_table":
		box.size = Vector3(1.6, 1.1, 0.9)
	elif btype == "forge_anvil":
		box.size = Vector3(1.2, 1.05, 0.9)
	build_ghost.mesh = box


func _get_build_snap_position() -> Vector3:
	var forward: Vector3 = -Basis(Vector3.UP, cam_yaw).z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3(0.0, 0.0, -1.0)
	else:
		forward = forward.normalized()
	var raw: Vector3 = global_position + forward * 3.2
	var btype: String = BUILD_TYPES[build_piece_index]
	var y_off: float = 0.12
	if btype == "wall":
		y_off = 1.2
	elif btype == "roof":
		y_off = 2.52
	elif btype == "brazier":
		y_off = 0.65
	elif btype == "alchemy_table" or btype == "forge_anvil":
		y_off = 0.55
	var base_y: float = hearth_ref.global_position.y if hearth_ref != null else global_position.y
	return Vector3(snappedf(raw.x, 2.0), base_y + y_off, snappedf(raw.z, 2.0))


func _update_build_ghost() -> void:
	if build_ghost == null:
		return
	if not _is_in_hearth_radius():
		build_mode = false
		build_ghost.visible = false
		GameEvents.build_mode_changed.emit(false, "")
		GameEvents.toast_message.emit("Left Hearth build zone", Color(0.9, 0.65, 0.35))
		return
	build_ghost.visible = true
	build_ghost.global_position = _get_build_snap_position()
	build_ghost.rotation = Vector3(0.0, build_rot_y, 0.0)
	var btype: String = BUILD_TYPES[build_piece_index]
	var can_afford: bool = SaveManager.has_materials(BUILD_COSTS.get(btype, {}) as Dictionary)
	if build_ghost_mat != null:
		var c: Color = Color(0.35, 0.95, 0.55, 0.48) if can_afford else Color(0.95, 0.25, 0.22, 0.48)
		build_ghost_mat.albedo_color = c
		build_ghost_mat.emission = Color(c.r, c.g, c.b)


func _place_build_piece() -> void:
	if not NetworkManager.is_authority_or_solo():
		return
	if not _is_in_hearth_radius():
		return
	var btype: String = BUILD_TYPES[build_piece_index]
	var cost: Dictionary = BUILD_COSTS.get(btype, {}) as Dictionary
	if not SaveManager.consume_materials(cost):
		GameEvents.toast_message.emit("Not enough materials for %s!" % _get_build_label(btype), Color(0.95, 0.45, 0.3))
		return
	var pos: Vector3 = _get_build_snap_position()
	var piece: Node3D = BUILD_PIECE_SCENE.instantiate() as Node3D
	piece.set("piece_type", btype)
	get_parent().add_child(piece)
	piece.global_position = pos
	piece.rotation = Vector3(0.0, build_rot_y, 0.0)
	SaveManager.record_build_piece(btype, pos, build_rot_y)
	SoundManager.play("build_place")
	VfxManager.spawn_sparks(pos, Color(0.95, 0.82, 0.45), 10, 4.0)
	if hearth_ref != null and hearth_ref.has_method("recalculate_comfort"):
		hearth_ref.call("recalculate_comfort")
	GameEvents.toast_message.emit("Placed %s!" % btype.replace("_", " ").capitalize(), Color(0.45, 0.95, 0.58))


func _dismantle_nearest_piece() -> void:
	if not NetworkManager.is_authority_or_solo():
		return
	var best: Node3D = null
	var best_dist: float = 4.2
	for node in get_tree().get_nodes_in_group("build_pieces"):
		if not (node is Node3D):
			continue
		var p: Node3D = node as Node3D
		var d: float = global_position.distance_to(p.global_position)
		if d < best_dist:
			best_dist = d
			best = p
	if best == null:
		GameEvents.toast_message.emit("Move closer to a placed piece to dismantle", Color(0.85, 0.72, 0.4))
		return
	var btype: String = str(best.get("piece_type"))
	var refund: Dictionary = BUILD_COSTS.get(btype, {}) as Dictionary
	for k in refund.keys():
		SaveManager.add_material(str(k), int(refund[k]))
	SaveManager.remove_build_piece_near(best.global_position, 1.5)
	VfxManager.spawn_sparks(best.global_position, Color(0.85, 0.65, 0.4), 10, 4.2)
	SoundManager.play("gather_hit")
	best.queue_free()
	call_deferred("_recalc_hearth_deferred")
	GameEvents.toast_message.emit("Dismantled %s (refunded)" % btype.replace("_", " ").capitalize(), Color(0.95, 0.82, 0.42))


func _recalc_hearth_deferred() -> void:
	if hearth_ref != null and hearth_ref.has_method("recalculate_comfort"):
		hearth_ref.call("recalculate_comfort")


# --- Interactables ---

func register_interactable(node: Node) -> void:
	if not nearby_interactables.has(node):
		nearby_interactables.append(node)


func unregister_interactable(node: Node) -> void:
	nearby_interactables.erase(node)


func _try_interact() -> void:
	var best: Node = _get_closest_interactable()
	if best != null and best.has_method("interact"):
		best.call("interact", self)


func _get_closest_interactable() -> Node:
	var best: Node = null
	var best_dist: float = 999.0
	for n in nearby_interactables:
		if not is_instance_valid(n):
			continue
		if n is Node3D:
			var d: float = global_position.distance_to((n as Node3D).global_position)
			if d < best_dist:
				best_dist = d
				best = n
	return best


func _update_prompts() -> void:
	var text: String = ""
	if build_mode:
		text = "Build: %s (ATK/USE Place · R Cycle · T Rot · X Del)" % _get_build_label(BUILD_TYPES[build_piece_index])
	else:
		var best: Node = _get_closest_interactable()
		if best != null and best.has_method("get_prompt"):
			text = str(best.call("get_prompt"))
	if text != last_prompt_text:
		last_prompt_text = text
		GameEvents.interact_prompt_changed.emit(text)


func discover_talisman(talisman_id: String) -> void:
	var is_new: bool = SaveManager.discover_talisman(talisman_id)
	SaveManager.set_equipped_talisman(talisman_id)
	var label: String = get_talisman_display_name(talisman_id)
	GameEvents.talisman_changed.emit(label)
	if is_new:
		SoundManager.play("discovery_chime")
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.35, 0.0), Color(1.0, 0.86, 0.3), 4.2, 0.48)
		GameEvents.discovery_unlocked.emit("Talisman Found: %s" % talisman_id.replace("_", " ").capitalize(), label)
	else:
		GameEvents.toast_message.emit("Equipped Talisman: %s" % talisman_id.replace("_", " ").capitalize(), Color(1.0, 0.85, 0.36))


func cycle_talisman() -> void:
	var list: Array = SaveManager.get_discovered_talismans()
	if list.is_empty():
		GameEvents.toast_message.emit("Find treasure chests or rescue Lyra to unlock Talismans!", Color(0.95, 0.82, 0.42))
		return
	var cur: String = SaveManager.get_equipped_talisman()
	var idx: int = list.find(cur)
	idx = (idx + 1) % list.size()
	var next_id: String = str(list[idx])
	SaveManager.set_equipped_talisman(next_id)
	GameEvents.talisman_changed.emit(get_talisman_display_name(next_id))
	SoundManager.play("ui_click")
	GameEvents.toast_message.emit("Equipped Talisman: %s" % next_id.replace("_", " ").capitalize(), Color(1.0, 0.86, 0.38))


func get_talisman_display_name(talisman_id: String) -> String:
	return str(TALISMAN_NAMES.get(talisman_id, "None"))


# --- Signal helpers ---

func _emit_stats() -> void:
	var cd_max: float = maxf(equipped_rune.cooldown, 0.1) if equipped_rune != null else 1.0
	GameEvents.player_stats_changed.emit({
		"hp": hp,
		"max_hp": max_hp,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"focus": focus,
		"max_focus": max_focus,
		"rune_cd": maxf(0.0, rune_cooldown_timer),
		"rune_cd_ratio": clampf(rune_cooldown_timer / cd_max, 0.0, 1.0),
		"rested_timer": rested_timer
	})


func _emit_loadout() -> void:
	var w_name: String = "None"
	if equipped_weapon != null:
		var tier: int = SaveManager.get_weapon_upgrade(equipped_weapon.id)
		w_name = equipped_weapon.display_name + (" +%d" % tier if tier > 0 else "")
	var r_name: String = equipped_rune.display_name if equipped_rune != null else "None"
	GameEvents.loadout_changed.emit(w_name, r_name, oil_timer > 0.0, flasks, oils)
