extends Node
## res://scripts/day_night_cycle.gd
## 昼夜循环系统 - 管理游戏时间、天空颜色和光照效果

signal time_changed(hour: int, minute: int)
signal phase_changed(phase: DayPhase)

## 一天的时间段
enum DayPhase {
	DAWN,		# 黎明 5:00-7:00
	DAY,		# 白天 7:00-17:00
	DUSK,		# 黄昏 17:00-19:00
	NIGHT		# 夜晚 19:00-5:00
}

## 时间配置
@export var day_duration_minutes: float = 10.0  # 现实多少分钟 = 游戏一天
@export var start_hour: int = 6  # 游戏开始时间

## 天空颜色配置
const SKY_COLORS := {
	DayPhase.DAWN: Color(1.0, 0.7, 0.5),		# 橙粉色
	DayPhase.DAY: Color(0.53, 0.81, 0.92),		# 天蓝色
	DayPhase.DUSK: Color(1.0, 0.5, 0.3),		# 橙红色
	DayPhase.NIGHT: Color(0.1, 0.1, 0.2)		# 深蓝黑色
}

## 环境光颜色配置
const AMBIENT_COLORS := {
	DayPhase.DAWN: Color(1.0, 0.85, 0.7),		# 温暖橙光
	DayPhase.DAY: Color(1.0, 1.0, 0.95),		# 明亮白光
	DayPhase.DUSK: Color(1.0, 0.6, 0.4),		# 橙红光
	DayPhase.NIGHT: Color(0.3, 0.3, 0.5)		# 月光蓝紫
}

## 当前游戏时间（小时，0-24）
var current_time: float = 0.0

## 当前时间阶段
var current_phase: DayPhase = DayPhase.DAY

## 游戏内经过的总天数
var total_days: int = 0

## 时间流逝速度倍率
var time_speed_multiplier: float = 1.0

## 环境光节点
var environment: WorldEnvironment = null

## 天空背景节点
var sky_rect: ColorRect = null


func _ready() -> void:
	current_time = float(start_hour)
	_setup_environment()
	_update_phase()
	print("昼夜系统初始化完成，开始时间: ", _get_time_string())


func _process(delta: float) -> void:
	if GameManager and GameManager.is_paused:
		return
	
	# 计算时间流逝
	# day_duration_minutes 现实分钟 = 24 游戏小时
	var real_seconds_per_game_hour: float = (day_duration_minutes * 60.0) / 24.0
	var game_hours_per_second: float = 1.0 / real_seconds_per_game_hour
	
	# 应用时间流逝
	current_time += delta * game_hours_per_second * time_speed_multiplier
	
	# 处理跨天
	if current_time >= 24.0:
		current_time -= 24.0
		total_days += 1
		print("新的一天！第 ", total_days + 1, " 天")
	
	# 更新阶段
	var old_phase := current_phase
	_update_phase()
	
	# 发送时间变化信号
	time_changed.emit(get_hour(), get_minute())
	
	if old_phase != current_phase:
		phase_changed.emit(current_phase)
	
	# 更新环境效果
	_update_environment()


func _setup_environment() -> void:
	# 创建天空背景（在主场景中应该有 CanvasLayer）
	# 这里只设置变量，实际节点在主场景创建
	pass


func _update_phase() -> void:
	var hour := get_hour()
	
	if hour >= 5 and hour < 7:
		current_phase = DayPhase.DAWN
	elif hour >= 7 and hour < 17:
		current_phase = DayPhase.DAY
	elif hour >= 17 and hour < 19:
		current_phase = DayPhase.DUSK
	else:
		current_phase = DayPhase.NIGHT


func _update_environment() -> void:
	# 获取当前和下一阶段
	var next_phase: DayPhase
	var blend: float = 0.0
	
	match current_phase:
		DayPhase.DAWN:
			next_phase = DayPhase.DAY
			blend = _get_phase_progress()
		DayPhase.DAY:
			next_phase = DayPhase.DUSK
			blend = 0.0  # 白天保持稳定
		DayPhase.DUSK:
			next_phase = DayPhase.NIGHT
			blend = _get_phase_progress()
		DayPhase.NIGHT:
			next_phase = DayPhase.DAWN
			blend = _get_phase_progress()
	
	# 计算插值后的颜色
	var current_sky: Color = SKY_COLORS[current_phase]
	var next_sky: Color = SKY_COLORS[next_phase]
	var sky_color: Color = current_sky.lerp(next_sky, blend)
	
	var current_ambient: Color = AMBIENT_COLORS[current_phase]
	var next_ambient: Color = AMBIENT_COLORS[next_phase]
	var ambient_color: Color = current_ambient.lerp(next_ambient, blend)
	
	# 更新天空背景
	if sky_rect:
		sky_rect.color = sky_color
	
	# 更新环境光
	if environment and environment.environment:
		environment.environment.ambient_light_color = ambient_color


## 获取当前阶段进度 (0.0 - 1.0)
func _get_phase_progress() -> float:
	var hour := get_hour()
	var minute := get_minute()
	var total_minutes := hour * 60 + minute
	
	match current_phase:
		DayPhase.DAWN:  # 5:00 - 7:00 (120分钟)
			return clamp((total_minutes - 300) / 120.0, 0.0, 1.0)
		DayPhase.DAY:  # 7:00 - 17:00 (600分钟)
			return 0.0  # 白天保持稳定
		DayPhase.DUSK:  # 17:00 - 19:00 (120分钟)
			return clamp((total_minutes - 1020) / 120.0, 0.0, 1.0)
		DayPhase.NIGHT:  # 19:00 - 5:00 (600分钟)
			if total_minutes >= 1140:  # 19:00之后
				return clamp((total_minutes - 1140) / 600.0, 0.0, 1.0)
			else:  # 0:00 - 5:00
				return clamp((total_minutes + 300) / 600.0, 0.0, 1.0)
	
	return 0.0


## 获取当前小时 (0-23)
func get_hour() -> int:
	return int(current_time) % 24


## 获取当前分钟 (0-59)
func get_minute() -> int:
	return int((current_time - floor(current_time)) * 60)


## 获取格式化时间字符串
func _get_time_string() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


## 获取当前天空颜色
func get_sky_color() -> Color:
	return SKY_COLORS[current_phase]


## 获取当前环境光颜色
func get_ambient_color() -> Color:
	return AMBIENT_COLORS[current_phase]


## 检查是否是夜晚
func is_night() -> bool:
	return current_phase == DayPhase.NIGHT


## 检查是否是白天
func is_day() -> bool:
	return current_phase == DayPhase.DAY


## 设置时间（用于调试或特定事件）
func set_time(hour: int, minute: int = 0) -> void:
	current_time = float(hour) + float(minute) / 60.0
	_update_phase()
	_update_environment()


## 设置时间速度
func set_time_speed(multiplier: float) -> void:
	time_speed_multiplier = clamp(multiplier, 0.1, 10.0)


## 跳过时间到指定小时
func skip_to_time(hour: int) -> void:
	set_time(hour, 0)
	print("时间跳转到: ", _get_time_string())


## 注册天空背景节点
func register_sky_rect(rect: ColorRect) -> void:
	sky_rect = rect


## 注册环境节点
func register_environment(env: WorldEnvironment) -> void:
	environment = env