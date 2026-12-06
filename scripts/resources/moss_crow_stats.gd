extends Resource
## 苔鸦（Moss Crow，RK-033）悬停/俯冲 AI 数值。唯一真源：
## data/enemies/moss_crow_stats.tres。脚本默认全空；data 侧缺字段由 missing_fields() 报错，
## 禁止在脚本里写死任何数值（宪法 §5）。
## 独立于 mossguard_stats.gd / weeping_idol_stats.gd：飞行俯冲敌人的字段语义（悬停高度/盘旋振幅/
## 45° 俯冲/拉升）与地面近战、地面炮台都不同，合并会逼另外两敌携带无用字段（M4 批 3 开发文档 §3）。
## kind 允许集唯一来源：scripts/shared/combat_consts.gd。

const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const FIELDS: Array[String] = [
	"max_hp", "hurtbox_size", "hurtbox_offset", "hover_height", "hover_amplitude",
	"hover_s", "detect_range", "telegraph_s", "telegraph_sink", "dive_speed",
	"dive_angle_deg", "dive_s", "dive_damage", "dive_kind", "dive_hitbox_size",
	"dive_max_distance", "climb_s", "cooldown_s", "hurt_stun", "stagger_sink",
]

## 最大生命值（点；GDD §4.3:302 / §7.2:565 20）
## @required
@export var max_hp: int = 0

## 受击框尺寸（px；GDD §2.6:136 12×10，锚点=中心）
## @required
@export var hurtbox_size: Vector2i = Vector2i.ZERO

## 受击框偏移（px；GDD §2.6:136 锚点=中心 → (0,0)）
## @required
@export var hurtbox_offset: Vector2i = Vector2i.ZERO

## 悬停高度（px；GDD §4.3:303 40~56，取中值 48）
## @required
@export var hover_height: int = 0

## 盘旋振幅（px；GDD §4.3:292「±8 px 正弦盘旋」）
## @required
@export var hover_amplitude: int = 0

## 悬停/盘旋周期（s；GDD §4.3:292/:304 1.60）
## @required
@export var hover_s: float = 0.0

## 察觉距离（px：x 水平 120；y 垂直为工程取值，无 GDD 依据——开发文档 §3 / §11 B2）
## @required
@export var detect_range: Vector2i = Vector2i.ZERO

## 前摇时长（s；GDD §4.3:293/:305 0.40，落点虚影同窗）
## @required
@export var telegraph_s: float = 0.0

## 前摇下沉（px；GDD §4.3:293「身体下沉 4 px」）
## @required
@export var telegraph_sink: int = 0

## 俯冲速度（px/s；GDD §4.3:294/:306 180）
## @required
@export var dive_speed: float = 0.0

## 俯冲角度（度；GDD §4.3:294/:306 斜向 45°）
## @required
@export var dive_angle_deg: int = 0

## 俯冲硬上限（s；GDD §4.3:305 0.35）
## @required
@export var dive_s: float = 0.0

## 俯冲伤害（点；GDD §4.3:307 仅俯冲有判定）
## @required
@export var dive_damage: int = 0

## 俯冲判定 kind（vertical，不可格挡/不可弹反——player-combat §2）
## @required
@export var dive_kind: String = ""

## 俯冲判定盒尺寸（px；GDD §4.3:294 12×10）
## @required
@export var dive_hitbox_size: Vector2i = Vector2i.ZERO

## 俯冲水平位移上限（px；GDD §4.3:294「飞出 96 px → climb」）
## @required
@export var dive_max_distance: int = 0

## 拉升时长（s；GDD §4.3:295/:305 0.50）
## @required
@export var climb_s: float = 0.0

## 攻击冷却（s，从 climb 结束算；GDD §4.3:295/:308 2.00）
## @required
@export var cooldown_s: float = 0.0

## 受击硬直（s；GDD §4.3:296/:309 0.15，任意受击，结束强制 climb）
## @required
@export var hurt_stun: float = 0.0

## 受击下沉（px；GDD §4.3:296「高度下降 6 px」）
## @required
@export var stagger_sink: int = 0


func missing_fields() -> PackedStringArray:
	var missing: PackedStringArray = []
	if max_hp <= 0:
		missing.append("max_hp")
	if hurtbox_size.x <= 0 or hurtbox_size.y <= 0:
		missing.append("hurtbox_size")
	if hover_height <= 0:
		missing.append("hover_height")
	if hover_amplitude <= 0:
		missing.append("hover_amplitude")
	if hover_s <= 0.0:
		missing.append("hover_s")
	if detect_range.x <= 0 or detect_range.y <= 0:
		missing.append("detect_range")
	if telegraph_s <= 0.0:
		missing.append("telegraph_s")
	if telegraph_sink <= 0:
		missing.append("telegraph_sink")
	if dive_speed <= 0.0:
		missing.append("dive_speed")
	if dive_angle_deg <= 0:
		missing.append("dive_angle_deg")
	if dive_s <= 0.0:
		missing.append("dive_s")
	if dive_damage <= 0:
		missing.append("dive_damage")
	if not CombatConsts.KINDS.has(dive_kind):
		missing.append("dive_kind")
	if dive_hitbox_size.x <= 0 or dive_hitbox_size.y <= 0:
		missing.append("dive_hitbox_size")
	if dive_max_distance <= 0:
		missing.append("dive_max_distance")
	if climb_s <= 0.0:
		missing.append("climb_s")
	if cooldown_s <= 0.0:
		missing.append("cooldown_s")
	if hurt_stun <= 0.0:
		missing.append("hurt_stun")
	if stagger_sink <= 0:
		missing.append("stagger_sink")
	## 判定盒/受击框 offset 不做零值判据：偏移 (0,0) 合法，键是否存在由 check_data_contract 判据 B 校验。
	return missing
