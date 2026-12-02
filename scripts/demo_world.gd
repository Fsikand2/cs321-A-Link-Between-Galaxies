extends Node2D

const PLAYABLE_BOUNDS := Rect2(54, 96, 688, 576)
const PLAYER_MARGIN := Vector2(8, 10)
const REWARD_CELL := Vector2i(16, 33)
const REWARD_ATLAS_COORDS := Vector2i(13, 3)
const OLD_PRESSURE_PLATE := [27, 35]
# The chest behind the pressure-plate door.
const PUZZLE_CHEST_CELL := Vector2i(46, 33)
const ITEM_DROP_SCENE := preload("res://scenes/item_drop.tscn")
const CRATE_GLOVE := preload("res://assets/items/glove.tres")
const MENU_SCENE := "res://scenes/home_menu.tscn"

@onready var player = $Player
@onready var decoration: DungeonTiles = $Decoration
@onready var status: Label = $GlobalHUD/Root/Status/Row/StatusLabel
@onready var save_error: AcceptDialog = $SaveError

@onready var crate: RigidBody2D = $Moveable_Object

var defeated_enemies: Array[String] = []
var active_plates: Array[bool] = [false, false]
var remaining_enemies := 0
var plate_door_unlocked := false
var objective_label: Label
# Whether the player has / has equipped the glove, so the objective can update
# when either changes (picking up items has no signal to listen to).
var _last_glove_state := []


func _ready() -> void:
	get_tree().auto_accept_quit = false
	var data: Dictionary = SaveGame.data_to_load
	SaveGame.data_to_load = {}
	if not data.is_empty():
		_restore_progress(data)
		defeated_enemies.assign(data.get("defeated_enemies", []))
		_restore_item_drops(data)

	_create_objective_label()
	player.keys_changed.connect(_update_keys)
	_update_keys(player.keys)

	for enemy in get_tree().get_nodes_in_group("save_enemies"):
		if not is_ancestor_of(enemy):
			continue
		var enemy_id := str(get_path_to(enemy))
		if enemy_id in defeated_enemies:
			enemy.queue_free()
			continue
		var enemy_state: Dictionary = data.get("enemies", {}).get(enemy_id, {})
		if not enemy_state.is_empty():
			enemy.load_data(enemy_state)
		var is_encounter_enemy := enemy.is_in_group("encounter_enemies")
		if is_encounter_enemy:
			remaining_enemies += 1
		enemy.died.connect(_on_enemy_died.bind(enemy_id, is_encounter_enemy), CONNECT_ONE_SHOT)

	if remaining_enemies == 0 and not defeated_enemies.is_empty():
		_spawn_reward()

func _restore_progress(data: Dictionary) -> void:
	var removed_cells: Array = data["removed_cells"]
	var old_plate_pressed := not data.has("level_complete") and OLD_PRESSURE_PLATE in removed_cells
	plate_door_unlocked = data.get("plate_door_unlocked", old_plate_pressed)
	if old_plate_pressed:
		removed_cells.erase(OLD_PRESSURE_PLATE)
	player.load_data(data)
	if not data.has("inventory") and data.has("level_complete") and [REWARD_CELL.x, REWARD_CELL.y] in removed_cells:
		var firewand = preload("res://assets/items/FireWand.tres")
		Inventory.add_item(firewand)
		player.equip_item(firewand)
	if data.has("crate_position"):
		var saved_position: Dictionary = data["crate_position"]
		crate.position = Vector2(saved_position["x"], saved_position["y"])
	if plate_door_unlocked:
		decoration.set_plate_door_open(true)


func _restore_item_drops(data: Dictionary) -> void:
	if not data.has("item_drops") and "SlimeBlue2" in defeated_enemies:
		Inventory.add_item(CRATE_GLOVE)

	for saved_drop in data.get("item_drops", []):
		if not ResourceLoader.exists(saved_drop["item"]):
			continue
		var item := load(saved_drop["item"]) as Item
		if item == null:
			continue
		var pickup := ITEM_DROP_SCENE.instantiate() as Area2D
		pickup.item = item
		pickup.position = Vector2(saved_drop["x"], saved_drop["y"])
		add_child(pickup)


func update_door() -> void:
	if plate_door_unlocked:
		return

	if active_plates[0] and active_plates[1]:
		plate_door_unlocked = true
		player.pickup_success.play()
		decoration.set_plate_door_open(true)
		_update_objective()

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

	var glove_state := [Inventory.has_item(CRATE_GLOVE), Inventory.equipped_Item == CRATE_GLOVE]
	if glove_state != _last_glove_state:
		_last_glove_state = glove_state
		_update_objective()


func return_to_menu() -> void:
	if _save():
		get_tree().change_scene_to_file(MENU_SCENE)


func _save() -> bool:
	var data: Dictionary = player.save_snapshot()
	data["crate_position"] = {"x": crate.position.x, "y": crate.position.y}
	data["plate_door_unlocked"] = plate_door_unlocked
	var defeated := defeated_enemies.duplicate()
	var enemies := {}
	var item_drops: Array[Dictionary] = []
	for pickup in get_tree().get_nodes_in_group("saved_item_drops"):
		if is_ancestor_of(pickup) and not pickup.collected:
			item_drops.append(pickup.save_data())
	for enemy in get_tree().get_nodes_in_group("save_enemies"):
		if not is_ancestor_of(enemy) or enemy.is_queued_for_deletion():
			continue
		var enemy_id := str(get_path_to(enemy))
		if enemy.is_dead:
			defeated.append(enemy_id)
			if enemy.item_drop_scene != null and enemy.drop_item != null:
				item_drops.append({"item": enemy.drop_item.resource_path, "x": enemy.position.x, "y": enemy.position.y})
		else:
			enemies[enemy_id] = enemy.save_data()
	data["defeated_enemies"] = defeated
	data["enemies"] = enemies
	data["item_drops"] = item_drops
	if SaveGame.write_data(data):
		return true
	save_error.popup_centered()
	return false


func _update_keys(count: int) -> void:
	status.text = "Keys held: %d" % count
	# Keys change both when a chest is opened and when a door is unlocked,
	# so this is the right moment to refresh the objective too. Deferred because
	# the player spends the key before the door tile is removed.
	_update_objective.call_deferred()


# Objective line at the top of the screen, telling the player what to do next.
func _create_objective_label() -> void:
	objective_label = Label.new()
	objective_label.name = "ObjectiveLabel"
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_label.add_theme_font_size_override("font_size", 20)
	objective_label.add_theme_constant_override("outline_size", 6)
	objective_label.add_theme_color_override("font_outline_color", Color.BLACK)
	objective_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	objective_label.offset_top = 8
	objective_label.offset_bottom = 36
	$GlobalHUD/Root.add_child(objective_label)


func _update_objective() -> void:
	var doors_left := 0
	for cell in decoration.get_used_cells():
		if decoration.kind_at(cell) == DungeonTiles.DOOR:
			doors_left += 1

	var puzzle_chest_waiting := decoration.kind_at(PUZZLE_CHEST_CELL) == DungeonTiles.CHEST

	if doors_left == 0:
		objective_label.text = "Objective: Reach the dungeon entrance"
	elif player.keys >= 1:
		objective_label.text = "Objective: Use your key on a locked door (%d left)" % doors_left
	elif puzzle_chest_waiting and not plate_door_unlocked:
		# Walk the player through the pressure-plate puzzle one step at a time.
		if not Inventory.has_item(CRATE_GLOVE):
			objective_label.text = "Objective: Get the Power Glove from the blue slime"
		elif Inventory.equipped_Item != CRATE_GLOVE:
			objective_label.text = "Objective: Equip the Power Glove (Tab) to move the crate"
		else:
			objective_label.text = "Objective: Push the crate onto a plate and stand on the other"
	elif puzzle_chest_waiting:
		objective_label.text = "Objective: Open the chest behind the sealed door"
	else:
		objective_label.text = "Objective: Find a key in a chest"


func _on_enemy_died(enemy_id: String, is_encounter_enemy: bool) -> void:
	defeated_enemies.append(enemy_id)
	if not is_encounter_enemy:
		return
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
