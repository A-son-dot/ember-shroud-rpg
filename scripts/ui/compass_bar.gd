class_name CompassBar
extends Control
## Top-center Cinzel fantasy compass ribbon showing cardinal headings (N/E/S/W) and
## markers for Hearth (◆), unclaimed shrines (✦), rescuable NPCs (★), chests (◈), and Shroud Sentinel (☠).

var player_ref: PlayerController = null
var _font: Font = null


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -180.0
	offset_right = 180.0
	offset_top = 12.0
	offset_bottom = 42.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UITheme.heading_font()
	call_deferred("_find_player")


func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is PlayerController:
		player_ref = players[0] as PlayerController


func _process(_delta: float) -> void:
	if player_ref == null or not is_instance_valid(player_ref):
		_find_player()
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 10.0 or _font == null:
		return

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.1, 0.78), true)
	draw_line(Vector2(0.0, h), Vector2(w, h), Color(0.84, 0.68, 0.34, 0.8), 1.5)
	draw_line(Vector2(w * 0.5, 0.0), Vector2(w * 0.5, 6.0), Color(1.0, 0.88, 0.48, 0.95), 2.0)

	var yaw: float = 0.0
	var ppos: Vector3 = Vector3.ZERO
	if player_ref != null:
		yaw = player_ref.cam_yaw
		ppos = player_ref.global_position

	var fwd: Vector2 = Vector2(-sin(yaw), -cos(yaw)).normalized()
	var fov_half: float = PI * 0.55

	var cardinals: Array = [
		["N", Vector2(0.0, -1.0)],
		["E", Vector2(1.0, 0.0)],
		["S", Vector2(0.0, 1.0)],
		["W", Vector2(-1.0, 0.0)]
	]
	for card in cardinals:
		var lbl: String = str(card[0])
		var dir: Vector2 = card[1] as Vector2
		var ang: float = fwd.angle_to(dir)
		if absf(ang) <= fov_half:
			var x: float = w * 0.5 + (ang / fov_half) * (w * 0.45)
			draw_string(_font, Vector2(x - 6.0, h * 0.68), lbl, HORIZONTAL_ALIGNMENT_CENTER, 14.0, 12, Color(0.92, 0.88, 0.76, 0.9))

	for node in get_tree().get_nodes_in_group("hearth"):
		if node is Node3D:
			_draw_poi_marker((node as Node3D).global_position, ppos, fwd, fov_half, "◆", Color(1.0, 0.62, 0.2))

	for node in get_tree().get_nodes_in_group("discovery_pedestals"):
		if node is DiscoveryPedestal:
			var ped: DiscoveryPedestal = node as DiscoveryPedestal
			if not ped.is_discovered:
				_draw_poi_marker(ped.global_position, ppos, fwd, fov_half, "✦", Color(1.0, 0.88, 0.32))

	for node in get_tree().get_nodes_in_group("camp_npcs"):
		if node is CampNPC:
			var npc: CampNPC = node as CampNPC
			if not npc.is_rescued:
				_draw_poi_marker(npc.global_position, ppos, fwd, fov_half, "★", Color(0.38, 0.95, 1.0))

	for node in get_tree().get_nodes_in_group("loot_chests"):
		if node is LootChest:
			var chest: LootChest = node as LootChest
			if not chest.is_opened:
				_draw_poi_marker(chest.global_position, ppos, fwd, fov_half, "◈", Color(1.0, 0.82, 0.24))

	for node in get_tree().get_nodes_in_group("enemies"):
		if node is ShroudSentinel:
			var boss: ShroudSentinel = node as ShroudSentinel
			if boss.state != ShroudSentinel.AIState.DEAD:
				_draw_poi_marker(boss.global_position, ppos, fwd, fov_half, "☠", Color(0.84, 0.44, 1.0))


func _draw_poi_marker(target: Vector3, origin: Vector3, fwd: Vector2, fov_half: float, glyph: String, col: Color) -> void:
	var diff: Vector2 = Vector2(target.x - origin.x, target.z - origin.z)
	if diff.length_squared() < 1.5:
		return
	var ang: float = fwd.angle_to(diff.normalized())
	if absf(ang) > fov_half:
		return
	var x: float = size.x * 0.5 + (ang / fov_half) * (size.x * 0.45)
	draw_string(_font, Vector2(x - 7.0, size.y * 0.72), glyph, HORIZONTAL_ALIGNMENT_CENTER, 16.0, 13, col)
