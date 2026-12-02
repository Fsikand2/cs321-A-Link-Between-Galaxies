extends CharacterBody2D

signal died

@export var speed: float = 25.0
@export var max_health: float = 5.5
@export var attack_cooldown: float = 2.0
@export var attack_damage: float = 1.0
@export var animation: SpriteFrames
@export var item_drop_scene: PackedScene
@export var drop_item: Item
@export var restores_magic_on_death := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectArea
@onready var attack_area: Area2D = $AttackArea
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var health_bar: ProgressBar = $HealthBar

var health: float
var player: Node2D = null
var cooldown: float = 0.0

var is_dead: bool = false
var is_hurt: bool = false
var is_attacking := false
var attack_landed := false


func _ready() -> void:
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health
	sprite.sprite_frames = animation
	sprite.play("Idle")

	detection_area.body_entered.connect(_on_player_detected)
	detection_area.body_exited.connect(_on_player_left)
	attack_area.body_entered.connect(_on_attack_hit)
	sprite.animation_finished.connect(_on_animation_finished)


func save_data() -> Dictionary:
	return {"health": health, "position_x": position.x, "position_y": position.y}


func load_data(data: Dictionary) -> void:
	health = minf(float(data["health"]), max_health)
	health_bar.value = health
	position = Vector2(data["position_x"], data["position_y"])


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if cooldown > 0:
		cooldown -= delta

	if is_hurt:
		velocity = Vector2.ZERO

	elif is_instance_valid(player):
		var direction = global_position.direction_to(player.global_position)
		velocity = direction * speed
		if cooldown <= 0 and not is_attacking:
			attack()
	else:
		velocity = Vector2.ZERO
	move_and_slide()


func attack() -> void:
	cooldown = attack_cooldown
	is_attacking = true
	attack_landed = false
	sprite.play("Jump")
	# body_entered only fires on entry. A player already in range can also be hit.
	for body in attack_area.get_overlapping_bodies():
		_on_attack_hit(body)


func take_damage(amount: float = 1) -> bool:
	if is_dead or is_hurt or amount <= 0:
		return false

	health = maxf(0.0, health - amount)
	health_bar.value = health

	if health <= 0:
		die()
	else:
		hurt()
	return true


func hurt() -> void:
	is_hurt = true
	is_attacking = false
	velocity = Vector2.ZERO
	sprite.play("Hurt")


func die() -> void:
	is_dead = true
	is_attacking = false
	velocity = Vector2.ZERO

	# Disable enemy collision and attacks
	collision.set_deferred("disabled", true)
	attack_area.set_deferred("monitoring", false)
	detection_area.set_deferred("monitoring", false)

	sprite.play("Death")


func on_death() -> void:
	_spawn_item_drop()
	died.emit()
	queue_free()


func _spawn_item_drop() -> void:
	if item_drop_scene == null or drop_item == null:
		return

	var world := get_parent() as Node2D
	var pickup := item_drop_scene.instantiate() as Area2D
	pickup.item = drop_item
	pickup.position = world.to_local(global_position)
	world.add_child(pickup)


func _on_animation_finished() -> void:
	if sprite.animation == "Jump":
		is_attacking = false
		sprite.play("Idle")
	elif sprite.animation == "Death":
		on_death()
	elif sprite.animation == "Hurt":
		is_hurt = false
		sprite.play("Idle")


func _on_player_detected(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body

func _on_player_left(body: Node2D) -> void:
	if body == player:
		player = null

func _on_attack_hit(body: Node2D) -> void:
	if is_dead or not is_attacking or attack_landed:
		return

	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			attack_landed = true
			body.take_damage(attack_damage)
