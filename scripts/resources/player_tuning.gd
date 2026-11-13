extends Resource
## 玩家手感参数资源：player.gd 的唯一数值来源，脚本内不得再写死手感常量。
## 不使用 class_name：项目内跨文件引用统一走 preload（与 scenes/tests 的约定一致）。
## 三组参数对应 docs/specs/player-movement.md §1 的水平移动、跳跃曲线、容错。
## 跳跃的初速度与重力不存储，每次调用即时推导（规格 §1.1：必须计算得出，不得写死）。

@export_group("水平移动")
## 水平最大速度（px/s）
@export_range(0.0, 400.0, 1.0, "suffix:px/s") var max_speed: float = 90.0
## 地面加速度（px/s²）
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var acceleration: float = 900.0
## 地面摩擦减速度（px/s²）
@export_range(0.0, 8000.0, 10.0, "suffix:px/s²") var friction: float = 1200.0
## 空中加速度（px/s²）
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var air_acceleration: float = 700.0
## 最大下落速度（px/s）
@export_range(0.0, 1200.0, 10.0, "suffix:px/s") var max_fall_speed: float = 420.0

@export_group("跳跃")
## 起跳点到顶点的高度（px）
@export_range(0.0, 256.0, 1.0, "suffix:px") var jump_height: float = 56.0
## 起跳到顶点的时间（s）
@export_range(0.05, 1.0, 0.01, "suffix:s") var time_to_apex: float = 0.35
## 下落重力 = 上升重力 × 该值（倍）
@export_range(1.0, 4.0, 0.05, "suffix:倍") var fall_gravity_multiplier: float = 1.6

@export_group("容错")
## 离地后仍可起跳的宽限时间（s）
@export_range(0.0, 0.5, 0.005, "suffix:s") var coyote_time: float = 0.10
## 落地前预输入的保留时间（s）
@export_range(0.0, 0.5, 0.005, "suffix:s") var jump_buffer_time: float = 0.10
## 顶头时允许的横向自动推出距离（px）
@export_range(0.0, 8.0, 0.5, "suffix:px") var corner_correction: float = 3.0
## 判定跳跃被拒原因（土狼过期 / 缓冲过期）的宽限时间（s），只影响日志分类
@export_range(0.0, 0.5, 0.005, "suffix:s") var denial_reason_grace: float = 0.08

@export_group("格挡")
## 按住格挡键后进入 block 状态的延迟（s），docs/specs/player-combat.md §1.3 C05
@export_range(0.0, 0.5, 0.005, "suffix:s") var block_enter_delay: float = 0.06
## 格挡中的移动速度倍率（× max_speed；§1.3 C11：90 × 0.35 = 31.5 px/s）
@export_range(0.0, 1.0, 0.05, "suffix:倍") var block_move_mult: float = 0.35


## 起跳初速度（px/s）：v0 = 2 × jump_height / time_to_apex
func get_jump_velocity() -> float:
	return 2.0 * jump_height / maxf(time_to_apex, 0.001)


## 上升重力（px/s²）：g_up = v0 / time_to_apex
func get_jump_gravity() -> float:
	return get_jump_velocity() / maxf(time_to_apex, 0.001)


## 下落重力（px/s²）：g_down = g_up × fall_gravity_multiplier
func get_fall_gravity() -> float:
	return get_jump_gravity() * fall_gravity_multiplier
