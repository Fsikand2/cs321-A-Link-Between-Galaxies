extends Node

const STARTING_ITEMS = [
	preload("res://assets/items/Sword.tres")
]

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


func save_data() -> Dictionary:
	var item_paths: Array[String] = []
	var counts := {}
	for item in items:
		item_paths.append(item.resource_path)
		if item.is_consumable():
			counts[item.resource_path] = quantity(item)
	return {
		"items": item_paths,
		"counts": counts,
		"equipped": equipped_Item.resource_path if equipped_Item else ""
	}


func load_data(data: Dictionary) -> void:
	items.clear()
	stack_counts.clear()
	equipped_Item = null
	if not data.has("items"):
		items.assign(STARTING_ITEMS)
		return

	for path in data["items"]:
		if not ResourceLoader.exists(path):
			continue
		var item := load(path) as Item
		if item == null:
			continue
		add_item(item)
		if item.is_consumable():
			stack_counts[item] = int(data.get("counts", {}).get(path, 1))
		if path == data.get("equipped", ""):
			equipped_Item = item
