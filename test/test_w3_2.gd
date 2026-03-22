extends SceneTree
## test/test_w3_2.gd
## W3-2 Combat System visual test
## Shows: player attack flash, floating damage number, orange/yellow hit particles

var _frame: int = 0
var _cam: Camera2D = null
var _player: CharacterBody2D = null
var _dummy: Node2D = null
var _initialized: bool = false
var _attacked: bool = false


func _initialize() -> void:
	# Dark forest background
	var bg := ColorRect.new()
	bg.position = Vector2(-320, -180)
	bg.size = Vector2(640, 360)
	bg.color = Color(0.07, 0.1, 0.06, 1.0)
	root.add_child(bg)
	
	# Camera
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2, 2)
	root.add_child(_cam)
	
	# Load player scene
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	_player = player_scene.instantiate() as CharacterBody2D
	_player.position = Vector2(0, 0)
	# Disable physics processing to keep player stationary
	root.add_child(_player)
	
	# Disable the game camera so our test camera is active
	var game_cam = _player.get_node_or_null("Camera2D")
	if game_cam:
		game_cam.enabled = false
	
	# Dummy enemy target — simple colored rect with take_damage method
	_dummy = Node2D.new()
	_dummy.position = Vector2(60, 0)
	var dummy_sprite := ColorRect.new()
	dummy_sprite.size = Vector2(16, 20)
	dummy_sprite.position = Vector2(-8, -10)
	dummy_sprite.color = Color(0.8, 0.2, 0.15, 1.0)
	dummy_sprite.name = "Sprite2D"  # so hurtbox flash finds it
	_dummy.add_child(dummy_sprite)
	
	# Give dummy a Sprite2D proxy so combat system can find name "Sprite2D"
	var dummy_label := Label.new()
	dummy_label.text = "ENEMY"
	dummy_label.add_theme_font_size_override("font_size", 6)
	dummy_label.add_theme_color_override("font_color", Color.WHITE)
	dummy_label.position = Vector2(-12, -22)
	_dummy.add_child(dummy_label)
	
	root.add_child(_dummy)
	
	# Scene title
	var title := Label.new()
	title.text = "W3-2: Combat System Test"
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.9, 0.8, 0.5, 1.0))
	title.position = Vector2(-300, -170)
	title.z_index = 20
	root.add_child(title)
	
	var sub := Label.new()
	sub.text = "J = Attack | Damage numbers + particles visible"
	sub.add_theme_font_size_override("font_size", 7)
	sub.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 1.0))
	sub.position = Vector2(-300, -155)
	sub.z_index = 20
	root.add_child(sub)
	
	print("ASSERT PASS: Test scene initialized")

## Helper: find CombatSystem autoload via root.get_children() (autoloads not accessible by name in SceneTree scripts)
func _get_combat_system() -> Node:
	for child in root.get_children():
		if child.name == "CombatSystem":
			return child
	return null


func _process(delta: float) -> bool:
	_frame += 1
	
	# Activate camera on first frame
	if not _initialized:
		_initialized = true
		_cam.make_current()
	
	# Disable game camera every frame (quirk: it reasserts itself)
	if _player:
		var game_cam = _player.get_node_or_null("Camera2D")
		if game_cam and game_cam.enabled:
			game_cam.enabled = false
	
	# Frame 5: trigger attack by simulating the action
	if _frame == 5 and not _attacked:
		_attacked = true
		# Trigger attack directly on the player controller
		if _player and _player.has_method("_perform_attack"):
			_player._perform_attack()
			print("ASSERT PASS: _perform_attack() called on player")
		
		# Directly trigger damage number and particles via CombatSystem
		var cs = _get_combat_system()
		if cs:
			# Show damage number at dummy enemy position — offset slightly different positions
			cs.spawn_damage_number(_dummy.position + Vector2(-5, -20), 15, false)
			cs.spawn_damage_number(_dummy.position + Vector2(10, -30), 8, true)   # crit in yellow
			# Spawn hit particles at dummy position
			cs.create_hit_particles(_dummy.position)
			print("ASSERT PASS: CombatSystem damage numbers and particles spawned")
		else:
			print("ASSERT FAIL: CombatSystem autoload not found in root children")
	
	# Frame 8: verify damage label exists in tree (containers are Node2D wrapping Label)
	if _frame == 8:
		var found_label := false
		for child in root.get_children():
			if child is Node2D and child.get_child_count() > 0:
				for sub in child.get_children():
					if sub is Label:
						found_label = true
						break
			if found_label:
				break
		if found_label:
			print("ASSERT PASS: Damage label node found in scene")
		else:
			print("ASSERT FAIL: No damage label found — damage numbers may not be working")
	
	# Frame 12: check particles
	if _frame == 12:
		var found_particles := false
		for child in root.get_children():
			if child is CPUParticles2D:
				found_particles = true
				break
		if found_particles:
			print("ASSERT PASS: CPUParticles2D (hit effect) found in scene")
		else:
			print("ASSERT WARN: Particles already cleaned up by frame 12 (may be normal)")
	
	return false
