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
@export var crate_push_force: float = 650.0
@export var crate_grab_reach: float = 18.0
@export var crate_release_distance: float = 28.0
@export var crate_pull_force: float = 650.0

@onready var crate_grab_ray: RayCast2D = $RayCast2D

var grabbed_crate: RigidBody2D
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


func equip_item(item: Item) -> void:
	var icon: Texture2D = item.icon if item != null else null
	equipped_item.texture = icon
	texture_rect.texture = icon

	if item == null or not item.can_move_crates:
		grabbed_crate = null


func _has_crate_glove_equipped() -> bool:
	var item := Inventory.equipped_Item
	return item != null and item.can_move_crates
	
func _update_crate_grab() -> bool:
	if not _has_crate_glove_equipped() or not Input.is_action_pressed("interact"):
		grabbed_crate = null
		return false

	if Input.is_action_just_pressed("interact"):
		crate_grab_ray.target_position = look_at_dir.normalized() * crate_grab_reach
		crate_grab_ray.force_raycast_update()

		var crate := crate_grab_ray.get_collider() as RigidBody2D
		if crate != null and crate.is_in_group("pushable"):
			grabbed_crate = crate

	return is_instance_valid(grabbed_crate)


func _pull_grabbed_crate(intended_velocity: Vector2) -> void:
	if not _has_crate_glove_equipped() or not is_instance_valid(grabbed_crate):
		grabbed_crate = null
		return

	var toward_player := global_position - grabbed_crate.global_position
	if toward_player.length() > crate_release_distance:
		grabbed_crate = null
		return

	var pull_direction := toward_player.normalized()
	var pull_amount := intended_velocity.normalized().dot(pull_direction)

	if pull_amount > 0.0:
		grabbed_crate.apply_central_force(
			pull_direction * crate_pull_force * pull_amount
		)
		if grabbed_crate.has_method("mark_pushed"):
				grabbed_crate.call("mark_pushed")

func _ready() -> void:
	$PlayerHUD/PlayerInfo/HealthBar.max_value = MAX_HEALTH
	hitbox_shape.disabled = true
	Inventory.add_item(
		preload("res://assets/items/Sword.tres")
	)
	set_health(MAX_HEALTH)
	set_magic(MAX_MAGIC)
	
func process_attack():
	var item := Inventory.equipped_Item
	if item == null or item.ranged or item.is_consumable() or item.can_move_crates:
		return
	if Input.is_action_just_pressed("shoot"):
		hitbox_shape.position = look_at_dir * 16
		hitbox_shape.disabled = false
		await get_tree().create_timer(0.15).timeout
		hitbox_shape.disabled = true
		
func _push_crates(intended_velocity: Vector2) -> void:
	if not _has_crate_glove_equipped():
		return
	var pushed: Dictionary = {}

	for index in range(get_slide_collision_count()):
		var collision := get_slide_collision(index)
		var crate := collision.get_collider() as RigidBody2D

		if crate == null or not crate.is_in_group("pushable") or pushed.has(crate):
			continue

		var push_direction := -collision.get_normal()
		var push_amount := intended_velocity.normalized().dot(push_direction)
		if push_amount > 0.0:
			crate.apply_central_force(push_direction * crate_push_force * push_amount)
			if crate.has_method("mark_pushed"):
				crate.call("mark_pushed")
			pushed[crate] = true

func _use_magic_bottle(item: Item) -> void:
	if magic >= MAX_MAGIC:
		return

	if Inventory.consume_one(item):
		set_magic(magic + item.magic_restore)
		if Inventory.equipped_Item == null:
			equip_item(null)
			
func _use_health_bottle(item: Item) -> void:
	if health >= MAX_HEALTH:
		return

	if Inventory.consume_one(item):
		set_health(health + item.health_restore)
		if Inventory.equipped_Item == null:
			equip_item(null)

func _physics_process(delta: float) -> void:
	if is_game_over:
		return
		
	if not _update_crate_grab():
		process_interaction()
	update_movement()
	
	if is_game_over:
		return
	
	var item := Inventory.equipped_Item
	if item != null and item.magic_restore > 0:
		if Input.is_action_just_pressed("shoot"):
			_use_magic_bottle(item)
	elif item != null and item.health_restore > 0:
		if Input.is_action_just_pressed("shoot"):
			_use_health_bottle(item)
	else:
		process_attack()
		update_shooting(delta)
	
	var intended_velocity := velocity
	move_and_slide()
	_push_crates(intended_velocity)
	_pull_grabbed_crate(intended_velocity)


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

	var ahead := decoration.cell_at(global_position + look_at_dir * INTERACTION_DISTANCE)
	var kind := decoration.kind_at(ahead)

	if kind == DungeonTiles.EXIT:
		game_over()
		return

	if not Input.is_action_just_pressed("interact"):
		return

	match kind:
		DungeonTiles.CHEST:
			keys += 1
			decoration.remove_cell(ahead)
			pickup_success.play()
		DungeonTiles.DOOR:
			if(keys >= 1 && decoration.kind_at(ahead) == DungeonTiles.DOOR):
				keys -= 1
				decoration.remove_cell(ahead)
				pickup_success.play()
			else:
				failure.play()
		DungeonTiles.SPECIAL_CHEST:
			var firewand = preload("res://assets/items/FireWand.tres")
			Inventory.add_item(firewand)
			Inventory.equipped_Item = firewand
			equip_item(firewand)
			decoration.remove_cell(Vector2i(16, 33))
		DungeonTiles.EMPTY:
			return
		_:
			failure.play()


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
	if body == self or weapon == null:
		return
	if weapon.ranged or weapon.is_consumable() or weapon.can_move_crates:
		return
	if body.has_method("take_damage"):
		body.take_damage(weapon.damage)
