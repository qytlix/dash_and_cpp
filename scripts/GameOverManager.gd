extends Node

# 信号
signal game_over  # 游戏结束信号

# 导出变量
@export var game_over_font_size: int = 48  # Game Over文本字体大小
@export var restart_font_size: int = 24  # 重启提示文本字体大小
@export var game_over_color: Color = Color(1, 0, 0)  # Game Over文本颜色
@export var restart_color: Color = Color(1, 1, 1)  # 重启提示文本颜色

# 节点引用
var dash_counter_ui: Node = null  # DashCounterUI节点引用
var game_over_ui: Control = null  # 游戏结束UI容器
var game_over_label: Label = null  # Game Over文本
var restart_label: Label = null  # 重启提示文本
var generation_number: String = "?" # 多少轮死掉的

# 状态变量
var game_over_state: bool = false  # 游戏是否结束

func _ready() -> void:
	"""初始化游戏结束管理器"""
	# 查找DashCounterUI节点
	_find_dash_counter_ui()
	
	# 创建游戏结束UI
	_create_game_over_ui()
	
	# 连接信号
	_connect_signals()

func _find_dash_counter_ui() -> void:
	"""查找DashCounterUI节点"""
	# 尝试多种查找方式
	var possible_paths = [
		"/root/MainScene/InfoAreaContainer/DashCounterUI"
	]
	
	for path in possible_paths:
		var node = get_node_or_null(path)
		if node and node.has_method("reset_countdown"):
			dash_counter_ui = node
			break
	
	if not dash_counter_ui:
		push_warning("Warning: DashCounterUI not found!")

func _find_generation_number() -> void:
	var node = get_node_or_null("/root/MainScene/GameAreaContainer/TargetManager")
	if node and node.has_method("get_generation"):
		generation_number = str(node.get_generation())
	else:
		generation_number = "?"

func _create_game_over_ui() -> void:
	"""创建游戏结束UI"""
	# 创建UI容器
	game_over_ui = Control.new()
	game_over_ui.name = "GameOverUI"
	game_over_ui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_over_ui.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game_over_ui.visible = false
	add_child(game_over_ui)
	
	# 创建垂直布局
	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game_over_ui.add_child(vbox)
	
	# 创建Game Over文本
	game_over_label = Label.new()
	game_over_label.name = "GameOverLabel"
	game_over_label.text = "Game Over"
	game_over_label.horizontal_alignment = 1  # CENTER
	game_over_label.vertical_alignment = 1  # CENTER
	game_over_label.add_theme_color_override("font_color", game_over_color)
	game_over_label.add_theme_font_size_override("font_size", game_over_font_size)
	vbox.add_child(game_over_label)
	
	# 创建重启提示文本
	#restart_label = Label.new()
	#restart_label.name = "RestartLabel"
	#restart_label.text = "press R to restart"
	#restart_label.horizontal_alignment = 1  # CENTER
	#restart_label.vertical_alignment = 1  # CENTER
	#restart_label.add_theme_color_override("font_color", restart_color)
	#restart_label.add_theme_font_size_override("font_size", restart_font_size)
	#vbox.add_child(restart_label)

func _connect_signals() -> void:
	"""连接信号"""
	# 连接DashCounterUI的倒计时结束信号
	if dash_counter_ui:
		if dash_counter_ui.has_signal("countdown_ended"):
			dash_counter_ui.connect("countdown_ended", Callable(self, "_on_countdown_ended"))

#func _process(delta: float) -> void:
	#"""处理每帧更新"""
	## 处理游戏结束状态下的R键输入
	#if game_over_state:
		#if Input.is_action_pressed("restart_game"):
			#_restart_game()

func _on_countdown_ended() -> void:
	"""处理倒计时结束信号"""
	_on_game_over()

func _on_game_over() -> void:
	"""处理游戏结束"""
	game_over_state = true
	
	_find_generation_number()
	game_over_label.text = "Game Over At Round " + generation_number
	
	# 显示游戏结束UI
	if game_over_ui:
		game_over_ui.visible = true
	
	# 锁定游戏内所有用户操作
	# 1. 发出游戏结束信号，通知其他系统
	self.emit_signal("game_over")
	
	get_tree().paused = true

func is_game_over() -> bool:
	"""检查游戏是否结束"""
	return game_over_state

func set_game_over(value: bool) -> void:
	"""设置游戏结束状态"""
	game_over_state = value
	if game_over_ui:
		game_over_ui.visible = value
