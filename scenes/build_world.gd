extends SceneTree
## Scene builder for World scene
## Run: godot --headless --script scenes/build_world.gd

func _initialize() -> void:
	var root := Node2D.new()
	root.name = "World"
	
	# TileMap child
	var tilemap := TileMap.new()
	tilemap.name = "TileMap"
	
	# Load the pixel art tileset
	var tileset := _create_tileset_from_image("res://assets/img/tiles/tileset.png")
	tilemap.tile_set = tileset
	
	root.add_child(tilemap)
	
	# WorldGenerator script
	root.set_script(load("res://scripts/world_generator.gd"))
	root.set("map_width", 64)
	root.set("map_height", 64)
	root.set("noise_scale", 0.08)
	root.set("tilemap", tilemap)
	
	# Save
	_set_owners(root, root)
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/world.tscn")
	print("Saved: res://scenes/world.tscn")
	quit(0)


func _create_tileset_from_image(image_path: String) -> TileSet:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	
	# Load the tileset image
	var texture := load(image_path)
	if texture == null:
		push_error("Failed to load tileset: " + image_path)
		return tileset
	
	# Create a single atlas source from the tileset image
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(16, 16)
	
	# The tileset has 5 tiles in a row (80px wide / 16px = 5 tiles)
	# Create tiles for each terrain type
	for i in range(5):
		source.create_tile(Vector2i(i, 0))
	
	tileset.add_source(source, 0)
	
	return tileset


func _set_owners(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		if c.scene_file_path.is_empty():
			_set_owners(c, owner)