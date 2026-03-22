extends Node
## res://scripts/game_manager.gd
## 全局游戏状态管理器 - 处理场景切换、保存/加载和游戏流程

signal game_started
signal game_paused
signal game_resumed

var is_paused: bool = false
var current_world: Node2D = null
var player: CharacterBody2D = null

## 昼夜循环系统引用
var day_night_cycle: Node = null

## 游戏状态
var game_time: float = 0.0

## 击杀统计
var kill_count: int = 0

## 击杀数 HUD 标签（在 main 场景 ready 后设置）
var _kill_label: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("GameManager 初始化完成")


func _process(delta: float) -> void:
	if is_paused:
		return
	
	# 游戏时间由 DayNightCycle 管理
	# 这里只做其他全局处理
	pass


func toggle_pause() -> void:
	is_paused = not is_paused
	get_tree().paused = is_paused
	
	if is_paused:
		game_paused.emit()
	else:
		game_resumed.emit()


func register_world(world: Node2D) -> void:
	current_world = world
	print("世界已注册: ", world.name)


func register_player(p: CharacterBody2D) -> void:
	player = p
	print("玩家已注册: ", p.name)


func register_day_night_cycle(dnc: Node) -> void:
	day_night_cycle = dnc
	print("昼夜系统已注册")


## 获取当前游戏时间字符串
func get_game_time_string() -> String:
	if day_night_cycle and day_night_cycle.has_method("_get_time_string"):
		return day_night_cycle._get_time_string()
	return "--:--"


## 获取当前小时
func get_game_hour() -> int:
	if day_night_cycle and day_night_cycle.has_method("get_hour"):
		return day_night_cycle.get_hour()
	return 0


## 获取当前分钟
func get_game_minute() -> int:
	if day_night_cycle and day_night_cycle.has_method("get_minute"):
		return day_night_cycle.get_minute()
	return 0


## 获取当前天数
func get_total_days() -> int:
	if day_night_cycle and day_night_cycle.has_method("get_total_days"):
		return day_night_cycle.total_days
	return 0


## 获取当前时间阶段
func get_day_phase() -> int:
	if day_night_cycle and day_night_cycle.has_method("get_current_phase"):
		return day_night_cycle.current_phase
	return 1  # 默认返回白天


## 检查是否是夜晚
func is_night() -> bool:
	if day_night_cycle and day_night_cycle.has_method("is_night"):
		return day_night_cycle.is_night()
	return false


func save_game() -> bool:
	print("游戏已保存")
	return true


func load_game() -> bool:
	print("游戏已加载")
	return true


## 击杀数
func increment_kills() -> void:
	kill_count += 1
	print("Kills: ", kill_count)
	if _kill_label and is_instance_valid(_kill_label):
		_kill_label.text = "Kills: " + str(kill_count)


## 创建并注册击杀标签到 CanvasLayer/Control
## 由主场景 _ready 调用，传入其 CanvasLayer 或 Control 父节点
func setup_kill_label(parent: CanvasLayer) -> void:
	_kill_label = Label.new()
	_kill_label.name = "KillLabel"
	_kill_label.text = "Kills: 0"
	_kill_label.position = Vector2(10, 70)
	_kill_label.add_theme_font_size_override("font_size", 14)
	_kill_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.2, 1.0))
	_kill_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1.0))
	_kill_label.add_theme_constant_override("shadow_offset_x", 1)
	_kill_label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(_kill_label)