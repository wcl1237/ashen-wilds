extends CharacterBody2D
## res://scripts/slime_ai.gd
## Slime enemy with patrol/chase/attack AI states, pixel art appearance

# ---------- Properties ----------
@export var max_hp: int = 30
@export var speed: float = 50.0
@export var detect_range: float = 150.0
@export var attack_range: float = 20.0
@export var attack_damage: int = 5
@export var attack_cooldown: float = 1.0

# ---------- State Machine ----------
enum State { IDLE, PATROL, CHASE, ATTACK, DEAD }
var state: State = State.IDLE

# ---------- Internal state ----------
var current_hp: int = 30
var spawn_point: Vector2 = Vector2.ZERO
var patrol_dir: Vector2 = Vector2.ZERO
var patrol_timer: float = 0.0
var idle_timer: float = 0.0
var attack_timer: float = 0.0

# Node references set in _ready
var _sprite: Sprite2D = null
var _hp_bar: ProgressBar = null

# ---------- Lifecycle ----------

func _ready() -> void:
	spawn_point = global_position
	current_hp = max_hp
	add_to_group("enemy")
	add_to_group("slime")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	# Build sprite with pixel art
	_sprite = get_node_or_null("Sprite2D")
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		add_child(_sprite)
	_sprite.texture = _create_slime_texture()
	_sprite.z_index = 2

	# Build HP bar
	_hp_bar = get_node_or_null("HPBar")
	if _hp_bar == null:
		_hp_bar = ProgressBar.new()
		_hp_bar.name = "HPBar"
		add_child(_hp_bar)
	_hp_bar.min_value = 0
	_hp_bar.max_value = max_hp
	_hp_bar.value = max_hp
	_hp_bar.size = Vector2(32, 4)
	_hp_bar.position = Vector2(-16, -22)
	_hp_bar.show_percentage = false
	_hp_bar.z_index = 5
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.9, 0.1, 0.1, 1.0)
	_hp_bar.add_theme_stylebox_override("fill", fill_style)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.15, 0.05, 0.05, 0.9)
	_hp_bar.add_theme_stylebox_override("background", bg_style)

	# Ensure collision shape exists
	if get_node_or_null("CollisionShape2D") == null:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var shape := CircleShape2D.new()
		shape.radius = 12.0
		col.shape = shape
		add_child(col)

	# Random start state
	if randf() > 0.5:
		_enter_patrol()
	else:
		idle_timer = randf_range(1.0, 2.0)


func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_process_idle(delta)
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
		State.DEAD:
			pass


# ---------- State Processors ----------

func _process_idle(delta: float) -> void:
	# Bob up/down using time-based oscillation
	if _sprite:
		_sprite.position.y = sin(Time.get_ticks_msec() / 400.0) * 4.0

	velocity = Vector2.ZERO
	move_and_slide()

	idle_timer -= delta
	if idle_timer <= 0.0:
		var t = _find_nearest_target()
		if t and global_position.distance_to(t.global_position) <= detect_range:
			state = State.CHASE
		else:
			_enter_patrol()


func _process_patrol(delta: float) -> void:
	# Subtle bob while patrolling
	if _sprite:
		_sprite.position.y = sin(Time.get_ticks_msec() / 400.0) * 2.0

	# Check for targets
	var t = _find_nearest_target()
	if t and global_position.distance_to(t.global_position) <= detect_range:
		state = State.CHASE
		return

	# Return toward spawn if too far
	if global_position.distance_to(spawn_point) > 200.0:
		patrol_dir = (spawn_point - global_position).normalized()

	velocity = patrol_dir * speed * 0.6
	move_and_slide()

	patrol_timer -= delta
	if patrol_timer <= 0.0:
		state = State.IDLE
		idle_timer = randf_range(1.0, 2.0)


func _process_chase(_delta: float) -> void:
	var t = _find_nearest_target()
	if t == null or global_position.distance_to(t.global_position) > detect_range * 1.5:
		_enter_patrol()
		return

	var dist = global_position.distance_to(t.global_position)
	if dist <= attack_range:
		state = State.ATTACK
		attack_timer = 0.0
		return

	var dir = (t.global_position - global_position).normalized()
	velocity = dir * speed
	if _sprite:
		_sprite.flip_h = velocity.x < 0
	move_and_slide()


func _process_attack(delta: float) -> void:
	var t = _find_nearest_target()
	if t == null:
		state = State.IDLE
		idle_timer = 1.0
		return

	var dist = global_position.distance_to(t.global_position)
	if dist > attack_range * 1.5:
		state = State.CHASE
		return

	velocity = Vector2.ZERO
	move_and_slide()

	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = attack_cooldown
		_do_attack(t)
		# Red flash on attack
		modulate = Color(1.0, 0.2, 0.2, 1.0)
		var tween = create_tween()
		tween.tween_property(self, "modulate", Color.WHITE, 0.15)


# ---------- Combat ----------

func _do_attack(t: Node) -> void:
	if t == null or not is_instance_valid(t):
		return
	if CombatSystem.instance:
		CombatSystem.instance.deal_damage(t, attack_damage)
	elif t.has_method("take_damage"):
		t.take_damage(attack_damage)


func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return
	current_hp -= amount
	if _hp_bar and is_instance_valid(_hp_bar):
		_hp_bar.value = current_hp

	# White flash
	modulate = Color(2.0, 2.0, 2.0, 1.0)
	var flash_timer := Timer.new()
	flash_timer.wait_time = 0.2
	flash_timer.one_shot = true
	flash_timer.timeout.connect(func():
		if is_instance_valid(self):
			modulate = Color.WHITE
		flash_timer.queue_free()
	)
	add_child(flash_timer)
	flash_timer.start()

	if current_hp <= 0:
		die()
	elif state != State.CHASE and state != State.ATTACK:
		state = State.CHASE


func die() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD

	# Green death particles
	_spawn_green_particles()

	# Notify combat system
	if CombatSystem.instance:
		CombatSystem.instance.on_enemy_died(self)

	# Shrink and vanish
	var t = create_tween()
	t.tween_property(self, "scale", Vector2.ZERO, 0.3)
	t.tween_callback(queue_free)


func _spawn_green_particles() -> void:
	var particles := CPUParticles2D.new()
	particles.global_position = global_position
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 12
	particles.lifetime = 0.5
	particles.speed_scale = 1.0
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.initial_velocity_min = 40.0
	particles.initial_velocity_max = 90.0
	particles.gravity = Vector2(0, 50)
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = Color(0.27, 0.73, 0.27, 1.0)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.4, 0.9, 0.2, 1.0),
		Color(0.2, 0.7, 0.1, 0.7),
		Color(0.1, 0.5, 0.0, 0.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	particles.color_ramp = grad
	particles.z_index = 50

	var main = get_tree().current_scene
	if main == null:
		main = get_tree().root
	main.add_child(particles)

	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.timeout.connect(particles.queue_free)
	timer.timeout.connect(timer.queue_free)
	main.add_child(timer)
	timer.start()


# ---------- Target Finding ----------

func _find_nearest_target() -> Node:
	var best: Node = null
	var best_dist: float = INF

	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and node is Node2D:
			var d = global_position.distance_to((node as Node2D).global_position)
			if d < best_dist:
				best_dist = d
				best = node

	for node in get_tree().get_nodes_in_group("follower"):
		if is_instance_valid(node) and node is Node2D:
			var d = global_position.distance_to((node as Node2D).global_position)
			if d < best_dist:
				best_dist = d
				best = node

	return best


func _enter_patrol() -> void:
	state = State.PATROL
	patrol_dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	patrol_timer = randf_range(2.0, 3.0)


# ---------- Pixel Art Sprite ----------

func _create_slime_texture() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Slime blob — bottom-heavy oval, center at (16,18), radii 13x11
	var cx: int = 16
	var cy: int = 18
	var rx: float = 13.0
	var ry: float = 11.0

	# Fill green body
	for y in range(32):
		for x in range(32):
			var dx: float = (x - cx) / rx
			var dy: float = (y - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, Color(0.267, 0.733, 0.267, 1.0))  # #44bb44

	# Shine highlight top-left (lighter green, 4x4 area at x=4,y=4)
	for y in range(4, 8):
		for x in range(4, 8):
			var dx: float = (x - cx) / rx
			var dy: float = (y - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, Color(0.4, 0.867, 0.4, 1.0))  # #66dd66

	# Dark outline — pixels bordering the blob
	for y in range(32):
		for x in range(32):
			var dx: float = (x - cx) / rx
			var dy: float = (y - cy) / ry
			var dist_sq = dx * dx + dy * dy
			if dist_sq > 1.0 and dist_sq <= 1.35:
				var has_inside := false
				for ny in range(max(0, y - 1), min(32, y + 2)):
					for nx in range(max(0, x - 1), min(32, x + 2)):
						var ndx: float = (nx - cx) / rx
						var ndy: float = (ny - cy) / ry
						if ndx * ndx + ndy * ndy <= 1.0:
							has_inside = true
				if has_inside:
					img.set_pixel(x, y, Color(0.133, 0.333, 0.133, 1.0))  # #225522

	# Eyes — two 2x2 white pixels (y=10, x=10 and x=20)
	for py in range(10, 12):
		for px in range(10, 12):
			var dx: float = (px - cx) / rx
			var dy: float = (py - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 1.0))
	for py in range(10, 12):
		for px in range(20, 22):
			var dx: float = (px - cx) / rx
			var dy: float = (py - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 1.0))

	# Pupils
	img.set_pixel(10, 10, Color(0.1, 0.1, 0.1, 1.0))
	img.set_pixel(20, 10, Color(0.1, 0.1, 0.1, 1.0))

	return ImageTexture.create_from_image(img)