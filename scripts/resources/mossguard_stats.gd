extends Resource
## 苔甲卫（Mossguard）战斗数值（A1 敌人桩，M3 批 2）。唯一真源：data/enemies/mossguard_stats.tres。
## 脚本默认全空；data 侧缺字段由 missing_fields() 报错，禁止在脚本里写死任何数值。
## kind 三选一（horizontal/vertical/projectile）：horizontal 可格挡可弹反，另两类只能格挡（player-combat.md §2）。

const FIELDS: Array[String] = [
	"max_hp", "sweep_damage", "sweep_windup", "sweep_kind",
	"shockwave_damage", "shockwave_kind", "stone_damage", "stone_kind",
	"hurtbox_size", "hurtbox_offset",
]
const KINDS: Array[String] = ["horizontal", "vertical", "projectile"]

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
	if not KINDS.has(sweep_kind):
		missing.append("sweep_kind")
	if shockwave_damage <= 0:
		missing.append("shockwave_damage")
	if not KINDS.has(shockwave_kind):
		missing.append("shockwave_kind")
	if stone_damage <= 0:
		missing.append("stone_damage")
	if not KINDS.has(stone_kind):
		missing.append("stone_kind")
	if hurtbox_size.x <= 0 or hurtbox_size.y <= 0:
		missing.append("hurtbox_size")
	if hurtbox_offset == Vector2i.ZERO:
		missing.append("hurtbox_offset")
	return missing
