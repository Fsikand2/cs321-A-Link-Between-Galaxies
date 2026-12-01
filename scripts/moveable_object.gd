extends RigidBody2D

@onready var push_sound: AudioStreamPlayer2D = $AudioStreamPlayer2D

var _last_push_frame := -10


func mark_pushed() -> void:
	_last_push_frame = Engine.get_physics_frames()


func _physics_process(_delta: float) -> void:
	var recently_pushed := Engine.get_physics_frames() - _last_push_frame <= 1
	var is_moving := linear_velocity.length_squared() > 4.0

	if recently_pushed and is_moving:
		if not push_sound.playing:
			push_sound.play()
	elif push_sound.playing:
		push_sound.stop()
