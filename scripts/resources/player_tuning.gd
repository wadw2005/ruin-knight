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
	"max_hp", "hurt_invuln", "hurt_stun", "block_damage_mult", "block_hitstun",
	"block_knockback", "parry_window", "parry_recover", "parry_stagger", "land_duration",
	"hurtbox_size", "hurtbox_offset",
	"respawn_delay", "respawn_invuln", "death_fade_duration",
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

@export_group("战斗（M3）")
## 玩家最大生命值（点）：M3 受击与 dead 的唯一扣血真源
## @required
@export var max_hp: int = 0
## 受击后无敌时间（s）：GDD §3.2 全局规则
## @required
@export var hurt_invuln: float = 0.0
## 受击硬直时间（s）：hurt 状态时长
## @required
@export var hurt_stun: float = 0.0
## 格挡减伤倍率（×）：实际伤害 = int(damage × 该值)
## @required
@export var block_damage_mult: float = 0.0
## 格挡被击中后的硬直时间（s）：block_recover 时长
## @required
@export var block_hitstun: float = 0.0
## 格挡被击中后的击退速度（px/s）
## @required
@export var block_knockback: float = 0.0
## 弹反窗口（s）：从进入 block 起算，不含 block_enter_delay
## @required
@export var parry_window: float = 0.0
## 弹反收招时间（s）：parry 状态时长
## @required
@export var parry_recover: float = 0.0
## 弹反成功后敌人硬直时间（s）
## @required
@export var parry_stagger: float = 0.0
## 落地硬直时间（s）：land 状态时长（0.08 s ≈ 60fps 下 5 帧）
## @required
@export var land_duration: float = 0.0

@export_group("受击框（M3）")
## 玩家受击框尺寸（px）：GDD §2.6 玩家 10×16
## @required
@export var hurtbox_size: Vector2 = Vector2.ZERO
## 玩家受击框相对脚底中心的偏移（px）：GDD §2.6 受击盒上浮 2 px → (0,-8)
## @required
@export var hurtbox_offset: Vector2 = Vector2.ZERO

@export_group("重生（M4）")
## 死亡演出到重生的延迟（s）：GDD:533「演出 1.20 s」
## @required
@export var respawn_delay: float = 0.0
## 重生后的无敌时间（s）：GDD:535「无敌 1.00 s」
## @required
@export var respawn_invuln: float = 0.0
## 死亡倒地后的淡出时长（s）：GDD:533 总演出 1.20 s − GDD:652 death 4f@8=0.50 s = 0.70
## @required
@export var death_fade_duration: float = 0.0


## 缺失或不合法的字段名（空数组 = 数据完整）。
## 这 29 个字段（含 12 个战斗/受击字段、2 个重生字段与 1 个死亡演出字段）在玩法上都不允许为 0：速度为 0 走不动，时间为 0 会除零。
## hurtbox_offset 例外：偏移 (0,0) 合法，键是否存在交给 check_data_contract 判据 B。
func missing_fields() -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	for field: String in FIELDS:
		var value: Variant = get(field)
		if value is Vector2:
			var vec: Vector2 = value
			if field == "hurtbox_offset":
				continue
			if vec.x <= 0.0 or vec.y <= 0.0:
				missing.append(field)
		elif float(value) <= 0.0:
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
