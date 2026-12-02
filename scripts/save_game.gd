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
	if data.has("level_complete") and not data["level_complete"] is bool:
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



func _is_whole_number(value: Variant, minimum: int, maximum: int = 2147483647) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value == floor(value) and value >= minimum and value <= maximum
