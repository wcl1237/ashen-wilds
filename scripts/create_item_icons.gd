@tool
extends EditorScript
## 创建物品占位符图标

func _run() -> void:
	_create_item_icon("wood", Color(0.55, 0.35, 0.15), Vector2(8, 12))  # 木材 - 棕色方块
	_create_item_icon("stone", Color(0.5, 0.5, 0.5), Vector2(10, 10))  # 石头 - 灰色方块
	_create_item_icon("berry", Color(0.8, 0.2, 0.3), Vector2(6, 6))  # 浆果 - 红色小圆
	_create_item_icon("herb", Color(0.3, 0.7, 0.3), Vector2(8, 10))  # 草药 - 绿色叶子
	_create_item_icon("iron", Color(0.4, 0.35, 0.35), Vector2(10, 8))  # 铁矿 - 深灰方块
	print("物品图标创建完成")


func _create_item_icon(name: String, color: Color, size: Vector2) -> void:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))  # 透明背景
	
	# 绘制物品
	var start_x := int((32 - size.x) / 2)
	var start_y := int((32 - size.y) / 2)
	
	for x in range(start_x, start_x + int(size.x)):
		for y in range(start_y, start_y + int(size.y)):
			image.set_pixel(x, y, color)
	
	# 保存
	var path := "res://assets/img/items/" + name + ".png"
	image.save_png(path)
	print("创建: ", path)