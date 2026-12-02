class_name ItemDrop
extends Area2D

var item: Item
var collected := false

func _ready() -> void:
	add_to_group("saved_item_drops")
	$Sprite2D.texture = item.icon
	body_entered.connect(_on_body_entered)


func save_data() -> Dictionary:
	return {"item": item.resource_path, "x": position.x, "y": position.y}


func _on_body_entered(body: Node2D) -> void:
	if collected or not body.is_in_group("player"):
		return

	collected = true
	Inventory.add_item(item)
	queue_free()
