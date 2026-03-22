extends Node
## res://scripts/player_interaction.gd
## 玩家交互系统 - 处理与资源节点、NPC等的交互

## 玩家引用
@export var player: CharacterBody2D

## 交互范围
@export var interaction_range: float = 50.0

## 当前可交互对象
var current_interactable: Node = null

## 交互冷却
var interaction_cooldown: float = 0.0
const COOLDOWN_TIME: float = 0.3


func _ready() -> void:
	await get_tree().process_frame
	
	if not player:
		player = get_parent() as CharacterBody2D
	
	print("交互系统初始化完成")


func _process(delta: float) -> void:
	# 更新冷却
	if interaction_cooldown > 0:
		interaction_cooldown -= delta
	
	# 检测附近的可交互对象
	_detect_interactables()
	
	# 处理交互输入
	if Input.is_action_just_pressed("interact"):
		try_interact()


func _detect_interactables() -> void:
	if not player:
		return
	
	# 获取玩家位置
	var player_pos := player.global_position
	
	# 查找附近的所有 Area2D
	var areas := player.get_tree().get_nodes_in_group("interactable")
	var closest: Node = null
	var closest_dist: float = interaction_range
	
	for area in areas:
		if not is_instance_valid(area):
			continue
		
		var dist := player_pos.distance_to(area.global_position)
		if dist < closest_dist:
			closest = area
			closest_dist = dist
	
	# 更新当前可交互对象
	if current_interactable != closest:
		current_interactable = closest
		if closest:
			_show_interaction_hint()
		else:
			_hide_interaction_hint()


func try_interact() -> void:
	if interaction_cooldown > 0:
		return
	
	if not current_interactable:
		return
	
	# 执行交互
	_perform_interaction(current_interactable)
	interaction_cooldown = COOLDOWN_TIME


func _perform_interaction(target: Node) -> void:
	# 检查是否是资源节点
	if target.has_method("try_harvest"):
		var success = target.try_harvest(player)
		if success:
			_play_harvest_animation()
		else:
			_play_harvest_progress(target)
	
	# 其他交互类型可以在这里扩展
	print("交互: ", target.name)


func _play_harvest_animation() -> void:
	# 采集成功动画
	if player and player.has_node("Sprite2D"):
		var sprite := player.get_node("Sprite2D")
		var tween := player.create_tween()
		tween.tween_property(sprite, "scale", Vector2(1.1, 0.9), 0.1)
		tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.1)


func _play_harvest_progress(target: Node) -> void:
	# 采集进度反馈
	print("采集进度...")


func _show_interaction_hint() -> void:
	# TODO: 显示交互提示UI
	if current_interactable and current_interactable.has_method("get_resource_info"):
		var info: Dictionary = current_interactable.get_resource_info()
		print("按 E 采集: ", info.get("type_name", "资源"))


func _hide_interaction_hint() -> void:
	# TODO: 隐藏交互提示UI
	pass


## 强制交互（用于UI按钮等）
func force_interact(target: Node) -> void:
	current_interactable = target
	try_interact()