extends SceneTree
## Scene builder for Player scene
## Run: timeout 60 godot --headless --script scenes/build_player.gd

func _initialize() -> void:
	var root := CharacterBody2D.new()
	root.name = "Player"
	
	# PlayerController script
	root.set_script(load("res://scripts/player_controller.gd"))
	
	# CollisionShape2D for movement collision
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 14)  # 12x14 pixel hitbox for 16x16 character
	collision.shape = shape
	collision.position = Vector2(0, 1)  # Slight offset for feet
	root.add_child(collision)
	
	# Sprite2D for player graphics
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	# Create a simple placeholder sprite (16x16 yellow square for now)
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 0.8, 0.2, 1.0))  # Yellow
	var texture := ImageTexture.create_from_image(img)
	sprite.texture = texture
	sprite.centered = true
	sprite.position = Vector2(0, 0)
	root.add_child(sprite)
	
	# HitBox for attacks (Area2D)
	var hit_box := Area2D.new()
	hit_box.name = "HitBox"
	var hit_collision := CollisionShape2D.new()
	hit_collision.name = "CollisionShape2D"
	var hit_shape := RectangleShape2D.new()
	hit_shape.size = Vector2(20, 16)  # Attack range
	hit_collision.shape = hit_shape
	hit_box.add_child(hit_collision)
	root.add_child(hit_box)
	
	# HurtBox for receiving damage (Area2D)
	var hurt_box := Area2D.new()
	hurt_box.name = "HurtBox"
	var hurt_collision := CollisionShape2D.new()
	hurt_collision.name = "CollisionShape2D"
	var hurt_shape := RectangleShape2D.new()
	hurt_shape.size = Vector2(12, 14)
	hurt_collision.shape = hurt_shape
	hurt_box.add_child(hurt_collision)
	root.add_child(hurt_box)
	
	# PlayerStats as child node
	var stats := Node.new()
	stats.name = "Stats"
	stats.set_script(load("res://scripts/player_stats.gd"))
	root.add_child(stats)
	
	# Save
	_set_owners(root, root)
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/player.tscn")
	print("Saved: res://scenes/player.tscn")
	quit(0)


func _set_owners(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		if c.scene_file_path.is_empty():
			_set_owners(c, owner)