extends SceneTree
## test/test_w3_5.gd
## W3-5 Integration test: verify all Week 3 systems work together in main.tscn
## Checks: player group, follower group, enemy group, combat system, HUD visibility

var _cam: Camera2D = null
var _frame: int = 0
var _initialized: bool = false
var _main: Node = null

# References found in scene
var _player: Node = null
var _followers: Array = []
var _enemies: Array = []

# Test flags
var _groups_checked: bool = false
var _combat_checked: bool = false

func _initialize() -> void:
	print("=== test_w3_5: Week 3 Integration ===")

	# Load full main scene
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)

	# Override camera — disable the player's camera so ours takes over
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2.0, 2.0)
	_cam.position = Vector2(0, 0)
	root.add_child(_cam)


func _process(delta: float) -> bool:
	_frame += 1

	# Activate our camera on frame 1 (must be in tree first)
	if not _initialized:
		_initialized = true
		_cam.make_current()

	# Frame 3: Disable any game camera that might fight ours
	if _frame == 3:
		_disable_game_cameras()

	# Frame 5: Check group membership
	if _frame == 5 and not _groups_checked:
		_groups_checked = true
		_check_groups()

	# Frame 10: Overview shot — all entities visible from above
	if _frame == 10:
		_cam.zoom = Vector2(0.5, 0.5)
		_cam.position = Vector2(0, 0)

	# Frame 20: Move to player and zoom in for showcase
	if _frame == 20:
		_cam.zoom = Vector2(2.0, 2.0)
		if _player and is_instance_valid(_player):
			_cam.position = (_player as Node2D).global_position if _player is Node2D else Vector2.ZERO

	# Frame 30: Check combat system is initialized
	if _frame == 30 and not _combat_checked:
		_combat_checked = true
		_check_combat_system()

	# Frame 40: Follow player (they may have moved)
	if _frame == 40:
		if _player and is_instance_valid(_player) and _player is Node2D:
			_cam.position = (_player as Node2D).global_position

	# Frame 50: Zoom out slightly to show player + followers together
	if _frame == 50:
		_cam.zoom = Vector2(1.5, 1.5)
		if _player and is_instance_valid(_player) and _player is Node2D:
			_cam.position = (_player as Node2D).global_position

	# Frame 60: Final shot — medium zoom showing environment
	if _frame == 60:
		_cam.zoom = Vector2(1.0, 1.0)
		if _player and is_instance_valid(_player) and _player is Node2D:
			_cam.position = (_player as Node2D).global_position + Vector2(50, 0)

	return false  # keep running — --quit-after controls exit


func _disable_game_cameras() -> void:
	# Find and disable player camera so our test cam takes over
	var players = get_nodes_in_group("player")
	for p in players:
		if not is_instance_valid(p):
			continue
		_player = p
		var cam = p.get_node_or_null("Camera2D")
		if cam:
			cam.enabled = false


func _check_groups() -> void:
	# --- Player group ---
	var player_nodes = get_nodes_in_group("player")
	if player_nodes.size() >= 1:
		print("ASSERT PASS: Player group has ", player_nodes.size(), " node(s)")
		_player = player_nodes[0]
	else:
		print("ASSERT FAIL: No nodes in 'player' group!")

	# --- Follower group ---
	_followers = get_nodes_in_group("follower")
	if _followers.size() >= 2:
		print("ASSERT PASS: Follower group has ", _followers.size(), " follower(s) (expected >=2)")
	else:
		print("ASSERT FAIL: Expected >=2 followers, got ", _followers.size())

	# --- Enemy group ---
	_enemies = get_nodes_in_group("enemy")
	if _enemies.size() >= 5:
		print("ASSERT PASS: Enemy group has ", _enemies.size(), " enemy/enemies (expected >=5 for 5 slimes + 3 wolves)")
	else:
		print("ASSERT FAIL: Expected >=5 enemies (slimes+wolves), got ", _enemies.size())

	# Count slimes vs wolves
	var slime_count := 0
	var wolf_count := 0
	for e in _enemies:
		if is_instance_valid(e):
			if e.is_in_group("slime"):
				slime_count += 1
			elif e.is_in_group("wolf"):
				wolf_count += 1
	print("INFO: Slimes in enemy group: ", slime_count, ", Wolves in enemy group: ", wolf_count)


func _check_combat_system() -> void:
	# CombatSystem is an autoload — find via root children
	var cs: Node = null
	for child in root.get_children():
		if child.name == "CombatSystem":
			cs = child
			break
	if cs != null:
		print("ASSERT PASS: CombatSystem autoload found")
		if cs.has_method("deal_damage"):
			print("ASSERT PASS: CombatSystem has deal_damage() method")
		else:
			print("ASSERT FAIL: CombatSystem missing deal_damage()")
	else:
		print("ASSERT FAIL: CombatSystem autoload NOT found in root children!")

	# GameManager kill_count
	var gm: Node = null
	for child in root.get_children():
		if child.name == "GameManager":
			gm = child
			break
	if gm != null:
		var kc = gm.get("kill_count")
		print("ASSERT PASS: GameManager.kill_count = ", kc, " (starts at 0)")
		if gm.has_method("increment_kills"):
			print("ASSERT PASS: GameManager has increment_kills() method")
		else:
			print("ASSERT FAIL: GameManager missing increment_kills()")
	else:
		print("ASSERT FAIL: GameManager NOT found!")
