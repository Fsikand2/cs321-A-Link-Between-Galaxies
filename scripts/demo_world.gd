extends Node2D

const PLAYABLE_BOUNDS := Rect2(54, 96, 688, 576)
const PLAYER_MARGIN := Vector2(8, 10)
const REWARD_CELL := Vector2i(16, 33)
const REWARD_ATLAS_COORDS := Vector2i(13, 3)
const MENU_SCENE := "res://scenes/home_menu.tscn"

@onready var player = $Player
@onready var decoration: DungeonTiles = $Decoration
@onready var status: Label = $GlobalHUD/Root/Status/Row/StatusLabel
@onready var save_error: AcceptDialog = $SaveError

@onready var pressure_plate: Area2D = $PressurePlate
@onready var pressure_plate_2: Area2D = $PressurePlate2

var defeated_enemies: Array[String] = []
var active_plates: Array[bool] = [false, false]
var remaining_enemies := 0
var plate_door_unlocked := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	var data: Dictionary = SaveGame.data_to_load
	SaveGame.data_to_load = {}
	if not data.is_empty():
		player.load_data(data)
		defeated_enemies.assign(data.get("defeated_enemies", []))

	player.keys_changed.connect(_update_keys)
	_update_keys(player.keys)

	for enemy in get_tree().get_nodes_in_group("encounter_enemies"):
		if not is_ancestor_of(enemy):
			continue
		var enemy_id := str(get_path_to(enemy))
		if enemy_id in defeated_enemies:
			enemy.queue_free()
			continue
		remaining_enemies += 1
		enemy.died.connect(_on_enemy_died.bind(enemy_id), CONNECT_ONE_SHOT)

	if remaining_enemies == 0 and not defeated_enemies.is_empty():
		_spawn_reward()

func update_door() -> void:
	if plate_door_unlocked:
		return

	if active_plates[0] and active_plates[1]:
		plate_door_unlocked = true
		player.pickup_success.play()
		decoration.set_plate_door_open(true)

func _exit_tree() -> void:
	get_tree().auto_accept_quit = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and _save():
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not save_error.visible:
		get_viewport().set_input_as_handled()
		return_to_menu()


func _physics_process(_delta: float) -> void:
	player.position = player.position.clamp(
		PLAYABLE_BOUNDS.position + PLAYER_MARGIN,
		PLAYABLE_BOUNDS.end - PLAYER_MARGIN
	)


func return_to_menu() -> void:
	if _save():
		get_tree().change_scene_to_file(MENU_SCENE)


func _save() -> bool:
	var data: Dictionary = player.save_snapshot()
	data["defeated_enemies"] = defeated_enemies
	if SaveGame.write_data(data):
		return true
	save_error.popup_centered()
	return false


func _update_keys(count: int) -> void:
	status.text = "Keys: %d" % count


func _on_enemy_died(enemy_id: String) -> void:
	defeated_enemies.append(enemy_id)
	remaining_enemies -= 1
	if remaining_enemies == 0:
		_spawn_reward()


func _spawn_reward() -> void:
	if [REWARD_CELL.x, REWARD_CELL.y] not in decoration.removed_cells:
		decoration.set_cell(REWARD_CELL, 0, REWARD_ATLAS_COORDS)


func _on_pressure_plate_pressed_changed(is_pressed: bool) -> void:
	active_plates[0] = is_pressed
	update_door()


func _on_pressure_plate_2_pressed_changed(is_pressed: bool) -> void:
	active_plates[1] = is_pressed
	update_door()
