extends SceneTree
## Scene builder for slime.tscn
## Generates a standalone slime enemy scene with CharacterBody2D root

func _initialize() -> void:
	print("Building: scenes/slime.tscn")

	# Root node — CharacterBody2D so the script can extend it directly
	var root := CharacterBody2D.new()
	root.name = "Slime"

	# Attach the slime AI script
	var slime_script: Script = load("res://scripts/slime_ai.gd")
	root.set_script(slime_script)

	# CollisionShape2D — circle matching the 32x32 blob
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	col.shape = shape
	root.add_child(col)

	# Sprite2D — texture will be generated at runtime by slime_ai._ready()
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.z_index = 2
	root.add_child(sprite)

	# HPBar — ProgressBar above the slime head
	var hp_bar := ProgressBar.new()
	hp_bar.name = "HPBar"
	hp_bar.min_value = 0
	hp_bar.max_value = 30
	hp_bar.value = 30
	hp_bar.size = Vector2(32, 4)
	hp_bar.position = Vector2(-16, -22)
	hp_bar.show_percentage = false
	hp_bar.z_index = 5

	# Red fill
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.9, 0.1, 0.1, 1.0)
	hp_bar.add_theme_stylebox_override("fill", fill_style)

	# Dark background
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.15, 0.05, 0.05, 0.9)
	hp_bar.add_theme_stylebox_override("background", bg_style)
	root.add_child(hp_bar)

	# Set owner chain for proper serialization
	set_owner_on_new_nodes(root, root)

	# Pack and save
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("Pack failed: " + str(err))
		quit(1)
		return

	err = ResourceSaver.save(packed, "res://scenes/slime.tscn")
	if err != OK:
		push_error("Save failed: " + str(err))
		quit(1)
		return

	print("Saved: res://scenes/slime.tscn")
	quit(0)


func set_owner_on_new_nodes(node: Node, scene_owner: Node) -> void:
	for child in node.get_children():
		child.owner = scene_owner
		if child.scene_file_path.is_empty():
			set_owner_on_new_nodes(child, scene_owner)
