extends Node
## res://scripts/player_stats.gd
## Player statistics: health, stamina, inventory

signal health_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal died

@export var max_health: int = 100
@export var max_stamina: float = 100.0

var current_health: int:
	set(value):
		var old := current_health
		current_health = clampi(value, 0, max_health)
		if current_health != old:
			health_changed.emit(current_health, max_health)
			if current_health <= 0:
				died.emit()

var current_stamina: float:
	set(value):
		var old := current_stamina
		current_stamina = clampf(value, 0.0, max_stamina)
		if abs(current_stamina - old) > 0.1:
			stamina_changed.emit(current_stamina, max_stamina)

# Stamina regeneration
@export var stamina_regen_rate: float = 20.0  # per second
@export var stamina_dash_cost: float = 25.0

# Inventory
var inventory: Array[String] = []
var inventory_size: int = 20


func _ready() -> void:
	current_health = max_health
	current_stamina = max_stamina


func _process(delta: float) -> void:
	# Regenerate stamina
	if current_stamina < max_stamina:
		current_stamina += stamina_regen_rate * delta


func take_damage(amount: int) -> void:
	current_health -= amount
	print("Took damage: ", amount, " HP: ", current_health)


func heal(amount: int) -> void:
	current_health += amount
	print("Healed: ", amount, " HP: ", current_health)


func use_stamina(amount: float) -> bool:
	if current_stamina >= amount:
		current_stamina -= amount
		return true
	return false


func add_item(item_id: String) -> bool:
	if inventory.size() < inventory_size:
		inventory.append(item_id)
		print("Added item: ", item_id)
		return true
	return false


func remove_item(item_id: String) -> bool:
	var idx := inventory.find(item_id)
	if idx >= 0:
		inventory.remove_at(idx)
		print("Removed item: ", item_id)
		return true
	return false


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)