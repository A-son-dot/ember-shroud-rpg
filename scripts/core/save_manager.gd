extends Node
## Split character and world persistence saved as JSON under user://.
## Autoload singleton — intentionally omits class_name.

const CHARACTER_SAVE_PATH: String = "user://character_save.json"
const WORLD_SAVE_PATH: String = "user://world_save.json"

var character_data: Dictionary = {}
var world_data: Dictionary = {}


func _ready() -> void:
	load_character()
	load_world()


func _default_character() -> Dictionary:
	return {
		"discovered_weapons": ["iron_longsword"],
		"discovered_runes": ["flame_brand"],
		"equipped_weapon": "iron_longsword",
		"equipped_rune": "flame_brand",
		"weapon_mastery": {"iron_longsword": 0},
		"bestiary": []
	}


func _default_world() -> Dictionary:
	return {
		"placed_pieces": [],
		"cleared_shroud_zones": []
	}


func load_character() -> Dictionary:
	character_data = _default_character()
	if FileAccess.file_exists(CHARACTER_SAVE_PATH):
		var parsed: Variant = _read_json(CHARACTER_SAVE_PATH)
		if parsed is Dictionary:
			var d: Dictionary = parsed as Dictionary
			for key in character_data.keys():
				if d.has(key):
					character_data[key] = d[key]
	return character_data


func save_character() -> void:
	_write_json(CHARACTER_SAVE_PATH, character_data)


func load_world() -> Dictionary:
	world_data = _default_world()
	if FileAccess.file_exists(WORLD_SAVE_PATH):
		var parsed: Variant = _read_json(WORLD_SAVE_PATH)
		if parsed is Dictionary:
			var d: Dictionary = parsed as Dictionary
			for key in world_data.keys():
				if d.has(key):
					world_data[key] = d[key]
	return world_data


func save_world() -> void:
	_write_json(WORLD_SAVE_PATH, world_data)


func reset_saves() -> void:
	character_data = _default_character()
	world_data = _default_world()
	save_character()
	save_world()


func add_discovered_weapon(weapon_id: String) -> bool:
	var list: Array = character_data.get("discovered_weapons", []) as Array
	if not list.has(weapon_id):
		list.append(weapon_id)
		character_data["discovered_weapons"] = list
		var mastery: Dictionary = character_data.get("weapon_mastery", {}) as Dictionary
		if not mastery.has(weapon_id):
			mastery[weapon_id] = 0
		character_data["weapon_mastery"] = mastery
		save_character()
		return true
	return false


func add_discovered_rune(rune_id: String) -> bool:
	var list: Array = character_data.get("discovered_runes", []) as Array
	if not list.has(rune_id):
		list.append(rune_id)
		character_data["discovered_runes"] = list
		save_character()
		return true
	return false


func add_weapon_mastery_xp(weapon_id: String, amount: int) -> int:
	var mastery: Dictionary = character_data.get("weapon_mastery", {}) as Dictionary
	var current: int = int(mastery.get(weapon_id, 0)) + amount
	mastery[weapon_id] = current
	character_data["weapon_mastery"] = mastery
	return current


func get_weapon_mastery_level(weapon_id: String) -> int:
	var mastery: Dictionary = character_data.get("weapon_mastery", {}) as Dictionary
	var xp: int = int(mastery.get(weapon_id, 0))
	return 1 + int(floor(float(xp) / 100.0))


func unlock_bestiary_entry(entry_id: String) -> bool:
	var list: Array = character_data.get("bestiary", []) as Array
	if not list.has(entry_id):
		list.append(entry_id)
		character_data["bestiary"] = list
		save_character()
		return true
	return false


func record_build_piece(piece_type: String, pos: Vector3, rot_y: float) -> void:
	var pieces: Array = world_data.get("placed_pieces", []) as Array
	pieces.append({
		"type": piece_type,
		"pos": [pos.x, pos.y, pos.z],
		"rot_y": rot_y
	})
	world_data["placed_pieces"] = pieces
	save_world()


func mark_shroud_cleared(zone_id: String) -> void:
	var zones: Array = world_data.get("cleared_shroud_zones", []) as Array
	if not zones.has(zone_id):
		zones.append(zone_id)
		world_data["cleared_shroud_zones"] = zones
		save_world()


func is_shroud_cleared(zone_id: String) -> bool:
	var zones: Array = world_data.get("cleared_shroud_zones", []) as Array
	return zones.has(zone_id)


func _read_json(path: String) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		return null
	return json.data


func _write_json(path: String, data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
