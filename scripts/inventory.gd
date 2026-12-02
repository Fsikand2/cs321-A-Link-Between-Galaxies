extends Node

var items: Array[Item] = []
var equipped_Item: Item = null
var stack_counts: Dictionary = {}


func add_item(item: Item) -> void:
	if item not in items:
		items.append(item)

	if item.is_consumable():
		stack_counts[item] = int(stack_counts.get(item, 0)) + 1


func has_item(item: Item) -> bool:
	return item in items


func quantity(item: Item) -> int:
	if item.is_consumable():
		return int(stack_counts.get(item, 0))
	return 1 if has_item(item) else 0


func consume_one(item: Item) -> bool:
	if not item.is_consumable() or quantity(item) == 0:
		return false

	var remaining := quantity(item) - 1
	if remaining > 0:
		stack_counts[item] = remaining
	else:
		stack_counts.erase(item)
		items.erase(item)
		if equipped_Item == item:
			equipped_Item = null

	return true
