extends CanvasLayer

@onready var item_grid = $PanelContainer/VBoxContainer/GridContainer
@onready var description = $PanelContainer/VBoxContainer/DescriptionLabel
@onready var attack_label: Label = $PanelContainer/VBoxContainer/AttackLabel
@onready var equip: Button = $PanelContainer/VBoxContainer/Equip
@onready var texture_rect: TextureRect = $"../PlayerHUD/SelectedItem/TextureRect"

var item_slot_scene = preload("res://scenes/ItemSlot.tscn")
var selected_item = null


func _ready() -> void:
	# Show the keyboard controls at the bottom of the panel.
	var controls := Label.new()
	controls.name = "ControlsLabel"
	controls.text = "Arrows - Choose     X / Enter - Equip     Tab / Esc - Close"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.modulate = Color(1, 1, 1, 0.7)
	$PanelContainer/VBoxContainer.add_child(controls)


func open_inventory() -> void:
	visible = true
	get_tree().paused = true
	update_inventory()


func close_inventory():
	visible = false
	equip.visible = false
	description.text = ""
	attack_label.text = ""
	selected_item = null;
	get_viewport().gui_release_focus()
	get_tree().paused = visible


# _input runs before the menu's buttons see the key. Tab also moves focus
# between buttons in Godot, so it has to be caught here to close the menu.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if visible:
			close_inventory()
		elif not get_tree().paused and not get_parent().is_game_over:
			open_inventory()
		else:
			return
		get_viewport().set_input_as_handled()
		return

	if not visible:
		return

	if event.is_action_pressed("ui_cancel"):
		close_inventory()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		equip_item()
		get_viewport().set_input_as_handled()


func show_item(item: Item) -> void:
	equip.visible = true
	selected_item = item
	var title: String = item.item_name
	if item == Inventory.equipped_Item:
		title += " (equipped)"
	description.text = "Item: " + title + "\n\n" + item.description

	if item.health_restore > 0:
		attack_label.text = "Restores %d health | %d in inventory" % [
			item.health_restore, Inventory.quantity(item)
		]
	elif item.magic_restore > 0:
		attack_label.text = "Restores %d magic | %d in inventory" % [
			item.magic_restore, Inventory.quantity(item)
		]
	elif item.can_move_crates:
		attack_label.text = "Equip to push and pull crates."
	else:
		attack_label.text = "Damage: " + str(item.damage)


func update_inventory():
	for child in item_grid.get_children():
		item_grid.remove_child(child)
		child.queue_free()

	if Inventory.items.is_empty():
		equip.visible = false
		attack_label.text = ""
		description.text = "Your inventory is empty."
		return

	var first_slot: Control = null
	for item in Inventory.items:
		var slot = item_slot_scene.instantiate()
		slot.setup(item, item == Inventory.equipped_Item)

		# Moving onto a slot shows its details; pressing it equips it.
		slot.focus_entered.connect(show_item.bind(item))
		slot.pressed.connect(
			func():
				selected_item = item
				equip_item()
		)

		item_grid.add_child(slot)
		if first_slot == null or item == Inventory.equipped_Item:
			first_slot = slot

	# Start on the equipped item, or the first item if nothing is equipped.
	first_slot.grab_focus.call_deferred()


func equip_item():
	if selected_item == null:
		return
	var player = $".."
	player.equip_item(selected_item)
	close_inventory()
