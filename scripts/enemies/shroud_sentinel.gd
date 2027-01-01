class_name ShroudSentinel
extends CharacterBody3D
## Boss enemy powered by bundled CC0 KayKit Skeleton_Warrior.glb with skeletal animations,
## overhead EnemyBillboardHUD cues (RED = DODGE, GOLD = PARRY, AMBER = STAGGERED),
## hit-flash overlay, shockwaves, elemental synergies, and Shroud Essence drops.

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
var phase: int = 1
var attack_counter: int = 0
var state_timer: float = 0.0
var hitstop_timer: float = 0.0
var flash_timer: float = 0.0
var current_attack_type: int = 0 # 0 = RED Slam, 1 = GOLD Parryable Cleave, 2 = Phase II RED Shroud Spikes
var has_dealt_strike_damage: bool = false
var target_player: Node3D = null

var burn_timer: float = 0.0
var burn_tick_timer: float = 0.0
var chill_timer: float = 0.0
var posture_regen_delay: float = 0.0

var visual_root: Node3D = null
var fallback_rig: Node3D = null
var char_model: Node3D = null
var char_anim: AnimationPlayer = null
var char_skeleton: Skeleton3D = null
var using_kaykit_model: bool = false
var armor_mat: StandardMaterial3D = null
var core_mat: StandardMaterial3D = null
var telegraph_ring: MeshInstance3D = null
var telegraph_mat: StandardMaterial3D = null
var overhead_hud: EnemyBillboardHUD = null
var _last_overlay_state: String = ""


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_build_visuals()
	overhead_hud = EnemyBillboardHUD.new()
	overhead_hud.position = Vector3(0.0, 4.1, 0.0)
	add_child(overhead_hud)
	overhead_hud.update_bars(hp, max_hp, posture, max_posture)


func _build_visuals() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	fallback_rig = Node3D.new()
	fallback_rig.name = "ProceduralRig"
	visual_root.add_child(fallback_rig)

	armor_mat = StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.18, 0.16, 0.24)
	core_mat = StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.68, 0.24, 0.96)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.62, 0.2, 0.95)
	core_mat.emission_energy_multiplier = 2.0

	var torso: MeshInstance3D = MeshInstance3D.new()
	var tbox: BoxMesh = BoxMesh.new()
	tbox.size = Vector3(1.5, 2.2, 1.0)
	torso.mesh = tbox
	torso.material_override = armor_mat
	torso.position = Vector3(0.0, 1.5, 0.0)
	fallback_rig.add_child(torso)

	var info: Dictionary = ModelLoader.attach_character_glb(visual_root, "res://assets/models/sentinel.glb", fallback_rig, Vector3(1.55, 1.55, 1.55))
	if not info.is_empty():
		using_kaykit_model = true
		char_model = info.get("model") as Node3D
		char_anim = info.get("anim") as AnimationPlayer
		char_skeleton = info.get("skeleton") as Skeleton3D
		var w_holder: Node3D = Node3D.new()
		ModelLoader.attach_to_bone(char_skeleton, ["handslot.r", "hand.r"], w_holder)
		ModelLoader.try_attach_prop(w_holder, "res://assets/models/weapons/axe_2handed.gltf")
		ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.12)

	telegraph_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 2.6
	tor.outer_radius = 3.1
	telegraph_ring.mesh = tor
	telegraph_mat = StandardMaterial3D.new()
	telegraph_mat.albedo_color = Color(1.0, 0.25, 0.2, 0.78)
	telegraph_mat.emission_enabled = true
	telegraph_mat.emission = Color(1.0, 0.2, 0.15)
	telegraph_mat.emission_energy_multiplier = 2.8
	telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_ring.material_override = telegraph_mat
	telegraph_ring.position = Vector3(0.0, 0.14, 0.0)
	telegraph_ring.visible = false
	add_child(telegraph_ring)


func is_alive() -> bool:
	return state != AIState.DEAD


func is_staggered() -> bool:
	return state == AIState.STAGGERED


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

	var phase_mult: float = 1.18 if phase >= 2 else 1.0
	var speed_mult: float = (0.65 if chill_timer > 0.0 else 1.0) * phase_mult

	match state:
		AIState.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.16)
			if target_player != null and global_position.distance_to(target_player.global_position) <= aggro_range:
				state = AIState.CHASE
				SoundManager.set_music_state("boss")
				emit_target_hud()

		AIState.CHASE:
			if target_player == null:
				state = AIState.IDLE
				SoundManager.set_music_state("shroud")
			else:
				var to_p: Vector3 = target_player.global_position - global_position
				var flat: Vector3 = Vector3(to_p.x, 0.0, to_p.z)
				var dist: float = flat.length()
				if dist > aggro_range * 1.45:
					state = AIState.IDLE
					SoundManager.set_music_state("shroud")
				elif dist <= attack_range:
					_start_telegraph()
				elif flat.length_squared() > 0.001:
					var dir: Vector3 = flat.normalized()
					velocity.x = dir.x * move_speed * speed_mult
					velocity.z = dir.z * move_speed * speed_mult
					_face_direction(dir, delta, 6.0)
					ModelLoader.play_anim(char_anim, ["Walking_D_Skeletons", "Walking_A", "Running_A"], 0.14, 1.15 * speed_mult)

		AIState.TELEGRAPH:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			if target_player != null:
				_face_direction(target_player.global_position - global_position, delta, 4.5)
			if telegraph_ring != null:
				telegraph_ring.visible = true
				var pulse: float = 0.92 + sin(state_timer * 24.0) * 0.08
				telegraph_ring.scale = Vector3(pulse, 1.0, pulse)
			if state_timer <= 0.0:
				_start_strike()

		AIState.STRIKE:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			if overhead_hud != null:
				overhead_hud.set_cue("")
			if not has_dealt_strike_damage and state_timer < 0.22:
				has_dealt_strike_damage = true
				_execute_strike_hit()
			if state_timer <= 0.0:
				state = AIState.RECOVER
				state_timer = 0.78 if phase >= 2 else 0.95

		AIState.RECOVER:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.14)
			if state_timer <= 0.0:
				state = AIState.CHASE

		AIState.STAGGERED:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
			if overhead_hud != null:
				overhead_hud.set_cue("stagger")
			if state_timer <= 0.0:
				if overhead_hud != null:
					overhead_hud.set_cue("")
				posture = 0.0
				state = AIState.CHASE

	move_and_slide()
	if overhead_hud != null:
		overhead_hud.update_bars(hp, max_hp, posture, max_posture)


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
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(-flat.x, -flat.z), minf(1.0, delta * turn_speed))


func _start_telegraph() -> void:
	state = AIState.TELEGRAPH
	attack_counter += 1
	if phase >= 2 and attack_counter % 3 == 0:
		current_attack_type = 2
	else:
		current_attack_type = attack_counter % 2
	var is_unblockable: bool = (current_attack_type != 1)
	var base_t: float = 0.85 if is_unblockable else 0.72
	state_timer = base_t * (0.85 if phase >= 2 else 1.0)
	has_dealt_strike_damage = false

	var tcol: Color = Color(0.78, 0.2, 1.0) if current_attack_type == 2 else (Color(1.0, 0.2, 0.16) if is_unblockable else Color(1.0, 0.84, 0.22))
	if telegraph_mat != null:
		telegraph_mat.albedo_color = Color(tcol.r, tcol.g, tcol.b, 0.78)
		telegraph_mat.emission = tcol
	if overhead_hud != null:
		overhead_hud.set_cue("dodge" if is_unblockable else "parry")
	ModelLoader.play_anim(char_anim, ["Taunt", "Spellcast_Raise", "2H_Melee_Idle"], 0.1, 1.35, true)


func _start_strike() -> void:
	state = AIState.STRIKE
	state_timer = 0.36
	var fwd: Vector3 = -visual_root.global_transform.basis.z
	if current_attack_type == 2:
		ModelLoader.play_anim(char_anim, ["Spellcast_Shoot", "Taunt"], 0.05, 1.5, true)
		_spawn_shroud_spikes()
		return
	velocity.x = fwd.x * (5.8 if phase >= 2 else 4.8)
	velocity.z = fwd.z * (5.8 if phase >= 2 else 4.8)
	if current_attack_type == 0:
		ModelLoader.play_anim(char_anim, ["2H_Melee_Attack_Chop", "1H_Melee_Attack_Jump_Chop"], 0.05, 1.65, true)
	else:
		ModelLoader.play_anim(char_anim, ["2H_Melee_Attack_Slice", "1H_Melee_Attack_Slice_Horizontal"], 0.05, 1.65, true)


func _execute_strike_hit() -> void:
	if target_player == null or not is_instance_valid(target_player) or current_attack_type == 2:
		return
	var is_unblockable: bool = (current_attack_type == 0)
	if is_unblockable:
		var slam_pos: Vector3 = global_position + Vector3(0.0, 0.28, 0.0) - visual_root.global_transform.basis.z * 1.9
		VfxManager.spawn_sparks(slam_pos, Color(1.0, 0.28, 0.18), 18, 6.4)
		VfxManager.spawn_shockwave(slam_pos, Color(1.0, 0.22, 0.18), 4.8, 0.44)
		if target_player.has_method("add_camera_shake"):
			target_player.call("add_camera_shake", 0.34)
	var dist: float = global_position.distance_to(target_player.global_position)
	var reach: float = 3.8 if is_unblockable else 4.2
	if dist <= reach and target_player.has_method("receive_attack"):
		var dmg: float = (32.0 if is_unblockable else 24.0) * (1.12 if phase >= 2 else 1.0)
		target_player.call("receive_attack", dmg, 25.0, self, "shadow", is_unblockable)


func _spawn_shroud_spikes() -> void:
	if target_player == null or not is_instance_valid(target_player):
		return
	SoundManager.play("rune_fire", 0.12, -3.0)
	var base_target: Vector3 = target_player.global_position
	for i in range(3):
		var offset: Vector3 = Vector3.ZERO if i == 0 else Vector3(randf_range(-3.2, 3.2), 0.0, randf_range(-3.2, 3.2))
		var pt: Vector3 = Vector3(base_target.x + offset.x, TerrainBuilder.get_height_at(base_target.x + offset.x, base_target.z + offset.z), base_target.z + offset.z)
		_spawn_single_spike(pt)


func _spawn_single_spike(pos: Vector3) -> void:
	var warn: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 1.4
	tor.outer_radius = 1.75
	warn.mesh = tor
	var wm: StandardMaterial3D = StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(0.86, 0.24, 1.0, 0.85)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	warn.material_override = wm
	get_parent().add_child(warn)
	warn.global_position = pos + Vector3(0.0, 0.15, 0.0)

	var tw: Tween = get_tree().create_tween()
	tw.tween_interval(0.85)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(warn):
			return
		var erupt_pos: Vector3 = warn.global_position
		warn.queue_free()
		VfxManager.spawn_shockwave(erupt_pos, Color(0.78, 0.22, 1.0), 3.4, 0.38)
		VfxManager.spawn_sparks(erupt_pos + Vector3(0.0, 0.5, 0.0), Color(0.86, 0.35, 1.0), 18, 6.8)
		SoundManager.play("synergy_boom", 0.12, -5.0)
		var spire: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.65
		cyl.height = 3.2
		spire.mesh = cyl
		var sm: StandardMaterial3D = StandardMaterial3D.new()
		sm.albedo_color = Color(0.55, 0.16, 0.88)
		sm.emission_enabled = true
		sm.emission = Color(0.72, 0.24, 1.0)
		sm.emission_energy_multiplier = 2.0
		spire.material_override = sm
		get_parent().add_child(spire)
		spire.global_position = erupt_pos + Vector3(0.0, 1.4, 0.0)
		if target_player != null and is_instance_valid(target_player) and target_player.global_position.distance_to(erupt_pos) <= 2.35:
			if target_player.has_method("receive_attack"):
				target_player.call("receive_attack", 26.0, 20.0, self, "shadow", true)
		var stw: Tween = get_tree().create_tween()
		stw.tween_interval(0.55)
		stw.tween_property(spire, "scale", Vector3(0.05, 0.05, 0.05), 0.28)
		stw.tween_callback(spire.queue_free)
	)


func _update_statuses(delta: float) -> void:
	if burn_timer > 0.0:
		burn_timer -= delta
		burn_tick_timer -= delta
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 0.8
			_apply_hp_loss(8.0)
			VfxManager.spawn_damage_number(global_position + Vector3(0.0, 3.0, 0.0), "8", Color(1.0, 0.5, 0.16), 34)
			emit_target_hud()
	if chill_timer > 0.0:
		chill_timer -= delta

	var ov: String = "none"
	if flash_timer > 0.0:
		ov = "flash"
	elif state == AIState.STAGGERED:
		ov = "stagger"
	elif chill_timer > 0.0:
		ov = "chill"
	elif burn_timer > 0.0:
		ov = "burn"

	if ov != _last_overlay_state:
		_last_overlay_state = ov
		if char_model != null:
			if ov == "flash":
				ModelLoader.set_model_emission(char_model, true, Color(1.0, 0.96, 0.92), 1.8)
			elif ov == "stagger":
				ModelLoader.set_model_emission(char_model, true, Color(1.0, 0.72, 0.18), 0.85)
			elif ov == "chill":
				ModelLoader.set_model_emission(char_model, true, Color(0.28, 0.72, 1.0), 0.75)
			elif ov == "burn":
				ModelLoader.set_model_emission(char_model, true, Color(1.0, 0.36, 0.12), 0.75)
			else:
				ModelLoader.set_model_emission(char_model, false)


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


func receive_damage(damage: float, poise_dmg: float, _elem: String, is_heavy: bool, status_apply: String, _attacker: Node3D) -> void:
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
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.6, 0.0), num_color, 5.2, 0.45)
		GameEvents.synergy_triggered.emit("Frost Shatter", 40.0)
	if status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.8, 0.0), Color(1.0, 0.72, 0.34), 10, 5.2)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 3.0, 0.0), "%.0f" % total_dmg, num_color, 52 if state == AIState.STAGGERED else 44)
	_apply_hp_loss(total_dmg)
	_add_posture(poise_dmg)
	hitstop_timer = 0.03
	emit_target_hud()


func receive_rune_hit(rune: RuneData, status_apply: String, _attacker: Node3D) -> void:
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
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.6, 0.0), num_color, 5.6, 0.48)
		GameEvents.synergy_triggered.emit(rune.synergy_name, rune.synergy_bonus_damage)
	elif status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 3.2, 0.0), "%.0f" % total_dmg, num_color, 48)
	_apply_hp_loss(total_dmg)
	_add_posture(poise_dmg)
	emit_target_hud()


func on_parried(poise_dmg: float) -> void:
	if state == AIState.DEAD:
		return
	if telegraph_ring != null:
		telegraph_ring.visible = false
	if overhead_hud != null:
		overhead_hud.set_cue("")
	_add_posture(poise_dmg)
	if state != AIState.STAGGERED:
		state = AIState.RECOVER
		state_timer = 0.9
		ModelLoader.play_anim(char_anim, ["Hit_B", "Hit_A"], 0.06, 1.0, true)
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
		ModelLoader.play_anim(char_anim, ["Hit_B", "Lie_Down"], 0.1, 0.7, true)
		SoundManager.play("parry_clang", 0.05, -2.0)
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 2.2, 0.0), Color(1.0, 0.85, 0.25), 22, 6.8)
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.4, 0.0), Color(1.0, 0.85, 0.25), 4.2, 0.42)
		GameEvents.toast_message.emit("POSTURE BROKEN!", Color(1.0, 0.85, 0.25))


func _apply_hp_loss(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	if phase == 1 and hp > 0.0 and hp <= max_hp * 0.5:
		phase = 2
		enemy_name = "Awakened Shroud Sentinel"
		SoundManager.play("synergy_boom", 0.08, -1.0)
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.5, 0.0), Color(0.82, 0.28, 1.0), 8.2, 0.65)
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 2.0, 0.0), Color(0.88, 0.38, 1.0), 28, 8.0)
		ModelLoader.play_anim(char_anim, ["Taunt", "Spellcast_Raise"], 0.08, 1.3, true)
		if target_player != null and target_player.has_method("add_camera_shake"):
			target_player.call("add_camera_shake", 0.5)
		GameEvents.discovery_unlocked.emit("AWAKENED PHASE II", "Shroud Sentinel unleashes violet spikes!")
		emit_target_hud()
	if hp <= 0.0:
		_die()


func _die() -> void:
	state = AIState.DEAD
	if telegraph_ring != null:
		telegraph_ring.visible = false
	if overhead_hud != null:
		overhead_hud.visible = false
	ModelLoader.play_anim(char_anim, ["Death_C_Skeletons", "Death_A"], 0.1, 1.0, true)
	SoundManager.set_music_state("sanctuary")
	GameEvents.enemy_target_cleared.emit()
	SaveManager.add_material("shroud_essence", 3)
	SoundManager.play("discovery_chime")
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.8, 0.0), Color(0.75, 0.35, 1.0), 32, 8.2)
	VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.5, 0.0), Color(0.85, 0.52, 1.0), 6.5, 0.65)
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
