extends Node2D

# 导出变量，可在编辑器中调整
@export var target_count: int = 5  # 要生成的目标数量
@export var target_radius: float = 50.0  # 目标物体半径
@export var spawn_area_margin: float = 100.0  # 生成区域边距
@export var target_scene: PackedScene  # 目标物体场景（如果有的话）

# 私有变量
var targets: Array[Node2D] = []  # 存储生成的目标物体
var check_timer: Timer  # 用于检查目标状态的定时器
var generation_count: int = 0  # 生成次数计数器

func _ready() -> void:
	"""初始化节点"""
	# 生成测试目标
	_generate_test_targets()
	
	# 创建并设置定时器，用于检查目标状态
	check_timer = Timer.new()
	check_timer.wait_time = 0.5  # 每0.5秒检查一次
	check_timer.autostart = true
	check_timer.connect("timeout", Callable(self, "_on_check_timer_timeout"))
	add_child(check_timer)

func _generate_test_targets() -> void:
	"""生成测试目标"""
	# 增加生成次数计数器
	generation_count += 1
	
	# 显示生成次数
	_display_generation_count()
	
	# 重置倒计时
	_reset_countdown()
	
	# Get parent GameAreaContainer size for spawn range
	var parent_control = get_parent()
	var viewport_size = Vector2(640, 600)  # Default fallback
	if parent_control is Control:
		viewport_size = parent_control.size
	
	var min_x = spawn_area_margin + target_radius
	var max_x = viewport_size.x - spawn_area_margin - target_radius
	var min_y = spawn_area_margin + target_radius
	var max_y = viewport_size.y - spawn_area_margin - target_radius
	
	for i in range(target_count):
		# 随机生成位置
		var random_pos = Vector2(
			randi_range(min_x, max_x),
			randi_range(min_y, max_y)
		)
		
		# 创建目标物体
		var target = _create_target_object()
		target.position = random_pos
		add_child(target)
		targets.append(target)

func _create_target_object() -> Node2D:
	"""创建目标物体"""
	# 如果有预设的目标场景，使用它
	if target_scene:
		return target_scene.instantiate()
	
	# 否则动态创建目标物体
	var target = Area2D.new()
	
	# 加载并设置脚本
	var target_script = load("res://scripts/TargetObject.gd")
	if target_script:
		target.script = target_script
	
	# 设置随机的速度范围条件（根据要求：速度大小超过正常行走最大值，小于冲刺速度最大值）
	# 从PlayerController.gd中获取参考值：move_speed=500.0, max_speed=2000.0
	var speed_min = 600.0  # 超过正常行走最大值500
	var speed_max = 1000.0  # 小于冲刺速度最大值2000
	
	# 方向范围固定为90度到360度（PI/2到2*PI）
	var angle_min = PI / 2
	var angle_max = 2 * PI
	
	# 设置目标物体的属性
	target.set("radius", target_radius)
	target.set("speed_min", speed_min)
	target.set("speed_max", speed_max)
	target.set("angle_min", angle_min)
	target.set("angle_max", angle_max)
	
	return target

func reset_all_targets() -> void:
	"""重置所有目标物体"""
	for target in targets:
		if is_instance_valid(target):
			target.reset_target()

func deactivate_all_targets() -> void:
	"""停用所有目标物体"""
	for target in targets:
		if is_instance_valid(target):
			target.deactivate_target()

func activate_all_targets() -> void:
	"""激活所有目标物体"""
	for target in targets:
		if is_instance_valid(target):
			target.activate_target()

func get_active_targets_count() -> int:
	"""获取当前活动的目标物体数量"""
	var count = 0
	for target in targets:
		if is_instance_valid(target) and target.is_active:
			count += 1
	return count

func _display_generation_count() -> void:
	"""显示生成次数"""
	# 创建一个CanvasLayer用于显示文本
	var canvas_layer = CanvasLayer.new()
	canvas_layer.name = "GenerationCounter"
	add_child(canvas_layer)
	
	# 创建Label节点
	var label = Label.new()
	label.name = "GenerationLabel"
	label.text = "Round " + str(generation_count - 1)  # 从0开始计数
	
	# 设置字体大小和颜色
	label.add_theme_font_size_override("font_size", 48)  # 大号字体
	label.add_theme_color_override("font_color", Color(1, 1, 1))  # 白色文本，确保清晰可见
	
	# 设置Label为全屏大小，便于居中
	label.size = Vector2(800, 200)  # 设置合适的大小
	label.position = Vector2((get_viewport().size.x - label.size.x) / 2, (get_viewport().size.y - label.size.y) / 2)  # 居中显示
	
	# 添加到CanvasLayer
	canvas_layer.add_child(label)
	
	# 创建定时器，2秒后移除显示
	var timer = Timer.new()
	timer.wait_time = 2.0
	timer.one_shot = true
	timer.connect("timeout", Callable(self, "_remove_generation_display").bind(canvas_layer))
	canvas_layer.add_child(timer)
	timer.start()

func _remove_generation_display(canvas_layer: CanvasLayer) -> void:
	"""移除生成次数显示"""
	if is_instance_valid(canvas_layer):
		canvas_layer.queue_free()

func _reset_countdown() -> void:
	"""重置倒计时"""
	# 查找DashCounterUI节点
	var possible_paths = [
		"../DashCounterUI",
		"/root/MainScene/DashCounterUI",
		"../GameAreaContainer/DashCounterUI",
		"/root/MainScene/InfoAreaContainer/DashCounterUI"
	]
	push_warning("TargetManager: reset countdown")
	var found : bool = false
	for path in possible_paths:
		var dash_counter_ui = get_node_or_null(path)
		push_warning("Find count down at:", path)
		if dash_counter_ui and dash_counter_ui.has_method("reset_countdown"):
			# 调用reset_countdown方法，传入当前生成次数
			dash_counter_ui.reset_countdown(generation_count)
			found = true
			break
	if not found:
		print("TargetManager: DashCounterUI Not Found")

func _on_check_timer_timeout() -> void:
	"""定时器超时回调，检查目标状态"""
	# 清理无效的目标引用
	var valid_targets: Array[Node2D] = []
	for target in targets:
		if is_instance_valid(target):
			valid_targets.append(target)
	targets = valid_targets
	
	# 检查是否所有目标都已消失
	if targets.size() == 0:
		# 所有目标都已消失，重新生成一批目标
		_generate_test_targets()
		
func get_generation() -> int:
	return generation_count - 1
	
