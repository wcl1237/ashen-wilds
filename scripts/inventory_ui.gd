extends Control
## res://scripts/inventory_ui.gd
## 背包界面系统 - 显示和管理玩家物品

## 背包格子场景
const INVENTORY_SLOT := preload("res://scenes/inventory_slot.tscn")

## 物品图标映射
const ITEM_ICONS := {
	"wood": "res://assets/img/items/wood.png",
	"stone": "res://assets/img/items/stone.png",
	"berry": "res://assets/img/items/berry.png",
	"herb": "res://assets/img/items/herb.png",
	"iron": "res://assets/img/items/iron.png",
}

## 物品名称映射
const ITEM_NAMES := {
	"wood": "木材",
	"stone": "石头",
	"berry": "浆果",
	"herb": "草药",
	"iron": "铁矿",
}

## UI 节点
@onready var grid_container: GridContainer = $Background/ScrollContainer/GridContainer
@onready var close_button: Button = $Background/CloseButton
@onready var title_label: Label = $Background/TitleLabel

## 背包配置
@export var columns: int = 5
@export var slot_size: Vector2 = Vector2(48, 48)

## 玩家引用
var player_stats: Node = null
var is_open: bool = false


func _ready() -> void:
	# 连接关闭按钮
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	# 隐藏背包
	visible = false
	
	# 初始化格子
	_setup_slots()
	
	# 等待玩家注册
	await get_tree().create_timer(0.5).timeout
	_connect_to_player()
	
	print("背包 UI 初始化完成")


func _setup_slots() -> void:
	if not grid_container:
		grid_container = $Background/ScrollContainer/GridContainer
	
	# 清除旧格子
	for child in grid_container.get_children():
		child.queue_free()
	
	# 创建格子
	var slot_count := 20  # 默认20格
	if player_stats:
		slot_count = player_stats.inventory_size
	
	for i in range(slot_count):
		var slot := _create_slot(i)
		grid_container.add_child(slot)


func _create_slot(index: int) -> Control:
	# 创建格子容器
	var panel := Panel.new()
	panel.custom_minimum_size = slot_size
	panel.name = "Slot%d" % index
	
	# 创建物品图标
	var texture_rect := TextureRect.new()
	texture_rect.name = "ItemIcon"
	texture_rect.custom_minimum_size = Vector2(32, 32)
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.anchors_preset = Control.PRESET_CENTER
	texture_rect.position = slot_size / 2
	panel.add_child(texture_rect)
	
	# 创建数量标签
	var count_label := Label.new()
	count_label.name = "CountLabel"
	count_label.position = Vector2(slot_size.x - 20, slot_size.y - 18)
	count_label.add_theme_font_size_override("font_size", 10)
	panel.add_child(count_label)
	
	return panel


func _connect_to_player() -> void:
	if GameManager and GameManager.player:
		player_stats = GameManager.player.get_node_or_null("Stats")
		if player_stats:
			# 连接背包变化信号（如果存在）
			if player_stats.has_signal("inventory_changed"):
				player_stats.inventory_changed.connect(_refresh_inventory)
			
			_refresh_inventory()


func _input(event: InputEvent) -> void:
	# 按 I 或 Tab 切换背包
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		if is_open:
			close()
		else:
			open()


func open() -> void:
	visible = true
	is_open = true
	_refresh_inventory()
	
	# 暂停游戏（可选）
	# get_tree().paused = true


func close() -> void:
	visible = false
	is_open = false
	
	# 恢复游戏
	# get_tree().paused = false


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func _refresh_inventory() -> void:
	if not player_stats:
		return
	
	var inventory: Array = player_stats.inventory
	
	# 更新每个格子
	for i in range(grid_container.get_child_count()):
		var slot: Control = grid_container.get_child(i)
		var icon: TextureRect = slot.get_node_or_null("ItemIcon")
		var count: Label = slot.get_node_or_null("CountLabel")
		
		if i < inventory.size():
			var item: Dictionary = inventory[i]
			var item_id: String = item.get("id", "")
			var amount: int = item.get("amount", 0)
			
			# 设置图标
			if icon:
				var texture_path: String = ITEM_ICONS.get(item_id, "")
				if ResourceLoader.exists(texture_path):
					icon.texture = load(texture_path)
				else:
					# 使用颜色占位符
					icon.texture = _create_placeholder_texture(item_id)
			
			# 设置数量
			if count:
				count.text = str(amount) if amount > 1 else ""
		else:
			# 清空格子
			if icon:
				icon.texture = null
			if count:
				count.text = ""


func _create_placeholder_texture(item_id: String) -> ImageTexture:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	
	# 根据物品类型设置颜色
	var color: Color
	match item_id:
		"wood": color = Color(0.55, 0.35, 0.15)
		"stone": color = Color(0.5, 0.5, 0.5)
		"berry": color = Color(0.8, 0.2, 0.3)
		"herb": color = Color(0.3, 0.7, 0.3)
		"iron": color = Color(0.4, 0.35, 0.35)
		_: color = Color(0.7, 0.7, 0.7)
	
	image.fill(color)
	return ImageTexture.create_from_image(image)


func _on_close_pressed() -> void:
	close()


## 使用物品
func use_item(index: int) -> void:
	if not player_stats:
		return
	
	var inventory: Array = player_stats.inventory
	if index >= inventory.size():
		return
	
	var item: Dictionary = inventory[index]
	var item_id: String = item.get("id", "")
	
	# 根据物品类型执行效果
	match item_id:
		"berry":
			player_stats.eat(20.0)  # 恢复20点饥饿度
			player_stats.remove_item(item_id, 1)
		"herb":
			player_stats.heal(15)  # 治疗15点生命值
			player_stats.remove_item(item_id, 1)
		_:
			print("无法使用: ", item_id)
	
	_refresh_inventory()


## 丢弃物品
func drop_item(index: int) -> void:
	if not player_stats:
		return
	
	var inventory: Array = player_stats.inventory
	if index >= inventory.size():
		return
	
	var item: Dictionary = inventory[index]
	var item_id: String = item.get("id", "")
	
	player_stats.remove_item(item_id, 1)
	_refresh_inventory()
	
	print("丢弃: ", item_id)