extends Node
## res://scripts/combat_system.gd
## 战斗系统 - 管理伤害计算、伤害数字显示、击杀统计

signal enemy_killed(enemy: Node)
signal damage_dealt(target: Node, amount: int)

## 单例引用
static var instance: Node = null

## 击杀统计
var kill_count: int = 0

## 伤害数字场景
var damage_number_scene: PackedScene = null


func _ready() -> void:
	instance = self
	print("战斗系统初始化完成")


## 计算伤害（可以扩展加入暴击、防御等）
func calculate_damage(base_damage: int, _attacker: Node = null, _target: Node = null) -> int:
	# TODO: 添加暴击、防御计算
	return base_damage


## 造成伤害
func deal_damage(target: Node, damage: int, attacker: Node = null) -> void:
	if target == null or not is_instance_valid(target):
		return
	
	# 计算最终伤害
	var final_damage := calculate_damage(damage, attacker, target)
	
	# 应用伤害
	if target.has_method("take_damage"):
		target.take_damage(final_damage)
	
	# 显示伤害数字
	show_damage_number(target, final_damage)
	
	# 发送信号
	damage_dealt.emit(target, final_damage)


## 显示伤害数字
func show_damage_number(target: Node, damage: int, is_heal: bool = false) -> void:
	if target == null or not is_instance_valid(target):
		return
	
	var target_pos: Vector2
	if target is Node2D:
		target_pos = (target as Node2D).global_position
	else:
		return
	
	spawn_damage_number(target_pos + Vector2(randf_range(-8, 8), -20), damage, false)


## Spawn floating damage number label at a world position
## Uses Node2D wrapper so the label renders in world space (camera-aware)
func spawn_damage_number(world_pos: Vector2, damage: int, is_critical: bool = false) -> void:
	# Node2D container renders in world space — camera transform applied automatically
	var container := Node2D.new()
	container.position = world_pos
	container.z_index = 100
	
	var label := Label.new()
	label.text = "★%d" % damage if is_critical else str(damage)
	label.add_theme_font_size_override("font_size", 8)  # 8px in world units → 16px at 2x zoom
	var font_color := Color(1.0, 0.9, 0.1, 1.0) if is_critical else Color(1.0, 0.3, 0.2, 1.0)
	label.add_theme_color_override("font_color", font_color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	# Center the label around the container origin
	label.position = Vector2(-15, -10)
	label.size = Vector2(30, 12)
	container.add_child(label)
	
	# Get main or root scene
	var main: Node = get_tree().current_scene
	if main == null:
		main = get_tree().root
	main.add_child(container)
	
	# Animate: float up and fade out over 0.8s
	var tween := container.create_tween()
	tween.parallel().tween_property(container, "position:y", world_pos.y - 30, 0.8)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.8)
	tween.tween_callback(container.queue_free)


## Convert world position to screen position using active Camera2D
func _world_to_screen(world_pos: Vector2) -> Vector2:
	var viewport_size := Vector2(1280, 720)
	var vp = get_tree().root.get_viewport()
	if vp:
		var ct = vp.get_canvas_transform()
		if ct != Transform2D.IDENTITY:
			return ct * world_pos
		# Identity fallback: assume camera at origin with zoom 2
		return Vector2(viewport_size.x * 0.5 + world_pos.x * 2.0,
					   viewport_size.y * 0.5 + world_pos.y * 2.0)
	return viewport_size * 0.5 + world_pos


## 创建击中粒子效果
func create_hit_particles(position: Vector2) -> void:
	var particles := CPUParticles2D.new()
	particles.position = position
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
	particles.color = Color(1.0, 0.7, 0.1, 1.0)
	# Orange/yellow ramp: bright yellow -> orange -> transparent
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.95, 0.2, 1.0),
		Color(1.0, 0.45, 0.0, 0.7),
		Color(0.9, 0.2, 0.0, 0.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	particles.color_ramp = grad
	particles.z_index = 50
	
	# 获取主场景 (fallback to root if no current scene)
	var main: Node = get_tree().current_scene
	if main == null:
		main = get_tree().root
	if main:
		main.add_child(particles)
		
		# 自动删除
		var timer := Timer.new()
		timer.wait_time = 0.8
		timer.one_shot = true
		timer.timeout.connect(particles.queue_free)
		timer.timeout.connect(timer.queue_free)
		main.add_child(timer)
		timer.start()


## 敌人死亡
func on_enemy_died(enemy: Node) -> void:
	kill_count += 1
	enemy_killed.emit(enemy)
	print("敌人击杀！总计: ", kill_count)
	# Notify GameManager for HUD update
	var gm = _get_game_manager()
	if gm and gm.has_method("increment_kills"):
		gm.increment_kills()


## 获取击杀数
func get_kill_count() -> int:
	return kill_count


## 重置击杀数
func reset_kill_count() -> void:
	kill_count = 0


## Find GameManager autoload via root children (SceneTree script safe)
func _get_game_manager() -> Node:
	for child in get_tree().root.get_children():
		if child.name == "GameManager":
			return child
	return null