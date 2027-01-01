class_name CinderWraith
extends CharacterBody3D
## Hovering ranged caster powered by CC0 KayKit Skeleton_Mage.glb firing parry-reflectable ShadowOrb projectiles.

enum AIState { IDLE, CASTING, COOLDOWN, STAGGERED, DEAD }

@export var enemy_name: String = "Cinder Wraith"
@export var bestiary_id: String = "cinder_wraith"
@export var max_hp: float = 105.0
@export var max_posture: float = 45.0
@export var aggro_range: float = 20.0

var hp: float = 105.0
var posture: float = 0.0
var state: AIState = AIState.IDLE
var state_timer: float = 0.0
var blink_cooldown: float = 0.0
var flash_timer: float = 0.0
var hover_time: float = 0.0
var base_y: float = 0.0
var target_player: Node3D = null
var burn_timer: float = 0.0
var burn_tick_timer: float = 0.0
var chill_timer: float = 0.0

var visual_root: Node3D = null
var fallback_rig: Node3D = null
var char_model: Node3D = null
var char_anim: AnimationPlayer = null
var overhead_hud: EnemyBillboardHUD = null
var _last_ov: String = ""


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	base_y = global_position.y
	_build_visuals()
	overhead_hud = EnemyBillboardHUD.new()
	overhead_hud.position = Vector3(0.0, 2.95, 0.0)
	add_child(overhead_hud)
	overhead_hud.update_bars(hp, max_hp, posture, max_posture)


func _build_visuals() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)
	fallback_rig = Node3D.new()
	visual_root.add_child(fallback_rig)

	var robe: MeshInstance3D = MeshInstance3D.new()
	var rcyl: CylinderMesh = CylinderMesh.new()
	rcyl.top_radius = 0.25
	rcyl.bottom_radius = 0.72
	rcyl.height = 2.0
	robe.mesh = rcyl
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color(0.32, 0.14, 0.42)
	robe.material_override = rmat
	robe.position = Vector3(0.0, 1.4, 0.0)
	fallback_rig.add_child(robe)

	var info: Dictionary = ModelLoader.attach_character_glb(visual_root, "res://assets/models/wraith.glb", fallback_rig, Vector3(1.15, 1.15, 1.15))
	if not info.is_empty():
		char_model = info.get("model") as Node3D
		char_anim = info.get("anim") as AnimationPlayer
		ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.12)


func is_alive() -> bool:
	return state != AIState.DEAD


func is_staggered() -> bool:
	return state == AIState.STAGGERED


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		return
	hover_time += delta
	if flash_timer > 0.0:
		flash_timer -= delta
	if state_timer > 0.0:
		state_timer -= delta
	if blink_cooldown > 0.0:
		blink_cooldown -= delta
	global_position.y = base_y + sin(hover_time * 2.8) * 0.26

	_update_statuses(delta)
	_find_player()

	# Tactical blink away if player closes in
	if state != AIState.STAGGERED and blink_cooldown <= 0.0 and target_player != null:
		if global_position.distance_to(target_player.global_position) < 3.6:
			_blink_evade()

	match state:
		AIState.IDLE:
			ModelLoader.play_anim(char_anim, ["Idle_Combat", "Idle"], 0.15)
			if target_player != null and global_position.distance_to(target_player.global_position) <= aggro_range:
				state = AIState.CASTING
				state_timer = 1.15
				if overhead_hud != null:
					overhead_hud.set_cue("parry")
				ModelLoader.play_anim(char_anim, ["Spellcast_Long", "Spellcasting"], 0.1, 1.2, true)
		AIState.CASTING:
			if target_player == null:
				state = AIState.IDLE
			else:
				_face(target_player.global_position - global_position, delta, 6.0)
				if state_timer <= 0.0:
					if overhead_hud != null:
						overhead_hud.set_cue("")
					ModelLoader.play_anim(char_anim, ["Spellcast_Shoot"], 0.05, 1.4, true)
					_fire_orb()
					state = AIState.COOLDOWN
					state_timer = 2.6 if chill_timer <= 0.0 else 3.6
		AIState.COOLDOWN:
			if target_player != null:
				_face(target_player.global_position - global_position, delta, 4.0)
			if state_timer <= 0.0:
				if target_player != null and global_position.distance_to(target_player.global_position) <= aggro_range * 1.25:
					state = AIState.CASTING
					state_timer = 1.1
					if overhead_hud != null:
						overhead_hud.set_cue("parry")
					ModelLoader.play_anim(char_anim, ["Spellcast_Long", "Spellcasting"], 0.1, 1.2, true)
				else:
					state = AIState.IDLE
		AIState.STAGGERED:
			if overhead_hud != null:
				overhead_hud.set_cue("stagger")
			if state_timer <= 0.0:
				if overhead_hud != null:
					overhead_hud.set_cue("")
				posture = 0.0
				state = AIState.COOLDOWN
				state_timer = 1.2

	if overhead_hud != null:
		overhead_hud.update_bars(hp, max_hp, posture, max_posture)


func _blink_evade() -> void:
	blink_cooldown = 7.5
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.4, 0.0), Color(0.75, 0.35, 1.0), 18, 5.8)
	SoundManager.play("rune_wind", 0.12, -4.0)
	var away: Vector3 = global_position - target_player.global_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3(1.0, 0.0, 0.0)
	else:
		away = away.normalized()
	var nx: float = clampf(global_position.x + away.x * 6.5, -24.0, 24.0)
	var nz: float = clampf(global_position.z + away.z * 6.5, -38.0, -14.0)
	base_y = TerrainBuilder.get_height_at(nx, nz) + 1.6
	global_position = Vector3(nx, base_y, nz)
	VfxManager.spawn_shockwave(global_position, Color(0.72, 0.32, 1.0), 3.0, 0.36)
	_fire_orb()


func _fire_orb() -> void:
	if target_player == null:
		return
	var origin: Vector3 = global_position + Vector3(0.0, 1.65, 0.0)
	var target_pt: Vector3 = target_player.global_position + Vector3(0.0, 1.1, 0.0)
	var dir: Vector3 = target_pt - origin
	if dir.length_squared() < 0.001:
		return
	var orb: ShadowOrb = ShadowOrb.new()
	orb.direction = dir.normalized()
	orb.owner_enemy = self
	get_parent().add_child(orb)
	orb.global_position = origin
	SoundManager.play("rune_fire", 0.1, -6.0)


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
			VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.5, 0.0), "7", Color(1.0, 0.5, 0.16), 32)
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
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.6, 0.0), col, 4.0, 0.38)
		GameEvents.synergy_triggered.emit("Frost Shatter", 32.0)
	if status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.6, 0.0), Color(0.86, 0.46, 1.0), 10, 4.8)
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.6, 0.0), "%.0f" % total, col, 40)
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
		VfxManager.spawn_shockwave(global_position + Vector3(0.0, 0.6, 0.0), col, 4.2, 0.38)
		GameEvents.synergy_triggered.emit(rune.synergy_name, rune.synergy_bonus_damage)
	elif status_apply != "":
		apply_status(status_apply)
	flash_timer = 0.12
	VfxManager.spawn_damage_number(global_position + Vector3(0.0, 2.7, 0.0), "%.0f" % total, col, 44)
	_apply_hp_loss(total)
	_add_posture(poise_dmg)
	emit_target_hud()


func _add_posture(amount: float) -> void:
	if state == AIState.STAGGERED or state == AIState.DEAD:
		return
	posture = minf(max_posture, posture + amount)
	if posture >= max_posture:
		state = AIState.STAGGERED
		state_timer = 2.5
		ModelLoader.play_anim(char_anim, ["Hit_B", "Hit_A"], 0.08, 0.75, true)
		GameEvents.toast_message.emit("WRAITH STAGGERED!", Color(1.0, 0.85, 0.25))


func _apply_hp_loss(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		state = AIState.DEAD
		if overhead_hud != null:
			overhead_hud.visible = false
		GameEvents.enemy_target_cleared.emit()
		SaveManager.add_material("shroud_essence", 1)
		SaveManager.add_material("frostmoss", 1)
		SoundManager.play("discovery_chime")
		VfxManager.spawn_sparks(global_position + Vector3(0.0, 1.5, 0.0), Color(0.84, 0.42, 1.0), 20, 6.2)
		var is_new: bool = SaveManager.unlock_bestiary_entry(bestiary_id)
		if is_new:
			GameEvents.discovery_unlocked.emit("Bestiary: %s" % enemy_name, "Parry orbs back! (+1 Essence, +1 Frostmoss)")
		else:
			GameEvents.toast_message.emit("Wraith banished (+1 Essence, +1 Frostmoss)", Color(0.95, 0.85, 0.35))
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
