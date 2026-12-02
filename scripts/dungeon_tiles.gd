class_name DungeonTiles
extends TileMapLayer

const EMPTY := -1
const CHEST := 1
const EXIT := 3
const DOOR := 4
const PLATE_DOOR := 2
const SPECIAL_CHEST := 6
const INTERACTION_DATA := "chests"

var removed_cells: Array = []

var _door_cell: Vector2i
var _door_source_id := -1
var _door_atlas_coords: Vector2i
var _door_alternative := 0


func _ready() -> void:
	for cell in get_used_cells():
		if kind_at(cell) == PLATE_DOOR:
			_door_cell = cell
			_door_source_id = get_cell_source_id(cell)
			_door_atlas_coords = get_cell_atlas_coords(cell)
			_door_alternative = -1
			break

func set_plate_door_open(is_open: bool) -> void:
	if _door_source_id == -1:
		return

	if is_open:
		erase_cell(_door_cell)
	else:
		set_cell(_door_cell, _door_source_id, _door_atlas_coords, _door_alternative)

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
		var position := Vector2i(int(cell[0]), int(cell[1]))
		if kind_at(position) != PLATE_DOOR:
			remove_cell(position)
