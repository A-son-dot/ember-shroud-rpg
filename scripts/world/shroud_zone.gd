class_name ShroudZone
extends Area3D
## Enshrouded-style corrupted mist zone using lightweight distance fog (gl_compatibility safe).
## Permanently clears once its guardian boss falls.

@export var zone_id: String = "basin_shroud"
@export var base_shroud_time: float = 45.0
@export var world_env_path: NodePath

var is_cleared: bool = false
var player_inside: bool = false
var player_ref: Node3D = null
var comfort_bonus: float = 0.0
var max_time: float = 55.0
var time_left: float = 55.0

var normal_fog_color: Color = Color(0.78, 0.66, 0.56)
var normal_fog_density: float = 0.0045
var shroud_fog_color: Color = Color(0.28, 0.16, 0.42)
var shroud_fog_density: float = 0.042
var env_ref: Environment = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	GameEvents.comfort_changed.connect(_on_comfort_changed)

	if world_env_path != NodePath(""):
		var we: Node = get_node_or_null(world_env_path)
		if we is WorldEnvironment:
			env_ref = (we as WorldEnvironment).environment

	if SaveManager.is_shroud_cleared(zone_id):
		is_cleared = true
		GameEvents.shroud_cleared.emit(zone_id)

	max_time = base_shroud_time + 10.0
	time_left = max_time


func _on_comfort_changed(level: int, _rested: float) -> void:
	comfort_bonus = float(level) * 10.0
	max_time = base_shroud_time + comfort_bonus
	if not player_inside:
		time_left = max_time


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_inside = true
		player_ref = body
		SoundManager.set_shroud_ambience(not is_cleared)
		if not is_cleared:
			GameEvents.toast_message.emit("Entered the Shroud — stay vigilant!", Color(0.74, 0.42, 0.98))


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		SoundManager.set_shroud_ambience(false)
		GameEvents.shroud_state_changed.emit(false, time_left, max_time)


func _process(delta: float) -> void:
	if env_ref == null and world_env_path != NodePath(""):
		var we: Node = get_node_or_null(world_env_path)
		if we is WorldEnvironment:
			env_ref = (we as WorldEnvironment).environment

	var target_col: Color = shroud_fog_color if (player_inside and not is_cleared) else normal_fog_color
	var target_den: float = shroud_fog_density if (player_inside and not is_cleared) else normal_fog_density

	if env_ref != null:
		env_ref.fog_enabled = true
		env_ref.fog_light_color = env_ref.fog_light_color.lerp(target_col, minf(1.0, delta * 2.2))
		env_ref.fog_density = lerpf(env_ref.fog_density, target_den, minf(1.0, delta * 2.2))

	if is_cleared:
		return

	if player_inside:
		time_left = maxf(0.0, time_left - delta)
		GameEvents.shroud_state_changed.emit(true, time_left, max_time)
		if time_left <= 0.0 and player_ref != null and player_ref.has_method("on_shroud_expired"):
			time_left = max_time
			player_ref.call("on_shroud_expired")
	else:
		time_left = minf(max_time, time_left + delta * 12.0)


func clear_shroud() -> void:
	if is_cleared:
		return
	is_cleared = true
	player_inside = false
	SoundManager.set_shroud_ambience(false)
	SaveManager.mark_shroud_cleared(zone_id)
	GameEvents.shroud_state_changed.emit(false, max_time, max_time)
	GameEvents.shroud_cleared.emit(zone_id)
	GameEvents.discovery_unlocked.emit("Shroud Basin Purified!", "The Shadow retreats before the Hearth")
