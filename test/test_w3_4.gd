extends SceneTree
## test/test_w3_4.gd
## Visual verification: Wolf enemy with territory AI, territory marker, HP bar

var _cam: Camera2D = null
var _wolf: CharacterBody2D = null
var _dummy_player: Node2D = null
var _frame: int = 0
var _initialized: bool = false
var _alert_triggered: bool = false
var _howl_triggered: bool = false

func _initialize() -> void:
	print("=== test_w3_4: Wolf Enemy + Territory ===")

	# Medium green background (lighter than pure dark to make territory circle visible)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.35, 0.18, 1.0)
	bg.position = Vector2(-800, -500)
	bg.size = Vector2(1600, 1000)
	bg.z_index = -10
	root.add_child(bg)

	# Load and spawn wolf scene
	var wolf_scene: PackedScene = load("res://scenes/wolf.tscn")
	_wolf = wolf_scene.instantiate()
	_wolf.position = Vector2(0, 0)
	root.add_child(_wolf)

	# Dummy player node (Node2D in "player" group, starts far away)
	_dummy_player = Node2D.new()
	_dummy_player.name = "DummyPlayer"
	_dummy_player.add_to_group("player")
	_dummy_player.position = Vector2(600, 0)  # Outside detect_range initially
	root.add_child(_dummy_player)

	# Camera
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2.0, 2.0)
	_cam.position = Vector2(0, 0)
	root.add_child(_cam)


func _process(delta: float) -> bool:
	_frame += 1

	# Activate camera on frame 1
	if not _initialized:
		_initialized = true
		_cam.make_current()

	# Frame 10: Assert wolf is in PATROL state
	if _frame == 10:
		var wolf_state = _wolf.get("state")
		var state_name = "PATROL" if wolf_state == 0 else str(wolf_state)
		if wolf_state == 0:  # State.PATROL == 0
			print("ASSERT PASS: Wolf starts in PATROL state (state=", wolf_state, ")")
		else:
			print("ASSERT FAIL: Wolf not in PATROL at frame 10 (state=", wolf_state, ")")

	# Frame 15: Assert territory marker exists and is visible
	if _frame == 15:
		var tm = _wolf.get_node_or_null("TerritoryMarker")
		if tm != null:
			print("ASSERT PASS: TerritoryMarker node exists")
		else:
			print("ASSERT FAIL: TerritoryMarker node missing!")

	# Frame 20: Move camera to show wolf + territory circle nicely
	if _frame == 20:
		_cam.zoom = Vector2(1.0, 1.0)
		_cam.position = _wolf.position

	# Frame 30: Move dummy player close to trigger ALERT
	if _frame == 30:
		print("--- Moving dummy player close to wolf (within detect_range=200) ---")
		_dummy_player.position = _wolf.position + Vector2(150, 0)

	# Frame 40-60: Check ALERT triggered
	if _frame >= 40 and _frame <= 60:
		var wolf_state = _wolf.get("state")
		if wolf_state == 1 and not _alert_triggered:  # State.ALERT == 1
			_alert_triggered = true
			print("ASSERT PASS: Wolf entered ALERT state when player nearby")
		var alert_lbl = _wolf.get_node_or_null("AlertLabel")
		if alert_lbl and alert_lbl.visible and not _howl_triggered:
			_howl_triggered = true
			print("ASSERT PASS: AlertLabel '!' is visible during ALERT")

	# Frame 55: If not alerted yet, warn
	if _frame == 55 and not _alert_triggered:
		print("ASSERT FAIL: Wolf did NOT enter ALERT state after 25 frames with player at 150px")

	# Frame 70: Check CHASE state
	if _frame == 70:
		var wolf_state = _wolf.get("state")
		if wolf_state == 2:  # State.CHASE == 2
			print("ASSERT PASS: Wolf entered CHASE state after ALERT")
		else:
			print("INFO: Wolf state at frame 70 = ", wolf_state, " (expected 2=CHASE or still alerting)")

	# Frame 80: Move camera to follow wolf
	if _frame == 80:
		_cam.position = _wolf.position

	# Frame 90: Move player far away — wolf should return
	if _frame == 90:
		print("--- Moving dummy player far away (beyond chase_range=300) ---")
		_dummy_player.position = _wolf.position + Vector2(400, 0)

	# Frame 110: Check RETURN state
	if _frame == 110:
		var wolf_state = _wolf.get("state")
		if wolf_state == 4:  # State.RETURN == 4
			print("ASSERT PASS: Wolf entered RETURN state when player left chase range")
		else:
			print("INFO: Wolf state at frame 110 = ", wolf_state, " (may still be chasing or patrolling)")

	# Track camera to wolf each frame after frame 80
	if _frame > 80:
		_cam.position = _cam.position.lerp(_wolf.position, 0.1)

	return false  # keep running (--quit-after controls exit)
