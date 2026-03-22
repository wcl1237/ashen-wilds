extends CharacterBody2D
## res://scripts/enemy_base.gd
## 敌人基类 - 所有敌人的基础脚本

signal died
signal damaged(amount: int)

## 基础属性
@export var enemy_name: String = "Enemy"
@export var max_hp: int = 30
@export var damage: int = 5
@export var move_speed: float = 40.0
@export var attack_range: float = 20.0
@export var detection_range: float = 150.0
@export var attack_cooldown: float = 1.0

## 当前属性
var current_hp: int = 30

## AI 状态
enum State { IDLE, PATROL, CHASE, ATTACK, RETURN, DEAD }
var current_state: State = State.IDLE

## 目标
var target: Node2D = null

## 计时器
var attack_timer: float = 0.0
var state_timer: float = 0.0
var patrol_direction: Vector2 = Vector2.ZERO

## 节点引用
var _sprite: Sprite2D = null
var _hp_bar: ProgressBar = null
var _hurtbox: Area2D = null

## 是否已初始化
var _initialized: bool = false


func _ready() -> void:
	add_to_group("enemy")
	current_hp = max_hp
	
	# 解析节点引用
	_sprite = get_node_or_null("Sprite2D")
	_hp_bar = get_node_or_null("HPBar")
	_hurtbox = get_node_or_null("HurtBox")
	
	# 初始化 HP 条
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = current_hp
	
	# 连接受击区域信号
	if _hurtbox:
		_hurtbox.area_entered.connect(_on_hurtbox_entered)
		_hurtbox.body_entered.connect(_on_hurtbox_body_entered)
	
	_initialized = true
	_ready_custom()


func _ready_custom() -> void:
	# 子类重写
	pass


func _physics_process(delta: float = 0.0) -> void:
	if not _initialized:
		return
	
	# 更新计时器
	if attack_timer > 0:
		attack_timer -= delta
	state_timer += delta
	
	# AI 状态机
	match current_state:
		State.IDLE:
			_idle_state(delta)
		State.PATROL:
			_patrol_state(delta)
		State.CHASE:
			_chase_state(delta)
		State.ATTACK:
			_attack_state(delta)
		State.RETURN:
			_return_state(delta)
		State.DEAD:
			pass
	
	move_and_slide()


## 空闲状态
func _idle_state(_delta: float) -> void:
	velocity = Vector2.ZERO
	
	# 检测玩家
	_detect_player()
	
	# 空闲一段时间后进入巡逻
	if state_timer > 2.0:
		_change_state(State.PATROL)


## 巡逻状态
func _patrol_state(_delta: float) -> void:
	_detect_player()
	
	# 随机改变方向
	if state_timer > 3.0:
		patrol_direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
		state_timer = 0.0
	
	velocity = patrol_direction * move_speed * 0.5
	_update_sprite_direction()


## 追击状态
func _chase_state(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		_change_state(State.RETURN)
		return
	
	var dist := global_position.distance_to(target.global_position)
	
	# 检查是否可以攻击
	if dist <= attack_range and attack_timer <= 0:
		_change_state(State.ATTACK)
		return
	
	# 检查目标是否超出追击范围
	if dist > detection_range * 1.5:
		_change_state(State.RETURN)
		return
	
	# 追击
	var dir := (target.global_position - global_position).normalized()
	velocity = dir * move_speed
	_update_sprite_direction()


## 攻击状态
func _attack_state(_delta: float) -> void:
	velocity = Vector2.ZERO
	
	if attack_timer <= 0:
		_perform_attack()
		attack_timer = attack_cooldown
		_change_state(State.CHASE)


## 返回状态
func _return_state(_delta: float) -> void:
	_detect_player()
	
	# 简单实现：停止移动
	velocity = Vector2.ZERO
	
	if state_timer > 1.0:
		_change_state(State.IDLE)


## 切换状态
func _change_state(new_state: State) -> void:
	current_state = new_state
	state_timer = 0.0
	
	# 状态切换时的特殊处理
	match new_state:
		State.PATROL:
			patrol_direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()


## 检测玩家
func _detect_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var player := players[0] as Node2D
		var dist := global_position.distance_to(player.global_position)
		if dist <= detection_range:
			target = player
			_change_state(State.CHASE)


## 执行攻击
func _perform_attack() -> void:
	if target and target.has_method("take_damage"):
		# 通过 CombatSystem 或直接调用
		if target.has_node("Stats"):
			var stats = target.get_node("Stats")
			if stats.has_method("take_damage"):
				stats.take_damage(damage)
		elif target.has_method("take_damage"):
			target.take_damage(damage)
		
		# 攻击动画（精灵闪烁）
		if _sprite:
			var tween := create_tween()
			tween.tween_property(_sprite, "modulate", Color.RED, 0.1)
			tween.tween_property(_sprite, "modulate", Color.WHITE, 0.1)


## 更新精灵方向
func _update_sprite_direction() -> void:
	if _sprite and velocity.x != 0:
		_sprite.flip_h = velocity.x < 0


## 受到伤害
func take_damage(amount: int) -> void:
	if current_state == State.DEAD:
		return
	
	current_hp = max(0, current_hp - amount)
	damaged.emit(amount)
	
	# 更新 HP 条
	if _hp_bar:
		_hp_bar.value = current_hp
	
	# 受伤闪烁
	if _sprite:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.05)
		tween.tween_property(_sprite, "modulate", Color(1, 0.5, 0.5), 0.05)
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.1)
	
	# 显示伤害数字
	if CombatSystem.instance:
		CombatSystem.instance.show_damage_number(self, amount)
		CombatSystem.instance.create_hit_particles(global_position)
	
	# 检查死亡
	if current_hp <= 0:
		die()


## 死亡
func die() -> void:
	if current_state == State.DEAD:
		return
	
	_change_state(State.DEAD)
	died.emit()
	
	# 通知战斗系统
	if CombatSystem.instance:
		CombatSystem.instance.on_enemy_died(self)
	
	# 死亡动画
	if _sprite:
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate:a", 0.0, 0.3)
		tween.tween_callback(queue_free)


## 受击区域信号
func _on_hurtbox_entered(area: Area2D) -> void:
	if area.is_in_group("player_attack"):
		# 玩家攻击造成伤害
		take_damage(10)  # 默认伤害


func _on_hurtbox_body_entered(body: Node2D) -> void:
	# 子类可以重写
	pass