extends Area2D

@export var speed: float = 45.0
@export var damage: int = 1
@export var lifetime: float = 5.0

var direction := Vector2.RIGHT
var shooter: Node2D
var _spent := false


func _ready() -> void:
	rotation = direction.angle() + PI / 2
	body_entered.connect(_on_body_entered)
	$AnimatedSprite2D.play("default")
	$AudioStreamPlayer2D.play()
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if _spent or body.is_in_group("player"):
		return

	_spent = true
	if is_instance_valid(shooter):
		shooter.hit_enemy(body, damage)
	elif body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
