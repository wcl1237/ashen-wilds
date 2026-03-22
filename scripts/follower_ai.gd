extends CharacterBody2D
## res://scripts/follower_ai.gd
## Follower companion AI — follows player, shows speech bubbles, displays HP bar, can fight enemies

## Config
@export var follower_name: String = "Follower"
@export var max_hp: int = 50
@export var follow_distance: float = 80.0
@export var stop_distance: float = 40.0
@export var speed: float = 80.0

## 战斗配置
@export var attack_damage: int = 8
@export var attack_range: float = 30.0
@export var attack_cooldown: float = 1.0
@export var enemy_detection_range: float = 100.0

## Runtime state
var current_hp: int = 50

## 战斗状态
var _attack_timer: float = 0.0
var _target_enemy: Node2D = null
var _is_attacking: bool = false

## Node refs (resolved in _ready)
var _sprite: Sprite2D = null
var _name_label: Label = null
var _hp_bar: ProgressBar = null
var _speech_bubble: Panel = null
var _speech_label: Label = null
var _speech_timer: Timer = null
var _attack_hitbox: Area2D = null

## Internal
var _player: Node2D = null
var _speech_visible: bool = false


func _ready() -> void:
	add_to_group("follower")
	current_hp = max_hp

	# Resolve nodes
	_sprite = get_node_or_null("Sprite2D")
	_name_label = get_node_or_null("NameLabel")
	_hp_bar = get_node_or_null("HPBar")
	_attack_hitbox = get_node_or_null("AttackHitBox")

	# Apply color scheme based on follower name
	_apply_color_scheme()

	var canvas = get_node_or_null("SpeechCanvas")
	if canvas:
		_speech_bubble = canvas.get_node_or_null("SpeechBubble")
		if _speech_bubble:
			_speech_label = _speech_bubble.get_node_or_null("SpeechLabel")

	# Setup timer for speech bubble auto-hide
	_speech_timer = Timer.new()
	_speech_timer.one_shot = true
	_speech_timer.wait_time = 3.0
	_speech_timer.timeout.connect(_on_speech_timer_timeout)
	add_child(_speech_timer)

	# Init HP bar
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = current_hp

	# Init name label
	if _name_label:
		_name_label.text = follower_name

	# Hide speech bubble initially
	if _speech_bubble:
		_speech_bubble.visible = false
	
	# 禁用攻击判定框
	if _attack_hitbox:
		_attack_hitbox.monitoring = false
		_attack_hitbox.area_entered.connect(_on_attack_hitbox_entered)

	# Say greeting after a short delay
	var greet_timer := Timer.new()
	greet_timer.one_shot = true
	greet_timer.wait_time = 0.5
	greet_timer.timeout.connect(_on_greet_timer_timeout)
	add_child(greet_timer)
	greet_timer.start()


func _on_greet_timer_timeout() -> void:
	var greetings = ["Ready to help!", "Let's explore!", "I'm with you!", "Adventure awaits!"]
	show_speech(greetings[randi() % greetings.size()])


func _on_speech_timer_timeout() -> void:
	if _speech_bubble:
		_speech_bubble.visible = false
	_speech_visible = false


func _physics_process(delta: float) -> void:
	# 更新攻击冷却
	if _attack_timer > 0:
		_attack_timer -= delta
	
	# 处理攻击动画
	if _is_attacking:
		# 短暂停止移动
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	# Find player in group
	if _player == null or not is_instance_valid(_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0] as Node2D

	if _player == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	# 检测附近敌人
	_detect_enemy()
	
	# 如果有目标敌人，优先攻击
	if _target_enemy and is_instance_valid(_target_enemy):
		var dist_to_enemy := global_position.distance_to(_target_enemy.global_position)
		
		if dist_to_enemy <= attack_range and _attack_timer <= 0:
			_perform_attack()
		elif dist_to_enemy <= enemy_detection_range:
			# 移动向敌人
			var dir := (_target_enemy.global_position - global_position).normalized()
			velocity = dir * speed
			_update_facing(dir)
		else:
			# 敌人太远，回到跟随玩家
			_follow_player()
	else:
		_follow_player()
	
	move_and_slide()


func _follow_player() -> void:
	var dist: float = global_position.distance_to(_player.global_position)

	if dist > follow_distance:
		# Move toward player
		var dir: Vector2 = (_player.global_position - global_position).normalized()
		velocity = dir * speed
		_update_facing(dir)
	elif dist < stop_distance:
		# Too close — back off slightly
		var dir: Vector2 = (global_position - _player.global_position).normalized()
		velocity = dir * (speed * 0.5)
		_update_facing(dir)
	else:
		velocity = Vector2.ZERO


func _detect_enemy() -> void:
	var enemies := get_tree().get_nodes_in_group("enemy")
	var closest_enemy: Node2D = null
	var closest_dist: float = enemy_detection_range
	
	for enemy in enemies:
		if enemy is Node2D and is_instance_valid(enemy):
			var dist := global_position.distance_to(enemy.global_position)
			if dist < closest_dist:
				closest_dist = dist
				closest_enemy = enemy
	
	_target_enemy = closest_enemy


func _perform_attack() -> void:
	_is_attacking = true
	_attack_timer = attack_cooldown
	
	# 启用攻击判定框
	if _attack_hitbox:
		_attack_hitbox.monitoring = true
	
	# 攻击动画
	if _sprite:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate:v", 1.5, 0.1)
		tween.tween_property(_sprite, "modulate:v", 1.0, 0.1)
		tween.tween_callback(_end_attack)
	
	# 战斗对话
	var battle_cries = ["Take that!", "Hyah!", "Gotcha!", "Attack!"]
	if randf() < 0.3:  # 30% 概率喊话
		show_speech(battle_cries[randi() % battle_cries.size()])


func _end_attack() -> void:
	_is_attacking = false
	if _attack_hitbox:
		_attack_hitbox.monitoring = false


func _update_facing(dir: Vector2) -> void:
	if dir.x < 0:
		scale.x = -1
	elif dir.x > 0:
		scale.x = 1


func _on_attack_hitbox_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_hurtbox"):
		var enemy = area.get_parent()
		if enemy and enemy.has_method("take_damage"):
			enemy.take_damage(attack_damage)
			if CombatSystem.instance:
				CombatSystem.instance.create_hit_particles(enemy.global_position)


## Show a speech bubble with given text, auto-hide after 3 seconds
func show_speech(text: String) -> void:
	if _speech_bubble == null or _speech_label == null:
		return
	_speech_label.text = text
	_speech_bubble.visible = true
	_speech_visible = true
	_speech_timer.stop()
	_speech_timer.start()


## Take damage and update HP bar
func take_damage(amount: int) -> void:
	current_hp = max(0, current_hp - amount)
	if _hp_bar:
		_hp_bar.value = current_hp
	
	# 受伤反馈
	if _sprite:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color.RED, 0.1)
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.1)
	
	# 显示伤害数字
	if CombatSystem.instance:
		CombatSystem.instance.show_damage_number(self, amount)
	
	if current_hp <= 0:
		show_speech("I'm down...")
		_die()


func _die() -> void:
	# 死亡动画
	if _sprite:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate:a", 0.0, 0.5)
		tween.tween_callback(queue_free)


## Apply color scheme: Ember = orange/red, Ash = blue/gray
func _apply_color_scheme() -> void:
	if _sprite == null:
		return
	match follower_name:
		"Ember":
			# Warm orange/red
			_sprite.modulate = Color(1.0, 0.55, 0.1, 1.0)
		"Ash":
			# Cool blue/gray
			_sprite.modulate = Color(0.55, 0.7, 0.9, 1.0)
		_:
			_sprite.modulate = Color.WHITE