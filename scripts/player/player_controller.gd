class_name PlayerController
extends CharacterBody3D
## Classless action-RPG player controller: Souls melee, Witcher prep & runes,
## Enshrouded glider & modular snap-building, and shared Touch/Gamepad/PC input.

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
const BUILD_TYPES: Array[String] = ["floor", "wall", "brazier"]

@export var move_speed: float = 6.2
@export var dodge_speed: float = 12.5
@export var jump_velocity: float = 7.4
@export var gravity: float = 20.0
@export var camera_sensitivity: float = 0.0055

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
var invulnerable_timer: float = 0.0
var parry_window_timer: float = 0.0
var rune_cooldown_timer: float = 0.0
var stamina_regen_delay: float = 0.0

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

# Procedural nodes
@onready var cam_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

var visual_root: Node3D = null
var body_mesh: MeshInstance3D = null
var cloak_mesh: MeshInstance3D = null
var weapon_pivot: Node3D = null
var blade_mesh: MeshInstance3D = null
var blade_mat: StandardMaterial3D = null
var glider_mesh: Node3D = null
var ward_mesh: MeshInstance3D = null
var parry_mesh: MeshInstance3D = null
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
	_apply_weapon_visuals()
	call_deferred("_emit_loadout")
	_emit_stats()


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

	# Stylized Warcraft/LOTR Ranger-Warden silhouette
	var armor_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.34, 0.44), 0.55)
	var cloak_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.28, 0.22), 0.85)
	var gold_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.67, 0.26), 0.35, 0.65)
	var skin_mat: StandardMaterial3D = _make_mat(Color(0.88, 0.72, 0.58), 0.7)

	# Torso
	body_mesh = MeshInstance3D.new()
	var torso: CapsuleMesh = CapsuleMesh.new()
	torso.radius = 0.36
	torso.height = 1.25
	body_mesh.mesh = torso
	body_mesh.material_override = armor_mat
	body_mesh.position = Vector3(0.0, 0.92, 0.0)
	visual_root.add_child(body_mesh)

	# Chunky shoulder pauldrons
	for side in [-1.0, 1.0]:
		var pauldron: MeshInstance3D = MeshInstance3D.new()
		var pbox: BoxMesh = BoxMesh.new()
		pbox.size = Vector3(0.32, 0.26, 0.34)
		pauldron.mesh = pbox
		pauldron.material_override = gold_mat
		pauldron.position = Vector3(side * 0.42, 1.28, 0.0)
		visual_root.add_child(pauldron)

	# Head & hood
	var head: MeshInstance3D = MeshInstance3D.new()
	var hmesh: SphereMesh = SphereMesh.new()
	hmesh.radius = 0.24
	hmesh.height = 0.48
	head.mesh = hmesh
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.68, 0.0)
	visual_root.add_child(head)

	var helm: MeshInstance3D = MeshInstance3D.new()
	var helm_box: BoxMesh = BoxMesh.new()
	helm_box.size = Vector3(0.52, 0.28, 0.52)
	helm.mesh = helm_box
	helm.material_override = cloak_mat
	helm.position = Vector3(0.0, 1.8, 0.04)
	visual_root.add_child(helm)

	# Cloak cape (faces +Z back since Godot forward is -Z)
	cloak_mesh = MeshInstance3D.new()
	var cbox: BoxMesh = BoxMesh.new()
	cbox.size = Vector3(0.76, 1.15, 0.12)
	cloak_mesh.mesh = cbox
	cloak_mesh.material_override = cloak_mat
	cloak_mesh.position = Vector3(0.0, 0.92, 0.36)
	cloak_mesh.rotation_degrees = Vector3(10.0, 0.0, 0.0)
	visual_root.add_child(cloak_mesh)

	# Weapon pivot on right hand
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0.48, 1.08, -0.15)
	visual_root.add_child(weapon_pivot)

	var hilt: MeshInstance3D = MeshInstance3D.new()
	var hilt_mesh: BoxMesh = BoxMesh.new()
	hilt_mesh.size = Vector3(0.32, 0.08, 0.08)
	hilt.mesh = hilt_mesh
	hilt.material_override = gold_mat
	hilt.position = Vector3(0.0, 0.0, -0.25)
	weapon_pivot.add_child(hilt)

	blade_mat = _make_mat(Color(0.8, 0.84, 0.9), 0.25, 0.8)
	blade_mesh = MeshInstance3D.new()
	var bmesh: BoxMesh = BoxMesh.new()
	bmesh.size = Vector3(0.13, 0.06, 1.45)
	blade_mesh.mesh = bmesh
	blade_mesh.material_override = blade_mat
	blade_mesh.position = Vector3(0.0, 0.0, -0.98)
	weapon_pivot.add_child(blade_mesh)

	# Enshrouded-style Glider Wings
	glider_mesh = Node3D.new()
	glider_mesh.position = Vector3(0.0, 1.9, 0.1)
	glider_mesh.visible = false
	var wing_mat: StandardMaterial3D = _make_mat(Color(0.9, 0.72, 0.34), 0.65)
	for side in [-1.0, 1.0]:
		var wing: MeshInstance3D = MeshInstance3D.new()
		var wbox: BoxMesh = BoxMesh.new()
		wbox.size = Vector3(1.55, 0.07, 0.82)
		wing.mesh = wbox
		wing.material_override = wing_mat
		wing.position = Vector3(side * 0.82, 0.0, 0.0)
		wing.rotation_degrees = Vector3(0.0, side * -12.0, side * 8.0)
		glider_mesh.add_child(wing)
	visual_root.add_child(glider_mesh)

	# Frost Ward sphere aura
	ward_mesh = MeshInstance3D.new()
	var wsph: SphereMesh = SphereMesh.new()
	wsph.radius = 0.95
	wsph.height = 1.9
	ward_mesh.mesh = wsph
	var wmat: StandardMaterial3D = StandardMaterial3D.new()
	wmat.albedo_color = Color(0.32, 0.78, 1.0, 0.25)
	wmat.emission_enabled = true
	wmat.emission = Color(0.25, 0.68, 1.0)
	wmat.emission_energy_multiplier = 1.3
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ward_mesh.material_override = wmat
	ward_mesh.position = Vector3(0.0, 1.0, 0.0)
	ward_mesh.visible = false
	visual_root.add_child(ward_mesh)

	# Parry gold ring aura
	parry_mesh = MeshInstance3D.new()
	var ptor: TorusMesh = TorusMesh.new()
	ptor.inner_radius = 0.55
	ptor.outer_radius = 0.7
	parry_mesh.mesh = ptor
	var pmat: StandardMaterial3D = _make_mat(Color(1.0, 0.86, 0.35), 0.25, 0.6)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.78, 0.25)
	pmat.emission_energy_multiplier = 2.0
	parry_mesh.material_override = pmat
	parry_mesh.position = Vector3(0.0, 1.1, -0.7)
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
	if equipped_weapon == null or blade_mesh == null or blade_mat == null:
		return
	var bmesh: BoxMesh = BoxMesh.new()
	bmesh.size = Vector3(equipped_weapon.blade_width, 0.07, equipped_weapon.blade_length)
	blade_mesh.mesh = bmesh
	blade_mesh.position = Vector3(0.0, 0.0, -0.25 - equipped_weapon.blade_length * 0.5)
	_update_blade_material()

	if hitbox_shape != null and hitbox_shape.shape is BoxShape3D:
		var box: BoxShape3D = hitbox_shape.shape as BoxShape3D
		box.size = Vector3(1.85, 1.65, equipped_weapon.reach)
		hitbox_area.position = Vector3(0.0, 1.0, -equipped_weapon.reach * 0.55)


func _update_blade_material() -> void:
	if blade_mat == null or equipped_weapon == null:
		return
	if oil_timer > 0.0:
		blade_mat.albedo_color = Color(1.0, 0.55, 0.16)
		blade_mat.emission_enabled = true
		blade_mat.emission = Color(1.0, 0.36, 0.08)
		blade_mat.emission_energy_multiplier = 2.0
	else:
		blade_mat.albedo_color = equipped_weapon.blade_color
		blade_mat.emission_enabled = false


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
	cam_yaw -= delta.x
	cam_pitch = clampf(cam_pitch - delta.y, -1.05, 0.35)


func _physics_process(delta: float) -> void:
	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	_update_timers(delta)
	_update_camera(delta)
	_handle_global_actions()

	if build_mode:
		_update_build_ghost()

	if state == State.DEAD:
		velocity = Vector3.ZERO
		if state_timer <= 0.0:
			_respawn_at_hearth()
		return

	_capture_input_buffer()
	_process_state(delta)
	move_and_slide()

	if hitbox_active:
		_check_melee_hits()

	_update_prompts()
	stats_emit_timer -= delta
	if stats_emit_timer <= 0.0:
		stats_emit_timer = 0.08
		_emit_stats()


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

	# Stamina & focus regen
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
	# Right stick / arrow key look
	var look_vec: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if look_vec.length_squared() > 0.001 and locked_target == null:
		cam_yaw -= look_vec.x * 2.4 * delta
		cam_pitch = clampf(cam_pitch - look_vec.y * 1.8 * delta, -1.05, 0.35)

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
			GameEvents.build_mode_changed.emit(true, BUILD_TYPES[build_piece_index].capitalize())
		else:
			build_rot_y += PI * 0.5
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
		if Input.is_action_just_pressed("jump") and velocity.y < 1.5 and stamina > 8.0:
			state = State.GLIDE
			GameEvents.toast_message.emit("Glider open", Color(0.95, 0.8, 0.4))
			return
	else:
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity

	# Idle weapon pose reset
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
	else:
		current_attack_duration = base_dur
		combo_step = (combo_step % max_combo) + 1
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
	var lunge_speed: float = 4.6 if is_heavy else 3.2
	velocity.x = lunge_dir.x * lunge_speed
	velocity.z = lunge_dir.z * lunge_speed


func _state_attack(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
	velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))

	var progress: float = 1.0 - clampf(state_timer / maxf(current_attack_duration, 0.01), 0.0, 1.0)
	hitbox_active = progress >= 0.28 and progress <= 0.68

	if weapon_pivot != null:
		if current_attack_is_heavy:
			var pitch_ang: float = lerpf(1.3, -1.25, clampf((progress - 0.15) / 0.5, 0.0, 1.0))
			weapon_pivot.rotation = Vector3(pitch_ang, 0.0, 0.0)
		else:
			var swing_dir: float = 1.0 if (combo_step % 2 == 1) else -1.0
			var yaw_ang: float = lerpf(1.2 * swing_dir, -1.35 * swing_dir, clampf((progress - 0.12) / 0.55, 0.0, 1.0))
			weapon_pivot.rotation = Vector3(-0.15, yaw_ang, 0.0)

	# Allow early combo cancel into dodge or next attack near end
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
		if body == self or not body.is_in_group("enemies") or hit_targets.has(body):
			continue
		if body.has_method("is_alive") and not bool(body.call("is_alive")):
			continue
		hit_targets.append(body)

		var mastery_lvl: int = SaveManager.get_weapon_mastery_level(equipped_weapon.id)
		var dmg: float = equipped_weapon.damage * (1.0 + (mastery_lvl - 1) * 0.08)
		var poise: float = equipped_weapon.poise_damage
		if current_attack_is_heavy:
			dmg *= 1.55
			poise *= 1.75
		if oil_timer > 0.0:
			dmg += 8.0

		var elem: String = "fire" if oil_timer > 0.0 else equipped_weapon.element_tag
		var status_to_apply: String = "burning" if oil_timer > 0.0 else ""

		if body.has_method("receive_damage"):
			body.call("receive_damage", dmg, poise, elem, current_attack_is_heavy, status_to_apply, self)

		# Mastery XP progression
		var old_lvl: int = mastery_lvl
		SaveManager.add_weapon_mastery_xp(equipped_weapon.id, 18 if current_attack_is_heavy else 10)
		var new_lvl: int = SaveManager.get_weapon_mastery_level(equipped_weapon.id)
		if new_lvl > old_lvl:
			SaveManager.save_character()
			GameEvents.discovery_unlocked.emit(
				"%s Mastery Lv.%d" % [equipped_weapon.display_name, new_lvl],
				"Damage increased +8%"
			)

		hitstop_timer = 0.045 if current_attack_is_heavy else 0.025


func _start_dodge(dir: Vector3) -> void:
	state = State.DODGE
	state_timer = 0.34
	invulnerable_timer = 0.28
	stamina = maxf(0.0, stamina - 18.0)
	stamina_regen_delay = 0.4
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
	if visual_root != null:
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

	# Visual pulse
	if rune_flash_mesh != null:
		var rmat: StandardMaterial3D = rune_flash_mesh.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color = Color(equipped_rune.rune_color.r, equipped_rune.rune_color.g, equipped_rune.rune_color.b, 0.55)
			rmat.emission = equipped_rune.rune_color
		rune_flash_timer = 0.28

	# Effect execution
	var effect: String = equipped_rune.effect_type
	var range_dist: float = 5.6
	if effect == "frost_ward":
		frost_ward_charges = 1
		range_dist = 4.6
		GameEvents.toast_message.emit("Frost Ward active", equipped_rune.rune_color)
	elif effect == "gale_dash":
		var dash_dir: Vector3 = -visual_root.global_transform.basis.z
		velocity.x = dash_dir.x * 13.5
		velocity.z = dash_dir.z * 13.5
		invulnerable_timer = 0.22
		range_dist = 5.0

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
	var glide_speed: float = 8.4
	var forward_dir: Vector3 = dir
	if forward_dir.length_squared() < 0.001:
		forward_dir = -visual_root.global_transform.basis.z
	_face_direction(forward_dir, delta, 8.0)

	velocity.x = lerpf(velocity.x, forward_dir.x * glide_speed, minf(1.0, delta * 4.0))
	velocity.z = lerpf(velocity.z, forward_dir.z * glide_speed, minf(1.0, delta * 4.0))
	velocity.y = maxf(velocity.y - gravity * 0.25 * delta, -2.1)

	stamina = maxf(0.0, stamina - 6.5 * delta)
	stamina_regen_delay = 0.2

	if is_on_floor() or stamina <= 0.5 or Input.is_action_just_pressed("jump"):
		state = State.LOCOMOTION


func receive_attack(damage: float, _poise_damage: float, attacker: Node3D, _element_tag: String = "physical") -> void:
	if state == State.DEAD:
		return

	if invulnerable_timer > 0.0:
		GameEvents.toast_message.emit("DODGED!", Color(0.5, 0.92, 0.6))
		return

	if state == State.PARRY and parry_window_timer > 0.0:
		parry_window_timer = 0.0
		hitstop_timer = 0.06
		GameEvents.toast_message.emit("PERFECT PARRY!", Color(1.0, 0.85, 0.28))
		if attacker != null and attacker.has_method("on_parried"):
			attacker.call("on_parried", 65.0)
		return

	if frost_ward_charges > 0:
		frost_ward_charges -= 1
		GameEvents.toast_message.emit("Frost Ward absorbed hit!", Color(0.35, 0.82, 1.0))
		if attacker != null and attacker.has_method("apply_status"):
			attacker.call("apply_status", "chilled")
		return

	hp = maxf(0.0, hp - damage)
	state = State.STAGGERED
	state_timer = 0.26
	hitstop_timer = 0.03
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
	state_timer = 1.9
	locked_target = null
	GameEvents.enemy_target_cleared.emit()
	GameEvents.toast_message.emit("%s — returning to Hearth..." % reason, Color(0.95, 0.35, 0.3))


func _respawn_at_hearth() -> void:
	global_position = respawn_position
	velocity = Vector3.ZERO
	hp = max_hp
	stamina = max_stamina
	focus = max_focus
	flasks = max_flasks
	oils = max_oils
	state = State.LOCOMOTION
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
	flasks = max_flasks
	oils = max_oils
	rested_timer = 60.0 + float(comfort_level) * 30.0
	respawn_position = global_position + Vector3(0.0, 0.4, 0.0)
	SaveManager.save_character()
	SaveManager.save_world()
	GameEvents.comfort_changed.emit(comfort_level, rested_timer)
	_emit_loadout()
	_emit_stats()
	GameEvents.toast_message.emit("Rested! Comfort Lv.%d (+Stamina/Speed)" % comfort_level, Color(1.0, 0.78, 0.32))


func _try_use_potion() -> void:
	if state == State.DEAD:
		return
	if flasks <= 0:
		GameEvents.toast_message.emit("No Hearth Flasks left", Color(0.85, 0.5, 0.4))
		return
	if hp >= max_hp:
		GameEvents.toast_message.emit("HP already full", Color(0.75, 0.85, 0.75))
		return
	flasks -= 1
	hp = minf(max_hp, hp + 50.0)
	_emit_loadout()
	_emit_stats()
	GameEvents.toast_message.emit("Drank Hearth Flask (+50 HP)", Color(0.35, 0.92, 0.5))


func _try_apply_oil() -> void:
	if state == State.DEAD:
		return
	if oils <= 0:
		GameEvents.toast_message.emit("No Flame Oil left", Color(0.85, 0.5, 0.4))
		return
	oils -= 1
	oil_timer = 45.0
	_update_blade_material()
	_emit_loadout()
	GameEvents.toast_message.emit("Blade coated in Flame Oil (45s)", Color(1.0, 0.5, 0.16))


func _toggle_lock_on() -> void:
	if locked_target != null:
		locked_target = null
		GameEvents.enemy_target_cleared.emit()
		return
	var best: Node3D = null
	var best_dist: float = 24.0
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
		GameEvents.discovery_unlocked.emit("Discovered: %s" % res.display_name, res.description)
	else:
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
		GameEvents.discovery_unlocked.emit("Rune Learned: %s" % res.display_name, res.description)
	else:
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


func _toggle_build_mode() -> void:
	if not build_mode and not _is_in_hearth_radius():
		GameEvents.toast_message.emit("Return to Hearth ridge to build (14m)", Color(0.95, 0.65, 0.3))
		return
	build_mode = not build_mode
	if build_ghost != null:
		build_ghost.visible = build_mode
	if build_mode:
		_update_ghost_mesh()
	GameEvents.build_mode_changed.emit(build_mode, BUILD_TYPES[build_piece_index].capitalize())


func _update_ghost_mesh() -> void:
	if build_ghost == null:
		return
	var btype: String = BUILD_TYPES[build_piece_index]
	var box: BoxMesh = BoxMesh.new()
	if btype == "floor":
		box.size = Vector3(2.0, 0.25, 2.0)
	elif btype == "wall":
		box.size = Vector3(2.0, 2.4, 0.28)
	else:
		box.size = Vector3(0.7, 1.3, 0.7)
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
	elif btype == "brazier":
		y_off = 0.65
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


func _place_build_piece() -> void:
	if not NetworkManager.is_authority_or_solo():
		return
	if not _is_in_hearth_radius():
		return
	var btype: String = BUILD_TYPES[build_piece_index]
	var pos: Vector3 = _get_build_snap_position()
	var piece: Node3D = BUILD_PIECE_SCENE.instantiate() as Node3D
	piece.set("piece_type", btype)
	get_parent().add_child(piece)
	piece.global_position = pos
	piece.rotation = Vector3(0.0, build_rot_y, 0.0)
	SaveManager.record_build_piece(btype, pos, build_rot_y)
	if hearth_ref != null and hearth_ref.has_method("recalculate_comfort"):
		hearth_ref.call("recalculate_comfort")
	GameEvents.toast_message.emit("Placed %s!" % btype.capitalize(), Color(0.45, 0.95, 0.58))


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
		text = "Build: %s (ATK/USE to Place, R Cycle)" % BUILD_TYPES[build_piece_index].capitalize()
	else:
		var best: Node = _get_closest_interactable()
		if best != null and best.has_method("get_prompt"):
			text = str(best.call("get_prompt"))
	if text != last_prompt_text:
		last_prompt_text = text
		GameEvents.interact_prompt_changed.emit(text)


# --- Signal helpers ---

func _emit_stats() -> void:
	GameEvents.player_stats_changed.emit({
		"hp": hp,
		"max_hp": max_hp,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"focus": focus,
		"max_focus": max_focus,
		"rune_cd": maxf(0.0, rune_cooldown_timer),
		"rested_timer": rested_timer
	})


func _emit_loadout() -> void:
	var w_name: String = equipped_weapon.display_name if equipped_weapon != null else "None"
	var r_name: String = equipped_rune.display_name if equipped_rune != null else "None"
	GameEvents.loadout_changed.emit(w_name, r_name, oil_timer > 0.0, flasks, oils)
