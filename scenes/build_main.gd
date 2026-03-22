extends Node2D
## res://scenes/build_main.gd
## 主场景构建脚本 - 初始化所有系统连接

@onready var day_night_cycle: Node = $DayNightCycle
@onready var sky_background: ColorRect = $SkyBackground
@onready var world_environment: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	print("主场景初始化...")
	
	# 创建环境
	_setup_environment()
	
	# 注册到 GameManager
	await get_tree().process_frame
	_register_systems()
	
	print("主场景初始化完成")


func _setup_environment() -> void:
	# 创建 WorldEnvironment 的环境资源
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 0.95)
	env.ambient_light_energy = 0.6
	
	if world_environment:
		world_environment.environment = env
	
	# 注册天空背景到昼夜系统
	if day_night_cycle and sky_background:
		day_night_cycle.register_sky_rect(sky_background)
	
	# 注册环境到昼夜系统
	if day_night_cycle and world_environment:
		day_night_cycle.register_environment(world_environment)


func _register_systems() -> void:
	# 注册昼夜系统到 GameManager
	if GameManager and day_night_cycle:
		GameManager.register_day_night_cycle(day_night_cycle)
	
	# 设置击杀数 HUD 标签
	var ui_node = get_node_or_null("UI")
	if GameManager and ui_node:
		GameManager.setup_kill_label(ui_node)