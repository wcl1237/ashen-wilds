extends Node
## res://scripts/enemy_spawner.gd
## 敌人生成器 - 在世界中自动放置敌人

## Slime 场景预加载
const SLIME_SCENE = preload("res://scenes/slime.tscn")
## Wolf 场景预加载
const WOLF_SCENE = preload("res://scenes/wolf.tscn")

## 生成区域中心
@export var spawn_center: Vector2 = Vector2.ZERO
## 生成区域半径
@export var spawn_radius: float = 600.0
## Slime 数量
@export var slime_count: int = 5
## Wolf 数量
@export var wolf_count: int = 3

## 已生成的敌人列表
var spawned_enemies: Array[Node] = []

## TileMap 用于确定可行走区域（可选）
@export var tilemap: TileMap = null

## 玩家引用（避免在玩家附近生成）
var player: CharacterBody2D = null


func _ready() -> void:
	# 等待场景加载完成后生成敌人
	await get_tree().process_frame
	
	# 获取玩家引用
	player = _find_player()
	
	# 延迟生成，确保其他节点已初始化
	await get_tree().create_timer(0.5).timeout
	spawn_all_enemies()


## 查找玩家节点
func _find_player() -> CharacterBody2D:
	# 先检查 GameManager
	if GameManager.player:
		return GameManager.player
	
	# 在场景树中查找
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0]
	
	# 通过节点名查找
	var main = get_tree().current_scene
	if main:
		var player_node = main.find_child("Player", true, false)
		if player_node is CharacterBody2D:
			return player_node
	
	return null


## 生成所有敌人
func spawn_all_enemies() -> void:
	# 清除已生成的敌人
	clear_all_enemies()
	
	# 生成 Slime
	for i in slime_count:
		spawn_slime()
	
	# 生成 Wolf
	for i in wolf_count:
		spawn_wolf()
	
	print("敌人生成完成: %d Slime, %d Wolf" % [slime_count, wolf_count])


## 生成单个 Slime
func spawn_slime(custom_pos: Vector2 = Vector2.INF) -> Node:
	var slime = SLIME_SCENE.instantiate()
	
	var spawn_pos = custom_pos
	if spawn_pos == Vector2.INF:
		spawn_pos = _get_random_spawn_position()
	
	slime.position = spawn_pos
	get_parent().add_child(slime)
	spawned_enemies.append(slime)
	
	return slime


## 生成单个 Wolf
func spawn_wolf(custom_pos: Vector2 = Vector2.INF) -> Node:
	var wolf = WOLF_SCENE.instantiate()
	
	var spawn_pos = custom_pos
	if spawn_pos == Vector2.INF:
		spawn_pos = _get_random_spawn_position()
	
	wolf.position = spawn_pos
	get_parent().add_child(wolf)
	spawned_enemies.append(wolf)
	
	return wolf


## 获取随机生成位置
func _get_random_spawn_position() -> Vector2:
	var attempts := 0
	var max_attempts := 20
	
	while attempts < max_attempts:
		var angle = randf() * TAU
		var distance = randf_range(150.0, spawn_radius)
		var pos = spawn_center + Vector2(cos(angle), sin(angle)) * distance
		
		# 检查是否离玩家太近
		if player and player.is_inside_tree():
			var dist_to_player = pos.distance_to(player.global_position)
			if dist_to_player < 100.0:
				attempts += 1
				continue
		
		# TODO: 可以添加 TileMap 碰撞检查
		
		return pos
	
	# 超过尝试次数，返回随机位置
	return spawn_center + Vector2(randf_range(-spawn_radius, spawn_radius), randf_range(-spawn_radius, spawn_radius))


## 清除所有已生成的敌人
func clear_all_enemies() -> void:
	for enemy in spawned_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	spawned_enemies.clear()


## 在指定位置生成敌人（用于动态生成）
func spawn_enemy_at(enemy_type: String, pos: Vector2) -> Node:
	match enemy_type.to_lower():
		"slime":
			return spawn_slime(pos)
		"wolf":
			return spawn_wolf(pos)
		_:
			push_warning("未知敌人类型: %s" % enemy_type)
			return null


## 获取当前存活的敌人数
func get_alive_count() -> Dictionary:
	var slime_alive := 0
	var wolf_alive := 0
	
	for enemy in spawned_enemies:
		if is_instance_valid(enemy):
			if enemy.is_in_group("slime"):
				slime_alive += 1
			elif enemy.is_in_group("wolf"):
				wolf_alive += 1
	
	return {"slime": slime_alive, "wolf": wolf_alive, "total": slime_alive + wolf_alive}


## 补充敌人（保持最低数量）
func replenish_enemies() -> void:
	var counts := get_alive_count()
	
	# 补充 Slime
	var slime_needed := maxi(0, slime_count - counts["slime"])
	for i in slime_needed:
		spawn_slime()
	
	# 补充 Wolf
	var wolf_needed := maxi(0, wolf_count - counts["wolf"])
	for i in wolf_needed:
		spawn_wolf()
	
	if slime_needed > 0 or wolf_needed > 0:
		print("补充敌人: +%d Slime, +%d Wolf" % [slime_needed, wolf_needed])