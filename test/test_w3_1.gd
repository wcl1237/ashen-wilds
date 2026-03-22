extends SceneTree
## test/test_w3_1.gd
## Visual test for W3-1: Follower System
## Shows Ember (orange) and Ash (blue/gray) followers near player,
## HP bars above heads, speech bubble on Ember, followers chasing player.

var _cam: Camera2D = null
var _player: CharacterBody2D = null
var _ember: CharacterBody2D = null
var _ash: CharacterBody2D = null
var _frame: int = 0
var _initialized: bool = false

func _initialize() -> void:
	# Load follower scene directly (not main) to avoid heavy world gen
	var follower_scene: PackedScene = load("res://scenes/follower.tscn")

	# Root container
	var root_node := Node2D.new()
	root_node.name = "TestRoot"
	get_root().add_child(root_node)

	# Background color — large rect centered at origin to fill view at zoom 2x
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.position = Vector2(-640, -360)
	bg.size = Vector2(1280, 720)
	bg.color = Color(0.3, 0.45, 0.25, 1.0)  # Forest green ground
	bg.z_index = -10
	root_node.add_child(bg)

	# Fake player (StaticBody2D visually)
	_player = CharacterBody2D.new()
	_player.name = "Player"
	_player.add_to_group("player")
	_player.position = Vector2(0, 0)
	# Player sprite — a simple blue square
	var player_sprite := ColorRect.new()
	player_sprite.color = Color(0.2, 0.4, 0.9, 1.0)
	player_sprite.size = Vector2(20, 24)
	player_sprite.position = Vector2(-10, -12)
	_player.add_child(player_sprite)
	# Player label
	var player_label := Label.new()
	player_label.text = "Player"
	player_label.add_theme_font_size_override("font_size", 10)
	player_label.position = Vector2(-15, -30)
	_player.add_child(player_label)
	root_node.add_child(_player)

	# Ember follower
	_ember = follower_scene.instantiate() as CharacterBody2D
	_ember.name = "Ember"
	_ember.position = Vector2(50, 30)
	_ember.set("follower_name", "Ember")
	root_node.add_child(_ember)

	# Ash follower
	_ash = follower_scene.instantiate() as CharacterBody2D
	_ash.name = "Ash"
	_ash.position = Vector2(-50, 30)
	_ash.set("follower_name", "Ash")
	root_node.add_child(_ash)

	# Camera — follows the center
	_cam = Camera2D.new()
	_cam.name = "TestCamera"
	_cam.zoom = Vector2(2, 2)
	_cam.position = Vector2(0, 0)
	root_node.add_child(_cam)
	# Note: make_current() called in _process on first frame (must be in tree first)


func _process(delta: float) -> bool:
	_frame += 1

	# Snap camera to center on first frame
	if not _initialized:
		_initialized = true
		_cam.position = Vector2(0, 0)
		_cam.make_current()

	# Frame 0-20: followers near player, show speech bubbles
	# Frame 21-50: move player away so followers chase
	# Frame 51-80: followers should have moved toward player
	if _frame == 5:
		# Trigger speech bubble on Ember
		if _ember and _ember.has_method("show_speech"):
			_ember.show_speech("Let's explore!")
		# Trigger speech bubble on Ash
		if _ash and _ash.has_method("show_speech"):
			_ash.show_speech("Ready to help!")

	if _frame == 25:
		# Move player far away so followers give chase
		if _player:
			_player.position = Vector2(200, 0)
		_cam.position = Vector2(100, 0)

	if _frame == 50:
		# Check followers moved toward player
		if _ember and _player:
			var dist: float = _ember.global_position.distance_to(_player.global_position)
			if dist < 160.0:
				print("ASSERT PASS: Ember followed player (dist=", dist, ")")
			else:
				print("ASSERT FAIL: Ember did not follow player (dist=", dist, ")")
		if _ash and _player:
			var dist: float = _ash.global_position.distance_to(_player.global_position)
			if dist < 160.0:
				print("ASSERT PASS: Ash followed player (dist=", dist, ")")
			else:
				print("ASSERT FAIL: Ash did not follow player (dist=", dist, ")")

	# Verify groups
	if _frame == 10:
		var followers = get_nodes_in_group("follower")
		if followers.size() >= 2:
			print("ASSERT PASS: 2 followers in group (count=", followers.size(), ")")
		else:
			print("ASSERT FAIL: Expected 2 followers, got ", followers.size())

	# Move camera smoothly to track action
	if _frame > 25 and _player:
		_cam.position = _cam.position.lerp(_player.position, 0.05)

	return false
