extends Node2D

# 导出变量，可在编辑器中调整
@export var move_speed: float = 500.0  # 移动速度（像素/秒）
@export var acceleration: float = 10.0  # 加速度
@export var deceleration: float = 15.0  # 减速度
@export var max_speed: float = 2000.0  # 最大速度
@export var size: Vector2 = Vector2(12, 12)  # 方块尺寸
@export var boundary_margin: float = 10.0  # 边界 margin
@export var horizontal_priority: bool = true  # 水平方向优先
@export var color: Color = Color(0.2, 0.5, 1.0)  # 方块颜色
@export var move_color: Color = Color(0.3, 0.6, 1.2)  # 移动时颜色
@export var boundary_color: Color = Color(1.0, 0.3, 0.3)  # 边界颜色
@export var scale_effect: float = 1.1  # 移动缩放效果

@export var rotation_speed: float = 5.0  # 箭头旋转速度
@export var dash_force: float = 1800.0  # 冲刺力度
@export var arrow_length: float = 100.0  # 固定箭头长度

@export var boundary_rect: Rect2 = Rect2(0, 0, 640, 600)  # 自定义移动区域

@export var use_custom_boundary: bool = true  # 是否使用自定义边界

# 私有变量
var velocity: Vector2 = Vector2.ZERO  # 当前速度
var target_velocity: Vector2 = Vector2.ZERO  # 目标速度
var base_color: Color = color  # 基础颜色
var is_touching_boundary: bool = false  # 是否触及边界
var boundary_timer: float = 0.0  # 边界闪烁计时器

# 冲刺计数系统引用
var dash_counter: Node  # DashCounter节点引用

# 节点引用
var color_rect: ColorRect
var collision_shape: CollisionShape2D

# 冲刺和箭头相关变量
var current_arrow_angle: float = 0.0  # 当前箭头旋转角度
var target_arrow_angle: float = 0.0  # 目标旋转角度
var dash_input_vector: Vector2 = Vector2.ZERO  # 冲刺方向输入向量
var arrow_line: Line2D  # 箭头线节点引用

func _ready() -> void:
	"""初始化节点"""
	# 创建ColorRect
	color_rect = ColorRect.new()
	color_rect.size = size
	color_rect.color = color
	add_child(color_rect)
	
	# 创建Area2D用于碰撞检测
	var area_2d = Area2D.new()
	area_2d.collision_layer = 1
	area_2d.collision_mask = 1
	
	# 创建CollisionShape2D
	var collision_shape_2d = CollisionShape2D.new()
	var rectangle_shape = RectangleShape2D.new()
	rectangle_shape.size = size
	collision_shape_2d.shape = rectangle_shape
	area_2d.add_child(collision_shape_2d)
	
	# 添加Area2D到玩家节点
	add_child(area_2d)
	collision_shape = collision_shape_2d
	
	# 创建视觉指示箭头（Line2D）
	arrow_line = Line2D.new()
	arrow_line.width = 3.0
	arrow_line.default_color = Color(1.0, 1.0, 1.0)
	
	# 设置箭头位置：将其position设置为玩家中心，使其旋转原点位于玩家中心
	arrow_line.position = self.size / 2
	
	# 设置箭头点：相对于玩家中心定位，缩小箭头长度
	var start_point = Vector2.ZERO  # 起点在玩家中心
	var end_point = Vector2(arrow_length * 0.5, 0)  # 终点向右，长度减半
	arrow_line.add_point(start_point)
	arrow_line.add_point(end_point)
	
	# 添加箭头头部，缩小箭头头部大小
	var arrow_head_length = 8.0  # 缩小箭头头部长度
	var arrow_head_angle = PI / 6  # 30度
	arrow_line.add_point(end_point)
	arrow_line.add_point(end_point - Vector2(cos(arrow_head_angle), sin(arrow_head_angle)) * arrow_head_length)
	arrow_line.add_point(end_point)
	arrow_line.add_point(end_point - Vector2(cos(-arrow_head_angle), sin(-arrow_head_angle)) * arrow_head_length)
	
	add_child(arrow_line)
	
	# 初始化基础颜色
	base_color = color
	
	# Get parent GameAreaContainer size and set boundary
	var parent_control = get_parent()
	if parent_control is Control:
		boundary_rect = Rect2(0, 0, parent_control.size.x, parent_control.size.y)
	
	# 获取DashCounter节点引用
	dash_counter = get_node_or_null("../DashCounter")
	if not dash_counter:
		# 如果没有找到，尝试从场景根节点查找
		dash_counter = get_node_or_null("/root/MainScene/DashCounter")
	
	# 如果仍然没有找到，创建一个DashCounter实例
	if not dash_counter:
		dash_counter = load("res://scripts/DashCounter.gd").new()
		add_child(dash_counter)

func _process(delta: float) -> void:
	"""每帧更新"""
	handle_input()
	update_movement(delta)
	update_arrow_rotation(delta)
	update_visual_feedback(delta)
	
	# 如果窗口大小改变，更新边界
	if not use_custom_boundary and Input.is_action_just_pressed("ui_accept"):
		update_window_boundary()

func handle_input() -> void:
	"""处理键盘输入"""
	
	var input_direction = Vector2.ZERO
	
	# 检测方向键输入 - 使用向量加法原则
	if Input.is_action_pressed("move_left"):
		input_direction.x -= 1
	if Input.is_action_pressed("move_right"):
		input_direction.x += 1
	if Input.is_action_pressed("move_up"):
		input_direction.y -= 1
	if Input.is_action_pressed("move_down"):
		input_direction.y += 1
	
	# 处理向量：如果长度大于0则归一化，确保所有方向速度一致
	if input_direction.length() > 0:
		input_direction = input_direction.normalized()
	
	# 设置目标速度
	target_velocity = input_direction * move_speed
	
	# 处理JKIL键位输入用于箭头旋转
	dash_input_vector = Vector2.ZERO
	
	# 检测JKIL键位输入
	if Input.is_action_pressed("ui_left"):
		dash_input_vector.x -= 1
	if Input.is_action_pressed("ui_right"):
		dash_input_vector.x += 1
	if Input.is_action_pressed("ui_up"):
		dash_input_vector.y -= 1
	if Input.is_action_pressed("ui_down"):
		dash_input_vector.y += 1
	
	# 处理向量冲突：如果长度大于0则归一化
	if dash_input_vector.length() > 0:
		dash_input_vector = dash_input_vector.normalized()
		# 计算目标角度（弧度）
		target_arrow_angle = dash_input_vector.angle()
	else:
		# 当没有方向键输入时，将目标角度设置为当前角度，停止旋转
		target_arrow_angle = current_arrow_angle
	
	# 检测空格键输入用于冲刺
	if Input.is_action_just_pressed("ui_accept"):
		# 检查是否有可用的冲刺次数
		if dash_counter and dash_counter.can_dash():
			# 消耗一次冲刺次数
			dash_counter.use_dash()
			# 根据当前箭头角度计算冲刺方向
			var dash_direction = Vector2(cos(current_arrow_angle), sin(current_arrow_angle))
			# 施加冲刺力：直接添加到当前速度，而不是目标速度
			velocity += dash_direction * dash_force

func update_arrow_rotation(delta: float) -> void:
	"""更新箭头旋转，实现平滑过渡"""
	# 使用lerp_angle实现平滑的角度过渡
	current_arrow_angle = lerp_angle(current_arrow_angle, target_arrow_angle, rotation_speed * delta)
	
	# 将旋转应用到箭头节点
	arrow_line.rotation = current_arrow_angle

func update_movement(delta: float) -> void:
	"""更新移动逻辑"""
	# 加速度处理
	if target_velocity.length() > 0:
		# 加速到目标速度
		velocity = velocity.lerp(target_velocity, acceleration * delta)
	else:
		# 地面摩擦效果：使用合适的减速度，让玩家有摩擦感但不会影响冲刺效果
		var ground_friction = 5.0  # 调整摩擦系数，让冲刺效果更明显
		velocity = velocity.lerp(Vector2.ZERO, ground_friction * delta)
	
	# 限制最大速度
	velocity = velocity.limit_length(max_speed)
	
	# 应用移动
	var new_position = position + velocity * delta
	
	# 边界检测
	new_position = clamp_to_boundary(new_position)
	
	# 更新位置
	position = new_position
	


func clamp_to_boundary(pos: Vector2) -> Vector2:
	"""将位置限制在边界内"""
	var bounds = boundary_rect if use_custom_boundary else get_current_viewport_rect()
	
	# 计算边界 - 让正方形恰好到达屏幕边缘
	var min_x = bounds.position.x
	var max_x = bounds.position.x + bounds.size.x - size.x
	var min_y = bounds.position.y
	var max_y = bounds.position.y + bounds.size.y - size.y
	
	# 渐变减速效果
	var clamped_pos = pos
	var touching = false
	
	# X轴边界检测
	if pos.x < min_x:
		clamped_pos.x = min_x
		touching = true
		velocity.x = lerp(velocity.x, 0.0, 0.5)  # 边界减速
	elif pos.x > max_x:
		clamped_pos.x = max_x
		touching = true
		velocity.x = lerp(velocity.x, 0.0, 0.5)  # 边界减速
	
	# Y轴边界检测
	if pos.y < min_y:
		clamped_pos.y = min_y
		touching = true
		velocity.y = lerp(velocity.y, 0.0, 0.5)  # 边界减速
	elif pos.y > max_y:
		clamped_pos.y = max_y
		touching = true
		velocity.y = lerp(velocity.y, 0.0, 0.5)  # 边界减速
	
	# 更新边界状态
	is_touching_boundary = touching
	if touching:
		boundary_timer = 0.2  # 设置边界闪烁时间
	
	return clamped_pos

func update_visual_feedback(delta: float) -> void:
	"""更新视觉反馈"""
	# 移动方向的视觉指示（颜色变化）
	if velocity.length() > 0.1:
		color_rect.color = move_color
		# 移动缩放效果
		var scale_factor = 1.0 + (velocity.length() / max_speed) * (scale_effect - 1.0)
		color_rect.scale = Vector2(scale_factor, scale_factor)
	else:
		color_rect.color = base_color
		color_rect.scale = Vector2.ONE
	
	# 边界触及的视觉提示（颜色闪烁）
	if is_touching_boundary and boundary_timer > 0:
		boundary_timer -= delta
		var blink = sin(boundary_timer * 20) * 0.3 + 0.7
		color_rect.color = boundary_color.lerp(move_color if velocity.length() > 0.1 else base_color, blink)
	elif boundary_timer <= 0:
		is_touching_boundary = false

func update_window_boundary() -> void:
	"""更新窗口边界"""
	var viewport = get_current_viewport_rect()
	boundary_rect = Rect2(0, 0, viewport.size.x, viewport.size.y)

func get_current_viewport_rect() -> Rect2:
	"""获取视口矩形"""
	if get_viewport():
		return Rect2(0, 0, get_viewport().size.x, get_viewport().size.y)
	return Rect2(0, 0, 800, 600)  # 默认值

func get_velocity() -> Vector2:
	"""获取当前速度"""
	return velocity

func get_dash_counter() -> Node:
	"""获取DashCounter引用"""
	return dash_counter

func set_paused(paused: bool) -> void:
	"""设置玩家是否暂停"""
	# 这里可以添加暂停逻辑
	# 例如：停止移动、禁用输入等
	if paused:
		# 暂停时，重置速度
		velocity = Vector2.ZERO
		target_velocity = Vector2.ZERO
	else:
		# 恢复时，不需要特殊处理
		pass
