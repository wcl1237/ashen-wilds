extends Node
## res://scripts/resource_spawner.gd
## 资源生成器 - 在世界地图上生成资源节点

## 资源场景
const RESOURCE_SCENE := preload("res://scenes/resource_node.tscn")

## 生成配置
@export var tilemap: TileMap
@export var spawn_radius: int = 30  # 生成半径（格）
@export var tree_density: float = 0.05  # 树木密度
@export var stone_density: float = 0.03  # 石头密度
@export var berry_density: float = 0.02  # 浆果密度

## 资源类型
enum ResourceType { TREE, STONE, BERRY, HERB, IRON }

## 已生成的资源列表
var spawned_resources: Array[Node2D] = []

## 噪声生成器
var noise: FastNoiseLite


func _ready() -> void:
	# 初始化噪声
	noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.1
	
	await get_tree().process_frame
	spawn_resources()


func spawn_resources() -> void:
	if not tilemap:
		push_error("TileMap not assigned!")
		return
	
	# 清除旧资源
	for resource in spawned_resources:
		if is_instance_valid(resource):
			resource.queue_free()
	spawned_resources.clear()
	
	# 生成各类资源
	_spawn_trees()
	_spawn_stones()
	_spawn_berries()
	
	print("资源生成完成: ", spawned_resources.size(), " 个资源节点")


func _spawn_trees() -> void:
	_spawn_resource_type(ResourceType.TREE, tree_density, "tree")


func _spawn_stones() -> void:
	_spawn_resource_type(ResourceType.STONE, stone_density, "stone")


func _spawn_berries() -> void:
	_spawn_resource_type(ResourceType.BERRY, berry_density, "berry")


func _spawn_resource_type(type: ResourceType, density: float, item_id: String) -> void:
	var spawned_count := 0
	
	for x in range(-spawn_radius, spawn_radius + 1):
		for y in range(-spawn_radius, spawn_radius + 1):
			var tile_pos := Vector2i(x, y)
			
			# 检查是否是有效地形（草地/泥土）
			if not _is_valid_spawn_tile(tile_pos):
				continue
			
			# 使用噪声决定是否生成
			var noise_val := noise.get_noise_2d(x * 3, y * 3)
			var threshold := 1.0 - density
			
			if noise_val > threshold:
				var world_pos := tilemap.map_to_local(tile_pos)
				var resource := _create_resource(type, item_id, world_pos)
				if resource:
					spawned_resources.append(resource)
					spawned_count += 1
	
	print("生成 ", _get_type_name(type), ": ", spawned_count, " 个")


func _is_valid_spawn_tile(tile_pos: Vector2i) -> bool:
	if not tilemap:
		return false
	
	var tile_data := tilemap.get_cell_tile_data(0, tile_pos)
	if not tile_data:
		return false
	
	# 只在草地（tile 2,0）和泥土（tile 3,0）上生成
	# TileSet 中: 0=水, 1=沙, 2=草, 3=泥土, 4=石头
	var atlas_coords := tilemap.get_cell_atlas_coords(0, tile_pos)
	
	# 只在草地和泥土上生成资源
	if atlas_coords == Vector2i(2, 0) or atlas_coords == Vector2i(3, 0):
		return true
	
	return false


func _create_resource(type: ResourceType, item_id: String, position: Vector2) -> Node2D:
	# 使用实例化场景或动态创建
	var resource := _create_resource_node(type, item_id)
	if resource:
		resource.position = position
		get_parent().add_child(resource)
		return resource
	return null


func _create_resource_node(type: ResourceType, item_id: String) -> Area2D:
	# 动态创建资源节点
	var resource := Area2D.new()
	resource.set_script(load("res://scripts/resource_node.gd"))
	
	# 设置资源类型
	resource.set("resource_type", type)
	resource.set("drop_item_id", item_id)
	
	# 根据类型设置属性
	match type:
		ResourceType.TREE:
			resource.set("max_hits", 5)
			resource.set("drop_amount_min", 2)
			resource.set("drop_amount_max", 5)
			resource.set("respawn_time", 120.0)
		ResourceType.STONE:
			resource.set("max_hits", 4)
			resource.set("drop_amount_min", 1)
			resource.set("drop_amount_max", 3)
			resource.set("respawn_time", 180.0)
		ResourceType.BERRY:
			resource.set("max_hits", 2)
			resource.set("drop_amount_min", 1)
			resource.set("drop_amount_max", 4)
			resource.set("respawn_time", 60.0)
	
	# 创建碰撞形状
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 12)
	collision.shape = shape
	resource.add_child(collision)
	
	# 创建精灵
	var sprite := Sprite2D.new()
	sprite.texture = _get_resource_texture(type)
	sprite.centered = true
	resource.add_child(sprite)
	
	# 创建交互区域
	var interaction := Area2D.new()
	interaction.name = "InteractionArea"
	var interaction_collision := CollisionShape2D.new()
	var interaction_shape := CircleShape2D.new()
	interaction_shape.radius = 30.0
	interaction_collision.shape = interaction_shape
	interaction.add_child(interaction_collision)
	resource.add_child(interaction)
	
	return resource


func _get_resource_texture(type: ResourceType) -> Texture2D:
	# 返回资源对应的纹理
	# 目前使用占位符颜色
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	
	match type:
		ResourceType.TREE:
			image.fill(Color(0.2, 0.6, 0.2))  # 绿色
		ResourceType.STONE:
			image.fill(Color(0.5, 0.5, 0.5))  # 灰色
		ResourceType.BERRY:
			image.fill(Color(0.8, 0.2, 0.3))  # 红色
		ResourceType.HERB:
			image.fill(Color(0.3, 0.8, 0.3))  # 浅绿色
		ResourceType.IRON:
			image.fill(Color(0.6, 0.4, 0.3))  # 棕色
	
	var texture := ImageTexture.create_from_image(image)
	return texture


func _get_type_name(type: ResourceType) -> String:
	match type:
		ResourceType.TREE: return "树木"
		ResourceType.STONE: return "石头"
		ResourceType.BERRY: return "浆果"
		ResourceType.HERB: return "草药"
		ResourceType.IRON: return "铁矿"
		_: return "资源"


## 清除所有资源
func clear_resources() -> void:
	for resource in spawned_resources:
		if is_instance_valid(resource):
			resource.queue_free()
	spawned_resources.clear()


## 重新生成资源
func regenerate() -> void:
	clear_resources()
	noise.seed = randi()
	spawn_resources()