extends Control

# 信号
signal countdown_ended  # 倒计时结束信号

# 导出变量
@export var circle_size: Vector2 = Vector2(20, 20)  # 圆圈大小
@export var circle_spacing: float = 5.0  # 圆圈间距
@export var solid_color: Color = Color(0.2, 0.8, 0.2)  # 实心圆圈颜色
@export var empty_color: Color = Color(0.8, 0.2, 0.2)  # 空心圆圈颜色
@export var animation_duration: float = 0.3  # 动画持续时间

# 节点引用
@onready var circles_container: HBoxContainer = $CirclesContainer
@onready var recovery_bar: ProgressBar = $RecoveryBar
@onready var countdown_bar: ProgressBar = $CountdownBar
@onready var dash_counter: Node = null  # DashCounter节点引用

# 私有变量
var circles: Array[Control] = []  # 圆圈控件数组
var countdown_timer: Timer = null  # 倒计时定时器
var current_countdown_time: float = 0.0  # 当前倒计时时间（秒）
var current_max_time: float = 0.0  # 当前轮次的最大时间（秒）
# 移除tweens数组，改为动态创建

func _ready() -> void:
	push_warning("DCUI ready")
	"""初始化UI"""
	# 确保布局正确，避免重叠
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# 创建矩形格子
	_create_circles()
	
	# 设置恢复进度条
	recovery_bar.max_value = 1.0
	recovery_bar.value = 1.0
	recovery_bar.visible = false
	recovery_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	# 设置倒计时进度条
	if countdown_bar:
		countdown_bar.max_value = 120.0  # 默认最大值为2分钟
		countdown_bar.value = 120.0
		countdown_bar.visible = true
		countdown_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# 禁用默认百分比文本
		countdown_bar.show_percentage = false
		
		# 创建并添加Label节点
		var countdown_label = Label.new()
		countdown_label.name = "CountdownLabel"
		countdown_label.text = "Inf"
		countdown_label.horizontal_alignment = 1  # CENTER
		countdown_label.vertical_alignment = 1  # CENTER
		countdown_label.add_theme_color_override("font_color", Color(1, 1, 1))  # 白色文本
		countdown_label.add_theme_font_size_override("font_size", 16)  # 字体大小
		countdown_bar.add_child(countdown_label)
		
		# 连接value_changed信号
		countdown_bar.connect("value_changed", Callable(self, "_on_countdown_value_changed"))
	
	# 创建倒计时定时器
	countdown_timer = Timer.new()
	countdown_timer.wait_time = 0.1  # 每0.1秒更新一次
	countdown_timer.autostart = false
	countdown_timer.connect("timeout", Callable(self, "_on_countdown_timer_timeout"))
	add_child(countdown_timer)
	
	# 查找DashCounter节点
	_find_dash_counter()
	
	# 连接信号
	_connect_signals()

func _create_circles() -> void:
	"""创建10个矩形格子图标"""
	# 确保CirclesContainer存在
	if not circles_container:
		circles_container = HBoxContainer.new()
		circles_container.name = "CirclesContainer"
		circles_container.alignment = BoxContainer.ALIGNMENT_CENTER
		circles_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		circles_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# 确保CirclesContainer在RecoveryBar之前
		if recovery_bar and recovery_bar.is_inside_tree():
			add_child(circles_container, false)
			circles_container.move_before(recovery_bar)
		else:
			add_child(circles_container)
	
	# 清空现有内容
	circles.clear()
	
	# 创建10个矩形格子
	for i in range(10):
		# 创建Control作为容器
		var rect_control = Control.new()
		rect_control.name = "RectControl"
		rect_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rect_control.size_flags_vertical = Control.SIZE_EXPAND_FILL
		
		# 创建边框（用于空心状态）
		var border = ColorRect.new()
		border.name = "Border"
		border.size = circle_size + Vector2(2, 2)
		border.color = empty_color
		border.z_index = -1
		border.visible = false
		
		# 创建矩形格子
		var rect = ColorRect.new()
		rect.name = "Circle"
		rect.size = circle_size
		rect.color = solid_color
		rect.z_index = 1
		
		# 添加到容器
		rect_control.add_child(border)
		rect_control.add_child(rect)
		circles_container.add_child(rect_control)
		
		# 存储到数组
		circles.append(rect_control)
		
	# 初始化显示
	if dash_counter:
		_on_dash_count_changed(dash_counter.current_dash_count, dash_counter.max_dash_count)

func _find_dash_counter() -> void:
	"""查找DashCounter节点"""
	# 尝试多种查找方式
	var possible_paths = [
		"../DashCounter",
		"/root/MainScene/DashCounter",
		"../GameAreaContainer/DashCounter",
		"../Player/DashCounter"
	]
	
	for path in possible_paths:
		var node = get_node_or_null(path)
		if node and node.has_method("can_dash"):
			dash_counter = node
			break
	
	# 如果仍然找不到，创建一个默认的DashCounter节点
	if not dash_counter:
		print("Warning: DashCounter not found! Creating default DashCounter.")
		dash_counter = load("res://scripts/DashCounter.gd").new()
		get_parent().add_child(dash_counter)

func _connect_signals() -> void:
	"""连接DashCounter信号"""
	if dash_counter:
		if dash_counter.has_signal("dash_count_changed"):
			dash_counter.connect("dash_count_changed", Callable(self, "_on_dash_count_changed"))
		if dash_counter.has_signal("dash_recovery_progress"):
			dash_counter.connect("dash_recovery_progress", Callable(self, "_on_dash_recovery_progress"))
		if dash_counter.has_signal("dash_recovered"):
			dash_counter.connect("dash_recovered", Callable(self, "_on_dash_recovered"))
		
		# 确保circles数组已填充后再初始化显示
		if circles.size() > 0:
			_on_dash_count_changed(dash_counter.current_dash_count, dash_counter.max_dash_count)

func _on_dash_count_changed(current_count: int, max_count: int) -> void:
	"""处理冲刺次数变化"""
	# 更新圆圈显示
	for i in range(min(max_count, circles.size())):
		var circle_control = circles[i]
		var circle = circle_control.get_node("Circle")
		var border = circle_control.get_node("Border")
		
		if i < current_count:
			# 实心状态
			circle.color = solid_color
			border.visible = false
			
			# 播放出现动画
			_animate_circle_appear(circle_control)
		else:
			# 空心状态
			circle.color = Color.TRANSPARENT
			border.visible = true
			
			# 播放消失动画
			_animate_circle_disappear(circle_control)

func _on_dash_recovery_progress(progress: float) -> void:
	"""处理恢复进度更新"""
	# 显示恢复进度条
	recovery_bar.visible = true
	
	# 平滑更新进度条
	var tween = create_tween()
	tween.tween_property(recovery_bar, "value", progress, 0.1)
	tween.play()

func _on_dash_recovered() -> void:
	"""处理冲刺恢复完成"""
	# 隐藏恢复进度条
	recovery_bar.visible = false
	
	# 播放恢复完成动画
	for i in range(circles.size()):
		var circle_control = circles[i]
		var circle = circle_control.get_node("Circle")
		if circle.color == solid_color:
			# 对最新恢复的圆圈播放特殊动画
			var tween = create_tween()
			tween.parallel().tween_property(circle, "scale", Vector2(1.5, 1.5), 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(circle, "modulate", Color(1.0, 1.0, 1.0), 0.2)
			tween.tween_property(circle, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tween.play()
			break

func _animate_circle_appear(circle_control: Control) -> void:
	"""播放圆圈出现动画"""
	var circle = circle_control.get_node("Circle")
	
	# 播放缩放动画
	var tween = create_tween()
	tween.parallel().tween_property(circle, "scale", Vector2(1.2, 1.2), animation_duration * 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(circle, "scale", Vector2.ONE, animation_duration * 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.play()

func _animate_circle_disappear(circle_control: Control) -> void:
	"""播放圆圈消失动画"""
	var circle = circle_control.get_node("Circle")
	
	# 播放缩放和颜色淡出动画
	var tween = create_tween()
	tween.parallel().tween_property(circle, "scale", Vector2(0.7, 0.7), animation_duration * 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(circle, "modulate:a", 0.5, animation_duration * 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.play()

func _on_countdown_timer_timeout() -> void:
	"""倒计时定时器回调"""
	if current_countdown_time > 0:
		current_countdown_time -= 0.1
		# 更新进度条
		countdown_bar.value = max(0, current_countdown_time)  # 确保进度不会小于0
	else:
		# 倒计时结束
		countdown_timer.stop()
		# 发出倒计时结束信号
		self.emit_signal("countdown_ended")
		push_warning("Game Over Signal")

func _calculate_countdown_time(generation: int) -> float:
	"""根据生成次数计算倒计时时间（秒）"""
	match generation:
		0:
			return 0.0
		1:
			return 0.0
		2:
			return 60.0  # 1分钟
		3:
			return 30.0  # 30秒
		4:
			return 25.0  # 25秒
		5:
			return 20.0  # 20秒
		_:
			# 后面每轮减少0.5秒，直到15秒
			var time = 20.0 - (generation - 5) * 0.5
			return max(time, 15.0)

func reset_countdown(generation: int) -> void:
	"""重置倒计时"""
	# 停止当前倒计时
	if countdown_timer and not countdown_timer.is_stopped():
		countdown_timer.stop()
	
	# 计算新的倒计时时间
	current_max_time = _calculate_countdown_time(generation)
	current_countdown_time = current_max_time
	
	push_warning("current_max_time:", current_max_time)
	
	# 如果是无限制，隐藏进度条
	# 显示进度条并设置初始值
	if countdown_bar:
		countdown_bar.visible = true
		countdown_bar.max_value = current_max_time
		countdown_bar.value = current_countdown_time
	# 启动倒计时
	if countdown_timer:
		countdown_timer.start()
		
	# 重置冲刺次数
	if dash_counter and dash_counter.has_method("reset"):
		dash_counter.reset()

func _on_countdown_value_changed(value: float) -> void:
	"""处理倒计时值变化"""
	if countdown_bar:
		var countdown_label = countdown_bar.get_node_or_null("CountdownLabel")
		if countdown_label:
			countdown_label.text = str(int(value)) + "s"

func _exit_tree() -> void:
	"""清理资源"""
	# 断开信号连接
	if dash_counter:
		dash_counter.disconnect("dash_count_changed", Callable(self, "_on_dash_count_changed"))
		dash_counter.disconnect("dash_recovery_progress", Callable(self, "_on_dash_recovery_progress"))
		dash_counter.disconnect("dash_recovered", Callable(self, "_on_dash_recovered"))
	
	# 断开倒计时进度条信号连接
	if countdown_bar:
		countdown_bar.disconnect("value_changed", Callable(self, "_on_countdown_value_changed"))
	
	# 停止并清理倒计时定时器
	if countdown_timer:
		countdown_timer.stop()
		countdown_timer.queue_free()
	
	# 移除tweens清理，因为现在使用动态创建的tween
