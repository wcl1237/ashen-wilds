extends SceneTree
## Scene builder for Main scene
## Run: timeout 60 godot --headless --script scenes/build_main.gd

func _initialize() -> void:
	var root := Node2D.new()
	root.name = "Main"
	
	# World (loads from scene)
	var world := preload("res://scenes/world.tscn").instantiate()
	world.name = "World"
	root.add_child(world)
	
	# Player (loads from scene)
	var player := preload("res://scenes/player.tscn").instantiate()
	player.name = "Player"
	player.position = Vector2(0, 0)  # Will be set by WorldGenerator
	root.add_child(player)
	
	# Camera2D
	var camera := Camera2D.new()
	camera.name = "Camera"
	camera.position = Vector2(0, 0)
	camera.zoom = Vector2(2, 2)  # 2x zoom for pixel art
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	player.add_child(camera)
	
	# UI (loads from scene)
	var ui := preload("res://scenes/ui.tscn").instantiate()
	ui.name = "UI"
	root.add_child(ui)
	
	# Save
	_set_owners(root, root)
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/main.tscn")
	print("Saved: res://scenes/main.tscn")
	quit(0)


func _set_owners(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		if c.scene_file_path.is_empty():
			_set_owners(c, owner)