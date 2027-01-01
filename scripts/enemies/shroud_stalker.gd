class_name ShroudStalker
extends CharacterBody3D
## Fast hunched prowler enemy rewarding Daggers, quick dodges, and Gold-flash Parries.

enum AIState { IDLE, CHASE, TELEGRAPH, STRIKE, RECOVER, STAGGERED, DEAD }

@export var enemy_name: String = "Shroud Stalker"
@export var bestiary_id: String = "shroud_stalker"
@export var max_hp: float = 115.0
@export var max_posture: float = 55.0
@export var move_speed: float = 5.4
@export var aggro_range: float = 15.0
@export var attack_range: float = 2.8
@export var gravity: float = 20.0

var hp: float = 115.0
var posture: float = 0.0
var state: AIState = AIState.IDLE
var state_timer: float = 0.0
var flash_timer: float = 0.0
var has_hit: bool = false
var target_player: Node3D = null
var burn_timer: float = 0.0
var burn_tick_timer: float = 0.0
var chill_timer: float = 0.0

var visual_root: Node3D = null
var fallback_rig: Node3D = null
var body_mat: StandardMaterial3D = null
var eye_mat: StandardMaterial3D = null
var telegraph_ring: MeshInstance3D = null


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_build_visuals()


func _build_visuals() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)
	fallback_rig = Node3D.new()
	visual_root.add_child(fallback_rig)

	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.24, 0.16, 0.3)
	body_mat.roughness = 0.65

	eye_mat = StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.95, 0.78, 0.22)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.95, 0.72, 0.18)
	eye_mat.emission_energy_multiplier = 2.4

	var torso: MeshInstance3D = MeshInstance3D.new()
	var tbox: BoxMesh = BoxMesh.new()
	tbox.size = Vector3(0.72, 0.65, 1.35)
	torso.mesh = tbox
	torso.material_override = body_mat
	torso.position = Vector3(0.0, 0.72, 0.0)
	fallback_rig.add_child(torso)

	var head: MeshInstance3D = MeshInstance3D.new()
	var hbox: BoxMesh = BoxMesh.new()
	hbox.size = Vector3(0.5, 0.45, 0.52)
	head.mesh = hbox
	head.material_override = body_mat
	head.position = Vector3(0.0, 1.08, -0.78)
	fallback_rig.add_child(head)

	for side in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var esph: SphereMesh = SphereMesh.new()
		esph.radius = 0.07
		esph.height = 0.14
		eye.mesh = esph
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.14, 1.12, -1.04)
		fallback_rig.add_child(eye)

	ModelLoader.try_attach_glb(visual_root, "res://assets/models/stalker.glb", fallback_rig)

	telegraph_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 1.2
	tor.outer_radius = 1.45
	telegraph_ring.mesh = tor
	var tmat: StandardMaterial3D = StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.albedo_color = Color(1.0, 0.84, 0.22, 0.75)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_ring.material_override = tmat
	telegraph_ring.position = Vector3(0.0, 0.1, 0.0)
	telegraph_ring.visible = false
	add_child(telegraph_ring)


func is_alive() -> bool:
	return state != AIState.DEAD


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		return
	if flash_timer > 0.0:
		flash_timer -= delta
	if state_timer > 0.0:
		state_timer -= delta
	_update_statuses(delta)
	_find_player()
	if not is_on_floor():
		velocity.y -= gravity * delta

	var sm: float = 0.65 if chill_timer > 0.0 else 1.0
	match state:
		AIState.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			if target_player != null and global_position.distance_to(target_player.global_position) <= aggro_range:
				state = AIState.CHASE
		AIState.CHASE:
			if target_player == null:
				state = AIState.IDLE
			else:
				var flat: Vector3 = target_player.global_position - global_position
				flat.y = 0.0
				var dist: float = flat.length()
				if dist <= attack_range:
					state = AIState.TELEGRAPH
					state_timer = 0.52
					has_hit = false
				elif dist > aggro_range * 1.5:
					state = AIState.IDLE
				elif flat.length_squared() > 0.001:
					var d: Vector3 = flat.normalized()
					velocity.x = d.x * move_speed * sm
					velocity.z = d.z * move_speed * sm
					_face(d, delta, 10.0)
		AIState.TELEGRAPH:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			if target_player != null:
				var to_p: Vector3 = target_player.global_position - global_position
				_face(to_p, delta, 8.0)
			if telegraph_ring != null:
				telegraph_ring.visible = true
			if state_timer <= 0.0:
				state = AIState.STRIKE
				state_timer = 0.24
				var fwd: Vector3 = -visual_root.global_transform.basis.z
				velocity.x = fwd.x * 11.5
				velocity.z = fwd.z * 11.5
		AIState.STRIKE:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			if not has_hit and target_player != null and global_position.distance_to(target_player.global_position) <= 2.3:
				has_hit = true
				if target_player.has_method("receive_attack"):
					target_player.call("receive_attack", 14.0, 12.0, self, "shadow", false)
			if state_timer <= 0.0:
				state = AIState.RECOVER
				state_timer = 0.72
		AIState.RECOVER:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			if state_timer <= 0.0:
				state = AIState.CHASE
		AIState.STAGGERED:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			if state_timer <= 0.0:
				posture = 0.0
				state = AIState.CHASE
	move_and_slide()


func _find_player() -> void:
	if target_player != null and is_instance_valid(target_player):
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		target_player = players[0] as Node3D


func _face(dir: Vector3, delta: float, turn_speed: float) -> void:
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.001:
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(-flat.x, -flat.z), minf(1.0, delta * turn_speed))


func _update_statuses(delta: float) -> void:
	if burn_timer > 0.0:
		burn_timer -= delta
		burn_tick_timer -= delta
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 0.8
			_apply_hp_loss(7.0)
			VfxManager.spawn_damage_number(global_position + Vector3(0.0, 1.7, 0.0), "7", Color(1.0, 0.5, 0.16), 32)
	if chill_timer > 0.0:
		chill_timer -= delta

	if body_mat != null:
		if flash_timer > 0.0:
			body_mat.albedo_color = Color(0.98, 0.96, 0.94)
			body_mat.emission_enabled = true
			body_mat.emission = Color(1.0, 0.95, 0.88)
		else:
			body_mat.emission_enabled = false
			if chill_timer > 0.0:
				body_mat.albedo_color = Color(0.3, 0.56, 0.84)
			elif burn_timer > 0.0:
				body_mat.albedo_color = Color(0.65, 0.25, 0.14)
			else:
				body_mat.albedo_color = Color(0.24, 0.16, 0.3)


func apply_status(status_name: String) -> void:
	if status_name == "burning":
		burn_timer = 5.5
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 0.8
	elif status_name == "chilled":
		chill_timer = 6.5


func receive_damage(damage: float, poise_dmg: float, _elem: String, is_heavy: bool, status_apply: String, _attacker: Node3D) -> void:
	if state == AIState.DEAD:
		return
	var total: float = damage * (1.75 if state == AIState.STAGGERED else 1.0)
	var col: Color = Color(1.0, 0.84, 0.22) if state == AIState.STAGGERED else Color(0.96, 0.92, 0.84)
	if is_heavy and chill_timer > 0.0:
		chill_timer = 0.0
		total += 32.0
		poise_dmg += 24.0
		col = Color(0.42, 0.92, 1.0)
		SaveManager.record_synergy("Frost Shatter")
		SoundManager.play("synergy_boom")
		GameEvents.synergy_triggered.emit("Frost Shatter", 32.0)
	if status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.72, 0.34), 8, 4.5)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 1.7, 0.0), "%.0f" % total, col, 40)
	_apply_hp_loss(total)
	_add_posture(poise_dmg)
	emit_target_hud()


func receive_rune_hit(rune: RuneData, status_apply: String, _attacker: Node3D) -> void:
	if state == AIState.DEAD or rune == null:
		return
	var total: float = rune.power
	var poise_dmg: float = rune.poise_damage
	var col: Color = rune.rune_color
	var has_s: bool = (rune.synergy_trigger_status == "burning" and burn_timer > 0.0) or (rune.synergy_trigger_status == "chilled" and chill_timer > 0.0)
	if has_s:
		if rune.synergy_trigger_status == "burning":
			burn_timer = 0.0
		else:
			chill_timer = 0.0
		total += rune.synergy_bonus_damage
		poise_dmg += 28.0
		col = Color(0.48, 0.96, 1.0)
		SaveManager.record_synergy(rune.synergy_name)
		SoundManager.play("synergy_boom")
		GameEvents.synergy_triggered.emit(rune.synergy_name, rune.synergy_bonus_damage)
	elif status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 1.8, 0.0), "%.0f" % total, col, 44)
	_apply_hp_loss(total)
	_add_posture(poise_dmg)
	emit_target_hud()


func on_parried(poise_dmg: float) -> void:
	if telegraph_ring != null:
		telegraph_ring.visible = false
	_add_posture(poise_dmg)
	emit_target_hud()


func _add_posture(amount: float) -> void:
	if state == AIState.STAGGERED or state == AIState.DEAD:
		return
	posture = minf(max_posture, posture + amount)
	if posture >= max_posture:
		state = AIState.STAGGERED
		state_timer = 2.4
		GameEvents.toast_message.emit("STALKER STAGGERED!", Color(1.0, 0.85, 0.25))


func _apply_hp_loss(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		state = AIState.DEAD
		if telegraph_ring != null:
			telegraph_ring.visible = false
		GameEvents.enemy_target_cleared.emit()
		SaveManager.add_material("shroud_essence", 1)
		SaveManager.add_material("emberbloom", 1)
		SoundManager.play("discovery_chime")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 0.9, 0.0), Color(0.8, 0.4, 1.0), 18, 6.0)
		var is_new: bool = SaveManager.unlock_bestiary_entry(bestiary_id)
		if is_new:
			GameEvents.discovery_unlocked.emit("Bestiary: %s" % enemy_name, "+1 Essence · +1 Emberbloom")
		else:
			GameEvents.toast_message.emit("Stalker slain (+1 Essence, +1 Emberbloom)", Color(0.95, 0.85, 0.35))
		queue_free()


func emit_target_hud() -> void:
	if state == AIState.DEAD:
		return
	var tags: Array[String] = []
	if state == AIState.STAGGERED:
		tags.append("STAGGERED")
	if burn_timer > 0.0:
		tags.append("BURNING")
	if chill_timer > 0.0:
		tags.append("CHILLED")
	GameEvents.enemy_targeted.emit(enemy_name, hp, max_hp, posture, max_posture, " · ".join(tags))
