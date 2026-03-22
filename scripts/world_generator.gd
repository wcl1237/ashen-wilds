extends Node
## res://scripts/world_generator.gd
## Procedural terrain generation using FastNoiseLite

signal generation_complete

@export var tilemap: TileMap
@export var map_width: int = 64
@export var map_height: int = 64
@export var noise_scale: float = 0.1
@export var noise_seed: int = 0

# Terrain thresholds
const WATER_THRESHOLD: float = 0.3
const SAND_THRESHOLD: float = 0.4
const GRASS_THRESHOLD: float = 0.6

# Tile atlas coordinates (assumes 16x16 tiles)
const TILE_WATER: Vector2i = Vector2i(0, 0)
const TILE_SAND: Vector2i = Vector2i(1, 0)
const TILE_GRASS: Vector2i = Vector2i(2, 0)
const TILE_DIRT: Vector2i = Vector2i(3, 0)
const TILE_STONE: Vector2i = Vector2i(4, 0)

var noise: FastNoiseLite


func _ready() -> void:
	if tilemap == null:
		tilemap = get_node_or_null("TileMap")
	
	# Generate random seed if not set
	if noise_seed == 0:
		noise_seed = randi()
	
	generate_world()


func generate_world() -> void:
	if tilemap == null:
		push_error("TileMap not found!")
		return
	
	# Setup noise
	noise = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = noise_scale
	noise.fractal_octaves = 3
	noise.fractal_lacunarity = 2.0
	noise.fractal_gain = 0.5
	
	# Clear existing tiles
	tilemap.clear()
	
	# Generate terrain
	for x in range(map_width):
		for y in range(map_height):
			var tile_pos := Vector2i(x - map_width / 2, y - map_height / 2)
			var tile_type := _get_tile_type(x, y)
			tilemap.set_cell(0, tile_pos, 0, tile_type)
	
	print("World generated: ", map_width, "x", map_height, " seed: ", noise_seed)
	generation_complete.emit()


func _get_tile_type(x: int, y: int) -> Vector2i:
	var noise_val: float = noise.get_noise_2d(x, y)
	# Normalize from [-1, 1] to [0, 1]
	noise_val = (noise_val + 1.0) / 2.0
	
	if noise_val < WATER_THRESHOLD:
		return TILE_WATER
	elif noise_val < SAND_THRESHOLD:
		return TILE_SAND
	elif noise_val < GRASS_THRESHOLD:
		return TILE_GRASS
	else:
		# Higher elevation - mix dirt and stone
		if randf() > 0.7:
			return TILE_STONE
		return TILE_DIRT


func regenerate(new_seed: int = 0) -> void:
	if new_seed != 0:
		noise_seed = new_seed
	else:
		noise_seed = randi()
	generate_world()


func get_spawn_position() -> Vector2:
	# Find a grass tile near center for player spawn
	var center := Vector2i(map_width / 2, map_height / 2)
	
	for radius in range(1, 20):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var check_pos := center + Vector2i(x, y)
				var tile_data := tilemap.get_cell_tile_data(0, check_pos)
				if tile_data:
					# Convert tile position to world position
					return tilemap.map_to_local(check_pos)
	
	# Fallback to center
	return tilemap.map_to_local(center)