extends Resource
## 玩家手感参数资源：player.gd 的唯一数值来源，脚本内不得再写死手感常量。
## 不使用 class_name：项目内跨文件引用统一走 preload（与 scenes/tests 的约定一致）。
## 三组参数对应 docs/specs/player-movement.md §1 的水平移动、跳跃曲线、容错。
## 跳跃的初速度与重力不存储，每次调用即时推导（规格 §1.1：必须计算得出，不得写死）。
##
## 默认值故意全部留空（0）：Godot 只序列化与默认值不同的字段，留空才能让每个数值
## 都出现在 data/player_tuning.tres 里（BUG-014）；标 ## @required 的字段由
## tools/check_data_contract.py 判据 B 校验「键真的写进了 .tres」。

## 全部必填字段（顺序 = 数据落盘顺序，也是 missing_fields() 的检查顺序）。
## 注意：GDScript 的 const 不能包类型构造器，所以用 Array[String] 而不是 PackedStringArray([...])。
const FIELDS: Array[String] = [
	"max_speed", "acceleration", "friction", "air_acceleration", "max_fall_speed",
	"jump_height", "time_to_apex", "fall_gravity_multiplier",
	"coyote_time", "jump_buffer_time", "corner_correction", "denial_reason_grace",
	"block_enter_delay", "block_move_mult",
]

@export_group("水平移动")
## 水平最大速度（px/s）
## @required
@export_range(0.0, 400.0, 1.0, "suffix:px/s") var max_speed: float = 0.0
## 地面加速度（px/s²）
## @required
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var acceleration: float = 0.0
## 地面摩擦减速度（px/s²）
## @required
@export_range(0.0, 8000.0, 10.0, "suffix:px/s²") var friction: float = 0.0
## 空中加速度（px/s²）
## @required
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var air_acceleration: float = 0.0
## 最大下落速度（px/s）
## @required
@export_range(0.0, 1200.0, 10.0, "suffix:px/s") var max_fall_speed: float = 0.0

@export_group("跳跃")
## 起跳点到顶点的高度（px）
## @required
@export_range(0.0, 256.0, 1.0, "suffix:px") var jump_height: float = 0.0
## 起跳到顶点的时间（s）
## @required
@export_range(0.05, 1.0, 0.01, "suffix:s") var time_to_apex: float = 0.0
## 下落重力 = 上升重力 × 该值（倍）
## @required
@export_range(1.0, 4.0, 0.05, "suffix:倍") var fall_gravity_multiplier: float = 0.0

@export_group("容错")
## 离地后仍可起跳的宽限时间（s）
## @required
@export_range(0.0, 0.5, 0.005, "suffix:s") var coyote_time: float = 0.0
## 落地前预输入的保留时间（s）
## @required
@export_range(0.0, 0.5, 0.005, "suffix:s") var jump_buffer_time: float = 0.0
## 顶头时允许的横向自动推出距离（px）
## @required
@export_range(0.0, 8.0, 0.5, "suffix:px") var corner_correction: float = 0.0
## 判定跳跃被拒原因（土狼过期 / 缓冲过期）的宽限时间（s），只影响日志分类
## @required
@export_range(0.0, 0.5, 0.005, "suffix:s") var denial_reason_grace: float = 0.0

@export_group("格挡")
## 按住格挡键后进入 block 状态的延迟（s），docs/specs/player-combat.md §1.3 C05
## @required
@export_range(0.0, 0.5, 0.005, "suffix:s") var block_enter_delay: float = 0.0
## 格挡中的移动速度倍率（× max_speed；§1.3 C11：90 × 0.35 = 31.5 px/s）
## @required
@export_range(0.0, 1.0, 0.05, "suffix:倍") var block_move_mult: float = 0.0


## 缺失或不合法的字段名（空数组 = 数据完整）。
## 这 14 个参数在玩法上都不允许为 0：速度为 0 走不动，时间为 0 会除零。
func missing_fields() -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	for field: String in FIELDS:
		if float(get(field)) <= 0.0:
			missing.append(field)
	return missing


## 起跳初速度（px/s）：v0 = 2 × jump_height / time_to_apex
func get_jump_velocity() -> float:
	return 2.0 * jump_height / maxf(time_to_apex, 0.001)


## 上升重力（px/s²）：g_up = v0 / time_to_apex
func get_jump_gravity() -> float:
	return get_jump_velocity() / maxf(time_to_apex, 0.001)


## 下落重力（px/s²）：g_down = g_up × fall_gravity_multiplier
func get_fall_gravity() -> float:
	return get_jump_gravity() * fall_gravity_multiplier
