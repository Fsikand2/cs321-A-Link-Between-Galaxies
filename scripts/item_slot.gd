extends TextureButton

const FOCUS_COLOR := Color.WHITE
const EQUIPPED_COLOR := Color(1.0, 0.85, 0.3)

var item: Item
var is_equipped := false


func setup(new_item: Item, equipped := false) -> void:
	item = new_item
	texture_normal = item.icon
	is_equipped = equipped
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	# Hovering with the mouse highlights the slot the same way the arrow keys do.
	mouse_entered.connect(grab_focus)


# TextureButtons have no built-in highlight, so draw our own borders:
# gold for the equipped item, white for the slot currently selected.
func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if is_equipped:
		draw_rect(rect.grow(-3), EQUIPPED_COLOR, false, 2.0)
	if has_focus():
		draw_rect(rect, FOCUS_COLOR, false, 4.0)
