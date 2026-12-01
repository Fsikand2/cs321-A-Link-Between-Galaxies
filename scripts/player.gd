extends CharacterBody2D

const SPEED = 50.0
const MAX_HEALTH := 3
const MAX_MAGIC := 100
const SHOT_COST := 20
const INTERACTION_DISTANCE := 16.0

signal keys_changed(count: int)

var health := MAX_HEALTH
var magic := MAX_MAGIC
var keys := 0:
	set(value):
		keys = value
		keys_changed.emit(keys)
var look_at_dir := Vector2.DOWN
var is_game_over = false

@export var projectile_scene: PackedScene
@export var shoot_cooldown: float = 2.0

var shoot_timer: float = 0.0

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@export var decoration: DungeonTiles
@onready var pickup_success: AudioStreamPlayer2D = $Pickup_Success
@onready var failure: AudioStreamPlayer2D = $failure

@onready var death_screen: Control = $PlayerHUD/DeathScreen
@onready var score_label: Label = $PlayerHUD/DeathScreen/CenterContainer/VBoxContainer/ScoreLabel
@onready var menu_button: Button = $PlayerHUD/DeathScreen/CenterContainer/VBoxContainer/MenuButton
@onready var equipped_item: Sprite2D = $EquippedItem
@onready var texture_rect: TextureRect = $PlayerHUD/SelectedItem/TextureRect
@onready var hitbox_shape: CollisionShape2D = $LocalHitRange/CollisionShape2D


func equip_item(item: Item):
	equipped_item.texture = item.icon
	texture_rect.texture = item.icon

func _ready() -> void:
	$PlayerHUD/PlayerInfo/HealthBar.max_value = MAX_HEALTH
	hitbox_shape.disabled = true
	
	Inventory.add_item(
		preload("res://assets/items/FireWand.tres")
	)
	Inventory.add_item(
		preload("res://assets/items/Sword.tres")
	)
	set_health(MAX_HEALTH)
	set_magic(MAX_MAGIC)
	
func process_attack():
	if Inventory.equipped_Item == null:
		return
	if Inventory.equipped_Item.ranged:
		return
	if Input.is_action_just_pressed("shoot"):
		hitbox_shape.position = look_at_dir * 16
		hitbox_shape.disabled = false
		await get_tree().create_timer(0.15).timeout
		hitbox_shape.disabled = true

func _physics_process(delta: float) -> void:
	if is_game_over:
		return

	update_movement()
	process_interaction()
	if is_game_over:
		return
	
	process_attack()
	update_shooting(delta)
	move_and_slide()


func update_shooting(delta: float) -> void:
	if(Inventory.equipped_Item == null || !Inventory.equipped_Item.ranged):
		return
	shoot_timer = maxf(shoot_timer - delta, 0.0)
	if shoot_timer > 0.0 or not Input.is_action_pressed("shoot"):
		return

	shoot_timer = shoot_cooldown
	if magic < SHOT_COST:
		failure.play()
	elif projectile_scene != null && Inventory.equipped_Item:
		shoot()


func shoot() -> void:
	var projectile := projectile_scene.instantiate() as Node2D
	var world := get_parent() as Node2D
	if Inventory.equipped_Item:
		projectile.damage = Inventory.equipped_Item.damage
	projectile.direction = look_at_dir
	projectile.position = world.to_local(global_position + look_at_dir * INTERACTION_DISTANCE)
	world.add_child(projectile)
	set_magic(magic - SHOT_COST)


func set_health(amount: int) -> void:
	health = clampi(amount, 0, MAX_HEALTH)
	$PlayerHUD/PlayerInfo/HealthBar.value = health
	$PlayerHUD/PlayerInfo/HealthLabel.text = "HP  %d / %d" % [health, MAX_HEALTH]

func set_magic(amount: int) -> void:
	magic = clampi(amount, 0, MAX_MAGIC)
	$PlayerHUD/PlayerInfo/MagicBar.value = magic
	$PlayerHUD/PlayerInfo/MagicLabel.text = "MAGIC  %d / %d" % [magic, MAX_MAGIC]

func take_damage(amount: int) -> void:
	if is_game_over or amount <= 0:
		return
	set_health(health - amount)
	if health == 0:
		game_over()


func game_over() -> void:
	if is_game_over:
		return
	set_health(0)
	is_game_over = true
	velocity = Vector2.ZERO
	score_label.text = "Score: " + str(keys * 100)
	death_screen.show()
	menu_button.grab_focus()


func save_snapshot() -> Dictionary:
	return {
		"health": health,
		"magic": magic,
		"keys": keys,
		"position_x": global_position.x,
		"position_y": global_position.y,
		"removed_cells": decoration.removed_cells,
		"game_over": is_game_over
	}


func load_data(data: Dictionary) -> void:
	set_health(int(data.get("health", MAX_HEALTH)))
	set_magic(int(data.get("magic", MAX_MAGIC)))
	keys = int(data["keys"])
	global_position = Vector2(data["position_x"], data["position_y"])
	decoration.restore_removed_cells(data["removed_cells"])
	if data["game_over"] or health == 0:
		game_over()

func process_interaction() -> void:
	if decoration == null:
		return

	var underfoot := decoration.cell_at(global_position)
	if decoration.kind_at(underfoot) == DungeonTiles.PRESSURE_PLATE:
		press_plate(underfoot)

	var ahead := decoration.cell_at(global_position + look_at_dir * INTERACTION_DISTANCE)
	var kind := decoration.kind_at(ahead)
	if kind == DungeonTiles.EXIT:
		game_over()
		return
	if kind == DungeonTiles.EMPTY or not Input.is_action_just_pressed("interact"):
		return

	match kind:
		DungeonTiles.CHEST:
			keys += 1
			decoration.remove_cell(ahead)
			pickup_success.play()
		DungeonTiles.PRESSURE_PLATE:
			press_plate(ahead)
		_:
			failure.play()


func press_plate(cell: Vector2i) -> void:
	decoration.press_plate(cell)
	pickup_success.play()


func update_movement() -> void:
	var direction := Input.get_vector("left", "right", "up", "down")
	velocity = direction * SPEED
	if direction == Vector2.ZERO:
		animated_sprite_2d.play("idle")
		return

	look_at_dir = direction
	if direction.x != 0.0:
		if direction.x < 0.0:
			animated_sprite_2d.flip_h = true
			equipped_item.position.x = -9
			equipped_item.flip_h = true
		else:
			animated_sprite_2d.flip_h = false
			equipped_item.position.x = 9
			equipped_item.flip_h = false
	animated_sprite_2d.play("moving")


func _on_button_pressed() -> void:
	get_parent().return_to_menu()


func _on_local_hit_range_body_entered(body: Node2D) -> void:
	var weapon := Inventory.equipped_Item
	if body == self or weapon == null or weapon.ranged:
		return
	if body.has_method("take_damage"):
		body.take_damage(weapon.damage)
