extends Area2D

signal pressed_changed(is_pressed: bool)
@onready var press_sound: AudioStreamPlayer2D = $AudioStreamPlayer2D

var _weights: Dictionary = {}


func _ready() -> void:
	add_to_group("pressure_plates")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func is_pressed() -> bool:
	return not _weights.is_empty()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("plate_weight"):
		return

	var was_empty := _weights.is_empty()
	_weights[body.get_instance_id()] = true

	if was_empty:
		press_sound.play()
		pressed_changed.emit(true)


func _on_body_exited(body: Node2D) -> void:
	if _weights.erase(body.get_instance_id()) and _weights.is_empty():
		pressed_changed.emit(false)
