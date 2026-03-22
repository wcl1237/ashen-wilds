extends Area2D
## res://scripts/resource_node.gd
## 资源节点基类 - 可采集的资源（树木、石头、浆果等）

signal harvested(collector: Node2D)
signal depleted

## 资源类型枚举
enum ResourceType {
	TREE,		# 树木 - 产出木材
	STONE,		# 石头 - 产出石头
	BERRY,		# 浆果丛 - 产出食物
	HERB,		# 草药 - 产出草药
	IRON,		# 铁矿 - 产出铁矿
}

## 资源配置
@export var resource_type: ResourceType = ResourceType.TREE
@export var max_hits: int = 3  # 需要击打次数
@export var respawn_time: float = 60.0  # 刷新时间（秒）
@export var drop_item_id: String = ""  # 掉落物品ID
@export var drop_amount_min: int = 1  # 最小掉落数量
@export var drop_amount_max: int = 3  # 最大掉落数量

## 当前状态
var current_hits: int = 0
var is_depleted: bool = false
var respawn_timer: float = 0.0

## 视觉组件
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var interaction_area: Area2D = $InteractionArea if has_node("InteractionArea") else null

## 提示标签
var interaction_label: Label = null

## 玩家引用
var player_in_range: Node2D = null


func _ready() -> void:
	# 连接交互区域信号
	if interaction_area:
		interaction_area.body_entered.connect(_on_body_entered)
		interaction_area.body_exited.connect(_on_body_exited)
	
	# 设置掉落物品
	_setup_drop_item()
	
	# 创建交互提示
	_create_interaction_label()


func _process(delta: float) -> void:
	# 处理刷新计时
	if is_depleted:
		respawn_timer -= delta
		if respawn_timer <= 0:
			respawn()
	
	# 更新交互提示
	_update_interaction_label()


func _setup_drop_item() -> void:
	# 根据资源类型设置默认掉落
	if drop_item_id.is_empty():
		match resource_type:
			ResourceType.TREE:
				drop_item_id = "wood"
			ResourceType.STONE:
				drop_item_id = "stone"
			ResourceType.BERRY:
				drop_item_id = "berry"
			ResourceType.HERB:
				drop_item_id = "herb"
			ResourceType.IRON:
				drop_item_id = "iron"


func _create_interaction_label() -> void:
	interaction_label = Label.new()
	interaction_label.name = "InteractionLabel"
	interaction_label.position = Vector2(-30, -50)
	interaction_label.add_theme_font_size_override("font_size", 10)
	interaction_label.modulate.a = 0.0
	add_child(interaction_label)


func _update_interaction_label() -> void:
	if not interaction_label:
		return
	
	# 显示交互提示
	if player_in_range and not is_depleted:
		interaction_label.modulate.a = lerp(interaction_label.modulate.a, 1.0, 0.1)
		interaction_label.text = "[E] 采集 " + _get_resource_name()
	else:
		interaction_label.modulate.a = lerp(interaction_label.modulate.a, 0.0, 0.1)


func _get_resource_name() -> String:
	match resource_type:
		ResourceType.TREE: return "树木"
		ResourceType.STONE: return "石头"
		ResourceType.BERRY: return "浆果"
		ResourceType.HERB: return "草药"
		ResourceType.IRON: return "铁矿"
		_: return "资源"


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = body


func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null


## 尝试采集资源
func try_harvest(collector: Node2D) -> bool:
	if is_depleted:
		return false
	
	current_hits += 1
	
	# 播放采集动画/音效
	_play_harvest_effect()
	
	# 检查是否采完
	if current_hits >= max_hits:
		deplete()
		_drop_loot(collector)
		return true
	
	return false


## 播放采集效果
func _play_harvest_effect() -> void:
	# 视觉反馈：闪烁
	if sprite:
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 1.5), 0.1)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	
	# TODO: 播放音效
	print("采集中... (", current_hits, "/", max_hits, ")")


## 资源耗尽
func deplete() -> void:
	is_depleted = true
	respawn_timer = respawn_time
	
	# 隐藏资源
	if sprite:
		sprite.modulate.a = 0.3
	
	if collision:
		collision.set_deferred("disabled", true)
	
	depleted.emit()
	print(_get_resource_name(), " 已耗尽，将在 ", respawn_time, " 秒后刷新")


## 刷新资源
func respawn() -> void:
	is_depleted = false
	current_hits = 0
	respawn_timer = 0.0
	
	# 显示资源
	if sprite:
		sprite.modulate.a = 1.0
	
	if collision:
		collision.set_deferred("disabled", false)
	
	print(_get_resource_name(), " 已刷新")


## 掉落物品
func _drop_loot(collector: Node2D) -> void:
	var amount: int = randi_range(drop_amount_min, drop_amount_max)
	
	# 添加到玩家背包
	if collector.has_node("Stats"):
		var stats := collector.get_node("Stats")
		if stats.has_method("add_item"):
			stats.add_item(drop_item_id, amount)
			print("获得: ", drop_item_id, " x", amount)
	
	harvested.emit(collector)


## 获取资源信息（用于UI显示）
func get_resource_info() -> Dictionary:
	return {
		"type": resource_type,
		"type_name": _get_resource_name(),
		"max_hits": max_hits,
		"current_hits": current_hits,
		"is_depleted": is_depleted,
		"drop_item": drop_item_id,
		"respawn_time": respawn_time if is_depleted else 0.0
	}