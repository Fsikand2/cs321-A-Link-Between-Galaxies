extends Node

const SAVE_PATH = "user://save.json"
var data_to_load: Dictionary = {}

func read_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}

	var json = JSON.new()
	var error = json.parse(file.get_as_text())
	file.close()
	if error != OK:
		return {}
	var data = json.data
	if not data is Dictionary:
		return {}

	for field in ["position_x", "position_y", "keys"]:
		if not data.has(field) or not (data[field] is float or data[field] is int):
			return {}
		if not is_finite(float(data[field])):
			return {}

	if not _is_whole_number(data["keys"], 0) or not data.get("game_over") is bool:
		return {}
	if not data.get("level_complete", false) is bool:
		return {}
	for field in ["health", "magic"]:
		if data.has(field) and not _is_whole_number(data[field], 0):
			return {}
	if not data.get("removed_cells") is Array:
		return {}
	for cell in data["removed_cells"]:
		if not cell is Array or cell.size() != 2:
			return {}
		for coordinate in cell:
			if not _is_whole_number(coordinate, -2147483648, 2147483647):
				return {}

	var defeated = data.get("defeated_enemies", [])
	if not defeated is Array:
		return {}
	for enemy_id in defeated:
		if not enemy_id is String or enemy_id.is_empty():
			return {}

	var inventory = data.get("inventory", {})
	if not inventory is Dictionary:
		return {}
	var items = inventory.get("items", [])
	if not items is Array or not inventory.get("equipped", "") is String:
		return {}
	for path in items:
		if not path is String or not path.begins_with("res://"):
			return {}

	var counts = inventory.get("counts", {})
	if not counts is Dictionary:
		return {}
	for count in counts.values():
		if not _is_whole_number(count, 1):
			return {}

	var item_drops = data.get("item_drops", [])
	if not item_drops is Array:
		return {}
	for drop in item_drops:
		if not drop is Dictionary:
			return {}
		var item_path = drop.get("item")
		if not item_path is String or not item_path.begins_with("res://"):
			return {}
		if not _is_finite_number(drop.get("x")) or not _is_finite_number(drop.get("y")):
			return {}

	if not data.get("plate_door_unlocked", false) is bool:
		return {}
	if data.has("crate_position"):
		var crate_position = data["crate_position"]
		if not crate_position is Dictionary:
			return {}
		for axis in ["x", "y"]:
			if not _is_finite_number(crate_position.get(axis)):
				return {}

	var enemies = data.get("enemies", {})
	if not enemies is Dictionary:
		return {}
	for enemy in enemies.values():
		if not enemy is Dictionary:
			return {}
		var health = enemy.get("health")
		if not _is_finite_number(health) or health <= 0:
			return {}
		for field in ["position_x", "position_y"]:
			if not _is_finite_number(enemy.get(field)):
				return {}

	return data


func write_data(data: Dictionary) -> bool:
	var file = FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return false

	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error = file.get_error()
	file.close()
	if write_error != OK:
		return false

	var result = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(SAVE_PATH + ".tmp"),
		ProjectSettings.globalize_path(SAVE_PATH)
	)
	return result == OK



func _is_finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


func _is_whole_number(value: Variant, minimum: int, maximum: int = 2147483647) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value == floor(value) and value >= minimum and value <= maximum
