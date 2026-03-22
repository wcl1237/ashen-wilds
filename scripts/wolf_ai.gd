extends CharacterBody2D
## res://scripts/wolf_ai.gd
## Wolf enemy with territory AI, howl behavior, and territory marker circle

# ---------- Properties ----------
@export var max_hp: int = 60
@export var speed: float = 90.0
@export var detect_range: float = 200.0
@export var chase_range: float = 300.0
@export var attack_range: float = 24.0
@export var attack_damage: int = 12
@export var territory_radius: float = 200.0
@export var howl_cooldown: float = 8.0

# ---------- State Machine ----------
enum State { PATROL, ALERT, CHASE, ATTACK, RETURN, DEAD }
var state: State = State.PATROL

# ---------- Internal state ----------
var current_hp: int = 60
var spawn_point: Vector2 = Vector2.ZERO

# Patrol wander
var patrol_target: Vector2 = Vector2.ZERO
var patrol_pause_timer: float = 0.0
var patrol_pausing: bool = false

# Alert / Howl
var alert_timer: float = 0.0
var howl_timer: float = 0.0
var howl_cooldown_timer: float = 0.0

# Attack
var attack_timer: float = 0.0
var attack_cooldown: float = 0.9

# Node references
var _sprite: Sprite2D = null
var _hp_bar: ProgressBar = null
var _alert_label: Label = null
var _howl_label: Label = null
var _territory_marker: Node2D = null


# ---------- Lifecycle ----------

func _ready() -> void:
	spawn_point = global_position
	current_hp = max_hp
	add_to_group("enemy")
	add_to_group("wolf")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	# Sprite
	_sprite = get_node_or_null("Sprite2D")
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		add_child(_sprite)
	_sprite.texture = _create_wolf_texture()
	_sprite.z_index = 2

	# HP bar
	_hp_bar = get_node_or_null("HPBar")
	if _hp_bar == null:
		_hp_bar = ProgressBar.new()
		_hp_bar.name = "HPBar"
		add_child(_hp_bar)
	_hp_bar.min_value = 0
	_hp_bar.max_value = max_hp
	_hp_bar.value = max_hp
	_hp_bar.size = Vector2(40, 4)
	_hp_bar.position = Vector2(-20, -32)
	_hp_bar.show_percentage = false
	_hp_bar.z_index = 5
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.9, 0.1, 0.1, 1.0)
	_hp_bar.add_theme_stylebox_override("fill", fill_style)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.15, 0.05, 0.05, 0.9)
	_hp_bar.add_theme_stylebox_override("background", bg_style)

	# Alert label ("!")
	_alert_label = get_node_or_null("AlertLabel")
	if _alert_label == null:
		_alert_label = Label.new()
		_alert_label.name = "AlertLabel"
		add_child(_alert_label)
	_alert_label.text = "!"
	_alert_label.add_theme_font_size_override("font_size", 16)
	_alert_label.add_theme_color_override("font_color", Color(1, 0.9, 0.1, 1))
	_alert_label.size = Vector2(20, 24)
	_alert_label.position = Vector2(-6, -52)
	_alert_label.z_index = 6
	_alert_label.visible = false

	# Howl label
	_howl_label = get_node_or_null("HowlLabel")
	if _howl_label == null:
		_howl_label = Label.new()
		_howl_label.name = "HowlLabel"
		add_child(_howl_label)
	_howl_label.text = "Awoooo!"
	_howl_label.add_theme_font_size_override("font_size", 10)
	_howl_label.add_theme_color_override("font_color", Color(1, 0.8, 0.4, 1))
	_howl_label.size = Vector2(70, 20)
	_howl_label.position = Vector2(-20, -66)
	_howl_label.z_index = 6
	_howl_label.visible = false

	# Collision shape
	if get_node_or_null("CollisionShape2D") == null:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var shape := CapsuleShape2D.new()
		shape.radius = 10.0
		shape.height = 24.0
		col.shape = shape
		add_child(col)

	# Territory marker
	_territory_marker = get_node_or_null("TerritoryMarker")
	if _territory_marker == null:
		_territory_marker = Node2D.new()
		_territory_marker.name = "TerritoryMarker"
		var tm_script: Script = load("res://scripts/territory_marker.gd")
		_territory_marker.set_script(tm_script)
		add_child(_territory_marker)
	_territory_marker.set("radius", territory_radius)
	_territory_marker.set("color", Color(1, 0.2, 0.2, 0.25))
	_territory_marker.z_index = -1

	# Start patrol
	_pick_patrol_target()


func _physics_process(delta: float) -> void:
	match state:
		State.PATROL:
			_process_patrol(delta)
		State.ALERT:
			_process_alert(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
		State.RETURN:
			_process_return(delta)
		State.DEAD:
			pass

	# Countdown timers
	if howl_timer > 0.0:
		howl_timer -= delta
		if howl_timer <= 0.0:
			if _howl_label:
				_howl_label.visible = false
	if howl_cooldown_timer > 0.0:
		howl_cooldown_timer -= delta


# ---------- State Processors ----------

func _process_patrol(delta: float) -> void:
	var player = _find_nearest_target()
	if player and global_position.distance_to((player as Node2D).global_position) <= detect_range:
		_enter_alert()
		return

	if patrol_pausing:
		patrol_pause_timer -= delta
		velocity = Vector2.ZERO
		move_and_slide()
		if patrol_pause_timer <= 0.0:
			_pick_patrol_target()
		return

	# Move toward patrol target
	var dist_to_target = global_position.distance_to(patrol_target)
	if dist_to_target < 8.0:
		# Reached target, pause
		patrol_pausing = true
		patrol_pause_timer = randf_range(1.5, 3.0)
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var dir = (patrol_target - global_position).normalized()
	velocity = dir * speed * 0.5
	if _sprite:
		_sprite.flip_h = velocity.x < 0
	move_and_slide()


func _process_alert(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	alert_timer -= delta
	if alert_timer <= 0.0:
		_alert_label.visible = false
		state = State.CHASE


func _process_chase(_delta: float) -> void:
	var player = _find_nearest_target()

	# If no player or too far, return
	if player == null or global_position.distance_to((player as Node2D).global_position) > chase_range:
		state = State.RETURN
		return

	# Howl periodically
	if howl_cooldown_timer <= 0.0:
		_trigger_howl()

	var dist = global_position.distance_to((player as Node2D).global_position)
	if dist <= attack_range:
		state = State.ATTACK
		attack_timer = 0.0
		return

	var dir = ((player as Node2D).global_position - global_position).normalized()
	velocity = dir * speed
	if _sprite:
		_sprite.flip_h = velocity.x < 0
	move_and_slide()


func _process_attack(delta: float) -> void:
	var player = _find_nearest_target()
	if player == null:
		state = State.CHASE
		return

	var dist = global_position.distance_to((player as Node2D).global_position)
	if dist > attack_range * 1.6:
		state = State.CHASE
		return

	velocity = Vector2.ZERO
	move_and_slide()

	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = attack_cooldown
		_do_attack(player)
		# Lunge scale animation
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.08)
		tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.12)


func _process_return(_delta: float) -> void:
	var dist = global_position.distance_to(spawn_point)
	if dist < 12.0:
		global_position = spawn_point
		_pick_patrol_target()
		state = State.PATROL
		return

	# Check if player re-enters detect range while returning
	var player = _find_nearest_target()
	if player and global_position.distance_to((player as Node2D).global_position) <= detect_range:
		_enter_alert()
		return

	var dir = (spawn_point - global_position).normalized()
	velocity = dir * speed
	if _sprite:
		_sprite.flip_h = velocity.x < 0
	move_and_slide()


# ---------- Helpers ----------

func _enter_alert() -> void:
	state = State.ALERT
	alert_timer = 1.5
	if _alert_label:
		_alert_label.visible = true
	_trigger_howl()


func _trigger_howl() -> void:
	if howl_cooldown_timer > 0.0:
		return
	howl_cooldown_timer = howl_cooldown
	howl_timer = 2.0
	if _howl_label:
		_howl_label.visible = true


func _pick_patrol_target() -> void:
	patrol_pausing = false
	var angle = randf() * TAU
	var dist = randf_range(30.0, territory_radius * 0.8)
	patrol_target = spawn_point + Vector2(cos(angle), sin(angle)) * dist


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

	_spawn_gray_particles()

	if CombatSystem.instance:
		CombatSystem.instance.on_enemy_died(self)

	var t = create_tween()
	t.tween_property(self, "scale", Vector2.ZERO, 0.3)
	t.tween_callback(queue_free)


func _spawn_gray_particles() -> void:
	var particles := CPUParticles2D.new()
	particles.global_position = global_position
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 14
	particles.lifetime = 0.5
	particles.speed_scale = 1.0
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.initial_velocity_min = 40.0
	particles.initial_velocity_max = 90.0
	particles.gravity = Vector2(0, 50)
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = Color(0.6, 0.6, 0.6, 1.0)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.7, 0.7, 0.7, 1.0),
		Color(0.5, 0.5, 0.5, 0.7),
		Color(0.3, 0.3, 0.3, 0.0)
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


# ---------- Pixel Art Wolf Sprite (48x48) ----------

func _create_wolf_texture() -> ImageTexture:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Color palette
	var body_gray := Color(0.533, 0.533, 0.533, 1.0)     # #888888
	var snout_gray := Color(0.333, 0.333, 0.333, 1.0)    # #555555
	var ear_gray := Color(0.4, 0.4, 0.4, 1.0)            # #666666
	var tail_gray := Color(0.667, 0.667, 0.667, 1.0)     # #aaaaaa
	var eye_yellow := Color(0.933, 0.8, 0.0, 1.0)        # #eecc00
	var outline := Color(0.2, 0.2, 0.2, 1.0)             # #333333
	var belly := Color(0.6, 0.6, 0.6, 1.0)               # slightly lighter belly

	# --- Main body: oval centered at (24, 26), rx=14, ry=10 ---
	var bx: int = 24
	var by: int = 26
	var brx: float = 14.0
	var bry: float = 10.0
	for y in range(48):
		for x in range(48):
			var dx: float = (x - bx) / brx
			var dy: float = (y - by) / bry
			if dx * dx + dy * dy <= 1.0:
				# Lighter belly on lower half
				if y > by:
					img.set_pixel(x, y, belly)
				else:
					img.set_pixel(x, y, body_gray)

	# --- Head: circle centered at (28, 20), radius 9 ---
	var hx: int = 28
	var hy: int = 20
	var hr: float = 9.0
	for y in range(48):
		for x in range(48):
			var dx: float = x - hx
			var dy: float = y - hy
			if dx * dx + dy * dy <= hr * hr:
				img.set_pixel(x, y, body_gray)

	# --- Snout: small ellipse at (34, 22), rx=5, ry=3 ---
	for y in range(48):
		for x in range(48):
			var dx: float = (x - 34) / 5.0
			var dy: float = (y - 22) / 3.0
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, snout_gray)

	# --- Nose tip: dark pixels at (38,21), (38,22) ---
	if 38 < 48 and 21 < 48:
		img.set_pixel(38, 21, outline)
		img.set_pixel(38, 22, outline)
		img.set_pixel(37, 21, outline)

	# --- Left ear: triangle at top-left of head ~(21,9)-(25,9)-(22,14) ---
	_draw_triangle(img, 21, 9, 25, 9, 22, 14, ear_gray)
	# Inner ear shine
	_draw_triangle(img, 22, 10, 24, 10, 22, 13, Color(0.5, 0.35, 0.35, 1.0))

	# --- Right ear: triangle ~(27,8)-(31,8)-(29,13) ---
	_draw_triangle(img, 27, 8, 31, 8, 29, 13, ear_gray)
	_draw_triangle(img, 28, 9, 30, 9, 29, 12, Color(0.5, 0.35, 0.35, 1.0))

	# --- Legs: four small rectangles ---
	# Front legs
	_fill_rect(img, 20, 33, 6, 8, body_gray)
	_fill_rect(img, 28, 33, 6, 8, body_gray)
	# Back legs (slightly wider)
	_fill_rect(img, 10, 32, 6, 8, body_gray)
	_fill_rect(img, 33, 32, 6, 8, body_gray)

	# Paw tips (darker)
	_fill_rect(img, 20, 39, 6, 2, snout_gray)
	_fill_rect(img, 28, 39, 6, 2, snout_gray)
	_fill_rect(img, 10, 38, 6, 2, snout_gray)
	_fill_rect(img, 33, 38, 6, 2, snout_gray)

	# --- Tail: curved shape at left side ---
	# Tail body: arc of circles
	var tail_points: Array = [
		[8, 24], [6, 22], [5, 19], [6, 16], [8, 14], [11, 13], [13, 14]
	]
	for tp in tail_points:
		var tx: int = tp[0]
		var ty: int = tp[1]
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var nx: int = tx + dx
				var ny: int = ty + dy
				if nx >= 0 and nx < 48 and ny >= 0 and ny < 48:
					if dx * dx + dy * dy <= 9:
						img.set_pixel(nx, ny, tail_gray)

	# --- Eyes: 2x2 yellow at (26, 18) and (32, 18) ---
	for py in range(17, 20):
		for px in range(25, 28):
			if img.get_pixel(px, py).a > 0.0:
				img.set_pixel(px, py, eye_yellow)
	for py in range(17, 20):
		for px in range(31, 34):
			if img.get_pixel(px, py).a > 0.0:
				img.set_pixel(px, py, eye_yellow)

	# Eye pupils (dark center)
	img.set_pixel(26, 18, outline)
	img.set_pixel(32, 18, outline)

	# --- Dark outline pass ---
	var outline_pixels: Array = []
	for y in range(1, 47):
		for x in range(1, 47):
			if img.get_pixel(x, y).a > 0.0:
				# Check neighbors for transparency
				var has_empty := false
				for ny in range(y - 1, y + 2):
					for nx in range(x - 1, x + 2):
						if nx >= 0 and nx < 48 and ny >= 0 and ny < 48:
							if img.get_pixel(nx, ny).a < 0.5:
								has_empty = true
				if has_empty:
					outline_pixels.append([x, y])

	for op in outline_pixels:
		img.set_pixel(op[0], op[1], outline)

	# Restore eyes after outline pass
	for py in range(17, 20):
		for px in range(25, 28):
			if img.get_pixel(px, py).a > 0.1:
				img.set_pixel(px, py, eye_yellow)
	for py in range(17, 20):
		for px in range(31, 34):
			if img.get_pixel(px, py).a > 0.1:
				img.set_pixel(px, py, eye_yellow)
	img.set_pixel(26, 18, outline)
	img.set_pixel(32, 18, outline)

	return ImageTexture.create_from_image(img)


func _draw_triangle(img: Image, x1: int, y1: int, x2: int, y2: int, x3: int, y3: int, col: Color) -> void:
	var min_x: int = mini(mini(x1, x2), x3)
	var max_x: int = maxi(maxi(x1, x2), x3)
	var min_y: int = mini(mini(y1, y2), y3)
	var max_y: int = maxi(maxi(y1, y2), y3)

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			if x < 0 or x >= 48 or y < 0 or y >= 48:
				continue
			# Barycentric test
			var d1: int = _sign_tri(x, y, x1, y1, x2, y2)
			var d2: int = _sign_tri(x, y, x2, y2, x3, y3)
			var d3: int = _sign_tri(x, y, x3, y3, x1, y1)
			var has_neg: bool = (d1 < 0) or (d2 < 0) or (d3 < 0)
			var has_pos: bool = (d1 > 0) or (d2 > 0) or (d3 > 0)
			if not (has_neg and has_pos):
				img.set_pixel(x, y, col)


func _sign_tri(px: int, py: int, ax: int, ay: int, bx: int, by: int) -> int:
	return (px - bx) * (ay - by) - (ax - bx) * (py - by)


func _fill_rect(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	for y in range(ry, ry + rh):
		for x in range(rx, rx + rw):
			if x >= 0 and x < 48 and y >= 0 and y < 48:
				img.set_pixel(x, y, col)