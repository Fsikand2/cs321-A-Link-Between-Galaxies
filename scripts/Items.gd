extends Resource
class_name Item

@export var item_name: String
@export var description: String
@export var damage: float
@export var ranged: int
@export var icon: Texture2D
@export var magic_restore: int = 0
@export var health_restore: int = 0
@export var can_move_crates: bool = false


func is_consumable() -> bool:
	return magic_restore > 0 or health_restore > 0
