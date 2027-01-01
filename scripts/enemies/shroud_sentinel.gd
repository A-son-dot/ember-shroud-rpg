class_name ShroudSentinel
extends CharacterBody3D
## Boss enemy for the Shroud Basin.
## Color-coded telegraphs: RED = Unblockable Overhead Slam (dodge!), GOLD = Parryable Cleave.
## Features white hit-flash, floating damage numbers, sparks, synergies, and drop-in .glb support.

enum AIState {
	IDLE,
	CHASE,
	TELEGRAPH,
	STRIKE,
	RECOVER,
	STAGGERED,
	DEAD
}

@export var enemy_name: String = "Shroud Sentinel"
@export var bestiary_id: String = "shroud_sentinel"
@export var max_hp: float = 340.0
@export var max_posture: float = 100.0
@export var move_speed: float = 3.6
@export var aggro_range: float = 19.0
@export var attack_range: float = 3.4
@export var gravity: float = 20.0
@export var linked_shroud_zone_path: NodePath

var hp: float = 340.0
var posture: float = 0.0
var state: AIState = AIState.IDLE
var state_timer: float = 0.0
var hitstop_timer: float = 0.0
var flash_timer: float = 0.0
var current_attack_type: int = 0 # 0 = RED Unblockable Slam, 1 = GOLD Parryable Cleave
var has_dealt_strike_damage: bool = false
var target_player: Node3D = null

var burn_timer: float = 0.0
var burn_tick_timer: float = 0.0
var chill_timer: float = 0.0
var posture_regen_delay: float = 0.0

var visual_root: Node3D = null
var fallback_rig: Node3D = null
var armor_mat: StandardMaterial3D = null
var core_mat: StandardMaterial3D = null
var arm_pivot: Node3D = null
var telegraph_ring: MeshInstance3D = null
var telegraph_mat: StandardMaterial3D = null


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_build_visuals()


func _build_visuals() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	fallback_rig = Node3D.new()
	fallback_rig.name = "ProceduralRig"
	visual_root.add_child(fallback_rig)

	armor_mat = StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.18, 0.16, 0.24)
	armor_mat.roughness = 0.45
	armor_mat.metallic = 0.55

	core_mat = StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.68, 0.24, 0.96)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.62, 0.2, 0.95)
	core_mat.emission_energy_multiplier = 2.0

	var torso: MeshInstance3D = MeshInstance3D.new()
	var tbox: BoxMesh = BoxMesh.new()
	tbox.size = Vector3(1.5, 1.8, 1.0)
	torso.mesh = tbox
	torso.material_override = armor_mat
	torso.position = Vector3(0.0, 1.9, 0.0)
	fallback_rig.add_child(torso)

	var core: MeshInstance3D = MeshInstance3D.new()
	var csph: SphereMesh = SphereMesh.new()
	csph.radius = 0.34
	csph.height = 0.68
	core.mesh = csph
	core.material_override = core_mat
	core.position = Vector3(0.0, 1.95, -0.45)
	fallback_rig.add_child(core)

	for side in [-1.0, 1.0]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lbox: BoxMesh = BoxMesh.new()
		lbox.size = Vector3(0.45, 1.1, 0.5)
		leg.mesh = lbox
		leg.material_override = armor_mat
		leg.position = Vector3(side * 0.42, 0.55, 0.0)
		fallback_rig.add_child(leg)

		var pauldron: MeshInstance3D = MeshInstance3D.new()
		var pbox: BoxMesh = BoxMesh.new()
		pbox.size = Vector3(0.62, 0.55, 0.72)
		pauldron.mesh = pbox
		pauldron.material_override = armor_mat
		pauldron.position = Vector3(side * 0.98, 2.55, 0.0)
		fallback_rig.add_child(pauldron)

	var head: MeshInstance3D = MeshInstance3D.new()
	var hbox: BoxMesh = BoxMesh.new()
	hbox.size = Vector3(0.68, 0.62, 0.68)
	head.mesh = hbox
	head.material_override = armor_mat
	head.position = Vector3(0.0, 3.05, 0.0)
	fallback_rig.add_child(head)

	for side in [-1.0, 1.0]:
		var horn: MeshInstance3D = MeshInstance3D.new()
		var hcyl: CylinderMesh = CylinderMesh.new()
		hcyl.top_radius = 0.02
		hcyl.bottom_radius = 0.1
		hcyl.height = 0.65
		horn.mesh = hcyl
		horn.material_override = core_mat
		horn.position = Vector3(side * 0.36, 3.45, 0.0)
		horn.rotation_degrees = Vector3(0.0, 0.0, side * -28.0)
		fallback_rig.add_child(horn)

	arm_pivot = Node3D.new()
	arm_pivot.position = Vector3(0.98, 2.25, -0.2)
	fallback_rig.add_child(arm_pivot)

	var blade: MeshInstance3D = MeshInstance3D.new()
	var bbox: BoxMesh = BoxMesh.new()
	bbox.size = Vector3(0.32, 0.18, 2.55)
	blade.mesh = bbox
	blade.material_override = core_mat
	blade.position = Vector3(0.0, -0.1, -1.35)
	arm_pivot.add_child(blade)

	ModelLoader.try_attach_glb(visual_root, "res://assets/models/sentinel.glb", fallback_rig, Vector3(1.5, 1.5, 1.5))

	telegraph_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 2.6
	tor.outer_radius = 3.1
	telegraph_ring.mesh = tor
	telegraph_mat = StandardMaterial3D.new()
	telegraph_mat.albedo_color = Color(1.0, 0.25, 0.2, 0.72)
	telegraph_mat.emission_enabled = true
	telegraph_mat.emission = Color(1.0, 0.2, 0.15)
	telegraph_mat.emission_energy_multiplier = 2.6
	telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_ring.material_override = telegraph_mat
	telegraph_ring.position = Vector3(0.0, 0.12, 0.0)
	telegraph_ring.visible = false
	add_child(telegraph_ring)


func is_alive() -> bool:
	return state != AIState.DEAD


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		return

	if flash_timer > 0.0:
		flash_timer -= delta

	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	_update_statuses(delta)
	_find_player()

	if state_timer > 0.0:
		state_timer -= delta

	if posture_regen_delay > 0.0:
		posture_regen_delay -= delta
	elif state != AIState.STAGGERED:
		posture = maxf(0.0, posture - 9.0 * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	var speed_mult: float = 0.65 if chill_timer > 0.0 else 1.0

	match state:
		AIState.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			if target_player != null and global_position.distance_to(target_player.global_position) <= aggro_range:
				state = AIState.CHASE
				emit_target_hud()

		AIState.CHASE:
			if target_player == null:
				state = AIState.IDLE
			else:
				var to_p: Vector3 = target_player.global_position - global_position
				var flat: Vector3 = Vector3(to_p.x, 0.0, to_p.z)
				var dist: float = flat.length()
				if dist > aggro_range * 1.4:
					state = AIState.IDLE
				elif dist <= attack_range:
					_start_telegraph()
				elif flat.length_squared() > 0.001:
					var dir: Vector3 = flat.normalized()
					velocity.x = dir.x * move_speed * speed_mult
					velocity.z = dir.z * move_speed * speed_mult
					_face_direction(dir, delta, 6.0)
				if arm_pivot != null:
					arm_pivot.rotation = arm_pivot.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 6.0))

		AIState.TELEGRAPH:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			if target_player != null:
				var to_p: Vector3 = target_player.global_position - global_position
				_face_direction(to_p, delta, 4.5)
			if telegraph_ring != null:
				telegraph_ring.visible = true
				var pulse: float = 0.92 + sin(state_timer * 24.0) * 0.08
				telegraph_ring.scale = Vector3(pulse, 1.0, pulse)
			if arm_pivot != null:
				if current_attack_type == 0:
					arm_pivot.rotation = arm_pivot.rotation.lerp(Vector3(1.5, 0.0, 0.0), minf(1.0, delta * 8.0))
				else:
					arm_pivot.rotation = arm_pivot.rotation.lerp(Vector3(0.0, 1.45, 0.0), minf(1.0, delta * 8.0))
			if state_timer <= 0.0:
				_start_strike()

		AIState.STRIKE:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			if arm_pivot != null:
				if current_attack_type == 0:
					arm_pivot.rotation = arm_pivot.rotation.lerp(Vector3(-1.3, 0.0, 0.0), minf(1.0, delta * 18.0))
				else:
					arm_pivot.rotation = arm_pivot.rotation.lerp(Vector3(0.0, -1.65, 0.0), minf(1.0, delta * 16.0))
			if not has_dealt_strike_damage and state_timer < 0.22:
				has_dealt_strike_damage = true
				_execute_strike_hit()
			if state_timer <= 0.0:
				state = AIState.RECOVER
				state_timer = 0.95

		AIState.RECOVER:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			if arm_pivot != null:
				arm_pivot.rotation = arm_pivot.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 5.0))
			if state_timer <= 0.0:
				state = AIState.CHASE

		AIState.STAGGERED:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			if visual_root != null:
				visual_root.rotation.x = 0.26
			if state_timer <= 0.0:
				if visual_root != null:
					visual_root.rotation.x = 0.0
				posture = 0.0
				state = AIState.CHASE

	move_and_slide()


func _find_player() -> void:
	if target_player != null and is_instance_valid(target_player):
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		target_player = players[0] as Node3D


func _face_direction(dir: Vector3, delta: float, turn_speed: float) -> void:
	if visual_root == null:
		return
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.001:
		var target_yaw: float = atan2(-flat.x, -flat.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, delta * turn_speed))


func _start_telegraph() -> void:
	state = AIState.TELEGRAPH
	current_attack_type = (current_attack_type + 1) % 2
	var is_unblockable: bool = (current_attack_type == 0)
	state_timer = 0.82 if is_unblockable else 0.68
	has_dealt_strike_damage = false

	var tcol: Color = Color(1.0, 0.2, 0.16) if is_unblockable else Color(1.0, 0.82, 0.22)
	if core_mat != null:
		core_mat.emission = tcol
		core_mat.emission_energy_multiplier = 3.2
	if telegraph_mat != null:
		telegraph_mat.albedo_color = Color(tcol.r, tcol.g, tcol.b, 0.72)
		telegraph_mat.emission = tcol


func _start_strike() -> void:
	state = AIState.STRIKE
	state_timer = 0.34
	var fwd: Vector3 = -visual_root.global_transform.basis.z
	velocity.x = fwd.x * 4.8
	velocity.z = fwd.z * 4.8
	if core_mat != null:
		core_mat.emission = Color(0.62, 0.2, 0.95)
		core_mat.emission_energy_multiplier = 2.0


func _execute_strike_hit() -> void:
	if target_player == null or not is_instance_valid(target_player):
		return
	var is_unblockable: bool = (current_attack_type == 0)
	if is_unblockable:
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.3, 0.0) - visual_root.global_transform.basis.z * 1.8, Color(1.0, 0.28, 0.18), 16, 6.0)
		if target_player.has_method("add_camera_shake"):
			target_player.call("add_camera_shake", 0.32)
	var dist: float = global_position.distance_to(target_player.global_position)
	var reach: float = 3.7 if is_unblockable else 4.2
	if dist <= reach and target_player.has_method("receive_attack"):
		var dmg: float = 30.0 if is_unblockable else 22.0
		target_player.call("receive_attack", dmg, 25.0, self, "shadow", is_unblockable)


func _update_statuses(delta: float) -> void:
	if burn_timer > 0.0:
		burn_timer -= delta
		burn_tick_timer -= delta
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 0.8
			_apply_hp_loss(8.0)
			VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.8, 0.0), "8", Color(1.0, 0.5, 0.16), 34)
			emit_target_hud()
	if chill_timer > 0.0:
		chill_timer -= delta

	if armor_mat != null:
		if flash_timer > 0.0:
			armor_mat.albedo_color = Color(0.98, 0.96, 0.94)
			armor_mat.emission_enabled = true
			armor_mat.emission = Color(1.0, 0.95, 0.88)
			armor_mat.emission_energy_multiplier = 1.6
		else:
			armor_mat.emission_enabled = false
			if state == AIState.STAGGERED:
				armor_mat.albedo_color = Color(0.75, 0.58, 0.24)
			elif chill_timer > 0.0 and burn_timer > 0.0:
				armor_mat.albedo_color = Color(0.65, 0.35, 0.65)
			elif chill_timer > 0.0:
				armor_mat.albedo_color = Color(0.28, 0.55, 0.82)
			elif burn_timer > 0.0:
				armor_mat.albedo_color = Color(0.62, 0.24, 0.14)
			else:
				armor_mat.albedo_color = Color(0.18, 0.16, 0.24)


func apply_status(status_name: String) -> void:
	if status_name == "burning":
		burn_timer = 6.0
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 0.8
	elif status_name == "chilled":
		chill_timer = 7.0
	emit_target_hud()


func _has_status(status_name: String) -> bool:
	if status_name == "burning":
		return burn_timer > 0.0
	if status_name == "chilled":
		return chill_timer > 0.0
	return false


func _clear_status(status_name: String) -> void:
	if status_name == "burning":
		burn_timer = 0.0
	elif status_name == "chilled":
		chill_timer = 0.0


func receive_damage(
	damage: float,
	poise_dmg: float,
	_element_tag: String,
	is_heavy: bool,
	status_to_apply: String,
	_attacker: Node3D
) -> void:
	if state == AIState.DEAD:
		return

	var total_dmg: float = damage
	var num_color: Color = Color(0.98, 0.94, 0.84)
	if state == AIState.STAGGERED:
		total_dmg *= 1.75
		num_color = Color(1.0, 0.84, 0.22)
		GameEvents.toast_message.emit("CRITICAL! %.0f" % total_dmg, num_color)

	if is_heavy and chill_timer > 0.0:
		chill_timer = 0.0
		total_dmg += 40.0
		poise_dmg += 28.0
		num_color = Color(0.42, 0.92, 1.0)
		SaveManager.record_synergy("Frost Shatter")
		SoundManager.play("synergy_boom")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.8, 0.0), num_color, 24, 7.2)
		GameEvents.synergy_triggered.emit("Frost Shatter", 40.0)

	if status_to_apply != "":
		apply_status(status_to_apply)

	flash_timer = 0.12
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.8, 0.0), Color(1.0, 0.72, 0.34), 10, 5.2)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.8, 0.0), "%.0f" % total_dmg, num_color, 52 if state == AIState.STAGGERED else 44)
	_apply_hp_loss(total_dmg)
	_add_posture(poise_dmg)
	hitstop_timer = 0.03
	emit_target_hud()


func receive_rune_hit(rune: RuneData, status_to_apply: String, _attacker: Node3D) -> void:
	if state == AIState.DEAD or rune == null:
		return

	var total_dmg: float = rune.power
	var poise_dmg: float = rune.poise_damage
	var num_color: Color = rune.rune_color

	if rune.synergy_trigger_status != "" and _has_status(rune.synergy_trigger_status):
		_clear_status(rune.synergy_trigger_status)
		total_dmg += rune.synergy_bonus_damage
		poise_dmg += 35.0
		num_color = Color(0.48, 0.96, 1.0)
		SaveManager.record_synergy(rune.synergy_name)
		SoundManager.play("synergy_boom")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 2.0, 0.0), num_color, 26, 7.8)
		GameEvents.synergy_triggered.emit(rune.synergy_name, rune.synergy_bonus_damage)
	elif status_to_apply != "":
		apply_status(status_to_apply)

	flash_timer = 0.12
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 3.0, 0.0), "%.0f" % total_dmg, num_color, 48)
	_apply_hp_loss(total_dmg)
	_add_posture(poise_dmg)
	emit_target_hud()


func on_parried(poise_dmg: float) -> void:
	if state == AIState.DEAD:
		return
	if telegraph_ring != null:
		telegraph_ring.visible = false
	_add_posture(poise_dmg)
	if state != AIState.STAGGERED:
		state = AIState.RECOVER
		state_timer = 0.9
	emit_target_hud()


func _add_posture(amount: float) -> void:
	if state == AIState.STAGGERED or state == AIState.DEAD:
		return
	posture = minf(max_posture, posture + amount)
	posture_regen_delay = 2.6
	if posture >= max_posture:
		state = AIState.STAGGERED
		state_timer = 2.6
		if telegraph_ring != null:
			telegraph_ring.visible = false
		SoundManager.play("parry_clang", 0.05, -2.0)
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 2.2, 0.0), Color(1.0, 0.85, 0.25), 22, 6.8)
		GameEvents.toast_message.emit("POSTURE BROKEN!", Color(1.0, 0.85, 0.25))


func _apply_hp_loss(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		_die()


func _die() -> void:
	state = AIState.DEAD
	if telegraph_ring != null:
		telegraph_ring.visible = false
	GameEvents.enemy_target_cleared.emit()
	SaveManager.add_material("shroud_essence", 3)
	SoundManager.play("discovery_chime")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.8, 0.0), Color(0.75, 0.35, 1.0), 32, 8.2)
	if target_player != null and target_player.has_method("add_camera_shake"):
		target_player.call("add_camera_shake", 0.55)

	var is_new_entry: bool = SaveManager.unlock_bestiary_entry(bestiary_id)
	if is_new_entry:
		GameEvents.discovery_unlocked.emit("Bestiary: %s (+3 Essence)" % enemy_name, "Dodge Red Slams · Parry Gold Cleaves")
	else:
		GameEvents.toast_message.emit("%s defeated! (+3 Shroud Essence)" % enemy_name, Color(0.95, 0.85, 0.35))

	if linked_shroud_zone_path != NodePath(""):
		var zone: Node = get_node_or_null(linked_shroud_zone_path)
		if zone != null and zone.has_method("clear_shroud"):
			zone.call("clear_shroud")

	if visual_root != null:
		visual_root.visible = false
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)


func get_status_text() -> String:
	var tags: Array[String] = []
	if state == AIState.STAGGERED:
		tags.append("STAGGERED")
	if burn_timer > 0.0:
		tags.append("BURNING")
	if chill_timer > 0.0:
		tags.append("CHILLED")
	return " · ".join(tags)


func emit_target_hud() -> void:
	if state == AIState.DEAD:
		GameEvents.enemy_target_cleared.emit()
		return
	GameEvents.enemy_targeted.emit(enemy_name, hp, max_hp, posture, max_posture, get_status_text())
