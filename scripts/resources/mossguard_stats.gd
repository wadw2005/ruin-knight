extends Resource
## 苔甲卫（Mossguard）战斗数值（A1 敌人桩，M3 批 2）。唯一真源：data/enemies/mossguard_stats.tres。
## 脚本默认全空；data 侧缺字段由 missing_fields() 报错，禁止在脚本里写死任何数值。
## kind 三选一（horizontal/vertical/projectile）：horizontal 可格挡可弹反；
## vertical/projectile 均不可格挡、不可弹反（player-combat.md §2）。
## 攻击判定盒（26×20 横扫 / 48×24 震波 / 6×6 石弹）属 M4 敌人行为数据，本 .tres 暂不落，见 D4 裁定。
## kind 允许集唯一来源：scripts/shared/combat_consts.gd。

const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const FIELDS: Array[String] = [
	"max_hp", "sweep_damage", "sweep_windup", "sweep_kind",
	"shockwave_damage", "shockwave_kind", "stone_damage", "stone_kind",
	"hurt_stun", "knockback", "hurtbox_size", "hurtbox_offset",
]

## 最大生命值（点）
## @required
@export var max_hp: int = 0

## 横扫伤害（点）
## @required
@export var sweep_damage: int = 0

## 横扫前摇（s）
## @required
@export var sweep_windup: float = 0.0

## 横扫 kind（horizontal / vertical / projectile）
## @required
@export var sweep_kind: String = ""

## 锈足震波伤害（点）
## @required
@export var shockwave_damage: int = 0

## 震波 kind（vertical）
## @required
@export var shockwave_kind: String = ""

## 石弹伤害（点）
## @required
@export var stone_damage: int = 0

## 石弹 kind（projectile）
## @required
@export var stone_kind: String = ""

## 普通受击硬直（s）：GDD §4.1 苔甲卫 0.12 s（弹反硬直 1.10 s 在 player_tuning.parry_stagger）
## @required
@export var hurt_stun: float = 0.0

## 普通受击击退速度（px/s）：GDD §4.1 苔甲卫 40 px/s
## @required
@export var knockback: float = 0.0

## 受击框尺寸（px）
## @required
@export var hurtbox_size: Vector2i = Vector2i.ZERO

## 受击框偏移（px）
## @required
@export var hurtbox_offset: Vector2i = Vector2i.ZERO


func missing_fields() -> PackedStringArray:
	var missing: PackedStringArray = []
	if max_hp <= 0:
		missing.append("max_hp")
	if sweep_damage <= 0:
		missing.append("sweep_damage")
	if sweep_windup <= 0.0:
		missing.append("sweep_windup")
	if not CombatConsts.KINDS.has(sweep_kind):
		missing.append("sweep_kind")
	if shockwave_damage <= 0:
		missing.append("shockwave_damage")
	if not CombatConsts.KINDS.has(shockwave_kind):
		missing.append("shockwave_kind")
	if stone_damage <= 0:
		missing.append("stone_damage")
	if not CombatConsts.KINDS.has(stone_kind):
		missing.append("stone_kind")
	if hurt_stun <= 0.0:
		missing.append("hurt_stun")
	if knockback <= 0.0:
		missing.append("knockback")
	if hurtbox_size.x <= 0 or hurtbox_size.y <= 0:
		missing.append("hurtbox_size")
	## hurtbox_offset 不做零值判据：偏移 (0,0) 合法，键是否存在由 check_data_contract 判据 B 校验。
	return missing
