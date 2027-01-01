extends Node
## Split character and world persistence saved as JSON under user://.
## Deep-merges default keys so older saves upgrade cleanly.
## Autoload singleton — intentionally omits class_name.

const CHARACTER_SAVE_PATH: String = "user://character_save.json"
const WORLD_SAVE_PATH: String = "user://world_save.json"

var character_data: Dictionary = {}
var world_data: Dictionary = {}


func _ready() -> void:
	load_character()
	load_world()


func _default_materials() -> Dictionary:
	return {
		"wood": 6,
		"stone": 6,
		"emberbloom": 2,
		"frostmoss": 2,
		"shroud_essence": 0
	}


func _default_character() -> Dictionary:
	return {
		"discovered_weapons": ["iron_longsword"],
		"discovered_runes": ["flame_brand"],
		"equipped_weapon": "iron_longsword",
		"equipped_rune": "flame_brand",
		"weapon_mastery": {"iron_longsword": 0},
		"weapon_upgrades": {},
		"discovered_synergies": [],
		"discovered_talismans": [],
		"equipped_talisman": "",
		"materials": _default_materials(),
		"bestiary": []
	}


func _default_world() -> Dictionary:
	return {
		"placed_pieces": [],
		"cleared_shroud_zones": [],
		"rescued_npcs": [],
		"opened_chests": []
	}


func load_character() -> Dictionary:
	character_data = _default_character()
	if FileAccess.file_exists(CHARACTER_SAVE_PATH):
		var parsed: Variant = _read_json(CHARACTER_SAVE_PATH)
		if parsed is Dictionary:
			var d: Dictionary = parsed as Dictionary
			for key in character_data.keys():
				if d.has(key):
					if key == "materials" and d[key] is Dictionary:
						var merged: Dictionary = _default_materials()
						var saved_mats: Dictionary = d[key] as Dictionary
						for mk in saved_mats.keys():
							merged[mk] = int(saved_mats[mk])
						character_data["materials"] = merged
					else:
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
	GameEvents.materials_changed.emit(get_all_materials())


func get_all_materials() -> Dictionary:
	if not character_data.has("materials") or not (character_data["materials"] is Dictionary):
		character_data["materials"] = _default_materials()
	return character_data["materials"] as Dictionary


func get_material(mat_id: String) -> int:
	var mats: Dictionary = get_all_materials()
	return int(mats.get(mat_id, 0))


func add_material(mat_id: String, amount: int) -> int:
	var mats: Dictionary = get_all_materials()
	var updated: int = maxi(0, int(mats.get(mat_id, 0)) + amount)
	mats[mat_id] = updated
	character_data["materials"] = mats
	save_character()
	GameEvents.materials_changed.emit(mats)
	return updated


func has_materials(cost: Dictionary) -> bool:
	var mats: Dictionary = get_all_materials()
	for k in cost.keys():
		if int(mats.get(k, 0)) < int(cost[k]):
			return false
	return true


func consume_materials(cost: Dictionary) -> bool:
	if not has_materials(cost):
		return false
	var mats: Dictionary = get_all_materials()
	for k in cost.keys():
		mats[k] = maxi(0, int(mats.get(k, 0)) - int(cost[k]))
	character_data["materials"] = mats
	save_character()
	GameEvents.materials_changed.emit(mats)
	return true


func get_weapon_upgrade(weapon_id: String) -> int:
	var upgrades: Dictionary = character_data.get("weapon_upgrades", {}) as Dictionary
	return int(upgrades.get(weapon_id, 0))


func upgrade_weapon(weapon_id: String) -> int:
	var upgrades: Dictionary = character_data.get("weapon_upgrades", {}) as Dictionary
	var tier: int = mini(5, int(upgrades.get(weapon_id, 0)) + 1)
	upgrades[weapon_id] = tier
	character_data["weapon_upgrades"] = upgrades
	save_character()
	return tier


func record_synergy(synergy_name: String) -> bool:
	var list: Array = character_data.get("discovered_synergies", []) as Array
	if not list.has(synergy_name):
		list.append(synergy_name)
		character_data["discovered_synergies"] = list
		save_character()
		GameEvents.synergy_discovered.emit(synergy_name)
		return true
	return false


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


func remove_build_piece_near(pos: Vector3, max_dist: float = 1.2) -> bool:
	var pieces: Array = world_data.get("placed_pieces", []) as Array
	var best_idx: int = -1
	var best_dist: float = max_dist
	for i in range(pieces.size()):
		var item: Variant = pieces[i]
		if not (item is Dictionary):
			continue
		var d: Dictionary = item as Dictionary
		var arr: Array = d.get("pos", []) as Array
		if arr.size() < 3:
			continue
		var p: Vector3 = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
		var dist: float = p.distance_to(pos)
		if dist <= best_dist:
			best_dist = dist
			best_idx = i
	if best_idx >= 0:
		pieces.remove_at(best_idx)
		world_data["placed_pieces"] = pieces
		save_world()
		return true
	return false


func mark_shroud_cleared(zone_id: String) -> void:
	var zones: Array = world_data.get("cleared_shroud_zones", []) as Array
	if not zones.has(zone_id):
		zones.append(zone_id)
		world_data["cleared_shroud_zones"] = zones
		save_world()


func is_shroud_cleared(zone_id: String) -> bool:
	var zones: Array = world_data.get("cleared_shroud_zones", []) as Array
	return zones.has(zone_id)


func is_npc_rescued(npc_id: String) -> bool:
	var npcs: Array = world_data.get("rescued_npcs", []) as Array
	return npcs.has(npc_id)


func mark_npc_rescued(npc_id: String) -> void:
	var npcs: Array = world_data.get("rescued_npcs", []) as Array
	if not npcs.has(npc_id):
		npcs.append(npc_id)
		world_data["rescued_npcs"] = npcs
		save_world()


func is_chest_opened(chest_id: String) -> bool:
	var chests: Array = world_data.get("opened_chests", []) as Array
	return chests.has(chest_id)


func mark_chest_opened(chest_id: String) -> void:
	var chests: Array = world_data.get("opened_chests", []) as Array
	if not chests.has(chest_id):
		chests.append(chest_id)
		world_data["opened_chests"] = chests
		save_world()


func get_discovered_talismans() -> Array:
	var list: Array = character_data.get("discovered_talismans", []) as Array
	return list


func discover_talisman(talisman_id: String) -> bool:
	var list: Array = character_data.get("discovered_talismans", []) as Array
	var is_new: bool = not list.has(talisman_id)
	if is_new:
		list.append(talisman_id)
		character_data["discovered_talismans"] = list
		if str(character_data.get("equipped_talisman", "")) == "":
			character_data["equipped_talisman"] = talisman_id
		save_character()
	return is_new


func get_equipped_talisman() -> String:
	return str(character_data.get("equipped_talisman", ""))


func set_equipped_talisman(talisman_id: String) -> void:
	character_data["equipped_talisman"] = talisman_id
	save_character()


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
