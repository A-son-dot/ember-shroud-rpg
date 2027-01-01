class_name ShroudStalker
extends CharacterBody3D
## Fast prowler enemy powered by CC0 KayKit Skeleton_Rogue.glb with bone-socketed dagger,
## skeletal animations, overhead PARRY/STAGGERED cues, and synergies.

enum AIState { IDLE, CHASE, STRAFE, TELEGRAPH, STRIKE, RECOVER, STAGGERED, DEAD }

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
var strafe_dir: float = 1.0
var state_timer: float = 0.0
var flash_timer: float = 0.0
var has_hit: bool = false
var target_player: Node3D = null
var burn_timer: float = 0.0
var burn_tick_timer: float = 0.0
var chill_timer: float = 0.0

var visual_root: Node3D = null
var fallback_rig: Node3D = null
var char_model: Node3D = null
var char_anim: AnimationPlayer = null
var char_skeleton: Skeleton3D = null
var telegraph_ring: MeshInstance3D = null
var overhead_hud: EnemyBillboardHUD = null
var _last_ov: String = ""


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_build_visuals()
	overhead_hud = EnemyBillboardHUD.new()
	overhead_hud.position = Vector3(0.0, 2.55, 0.0)
	add_child(overhead_hud)
	overhead_hud.update_bars(hp, max_hp, posture, max_posture)


func _build_visuals() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)
	fallback_rig = Node3D.new()
	visual_root.add_child(fallback_rig)

	var body_mat: StandardMaterial3D = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.24, 0.16, 0.3)
	var torso: MeshInstance3D = MeshInstance3D.new()
	var tbox: BoxMesh = BoxMesh.new()
	tbox.size = Vector3(0.72, 1.3, 0.72)
	torso.mesh = tbox
	torso.material_override = body_mat
	torso.position = Vector3(0.0, 0.75, 0.0)
	fallback_rig.add_child(torso)

	var info: Dictionary = ModelLoader.attach_character_glb(visual_root, "res://assets/models/stalker.glb", fallback_rig, Vector3(1.05, 1.05, 1.05))
	if not info.is_empty():
		char_model = info.get("model") as Node3D
		char_anim = info.get("anim") as AnimationPlayer
		char_skeleton = info.get("skeleton") as Skeleton3D
		var holder: Node3D = Node3D.new()
		ModelLoader.attach_to_bone(char_skeleton, ["handslot.r", "hand.r"], holder)
		ModelLoader.try_attach_prop(holder, "res://assets/models/weapons/dagger.gltf")
		ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.12)

	telegraph_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 1.25
	tor.outer_radius = 1.55
	telegraph_ring.mesh = tor
	var tmat: StandardMaterial3D = StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.albedo_color = Color(1.0, 0.84, 0.22, 0.8)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_ring.material_override = tmat
	telegraph_ring.position = Vector3(0.0, 0.12, 0.0)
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
			ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.15)
			if target_player != null and global_position.distance_to(target_player.global_position) <= aggro_range:
				state = AIState.CHASE
		AIState.CHASE:
			if target_player == null:
				state = AIState.IDLE
			else:
				var flat: Vector3 = target_player.global_position - global_position
				flat.y = 0.0
				var dist: float = flat.length()
				if dist <= attack_range + 2.2 and dist > attack_range:
					state = AIState.STRAFE
					strafe_dir = -1.0 if randi() % 2 == 0 else 1.0
					state_timer = randf_range(0.65, 1.15)
				elif dist <= attack_range:
					state = AIState.TELEGRAPH
					state_timer = 0.56
					has_hit = false
					if overhead_hud != null:
						overhead_hud.set_cue("parry")
					ModelLoader.play_anim(char_anim, ["Taunt", "Idle_Combat"], 0.08, 1.4, true)
				elif dist > aggro_range * 1.5:
					state = AIState.IDLE
				elif flat.length_squared() > 0.001:
					var d: Vector3 = flat.normalized()
					velocity.x = d.x * move_speed * sm
					velocity.z = d.z * move_speed * sm
					_face(d, delta, 10.0)
					ModelLoader.play_anim(char_anim, ["Running_A", "Walking_A"], 0.12, 1.25 * sm)
		AIState.STRAFE:
			if target_player == null:
				state = AIState.IDLE
			else:
				var flat: Vector3 = target_player.global_position - global_position
				flat.y = 0.0
				if flat.length_squared() > 0.001:
					var dir_n: Vector3 = flat.normalized()
					var perp: Vector3 = Vector3(-dir_n.z * strafe_dir, 0.0, dir_n.x * strafe_dir)
					var blend_dir: Vector3 = (perp + dir_n * 0.35).normalized()
					velocity.x = blend_dir.x * move_speed * 0.72 * sm
					velocity.z = blend_dir.z * move_speed * 0.72 * sm
					_face(dir_n, delta, 12.0)
					ModelLoader.play_anim(char_anim, ["Walking_A", "Running_A"], 0.12, 1.2 * sm)
				if state_timer <= 0.0:
					state = AIState.TELEGRAPH
					state_timer = 0.52
					has_hit = false
					if overhead_hud != null:
						overhead_hud.set_cue("parry")
					ModelLoader.play_anim(char_anim, ["Taunt", "Idle_Combat"], 0.08, 1.4, true)
		AIState.TELEGRAPH:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			if target_player != null:
				_face(target_player.global_position - global_position, delta, 8.0)
			if telegraph_ring != null:
				telegraph_ring.visible = true
			if state_timer <= 0.0:
				state = AIState.STRIKE
				state_timer = 0.26
				if overhead_hud != null:
					overhead_hud.set_cue("")
				ModelLoader.play_anim(char_anim, ["1H_Melee_Attack_Jump_Chop", "1H_Melee_Attack_Stab"], 0.05, 1.7, true)
				var fwd: Vector3 = -visual_root.global_transform.basis.z
				velocity.x = fwd.x * 11.5
				velocity.z = fwd.z * 11.5
		AIState.STRIKE:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			if not has_hit and target_player != null and global_position.distance_to(target_player.global_position) <= 2.35:
				has_hit = true
				if target_player.has_method("receive_attack"):
					target_player.call("receive_attack", 14.0, 12.0, self, "shadow", false)
			if state_timer <= 0.0:
				state = AIState.RECOVER
				state_timer = 0.65
				var back: Vector3 = visual_root.global_transform.basis.z
				velocity.x = back.x * 5.2
				velocity.z = back.z * 5.2
		AIState.RECOVER:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 6.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 6.0))
			ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.14)
			if state_timer <= 0.0:
				state = AIState.CHASE
		AIState.STAGGERED:
			if telegraph_ring != null:
				telegraph_ring.visible = false
			if overhead_hud != null:
				overhead_hud.set_cue("stagger")
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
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
			VfxManager.spawn_damage_number(global_position + Vector3(0.0, 1.9, 0.0), "7", Color(1.0, 0.5, 0.16), 32)
	if chill_timer > 0.0:
		chill_timer -= delta

	var ov: String = "none"
	if flash_timer > 0.0:
		ov = "flash"
	elif chill_timer > 0.0:
		ov = "chill"
	elif burn_timer > 0.0:
		ov = "burn"
	if ov != _last_ov:
		_last_ov = ov
		if char_model != null:
			if ov == "flash":
				ModelLoader.set_model_emission(char_model, true, Color(1.0, 0.96, 0.92), 1.8)
			elif ov == "chill":
				ModelLoader.set_model_emission(char_model, true, Color(0.28, 0.72, 1.0), 0.75)
			elif ov == "burn":
				ModelLoader.set_model_emission(char_model, true, Color(1.0, 0.36, 0.12), 0.75)
			else:
				ModelLoader.set_model_emission(char_model, false)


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
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.4, 0.0), col, 4.0, 0.38)
		GameEvents.synergy_triggered.emit("Frost Shatter", 32.0)
	if status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.72, 0.34), 8, 4.5)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 1.9, 0.0), "%.0f" % total, col, 40)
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
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.4, 0.0), col, 4.2, 0.38)
		GameEvents.synergy_triggered.emit(rune.synergy_name, rune.synergy_bonus_damage)
	elif status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.0, 0.0), "%.0f" % total, col, 44)
	_apply_hp_loss(total)
	_add_posture(poise_dmg)
	emit_target_hud()


func on_parried(poise_dmg: float) -> void:
	if telegraph_ring != null:
		telegraph_ring.visible = false
	if overhead_hud != null:
		overhead_hud.set_cue("")
	_add_posture(poise_dmg)
	emit_target_hud()


func _add_posture(amount: float) -> void:
	if state == AIState.STAGGERED or state == AIState.DEAD:
		return
	posture = minf(max_posture, posture + amount)
	if posture >= max_posture:
		state = AIState.STAGGERED
		state_timer = 2.4
		ModelLoader.play_anim(char_anim, ["Hit_B", "Hit_A"], 0.08, 0.75, true)
		GameEvents.toast_message.emit("STALKER STAGGERED!", Color(1.0, 0.85, 0.25))


func _apply_hp_loss(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		state = AIState.DEAD
		if telegraph_ring != null:
			telegraph_ring.visible = false
		if overhead_hud != null:
			overhead_hud.visible = false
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
