extends CanvasLayer
## res://scripts/ui_controller.gd
## UI 控制器 - 管理 HUD 显示和时间界面

## 时间显示节点
@onready var time_label: Label = $Control/TimeLabel
@onready var day_label: Label = $Control/DayLabel
@onready var phase_label: Label = $Control/PhaseLabel

## 状态栏节点
@onready var health_container: HBoxContainer = $Control/HealthContainer
@onready var stamina_bar: ProgressBar = $Control/StaminaBar
@onready var dash_label: Label = $Control/DashCooldownLabel

## 生存属性节点
@onready var hunger_bar: ProgressBar = $Control/HungerBar
@onready var fatigue_bar: ProgressBar = $Control/FatigueBar

## 玩家引用
var player: CharacterBody2D = null
var player_stats: Node = null

## 心形图标路径
const HEART_FULL: String = "res://assets/img/ui/heart.png"
const HEART_EMPTY: String = "res://assets/img/ui/heart_empty.png"

## 阶段名称映射
const PHASE_NAMES := {
	0: "黎明",
	1: "白天",
	2: "黄昏",
	3: "夜晚"
}


func _ready() -> void:
	# 等待 GameManager 初始化
	await get_tree().process_frame
	_setup_ui()
	_connect_signals()


func _setup_ui() -> void:
	# 创建时间显示标签（如果不存在）
	if not time_label:
		time_label = _create_label("TimeLabel", Vector2(20, 100))
	
	if not day_label:
		day_label = _create_label("DayLabel", Vector2(20, 120))
	
	if not phase_label:
		phase_label = _create_label("PhaseLabel", Vector2(20, 140))


func _create_label(name: String, position: Vector2) -> Label:
	var label := Label.new()
	label.name = name
	label.position = position
	label.add_theme_font_size_override("font_size", 14)
	$Control.add_child(label)
	return label


func _connect_signals() -> void:
	# 连接昼夜系统信号
	if GameManager and GameManager.day_night_cycle:
		GameManager.day_night_cycle.time_changed.connect(_on_time_changed)
		GameManager.day_night_cycle.phase_changed.connect(_on_phase_changed)
	
	# 等待玩家注册后连接
	_connect_player_signals()


func _connect_player_signals() -> void:
	# 延迟连接玩家信号
	await get_tree().create_timer(0.5).timeout
	
	if GameManager and GameManager.player:
		player = GameManager.player
		player_stats = player.get_node_or_null("Stats")
		
		if player_stats:
			player_stats.health_changed.connect(_on_health_changed)
			player_stats.stamina_changed.connect(_on_stamina_changed)
			player_stats.hunger_changed.connect(_on_hunger_changed)
			player_stats.fatigue_changed.connect(_on_fatigue_changed)
			
			# 初始化显示
			_update_health_display(player_stats.current_health, player_stats.max_health)
			_update_stamina_display(player_stats.current_stamina, player_stats.max_stamina)
			_update_hunger_display(player_stats.current_hunger, player_stats.max_hunger)
			_update_fatigue_display(player_stats.current_fatigue, player_stats.max_fatigue)


func _process(_delta: float) -> void:
	_update_time_display()
	_update_dash_cooldown()


func _update_time_display() -> void:
	if GameManager:
		# 更新时间
		if time_label:
			time_label.text = "时间: " + GameManager.get_game_time_string()
		
		# 更新天数
		if day_label:
			day_label.text = "第 " + str(GameManager.get_total_days() + 1) + " 天"
		
		# 更新阶段
		if phase_label:
			var phase := GameManager.get_day_phase()
			phase_label.text = PHASE_NAMES.get(phase, "未知")


func _update_dash_cooldown() -> void:
	if dash_label and player and player.has_method("get_dash_cooldown"):
		var cooldown: float = player.get_dash_cooldown()
		if cooldown > 0:
			dash_label.text = "冲刺: %.1fs" % cooldown
		else:
			dash_label.text = "冲刺: 就绪"


func _on_time_changed(_hour: int, _minute: int) -> void:
	_update_time_display()


func _on_phase_changed(phase: int) -> void:
	if phase_label:
		phase_label.text = PHASE_NAMES.get(phase, "未知")
	
	# 阶段变化时的视觉反馈
	match phase:
		0:  # 黎明
			_show_notification("黎明到来")
		2:  # 黄昏
			_show_notification("黄昏降临")
		3:  # 夜晚
			_show_notification("夜晚降临，小心！")


func _on_health_changed(current: int, maximum: int) -> void:
	_update_health_display(current, maximum)


func _on_stamina_changed(current: float, maximum: float) -> void:
	_update_stamina_display(current, maximum)


func _on_hunger_changed(current: float, maximum: float) -> void:
	_update_hunger_display(current, maximum)


func _on_fatigue_changed(current: float, maximum: float) -> void:
	_update_fatigue_display(current, maximum)


func _update_health_display(current: int, maximum: int) -> void:
	if not health_container:
		return
	
	# 根据最大生命值计算心形数量（每颗心代表20点生命）
	var hearts_count: int = ceili(float(maximum) / 20.0)
	var full_hearts: int = current / 20
	var partial_heart: int = current % 20
	
	# 确保有足够的心形图标
	while health_container.get_child_count() < hearts_count:
		var heart := TextureRect.new()
		heart.custom_minimum_size = Vector2(16, 16)
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		health_container.add_child(heart)
	
	# 更新心形图标状态
	for i in range(hearts_count):
		var heart: TextureRect = health_container.get_child(i)
		if i < full_hearts:
			heart.texture = load(HEART_FULL)
		elif i == full_hearts and partial_heart > 0:
			heart.texture = load(HEART_FULL)  # TODO: 添加半心图标
		else:
			heart.texture = load(HEART_EMPTY)


func _update_stamina_display(current: float, maximum: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = maximum
		stamina_bar.value = current


func _update_hunger_display(current: float, maximum: float) -> void:
	if hunger_bar:
		hunger_bar.max_value = maximum
		hunger_bar.value = current


func _update_fatigue_display(current: float, maximum: float) -> void:
	if fatigue_bar:
		fatigue_bar.max_value = maximum
		fatigue_bar.value = current


func _show_notification(text: String) -> void:
	print("[通知] ", text)
	# TODO: 创建更美观的通知 UI