extends SceneTree
## Scene builder for World scene
## Run: godot --headless --script scenes/build_world.gd

func _initialize() -> void:
	var root := Node2D.new()
	root.name = "World"
	
	# TileMap child
	var tilemap := TileMap.new()
	tilemap.name = "TileMap"
	
	# Create a TileSet programmatically
	var tileset := _create_tileset()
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


func _create_tileset() -> TileSet:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	
	# Create placeholder tiles with simple colors
	# Water, Sand, Grass, Dirt, Stone
	var colors := [
		Color(0.2, 0.4, 0.8),   # Water - blue
		Color(0.9, 0.8, 0.5),   # Sand - yellow
		Color(0.3, 0.6, 0.2),   # Grass - green
		Color(0.5, 0.35, 0.2),  # Dirt - brown
		Color(0.5, 0.5, 0.5),   # Stone - gray
	]
	
	for i in range(5):
		var source := TileSetAtlasSource.new()
		# Create a placeholder texture (16x16 colored square)
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(colors[i])
		var texture := ImageTexture.create_from_image(img)
		source.texture = texture
		source.texture_region_size = Vector2i(16, 16)
		
		# Define the single tile in the atlas (at 0,0)
		# create_tile takes Vector2i position
		source.create_tile(Vector2i(0, 0))
		
		tileset.add_source(source, i)
	
	return tileset


func _set_owners(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		if c.scene_file_path.is_empty():
			_set_owners(c, owner)