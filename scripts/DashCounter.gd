extends Node

# 导出变量
@export var max_dash_count: int = 10  # 最大冲刺次数
@export var recovery_interval: float = 3.0  # 恢复间隔时间（秒）

# 信号
signal dash_count_changed(current_count: int, max_count: int)
signal dash_recovery_progress(progress: float)
signal dash_recovered()

# 私有变量
var current_dash_count: int = max_dash_count  # 当前冲刺次数
var recovery_timer: float = 0.0  # 恢复计时器
var is_recovering: bool = false  # 是否正在恢复

func _ready() -> void:
	"""初始化"""
	emit_signal("dash_count_changed", current_dash_count, max_dash_count)

func _process(delta: float) -> void:
	"""每帧更新恢复计时器"""
	if current_dash_count < max_dash_count:
		if not is_recovering:
			is_recovering = true
			recovery_timer = 0.0
		
		# 更新恢复计时器
		recovery_timer += delta
		var progress = min(recovery_timer / recovery_interval, 1.0)
		emit_signal("dash_recovery_progress", progress)
		
		# 恢复一个冲刺次数
		if recovery_timer >= recovery_interval:
			current_dash_count += 1
			recovery_timer = 0.0
			is_recovering = current_dash_count < max_dash_count
			emit_signal("dash_count_changed", current_dash_count, max_dash_count)
			emit_signal("dash_recovered")

func can_dash() -> bool:
	"""检查是否可以冲刺"""
	return current_dash_count > 0

func use_dash() -> bool:
	"""使用一次冲刺"""
	if can_dash():
		current_dash_count -= 1
		emit_signal("dash_count_changed", current_dash_count, max_dash_count)
		return true
	return false

func get_recovery_progress() -> float:
	"""获取当前恢复进度"""
	if current_dash_count >= max_dash_count:
		return 1.0
	return recovery_timer / recovery_interval

func reset() -> void:
	"""重置冲刺次数"""
	current_dash_count = max_dash_count
	recovery_timer = 0.0
	is_recovering = false
	emit_signal("dash_count_changed", current_dash_count, max_dash_count)
	emit_signal("dash_recovery_progress", 1.0)
