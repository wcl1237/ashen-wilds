extends SceneTree
## Scene builder for UI scene
## Run: timeout 60 godot --headless --script scenes/build_ui.gd

func _initialize() -> void:
	var root := CanvasLayer.new()
	root.name = "UI"
	root.layer = 10
	
	# Main control container
	var control := Control.new()
	control.name = "Control"
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.custom_minimum_size = Vector2(1280, 720)
	root.add_child(control)
	
	# Health bar container (top-left)
	var health_container := HBoxContainer.new()
	health_container.name = "HealthContainer"
	health_container.position = Vector2(20, 20)
	control.add_child(health_container)
	
	# Create heart icons (3 hearts = 100 HP, each heart = ~33 HP)
	for i in range(3):
		var heart := TextureRect.new()
		heart.name = "Heart" + str(i)
		# Create placeholder heart texture (16x16 red square)
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(1.0, 0.2, 0.2, 1.0))  # Red
		var texture := ImageTexture.create_from_image(img)
		heart.texture = texture
		heart.custom_minimum_size = Vector2(16, 16)
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		health_container.add_child(heart)
	
	# Stamina bar (below health)
	var stamina_container := MarginContainer.new()
	stamina_container.name = "StaminaContainer"
	stamina_container.position = Vector2(20, 45)
	control.add_child(stamina_container)
	
	var stamina_bg := ColorRect.new()
	stamina_bg.name = "StaminaBg"
	stamina_bg.color = Color(0.2, 0.2, 0.2, 1.0)
	stamina_bg.custom_minimum_size = Vector2(100, 10)
	stamina_container.add_child(stamina_bg)
	
	var stamina_bar := ProgressBar.new()
	stamina_bar.name = "StaminaBar"
	stamina_bar.position = Vector2(20, 45)
	stamina_bar.custom_minimum_size = Vector2(100, 10)
	stamina_bar.value = 100.0
	stamina_bar.max_value = 100.0
	stamina_bar.show_percentage = false
	control.add_child(stamina_bar)
	
	# Game time display (top-right)
	var time_label := Label.new()
	time_label.name = "TimeLabel"
	time_label.position = Vector2(1200, 20)
	time_label.text = "00:00"
	time_label.add_theme_font_size_override("font_size", 16)
	control.add_child(time_label)
	
	# Save
	_set_owners(root, root)
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/ui.tscn")
	print("Saved: res://scenes/ui.tscn")
	quit(0)


func _set_owners(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		if c.scene_file_path.is_empty():
			_set_owners(c, owner)