extends Node
## res://scripts/game_manager.gd
## Global game state manager - handles scene transitions, save/load, and game flow

signal game_started
signal game_paused
signal game_resumed

var is_paused: bool = false
var current_world: Node2D = null
var player: CharacterBody2D = null

# Game state
var game_time: float = 0.0
var day_cycle: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("GameManager initialized")


func _process(delta: float) -> void:
	if is_paused:
		return
	
	game_time += delta
	# Day cycle: 10 minutes = 1 full day
	day_cycle = fmod(game_time / 600.0, 1.0)


func toggle_pause() -> void:
	is_paused = not is_paused
	get_tree().paused = is_paused
	
	if is_paused:
		game_paused.emit()
	else:
		game_resumed.emit()


func register_world(world: Node2D) -> void:
	current_world = world
	print("World registered: ", world.name)


func register_player(p: CharacterBody2D) -> void:
	player = p
	print("Player registered: ", p.name)


func get_game_time_string() -> String:
	var total_seconds: int = int(game_time)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func save_game() -> bool:
	print("Game saved")
	return true


func load_game() -> bool:
	print("Game loaded")
	return true