class_name DungeonTiles
extends TileMapLayer

const EMPTY := -1
const CHEST := 1
const EXIT := 3
const PRESSURE_PLATE := 4
const PLATE_DOOR := 5
const INTERACTION_DATA := "chests"

var removed_cells: Array = []


func cell_at(world_position: Vector2) -> Vector2i:
	return local_to_map(to_local(world_position))


func kind_at(cell: Vector2i) -> int:
	var tile_data := get_cell_tile_data(cell)
	if tile_data == null:
		return EMPTY
	return int(tile_data.get_custom_data(INTERACTION_DATA))


func remove_cell(cell: Vector2i) -> void:
	erase_cell(cell)
	removed_cells.append([cell.x, cell.y])


func restore_removed_cells(cells: Array) -> void:
	removed_cells.clear()
	for cell in cells:
		remove_cell(Vector2i(int(cell[0]), int(cell[1])))


func press_plate(cell: Vector2i) -> void:
	remove_cell(cell)
	for plate in get_used_cells():
		if kind_at(plate) == PRESSURE_PLATE:
			return

	for door in get_used_cells():
		if kind_at(door) == PLATE_DOOR:
			remove_cell(door)
