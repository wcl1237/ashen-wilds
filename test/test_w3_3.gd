extends SceneTree
## Test harness for W3-3 Slime Enemy
## Verifies: green blob visible, HP bar shown, IDLE bob, CHASE triggered

var _cam: Camera2D
var _slime: CharacterBody2D
var _player_dummy: CharacterBody2D
var _frame: int = 0
var _chase_detected: bool = false
var _idle_bob_detected: bool = false
var _last_bob_y: float = 0.0
var _bob_samples: Array = []

func _initialize() -> void:
	print("=== W3-3 Slime Test ===")

	# Background
	var bg := ColorRect.new()
	bg.color = Color(0.18, 0.22, 0.15, 1.0)
	bg.position = Vector2(-640, -360)
	bg.size = Vector2(1280, 720)
	bg.z_index = -10
	root.add_child(bg)

	# Camera
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2.0, 2.0)
	_cam.position = Vector2(100, 0)
	root.add_child(_cam)
	_cam.make_current()

	# Load and spawn slime
	var slime_scene: PackedScene = load("res://scenes/slime.tscn")
	_slime = slime_scene.instantiate()
	_slime.name = "TestSlime"
	_slime.position = Vector2(100, 0)
	root.add_child(_slime)

	# Spawn a second slime nearby for visual cluster
	var slime2 = slime_scene.instantiate()
	slime2.name = "TestSlime2"
	slime2.position = Vector2(160, 20)
	root.add_child(slime2)

	# Dummy player — starts far away (no chase), will move close later
	_player_dummy = CharacterBody2D.new()
	_player_dummy.name = "DummyPlayer"
	_player_dummy.position = Vector2(500, 0)  # Far — outside detect range
	_player_dummy.add_to_group("player")

	# Give dummy player a take_damage method via script
	var dummy_script := GDScript.new()
	dummy_script.source_code = """
extends CharacterBody2D
var hp: int = 100
func take_damage(amount: int) -> void:
	hp -= amount
	print("Dummy player hit for ", amount)
"""
	dummy_script.reload()
	_player_dummy.set_script(dummy_script)

	# Collision shape for dummy
	var dummy_col := CollisionShape2D.new()
	var dummy_shape := CircleShape2D.new()
	dummy_shape.radius = 8.0
	dummy_col.shape = dummy_shape
	_player_dummy.add_child(dummy_col)
	root.add_child(_player_dummy)

	# Add "player" label above dummy for clarity
	var plabel := Label.new()
	plabel.text = "PLAYER"
	plabel.add_theme_font_size_override("font_size", 6)
	plabel.position = Vector2(-20, -18)
	plabel.z_index = 10
	_player_dummy.add_child(plabel)

	print("Scene ready — slime at ", _slime.position, ", player at ", _player_dummy.position)


func _process(delta: float) -> bool:
	_frame += 1

	# Verify camera is active
	if _frame == 1:
		_cam.make_current()

	if _frame == 1:
		print("Frame 1: Initial state — slime should be IDLE or PATROL")
		if _slime:
			var s = _slime.get("state")
			print("  Slime state: ", s)

	# Frames 1-30: Watch for IDLE bob (player is far)
	if _frame <= 30 and _slime:
		var sprite = _slime.get_node_or_null("Sprite2D")
		if sprite:
			_bob_samples.append(sprite.position.y)

	# Frame 40: Move player close to trigger CHASE
	if _frame == 40:
		print("Frame 40: Moving player close to slime to trigger CHASE")
		_player_dummy.position = _slime.position + Vector2(50, 0)
		print("  Player moved to ", _player_dummy.position)

	# Frames 50+: Check for CHASE
	if _frame >= 50 and _slime:
		var s = _slime.get("state")
		# State.CHASE = 2
		if s == 2:
			if not _chase_detected:
				print("ASSERT PASS: Slime entered CHASE state at frame ", _frame)
				_chase_detected = true

	# Frame 80: Move player very close to trigger ATTACK
	if _frame == 80:
		_player_dummy.position = _slime.position + Vector2(15, 0)
		print("Frame 80: Player at attack range — ", _player_dummy.position)

	# Final analysis at frame 90
	if _frame == 90:
		# Check bob — y values should vary
		if _bob_samples.size() >= 10:
			var min_y: float = _bob_samples[0]
			var max_y: float = _bob_samples[0]
			for v in _bob_samples:
				if v < min_y:
					min_y = v
				if v > max_y:
					max_y = v
			var range_y = max_y - min_y
			if range_y >= 2.0:
				print("ASSERT PASS: IDLE bob detected — y range=", range_y, " (", min_y, " to ", max_y, ")")
			else:
				print("ASSERT FAIL: IDLE bob too small — y range=", range_y)
		else:
			print("ASSERT FAIL: Not enough bob samples: ", _bob_samples.size())

		if not _chase_detected:
			print("ASSERT FAIL: Slime never entered CHASE state")

		# Check HP bar exists and is visible
		var hp_bar = _slime.get_node_or_null("HPBar")
		if hp_bar:
			print("ASSERT PASS: HP bar found, value=", hp_bar.value, "/", hp_bar.max_value)
		else:
			print("ASSERT FAIL: HP bar not found on slime")

		print("=== Test Complete ===")

	return false  # Keep running
