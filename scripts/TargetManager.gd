extends Node2D

# 导出变量，可在编辑器中调整
@export var target_count: int = 5  # 要生成的目标数量
@export var target_radius: float = 50.0  # 目标物体半径
@export var spawn_area_margin: float = 100.0  # 生成区域边距
@export var target_scene: PackedScene  # 目标物体场景（如果有的话）

# 私有变量
var targets: Array[Node2D] = []  # 存储生成的目标物体

func _ready() -> void:
	"""初始化节点"""
	# 生成测试目标
	_generate_test_targets()

func _generate_test_targets() -> void:
	"""生成测试目标"""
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
