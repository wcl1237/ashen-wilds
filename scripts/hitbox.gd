extends Area2D
## res://scripts/hitbox.gd
## Hitbox — the Area2D that deals damage when active

signal hit(target: Node)

@export var damage: int = 10
@export var knockback_force: float = 200.0
var active: bool = false

var _timer: Timer = null


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func activate(duration: float = 0.2) -> void:
	active = true
	_timer.wait_time = duration
	_timer.start()


func _on_timer_timeout() -> void:
	active = false


func _on_body_entered(body: Node) -> void:
	if not active:
		return
	if body.has_method("take_damage"):
		body.take_damage(damage)
		hit.emit(body)


func _on_area_entered(area: Area2D) -> void:
	if not active:
		return
	if area.has_method("take_damage"):
		area.take_damage(damage)
		hit.emit(area)
	elif area.get_parent() and area.get_parent().has_method("take_damage"):
		area.get_parent().take_damage(damage)
		hit.emit(area.get_parent())
