extends Node
## res://scripts/player_stats.gd
## 玩家生存属性系统 - 生命值、饥饿度、疲劳度管理

signal health_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal hunger_changed(current: float, maximum: float)
signal fatigue_changed(current: float, maximum: float)
signal died

## 基础属性
@export var max_health: int = 100
@export var max_stamina: float = 100.0
@export var max_hunger: float = 100.0
@export var max_fatigue: float = 100.0

## 当前属性值
var current_health: int:
	set(value):
		var old := current_health
		current_health = clampi(value, 0, max_health)
		if current_health != old:
			health_changed.emit(current_health, max_health)
			if current_health <= 0:
				died.emit()

var current_stamina: float:
	set(value):
		var old := current_stamina
		current_stamina = clampf(value, 0.0, max_stamina)
		if abs(current_stamina - old) > 0.1:
			stamina_changed.emit(current_stamina, max_stamina)

var current_hunger: float:
	set(value):
		var old := current_hunger
		current_hunger = clampf(value, 0.0, max_hunger)
		if abs(current_hunger - old) > 0.1:
			hunger_changed.emit(current_hunger, max_hunger)

var current_fatigue: float:
	set(value):
		var old := current_fatigue
		current_fatigue = clampf(value, 0.0, max_fatigue)
		if abs(current_fatigue - old) > 0.1:
			fatigue_changed.emit(current_fatigue, max_fatigue)

## 属性消耗速率（每游戏小时）
@export var hunger_decay_rate: float = 5.0  # 每游戏小时减少
@export var fatigue_decay_rate: float = 3.0  # 每游戏小时减少
@export var stamina_regen_rate: float = 20.0  # 每秒恢复

## 属性影响
@export var low_hunger_threshold: float = 30.0  # 低饥饿阈值
@export var low_fatigue_threshold: float = 30.0  # 高疲劳阈值（疲劳度越高越累）
@export var hunger_damage_rate: float = 1.0  # 饥饿造成的伤害（每秒）
@export var fatigue_speed_penalty: float = 0.5  # 疲劳时的速度惩罚

## 移动速度修正
var speed_multiplier: float = 1.0

## 背包系统
var inventory: Array[Dictionary] = []
var inventory_size: int = 20

## 内部计时器
var _game_hour_accumulator: float = 0.0


func _ready() -> void:
	# 初始化属性
	current_health = max_health
	current_stamina = max_stamina
	current_hunger = max_hunger
	current_fatigue = 0.0  # 疲劳度从0开始，越高越累
	
	print("玩家属性初始化完成")


func _process(delta: float) -> void:
	if GameManager and GameManager.is_paused:
		return
	
	# 耐力恢复
	_regen_stamina(delta)
	
	# 生存属性随时间下降
	_update_survival_stats(delta)
	
	# 更新速度修正
	_update_speed_multiplier()


## 耐力恢复
func _regen_stamina(delta: float) -> void:
	if current_stamina < max_stamina:
		var regen_amount: float = stamina_regen_rate * delta
		# 疲劳时恢复速度降低
		if current_fatigue > low_fatigue_threshold:
			regen_amount *= 0.5
		current_stamina = min(current_stamina + regen_amount, max_stamina)


## 更新生存属性
func _update_survival_stats(delta: float) -> void:
	# 计算游戏时间流逝
	# 假设 day_duration_minutes = 10（由 DayNightCycle 管理）
	# 每游戏小时 = 10/24 = 0.417 现实分钟 = 25 秒
	var real_seconds_per_game_hour: float = 25.0  # 近似值
	
	_game_hour_accumulator += delta
	
	# 每经过一个"游戏小时"的累积，消耗属性
	if _game_hour_accumulator >= real_seconds_per_game_hour:
		var game_hours_passed: float = _game_hour_accumulator / real_seconds_per_game_hour
		_game_hour_accumulator = fmod(_game_hour_accumulator, real_seconds_per_game_hour)
		
		# 消耗饥饿度
		current_hunger -= hunger_decay_rate * game_hours_passed
		
		# 增加疲劳度（夜晚疲劳增加更快）
		var fatigue_multiplier: float = 1.0
		if GameManager and GameManager.is_night():
			fatigue_multiplier = 1.5  # 夜晚疲劳增加50%
		current_fatigue += fatigue_decay_rate * game_hours_passed * fatigue_multiplier
		
		# 检查饥饿伤害
		if current_hunger <= 0:
			# 饥饿时持续损失生命值
			_take_hunger_damage(delta)
		
		# 检查疲劳上限
		if current_fatigue >= max_fatigue:
			current_fatigue = max_fatigue
			# 过度疲劳时也损失生命值
			_take_fatigue_damage(delta)


## 更新速度修正
func _update_speed_multiplier() -> void:
	speed_multiplier = 1.0
	
	# 疲劳影响移动速度
	if current_fatigue > low_fatigue_threshold:
		var fatigue_penalty: float = (current_fatigue - low_fatigue_threshold) / (max_fatigue - low_fatigue_threshold)
		speed_multiplier -= fatigue_penalty * fatigue_speed_penalty
	
	# 饥饿影响移动速度
	if current_hunger < low_hunger_threshold:
		var hunger_penalty: float = (low_hunger_threshold - current_hunger) / low_hunger_threshold
		speed_multiplier -= hunger_penalty * 0.3  # 最多减少30%速度
	
	speed_multiplier = clamp(speed_multiplier, 0.3, 1.0)


## 饥饿伤害
func _take_hunger_damage(delta: float) -> void:
	var damage: int = ceili(hunger_damage_rate * delta)
	current_health -= damage


## 疲劳伤害
func _take_fatigue_damage(delta: float) -> void:
	var damage: int = ceili(hunger_damage_rate * 0.5 * delta)
	current_health -= damage


## 受到伤害
func take_damage(amount: int) -> void:
	current_health -= amount
	print("受到伤害: ", amount, " 生命值: ", current_health)


## 治疗
func heal(amount: int) -> void:
	current_health += amount
	print("治疗: ", amount, " 生命值: ", current_health)


## 进食
func eat(food_value: float) -> void:
	current_hunger = min(current_hunger + food_value, max_hunger)
	print("进食: 饥饿度 +", food_value, " 当前: ", current_hunger)


## 休息
func rest(rest_value: float) -> void:
	current_fatigue = max(current_fatigue - rest_value, 0.0)
	print("休息: 疲劳度 -", rest_value, " 当前: ", current_fatigue)


## 完全休息（睡觉）
func full_rest() -> void:
	current_fatigue = 0.0
	current_health = max_health
	print("完全休息！生命值和疲劳度已恢复")


## 消耗耐力
func use_stamina(amount: float) -> bool:
	if current_stamina >= amount:
		current_stamina -= amount
		return true
	return false


## 检查是否可以使用耐力
func can_use_stamina(amount: float) -> bool:
	return current_stamina >= amount


## 添加物品到背包
func add_item(item_id: String, amount: int = 1) -> bool:
	# 检查是否已有该物品
	for slot in inventory:
		if slot.get("id") == item_id:
			slot["amount"] += amount
			print("添加物品: ", item_id, " x", amount, " (堆叠)")
			return true
	
	# 添加新物品
	if inventory.size() < inventory_size:
		inventory.append({"id": item_id, "amount": amount})
		print("添加物品: ", item_id, " x", amount)
		return true
	
	print("背包已满！")
	return false


## 移除物品
func remove_item(item_id: String, amount: int = 1) -> bool:
	for i in range(inventory.size()):
		if inventory[i].get("id") == item_id:
			inventory[i]["amount"] -= amount
			if inventory[i]["amount"] <= 0:
				inventory.remove_at(i)
			print("移除物品: ", item_id, " x", amount)
			return true
	return false


## 检查是否有物品
func has_item(item_id: String, amount: int = 1) -> bool:
	for slot in inventory:
		if slot.get("id") == item_id and slot.get("amount", 0) >= amount:
			return true
	return false


## 获取物品数量
func get_item_count(item_id: String) -> int:
	for slot in inventory:
		if slot.get("id") == item_id:
			return slot.get("amount", 0)
	return 0


## 获取状态摘要
func get_status_summary() -> Dictionary:
	return {
		"health": current_health,
		"max_health": max_health,
		"stamina": current_stamina,
		"max_stamina": max_stamina,
		"hunger": current_hunger,
		"max_hunger": max_hunger,
		"fatigue": current_fatigue,
		"max_fatigue": max_fatigue,
		"speed_multiplier": speed_multiplier
	}