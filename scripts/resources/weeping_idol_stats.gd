extends Resource
## 泣石像（Weeping Idol，RK-032）战斗/弹道/AI 数值。唯一真源：
## data/enemies/weeping_idol_stats.tres。脚本默认全空；data 侧缺字段由 missing_fields() 报错，
## 禁止在脚本里写死任何数值（宪法 §5）。
## 独立于 mossguard_stats.gd：近战三招与弹道炮台的字段语义不同，合并会逼苔甲卫携带无用弹道字段
## （M4 批 2 开发文档 §3）。kind 允许集唯一来源：scripts/shared/combat_consts.gd。

const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const FIELDS: Array[String] = [
	"max_hp", "hurtbox_size", "hurtbox_offset", "body_size", "detect_range",
	"charge_s", "fire_s", "recover_s", "cooldown_s", "shatter_s", "hurt_stun",
	"stone_damage", "stone_kind", "stone_size", "stone_speed",
	"stone_flight_s", "stone_arc_height", "stone_max",
]

## 最大生命值（点；GDD §4.2 25）
## @required
@export var max_hp: int = 0

## 受击框尺寸（px）
## @required
@export var hurtbox_size: Vector2i = Vector2i.ZERO

## 受击框偏移（px）
## @required
@export var hurtbox_offset: Vector2i = Vector2i.ZERO

## 身体碰撞盒（px；脚底中心锚点）
## @required
@export var body_size: Vector2i = Vector2i.ZERO

## 察觉距离（px：x 水平 140 / y 垂直差 48；GDD §4.2）
## @required
@export var detect_range: Vector2i = Vector2i.ZERO

## 蓄力时长（s；GDD §4.2 0.70，入态即锁定瞄准与朝向）
## @required
@export var charge_s: float = 0.0

## 出膛窗口（s；GDD §4.2 0.10，入态出 1 弹）
## @required
@export var fire_s: float = 0.0

## 后摇时长（s；GDD §4.2 0.35，只吃 hurt_stun）
## @required
@export var recover_s: float = 0.0

## 攻击冷却（s，从后摇结束算；GDD §4.2 1.60）
## @required
@export var cooldown_s: float = 0.0

## 蓄力被实际扣血打断后的碎裂硬直（s；GDD §4.2 0.80，期间再打不重置）
## @required
@export var shatter_s: float = 0.0

## 普通受击硬直（s；GDD §4.2 0.12）
## @required
@export var hurt_stun: float = 0.0

## 石弹伤害（点；GDD §4.2 12）
## @required
@export var stone_damage: int = 0

## 石弹 kind（projectile，不可格挡/不可弹反）
## @required
@export var stone_kind: String = ""

## 石弹判定盒尺寸（px；6×6）
## @required
@export var stone_size: Vector2i = Vector2i.ZERO

## 石弹水平速度上限（px/s；GDD:280 约 135 px 落点位移）
## @required
@export var stone_speed: float = 0.0

## 石弹飞行时长（s；0.9 s = 54 帧）
## @required
@export var stone_flight_s: float = 0.0

## 石弹弧高（px；GDD 未给，实现参数——同高目标顶点高，公式见开发文档 §4.4）
## @required
@export var stone_arc_height: float = 0.0

## 同屏在飞石弹上限（发；超出则 fire_blocked）
## @required
@export var stone_max: int = 0


func missing_fields() -> PackedStringArray:
	var missing: PackedStringArray = []
	if max_hp <= 0:
		missing.append("max_hp")
	if hurtbox_size.x <= 0 or hurtbox_size.y <= 0:
		missing.append("hurtbox_size")
	if body_size.x <= 0 or body_size.y <= 0:
		missing.append("body_size")
	if detect_range.x <= 0 or detect_range.y <= 0:
		missing.append("detect_range")
	if charge_s <= 0.0:
		missing.append("charge_s")
	if fire_s <= 0.0:
		missing.append("fire_s")
	if recover_s <= 0.0:
		missing.append("recover_s")
	if cooldown_s <= 0.0:
		missing.append("cooldown_s")
	if shatter_s <= 0.0:
		missing.append("shatter_s")
	if hurt_stun <= 0.0:
		missing.append("hurt_stun")
	if stone_damage <= 0:
		missing.append("stone_damage")
	if not CombatConsts.KINDS.has(stone_kind):
		missing.append("stone_kind")
	if stone_size.x <= 0 or stone_size.y <= 0:
		missing.append("stone_size")
	if stone_speed <= 0.0:
		missing.append("stone_speed")
	if stone_flight_s <= 0.0:
		missing.append("stone_flight_s")
	if stone_arc_height <= 0.0:
		missing.append("stone_arc_height")
	if stone_max <= 0:
		missing.append("stone_max")
	## 判定盒 offset 不做零值判据：偏移 (0,0) 合法，键是否存在由 check_data_contract 判据 B 校验。
	## hurtbox_offset 同理。
	return missing
