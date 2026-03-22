extends SceneTree
## Scene builder for wolf.tscn
## Generates wolf enemy scene with CharacterBody2D root

func _initialize() -> void:
	print("Building: scenes/wolf.tscn")

	# Root node — CharacterBody2D so the script can extend it directly
	var root := CharacterBody2D.new()
	root.name = "Wolf"

	# Attach the wolf AI script
	var wolf_script: Script = load("res://scripts/wolf_ai.gd")
	root.set_script(wolf_script)

	# CollisionShape2D — capsule matching the 48x48 wolf body
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := CapsuleShape2D.new()
	shape.radius = 10.0
	shape.height = 24.0
	col.shape = shape
	root.add_child(col)

	# Sprite2D — texture generated at runtime by wolf_ai._ready()
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.z_index = 2
	root.add_child(sprite)

	# HPBar — ProgressBar above the wolf head
	var hp_bar := ProgressBar.new()
	hp_bar.name = "HPBar"
	hp_bar.min_value = 0
	hp_bar.max_value = 60
	hp_bar.value = 60
	hp_bar.size = Vector2(40, 4)
	hp_bar.position = Vector2(-20, -32)
	hp_bar.show_percentage = false
	hp_bar.z_index = 5
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.9, 0.1, 0.1, 1.0)
	hp_bar.add_theme_stylebox_override("fill", fill_style)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.15, 0.05, 0.05, 0.9)
	hp_bar.add_theme_stylebox_override("background", bg_style)
	root.add_child(hp_bar)

	# AlertLabel — "!" shown when alert triggered
	var alert_label := Label.new()
	alert_label.name = "AlertLabel"
	alert_label.text = "!"
	alert_label.visible = false
	alert_label.size = Vector2(20, 24)
	alert_label.position = Vector2(-6, -52)
	alert_label.z_index = 6
	root.add_child(alert_label)

	# HowlLabel — "Awoooo!" during howl
	var howl_label := Label.new()
	howl_label.name = "HowlLabel"
	howl_label.text = "Awoooo!"
	howl_label.visible = false
	howl_label.size = Vector2(70, 20)
	howl_label.position = Vector2(-20, -66)
	howl_label.z_index = 6
	root.add_child(howl_label)

	# TerritoryMarker — Node2D with territory_marker script
	var territory_marker := Node2D.new()
	territory_marker.name = "TerritoryMarker"
	var tm_script: Script = load("res://scripts/territory_marker.gd")
	territory_marker.set_script(tm_script)
	territory_marker.z_index = -1
	root.add_child(territory_marker)

	# Set owner chain for proper serialization
	set_owner_on_new_nodes(root, root)

	# Pack and save
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("Pack failed: " + str(err))
		quit(1)
		return

	err = ResourceSaver.save(packed, "res://scenes/wolf.tscn")
	if err != OK:
		push_error("Save failed: " + str(err))
		quit(1)
		return

	print("Saved: res://scenes/wolf.tscn")
	quit(0)


func set_owner_on_new_nodes(node: Node, scene_owner: Node) -> void:
	for child in node.get_children():
		child.owner = scene_owner
		if child.scene_file_path.is_empty():
			set_owner_on_new_nodes(child, scene_owner)
