extends Area2D
## res://scripts/hurtbox.gd
## Hurtbox — the Area2D that receives damage and relays it to parent

signal hurt(damage: int)

@export var invincibility_time: float = 0.5

var _invincible: bool = false
var _inv_timer: Timer = null


func _ready() -> void:
	_inv_timer = Timer.new()
	_inv_timer.one_shot = true
	_inv_timer.timeout.connect(_on_inv_timeout)
	add_child(_inv_timer)


func take_hit(damage: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if _invincible:
		return
	
	_invincible = true
	_inv_timer.wait_time = invincibility_time
	_inv_timer.start()
	
	# Relay to parent
	var parent = get_parent()
	if parent and parent.has_method("take_damage"):
		parent.take_damage(damage)
	
	hurt.emit(damage)
	
	# Flash parent sprite alpha 0.3 <-> 1.0
	var sprite: Node = null
	if parent:
		sprite = parent.get_node_or_null("Sprite2D")
	if sprite:
		var tween = create_tween()
		tween.set_loops(3)
		tween.tween_property(sprite, "modulate:a", 0.3, 0.08)
		tween.tween_property(sprite, "modulate:a", 1.0, 0.08)


func _on_inv_timeout() -> void:
	_invincible = false
