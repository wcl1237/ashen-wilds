extends CharacterBody2D
## res://scripts/player_controller.gd
## 玩家移动和输入处理

signal attacked
signal damaged(amount: int)
signal died

## 移动配置
const BASE_MOVE_SPEED: float = 120.0
const DASH_SPEED: float = 300.0
const DASH_DURATION: float = 0.15
const DASH_COOLDOWN: float = 0.5

## 冲刺消耗
const DASH_STAMINA_COST: float = 25.0

## 攻击配置
const ATTACK_DAMAGE: int = 15
const ATTACK_COOLDOWN: float = 0.5
const ATTACK_RANGE: float = 40.0

## 引用
@onready var sprite: Sprite2D = $Sprite2D
@onready var hit_box: Area2D = $HitBox
@onready var hurt_box: Area2D = $HurtBox
@onready var stats: Node = $Stats

## 冲刺状态
var is_dashing: bool = false
var dash_direction: Vector2 = Vector2.ZERO
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0

## 攻击状态
var is_attacking: bool = false
var attack_timer: float = 0.0
var attack_cooldown_timer: float = 0.0

## 动画状态
var facing_direction: Vector2 = Vector2.DOWN
var is_moving: bool = false


func _ready() -> void:
	# 注册到 GameManager
	if GameManager:
		GameManager.register_player(self)
	
	# Add to player group so followers/enemies can find us
	add_to_group("player")
	
	# 连接受伤区域信号
	if hurt_box:
		hurt_box.area_entered.connect(_on_hurt_entered)
	
	# 连接攻击区域信号
	if hit_box:
		hit_box.area_entered.connect(_on_hitbox_entered)
		hit_box.body_entered.connect(_on_hitbox_body_entered)
	
	# 禁用攻击判定框
	_disable_hitbox()
	
	print("玩家初始化完成")


func _physics_process(delta: float) -> void:
	if GameManager and GameManager.is_paused:
		return
	
	# 更新冷却
	if dash_cooldown_timer > 0:
		dash_cooldown_timer -= delta
	if attack_cooldown_timer > 0:
		attack_cooldown_timer -= delta
	
	# 处理攻击（优先于冲刺）
	if Input.is_action_just_pressed("attack") and attack_cooldown_timer <= 0:
		if not is_dashing:
			_perform_attack()
			return
	
	# 处理冲刺
	if is_dashing:
		_perform_dash(delta)
		return
	
	# 处理攻击动画
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
			_disable_hitbox()
		return
	
	# 获取输入方向
	var input_dir := _get_input_direction()
	
	# 检查冲刺输入
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0 and input_dir != Vector2.ZERO:
		if stats and stats.can_use_stamina(DASH_STAMINA_COST):
			_start_dash(input_dir)
			return
	
	# 应用移动
	if input_dir != Vector2.ZERO:
		# 获取速度修正
		var speed_mult: float = 1.0
		if stats:
			speed_mult = stats.speed_multiplier
		
		velocity = input_dir * BASE_MOVE_SPEED * speed_mult
		facing_direction = input_dir
		is_moving = true
	else:
		velocity = Vector2.ZERO
		is_moving = false
	
	# 更新动画
	_update_animation()
	
	move_and_slide()


func _get_input_direction() -> Vector2:
	var dir := Vector2.ZERO
	dir.x = Input.get_axis("move_left", "move_right")
	dir.y = Input.get_axis("move_up", "move_down")
	return dir.normalized()


func _start_dash(direction: Vector2) -> void:
	# 消耗耐力
	if stats:
		stats.use_stamina(DASH_STAMINA_COST)
	
	is_dashing = true
	dash_direction = direction.normalized()
	dash_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN
	
	# 冲刺时禁用受伤检测
	if hurt_box:
		hurt_box.set_deferred("monitoring", false)


func _perform_dash(delta: float) -> void:
	velocity = dash_direction * DASH_SPEED
	dash_timer -= delta
	
	move_and_slide()
	
	if dash_timer <= 0:
		is_dashing = false
		# 重新启用受伤检测
		if hurt_box:
			hurt_box.set_deferred("monitoring", true)


func _update_animation() -> void:
	# 根据方向翻转精灵
	if sprite and velocity.x != 0:
		sprite.flip_h = velocity.x < 0
	
	# TODO: 添加帧动画


func _on_hurt_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_attack"):
		var damage: int = 10  # 默认伤害
		_take_damage(damage)


func _on_hitbox_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_hurtbox"):
		# 对敌人造成伤害
		var enemy = area.get_parent()
		if enemy and enemy.has_method("take_damage"):
			enemy.take_damage(ATTACK_DAMAGE)
			# 击中反馈
			if CombatSystem.instance:
				CombatSystem.instance.create_hit_particles(enemy.global_position)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		if body.has_method("take_damage"):
			body.take_damage(ATTACK_DAMAGE)
			if CombatSystem.instance:
				CombatSystem.instance.create_hit_particles(body.global_position)


func _take_damage(amount: int) -> void:
	if stats:
		stats.take_damage(amount)
		damaged.emit(amount)
		
		if stats.current_health <= 0:
			died.emit()
			_handle_death()
	else:
		# 备用逻辑
		damaged.emit(amount)


func _handle_death() -> void:
	set_physics_process(false)
	print("玩家死亡！")
	# TODO: 触发游戏结束界面


func attack() -> void:
	attacked.emit()
	# 攻击由 _perform_attack 处理


func _perform_attack() -> void:
	is_attacking = true
	attack_timer = 0.2
	attack_cooldown_timer = ATTACK_COOLDOWN
	
	# 根据面向方向设置攻击判定框位置
	if hit_box:
		var offset := facing_direction * ATTACK_RANGE * 0.5
		hit_box.position = offset
		_enable_hitbox()
	
	# 攻击动画（精灵闪烁）
	if sprite:
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 0.5), 0.1)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	
	attacked.emit()


func _enable_hitbox() -> void:
	if hit_box:
		var shape = hit_box.get_node_or_null("CollisionShape2D")
		if shape:
			shape.set_deferred("disabled", false)


func _disable_hitbox() -> void:
	if hit_box:
		var shape = hit_box.get_node_or_null("CollisionShape2D")
		if shape:
			shape.set_deferred("disabled", true)


func heal(amount: int) -> void:
	if stats:
		stats.heal(amount)


## 获取冲刺冷却时间（用于UI显示）
func get_dash_cooldown() -> float:
	return dash_cooldown_timer


## 获取当前状态摘要
func get_status() -> Dictionary:
	if stats:
		return stats.get_status_summary()
	return {}