extends Area2D

# 导出变量，可在编辑器中调整
@export var radius: float = 50.0  # 目标物体半径
@export var arrow_scale: float = 0.1  # 箭头缩放系数
@export var distribution_exponent: float = 2.0  # 分布指数，值越大越偏向步行速度
@export var angle_range_min: float = 30.0  # 最小角度范围（度）
@export var angle_range_max: float = 90.0  # 最大角度范围（度）
@export var angle_offset_max: float = 30.0  # 最大位置偏移角度（度）

# 私有变量
var is_active: bool = true  # 目标物体是否处于活动状态
var is_satisfied: bool = false  # 是否已满足条件
var arrow: Line2D  # 速度箭头
var speed_min: float  # 随机生成的速度阈值
var target_angle: float  # 目标角度（弧度）
var angle_range: float  # 角度范围（弧度）
var position_offset: Vector2  # 位置偏移量

# 玩家速度参数常量（从PlayerController获取）
const WALK_SPEED: float = 500.0  # 正常行走速度
const SPRINT_SPEED_MAX: float = 1500.0  # 最大冲刺速度

func _ready() -> void:
	"""初始化节点"""
	# 确保Area2D的monitoring属性开启
	monitoring = true
	monitorable = true
	
	# 设置碰撞层和掩码，确保能检测到玩家
	collision_layer = 1  # 设置碰撞层
	collision_mask = 1   # 设置碰撞掩码，与玩家的碰撞层匹配
	
	# 创建碰撞形状
	var collision_shape = CollisionShape2D.new()
	var circle_shape = CircleShape2D.new()
	circle_shape.radius = radius
	collision_shape.shape = circle_shape
	add_child(collision_shape)
	
	# 设置碰撞检测，同时监听body_entered和area_entered信号
	connect("body_entered", Callable(self, "_on_body_entered"))
	connect("area_entered", Callable(self, "_on_area_entered"))
	
	# 生成随机速度阈值
	_generate_random_speed_min()
	
	# 创建视觉表现
	_create_visual_representation()

func _create_visual_representation() -> void:
	"""创建目标物体的视觉表现"""
	# 创建速度箭头
	arrow = Line2D.new()
	arrow.width = 3.0
	arrow.default_color = Color(1.0, 1.0, 0.0)
	
	# 计算箭头长度（基于速度阈值）
	var arrow_length = speed_min * arrow_scale
	
	# 设置箭头点
	var start_point = Vector2.ZERO  # 起点在中心
	var end_point = Vector2(arrow_length, 0)  # 终点向右
	arrow.add_point(start_point)
	arrow.add_point(end_point)
	
	# 添加箭头头部
	var arrow_head_length = 10.0
	var arrow_head_angle = PI / 6  # 30度
	arrow.add_point(end_point)
	arrow.add_point(end_point - Vector2(cos(arrow_head_angle), sin(arrow_head_angle)) * arrow_head_length)
	arrow.add_point(end_point)
	arrow.add_point(end_point - Vector2(cos(-arrow_head_angle), sin(-arrow_head_angle)) * arrow_head_length)
	
	# 设置箭头旋转（基于目标角度）
	arrow.rotation = target_angle
	
	add_child(arrow)
	
	# 触发绘制更新
	queue_redraw()

func _draw() -> void:
	"""绘制目标物体的视觉表现"""
	# 绘制圆形背景
	draw_circle(Vector2.ZERO, radius, Color(0.2, 0.2, 0.2, 0.5))
	
	# 绘制方向范围指示器
	# 计算角度范围的起始和结束角度
	var start_angle = target_angle - angle_range / 2
	var end_angle = target_angle + angle_range / 2
	
	# 绘制方向范围扇形
	# 绘制背景扇形（红色，半透明）
	draw_arc(Vector2.ZERO, radius, 0, 2 * PI, 32, Color(1.0, 0.0, 0.0, 0.3), radius, true)
	
	# 绘制方向范围扇形（绿色，半透明）
	draw_arc(Vector2.ZERO, radius, start_angle, end_angle, 32, Color(0.0, 1.0, 0.0, 0.7), radius, true)
	
	# 绘制扇形边框
	draw_arc(Vector2.ZERO, radius, start_angle, end_angle, 32, Color(1.0, 1.0, 1.0, 1.0), 2.0, true)
	
	# 绘制位置偏移标记
	if position_offset.length() > 0:
		# 绘制偏移线
		draw_line(Vector2.ZERO, position_offset, Color(1.0, 1.0, 0.0, 0.8), 2.0)
		# 绘制偏移点
		draw_circle(position_offset, 5.0, Color(1.0, 1.0, 0.0, 1.0))
	
	# 绘制速度数值文本
	var speed_text = str(int(speed_min))
	# 使用draw_string的基本形式，仅传递必要参数
	draw_string(null, Vector2(-20, 5), speed_text)

func _on_body_entered(body: Node) -> void:
	"""当PhysicsBody2D进入目标区域时调用"""
	if not is_active:
		return
	
	# 调试输出，查看碰撞是否被检测到
	print("Body collision detected with:", body.name, " (class:", body.get_class(), ")")
	
	# 检查是否是玩家
	if body.has_method("get_velocity"):
		var player_velocity = body.get_velocity()
		print("Player velocity:", player_velocity.length())
		print("Required speed min:", speed_min)
		_check_velocity_condition(player_velocity)

func _on_area_entered(area: Area2D) -> void:
	"""当Area2D进入目标区域时调用"""
	if not is_active:
		return
	
	# 调试输出，查看碰撞是否被检测到
	print("Area collision detected with:", area.name, " (class:", area.get_class(), ")")
	
	# 检查是否是玩家的Area2D子节点
	var player_node = area.get_parent()
	
	# 调试输出，查看父节点信息
	print("Parent node:", player_node.name, " (class:", player_node.get_class(), ")")
	
	# 检查父节点是否有get_velocity()方法
	if player_node.has_method("get_velocity"):
		var player_velocity = player_node.get_velocity()
		print("Player velocity:", player_velocity.length())
		print("Required speed min:", speed_min)
		_check_velocity_condition(player_velocity)

func _generate_random_speed_min() -> void:
	"""生成随机速度阈值和角度参数"""
	# 使用幂律分布生成随机数，使速度阈值更偏向步行速度
	# 生成0-1之间的随机数
	var random_value = randf()
	
	# 应用幂律变换，distribution_exponent值越大，越偏向步行速度
	var transformed_value = pow(random_value, distribution_exponent)
	
	# 将变换后的值映射到速度范围[WALK_SPEED, SPRINT_SPEED_MAX]
	var speed_range = SPRINT_SPEED_MAX - WALK_SPEED
	speed_min = WALK_SPEED + transformed_value * speed_range
	
	# 生成随机目标角度（0到2π弧度 - 完整360°范围）
	target_angle = randf_range(0.0, 2.0 * PI)
	
	# 生成随机角度范围（转换为弧度）
	var angle_range_deg = randf_range(angle_range_min, angle_range_max)
	angle_range = deg_to_rad(angle_range_deg)
	
	# 生成随机位置偏移角度（转换为弧度）
	var offset_angle_deg = randf_range(-angle_offset_max, angle_offset_max)
	var offset_angle = deg_to_rad(offset_angle_deg)
	
	# 计算位置偏移量（基于目标角度和偏移角度）
	var offset_distance = randf_range(0.0, radius * 0.5)  # 偏移距离不超过半径的一半
	position_offset = Vector2(
		cos(target_angle + offset_angle) * offset_distance,
		sin(target_angle + offset_angle) * offset_distance
	)

func _check_velocity_condition(velocity: Vector2) -> void:
	"""检查速度是否符合条件"""
	# 计算速度大小
	var speed = velocity.length()
	
	# 检查速度是否超过随机生成的阈值
	var speed_ok = speed >= speed_min
	
	# 检查速度方向是否在范围内
	var dir_ok = false
	if speed > 0.0:  # 避免除以零
		# 计算速度方向角，并将其归一化为0到2*PI范围
		var velocity_angle = velocity.angle()
		if velocity_angle < 0:
			velocity_angle += 2 * PI  # 转换为0到2*PI范围
		
		# 计算角度范围的起始和结束角度
		var start_angle = target_angle - angle_range / 2
		var end_angle = target_angle + angle_range / 2
		
		# 确保start_angle和end_angle在0到2*PI范围内
		if start_angle < 0:
			start_angle += 2 * PI
		if end_angle > 2 * PI:
			end_angle -= 2 * PI
		
		# 处理角度范围检查
		if start_angle <= end_angle:
			# 正常情况，角度范围不跨0度
			dir_ok = velocity_angle >= start_angle && velocity_angle <= end_angle
		else:
			# 跨0度的情况，分两段检查
			dir_ok = (velocity_angle >= start_angle && velocity_angle <= 2 * PI) || \
				   (velocity_angle >= 0 && velocity_angle <= end_angle)
	
	# 检查是否完全符合条件
	if speed_ok and dir_ok:
		# 速度超过阈值且方向正确，立即消失
		_satisfy_condition()
	else:
		# 不满足条件，保持在场景中
		_unsatisfy_condition()

func _satisfy_condition() -> void:
	"""满足条件时的处理"""
	is_satisfied = true
	is_active = false
	queue_free()  # 从场景中消失

func _unsatisfy_condition() -> void:
	"""不满足条件时的处理"""
	is_satisfied = false
	# 保持活动状态，保留分支状态

# 专门函数，用于后续对未消失的目标物体执行其他操作
func reset_target() -> void:
	"""重置目标物体状态"""
	is_satisfied = false
	is_active = true
	# 重新生成随机速度阈值
	_generate_random_speed_min()
	# 更新视觉表现
	_update_visual_representation()

func _update_visual_representation() -> void:
	"""更新视觉表现"""
	# 更新箭头长度
	var arrow_length = speed_min * arrow_scale
	arrow.set_point_position(1, Vector2(arrow_length, 0))
	arrow.set_point_position(2, Vector2(arrow_length, 0))
	arrow.set_point_position(4, Vector2(arrow_length, 0))
	
	# 重新计算箭头头部位置
	var arrow_head_length = 10.0
	var arrow_head_angle = PI / 6  # 30度
	arrow.set_point_position(3, Vector2(arrow_length, 0) - Vector2(cos(arrow_head_angle), sin(arrow_head_angle)) * arrow_head_length)
	arrow.set_point_position(5, Vector2(arrow_length, 0) - Vector2(cos(-arrow_head_angle), sin(-arrow_head_angle)) * arrow_head_length)
	
	# 更新箭头旋转（基于目标角度）
	arrow.rotation = target_angle
	
	# 触发绘制更新
	queue_redraw()

func deactivate_target() -> void:
	"""停用目标物体"""
	is_active = false

func activate_target() -> void:
	"""激活目标物体"""
	if not is_satisfied:
		is_active = true

# 获取目标物体状态
func get_status() -> Dictionary:
	"""获取目标物体当前状态"""
	return {
		"is_active": is_active,
		"is_satisfied": is_satisfied
	}
