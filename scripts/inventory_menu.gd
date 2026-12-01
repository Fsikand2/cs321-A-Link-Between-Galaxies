extends CanvasLayer

@onready var item_grid = $PanelContainer/VBoxContainer/GridContainer
@onready var description = $PanelContainer/VBoxContainer/DescriptionLabel
@onready var attack_label: Label = $PanelContainer/VBoxContainer/AttackLabel
@onready var equip: Button = $PanelContainer/VBoxContainer/Equip
@onready var texture_rect: TextureRect = $"../PlayerHUD/SelectedItem/TextureRect"

var item_slot_scene = preload("res://scenes/ItemSlot.tscn")
var selected_item = null

func close_inventory():
	visible = false
	equip.visible = false
	description.text = ""
	attack_label.text = ""
	selected_item = null;
	get_tree().paused = visible

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("inventory"):
		return
	if not visible and (get_tree().paused or get_parent().is_game_over):
		return
		
	visible = not visible
	get_tree().paused = visible
	if visible:
		update_inventory()
	get_viewport().set_input_as_handled()

func show_item(item: Item):
	equip.visible = true
	selected_item = item
	description.text = "Item: " + item.item_name + "\n\n" + item.description
	attack_label.text = "Damage: " + str(item.damage)

func update_inventory():
	for child in item_grid.get_children():
		child.queue_free()

	for item in Inventory.items:
		var slot = item_slot_scene.instantiate()

		slot.setup(item)

		slot.pressed.connect(
			func():
				show_item(item)
		)

		item_grid.add_child(slot)
		
func equip_item():
	if selected_item == null:
		return
	Inventory.equipped_Item = selected_item
	var player = $".."
	player.equip_item(selected_item)
	close_inventory()
