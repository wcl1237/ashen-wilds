extends SceneTree
## scenes/build_follower.gd
## Headless scene builder — produces scenes/follower.tscn

func _initialize() -> void:
	print("Building: follower.tscn")

	# Root: CharacterBody2D
	var root := CharacterBody2D.new()
	root.name = "Follower"
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	# Collision shape (capsule)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var cap := CapsuleShape2D.new()
	cap.radius = 7.0
	cap.height = 18.0
	collision.shape = cap
	collision.position = Vector2(0, 2)
	root.add_child(collision)

	# Sprite2D — pixel art drawn via Image
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = _create_placeholder_texture()
	sprite.position = Vector2(0, 0)
	root.add_child(sprite)

	# NameLabel — centered below HP bar, large enough to read at 2x zoom
	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.text = "Follower"
	name_label.position = Vector2(-30, -30)
	name_label.size = Vector2(60, 14)
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.z_index = 5
	root.add_child(name_label)

	# HPBar — clearly above sprite, below speech bubble
	var hp_bar := ProgressBar.new()
	hp_bar.name = "HPBar"
	hp_bar.position = Vector2(-20, -47)
	hp_bar.size = Vector2(40, 8)
	hp_bar.max_value = 50
	hp_bar.value = 50
	hp_bar.show_percentage = false
	hp_bar.z_index = 5
	# Style the HP bar
	var hp_style_fill := StyleBoxFlat.new()
	hp_style_fill.bg_color = Color(0.2, 0.85, 0.2, 1.0)
	hp_style_fill.set_corner_radius_all(2)
	var hp_style_bg := StyleBoxFlat.new()
	hp_style_bg.bg_color = Color(0.15, 0.15, 0.15, 0.8)
	hp_style_bg.set_corner_radius_all(2)
	hp_bar.add_theme_stylebox_override("fill", hp_style_fill)
	hp_bar.add_theme_stylebox_override("background", hp_style_bg)
	root.add_child(hp_bar)

	# SpeechCanvas (CanvasLayer) — for the speech bubble so it renders in screen-space
	# But spec says keep HP bar in world space; speech bubble via CanvasLayer
	# Actually: CanvasLayer as child of CharacterBody2D won't follow position properly.
	# Use a plain Node2D container instead so speech bubble follows the follower in world space.
	var speech_canvas := Node2D.new()
	speech_canvas.name = "SpeechCanvas"
	root.add_child(speech_canvas)

	# Speech bubble panel — positioned ABOVE hp bar
	var speech_bubble := Panel.new()
	speech_bubble.name = "SpeechBubble"
	speech_bubble.position = Vector2(-30, -88)
	speech_bubble.size = Vector2(60, 22)
	speech_bubble.visible = false
	speech_canvas.add_child(speech_bubble)

	# Speech label inside panel
	var speech_label := Label.new()
	speech_label.name = "SpeechLabel"
	speech_label.text = ""
	speech_label.position = Vector2(2, 2)
	speech_label.size = Vector2(56, 18)
	speech_label.add_theme_font_size_override("font_size", 7)
	speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_bubble.add_child(speech_label)

	# Attach script
	var ai_script := load("res://scripts/follower_ai.gd")
	root.set_script(ai_script)

	# Set ownership for serialization
	_set_owner_on_new_nodes(root, root)

	# Pack & save
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("Pack failed: " + str(err))
		quit(1)
		return

	err = ResourceSaver.save(packed, "res://scenes/follower.tscn")
	if err != OK:
		push_error("Save failed: " + str(err))
		quit(1)
		return

	print("Saved: res://scenes/follower.tscn")
	quit(0)


func _create_placeholder_texture() -> ImageTexture:
	# 32x32 pixel art character — neutral gray base so modulate works cleanly
	# Ember = orange/red modulate, Ash = blue/gray modulate applied at runtime
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))  # Transparent background

	# Use neutral medium-gray for all body parts so color modulate is accurate
	var skin_color := Color(0.85, 0.85, 0.85, 1.0)   # light gray "skin"
	var body_color := Color(0.65, 0.65, 0.65, 1.0)   # mid gray "shirt"
	var leg_color := Color(0.45, 0.45, 0.45, 1.0)    # dark gray "pants"
	var eye_color := Color(0.1, 0.1, 0.1, 1.0)
	var outline := Color(0.2, 0.2, 0.2, 1.0)

	# Head: 8x8 at (12, 2)
	for x in range(8):
		for y in range(8):
			img.set_pixel(12 + x, 2 + y, skin_color)

	# Head outline
	for x in range(8):
		img.set_pixel(12 + x, 2, outline)
		img.set_pixel(12 + x, 9, outline)
	for y in range(8):
		img.set_pixel(12, 2 + y, outline)
		img.set_pixel(19, 2 + y, outline)

	# Eyes
	img.set_pixel(14, 5, eye_color)
	img.set_pixel(17, 5, eye_color)

	# Body: 8x10 at (12, 10)
	for x in range(8):
		for y in range(10):
			img.set_pixel(12 + x, 10 + y, body_color)

	# Left arm: 4x8 at (8, 10)
	for x in range(4):
		for y in range(8):
			img.set_pixel(8 + x, 10 + y, body_color)

	# Right arm: 4x8 at (20, 10)
	for x in range(4):
		for y in range(8):
			img.set_pixel(20 + x, 10 + y, body_color)

	# Left leg: 4x10 at (12, 20)
	for x in range(4):
		for y in range(10):
			img.set_pixel(12 + x, 20 + y, leg_color)

	# Right leg: 4x10 at (16, 20)
	for x in range(4):
		for y in range(10):
			img.set_pixel(16 + x, 20 + y, leg_color)

	var tex := ImageTexture.create_from_image(img)
	return tex


func _set_owner_on_new_nodes(node: Node, scene_owner: Node) -> void:
	for child in node.get_children():
		child.owner = scene_owner
		if child.scene_file_path.is_empty():
			_set_owner_on_new_nodes(child, scene_owner)
