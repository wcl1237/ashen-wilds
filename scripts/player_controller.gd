extends CharacterBody2D
## res://scripts/player_controller.gd
## Player movement and input handling

signal attacked
signal damaged(amount: int)
signal died

const MOVE_SPEED: float = 120.0
const DASH_SPEED: float = 300.0
const DASH_DURATION: float = 0.15
const DASH_COOLDOWN: float = 0.5

@export var max_health: int = 100
@export var current_health: int = 100

var is_dashing: bool = false
var dash_direction: Vector2 = Vector2.ZERO
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var hit_box: Area2D = $HitBox
@onready var hurt_box: Area2D = $HurtBox

# Animation state
var facing_direction: Vector2 = Vector2.DOWN
var is_moving: bool = false


func _ready() -> void:
	# Register with GameManager if available (autoload)
	if GameManager:
		GameManager.register_player(self)
	
	# Connect hurt box signal
	if hurt_box:
		hurt_box.area_entered.connect(_on_hurt_entered)


func _physics_process(delta: float) -> void:
	# Update dash cooldown
	if dash_cooldown_timer > 0:
		dash_cooldown_timer -= delta
	
	# Handle dash
	if is_dashing:
		_perform_dash(delta)
		return
	
	# Get input direction
	var input_dir := _get_input_direction()
	
	# Check for dash input
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0 and input_dir != Vector2.ZERO:
		_start_dash(input_dir)
		return
	
	# Apply movement
	if input_dir != Vector2.ZERO:
		velocity = input_dir * MOVE_SPEED
		facing_direction = input_dir
		is_moving = true
	else:
		velocity = Vector2.ZERO
		is_moving = false
	
	# Update animation
	_update_animation()
	
	move_and_slide()


func _get_input_direction() -> Vector2:
	var dir := Vector2.ZERO
	dir.x = Input.get_axis("move_left", "move_right")
	dir.y = Input.get_axis("move_up", "move_down")
	return dir.normalized()


func _start_dash(direction: Vector2) -> void:
	is_dashing = true
	dash_direction = direction.normalized()
	dash_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN
	
	# Disable hurt box during dash
	if hurt_box:
		hurt_box.set_deferred("monitoring", false)


func _perform_dash(delta: float) -> void:
	velocity = dash_direction * DASH_SPEED
	dash_timer -= delta
	
	move_and_slide()
	
	if dash_timer <= 0:
		is_dashing = false
		# Re-enable hurt box
		if hurt_box:
			hurt_box.set_deferred("monitoring", true)


func _update_animation() -> void:
	# Animation will be implemented with actual sprites
	# For now, just flip sprite based on direction
	if sprite and velocity.x != 0:
		sprite.flip_h = velocity.x < 0


func _on_hurt_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_attack"):
		var damage: int = 10  # Default damage
		_take_damage(damage)


func _take_damage(amount: int) -> void:
	current_health -= amount
	damaged.emit(amount)
	
	if current_health <= 0:
		current_health = 0
		died.emit()
		_handle_death()


func _handle_death() -> void:
	# Disable movement, play death animation
	set_physics_process(false)
	print("Player died!")
	# TODO: Trigger game over screen


func attack() -> void:
	attacked.emit()
	# TODO: Enable hit box for attack duration


func heal(amount: int) -> void:
	current_health = min(current_health + amount, max_health)
	print("Healed: ", amount, " HP: ", current_health)