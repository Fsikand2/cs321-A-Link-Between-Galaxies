extends Node

var items: Array[Item] = []
var equipped_Item: Item = null

func add_item(item: Item) -> void:
	if item not in items:
		items.append(item)

func has_item(item: Item) -> bool:
	return item in items
