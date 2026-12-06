extends Resource
## 苔甲卫（Mossguard）战斗与 AI 数值（A1 敌人桩，M3 批 2/6；AI 参数 M4 批 1）。唯一真源：
## data/enemies/mossguard_stats.tres。脚本默认全空；data 侧缺字段由 missing_fields() 报错，
## 禁止在脚本里写死任何数值。
## kind 三选一（horizontal/vertical/projectile）：horizontal 可格挡可弹反；
## vertical/projectile 均不可格挡、不可弹反（player-combat.md §2）。
## 攻击判定盒尺寸/偏移与 active 时长（26×20 横扫 / 48×24 震波 / 6×6 石弹）自 M3 批 6
## 落入本 .tres（D6-1）；M4 批 1 按 GDD §4.1 调优横扫三值（active 0.12 / 补后摇 0.55 /
## 前向偏移 13 px），并新增 AI 状态机参数（patrol/alert/chase/attack/冷却/stagger/碰撞盒）。
## kind 允许集唯一来源：scripts/shared/combat_consts.gd。

const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const FIELDS: Array[String] = [
	"max_hp",
	"sweep_damage", "sweep_windup", "sweep_kind",
	"sweep_hitbox_size", "sweep_hitbox_offset", "sweep_active_s", "sweep_recover",
	"shockwave_damage", "shockwave_kind",
	"shockwave_hitbox_size", "shockwave_hitbox_offset", "shockwave_active_s",
	"stone_damage", "stone_kind",
	"stone_hitbox_size", "stone_hitbox_offset", "stone_active_s",
	"hurt_stun", "knockback", "hurtbox_size", "hurtbox_offset",
	"patrol_speed", "patrol_range", "alert_duration", "detect_range", "lose_range",
	"chase_speed", "attack_range", "attack_cooldown",
	"stagger_hits", "stagger_duration", "body_size",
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

## 横扫判定盒尺寸（px）
## @required
@export var sweep_hitbox_size: Vector2i = Vector2i.ZERO

## 横扫判定盒偏移（px，盒中心相对脚底中心，按朝向镜像；GDD:238 前向 13 px）
## @required
@export var sweep_hitbox_offset: Vector2i = Vector2i.ZERO

## 横扫判定盒 active 时长（s；GDD:225 0.12 s）
## @required
@export var sweep_active_s: float = 0.0

## 横扫后摇时长（s；GDD:237 0.55 s，M4 批 1 补齐）
## @required
@export var sweep_recover: float = 0.0

## 锈足震波伤害（点）
## @required
@export var shockwave_damage: int = 0

## 震波 kind（vertical）
## @required
@export var shockwave_kind: String = ""

## 震波判定盒尺寸（px）
## @required
@export var shockwave_hitbox_size: Vector2i = Vector2i.ZERO

## 震波判定盒偏移（px，相对苔甲卫原点；M3 暂定值）
## @required
@export var shockwave_hitbox_offset: Vector2i = Vector2i.ZERO

## 震波判定盒 active 时长（s；M3 暂定值，M4 调优）
## @required
@export var shockwave_active_s: float = 0.0

## 石弹伤害（点）
## @required
@export var stone_damage: int = 0

## 石弹 kind（projectile）
## @required
@export var stone_kind: String = ""

## 石弹判定盒尺寸（px）
## @required
@export var stone_hitbox_size: Vector2i = Vector2i.ZERO

## 石弹判定盒偏移（px，相对苔甲卫原点；M3 暂定值）
## @required
@export var stone_hitbox_offset: Vector2i = Vector2i.ZERO

## 石弹判定盒 active 时长（s；M3 暂定值，M4 调优）
## @required
@export var stone_active_s: float = 0.0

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

## 巡逻速度（px/s；GDD:221/234 28 px/s）
## @required
@export var patrol_speed: float = 0.0

## 巡逻单边范围（px；GDD:221 ±64 px，以 activate_ai() 落点为原点）
## @required
@export var patrol_range: float = 0.0

## 察觉停顿（s；GDD:222 0.30 s）
## @required
@export var alert_duration: float = 0.0

## 察觉距离（px，同层水平；GDD:221/235 96 px）
## @required
@export var detect_range: float = 0.0

## 脱离距离（px；GDD:235 200 px，超出回巡逻）
## @required
@export var lose_range: float = 0.0

## 追击速度（px/s；GDD:223/234 46 px/s）
## @required
@export var chase_speed: float = 0.0

## 攻击距离（px：x 水平 26 / y 垂直差 16；GDD:223/236）
## @required
@export var attack_range: Vector2i = Vector2i.ZERO

## 攻击冷却（s，从后摇结束算；GDD:226/240 1.40 s）
## @required
@export var attack_cooldown: float = 0.0

## 前摇打断所需累计命中段数（GDD:227「3 段以上」）
## @required
@export var stagger_hits: int = 0

## 前摇被打断硬直（s；GDD:227 0.40 s）
## @required
@export var stagger_duration: float = 0.0

## 身体碰撞盒（px；GDD:134 14×20，脚底中心锚点）
## @required
@export var body_size: Vector2i = Vector2i.ZERO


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
	if sweep_hitbox_size.x <= 0 or sweep_hitbox_size.y <= 0:
		missing.append("sweep_hitbox_size")
	if sweep_active_s <= 0.0:
		missing.append("sweep_active_s")
	if sweep_recover <= 0.0:
		missing.append("sweep_recover")
	if shockwave_damage <= 0:
		missing.append("shockwave_damage")
	if not CombatConsts.KINDS.has(shockwave_kind):
		missing.append("shockwave_kind")
	if shockwave_hitbox_size.x <= 0 or shockwave_hitbox_size.y <= 0:
		missing.append("shockwave_hitbox_size")
	if shockwave_active_s <= 0.0:
		missing.append("shockwave_active_s")
	if stone_damage <= 0:
		missing.append("stone_damage")
	if not CombatConsts.KINDS.has(stone_kind):
		missing.append("stone_kind")
	if stone_hitbox_size.x <= 0 or stone_hitbox_size.y <= 0:
		missing.append("stone_hitbox_size")
	if stone_active_s <= 0.0:
		missing.append("stone_active_s")
	if hurt_stun <= 0.0:
		missing.append("hurt_stun")
	if knockback <= 0.0:
		missing.append("knockback")
	if hurtbox_size.x <= 0 or hurtbox_size.y <= 0:
		missing.append("hurtbox_size")
	if patrol_speed <= 0.0:
		missing.append("patrol_speed")
	if patrol_range <= 0.0:
		missing.append("patrol_range")
	if alert_duration <= 0.0:
		missing.append("alert_duration")
	if detect_range <= 0.0:
		missing.append("detect_range")
	if lose_range <= 0.0:
		missing.append("lose_range")
	if chase_speed <= 0.0:
		missing.append("chase_speed")
	if attack_range.x <= 0 or attack_range.y <= 0:
		missing.append("attack_range")
	if attack_cooldown <= 0.0:
		missing.append("attack_cooldown")
	if stagger_hits <= 0:
		missing.append("stagger_hits")
	if stagger_duration <= 0.0:
		missing.append("stagger_duration")
	if body_size.x <= 0 or body_size.y <= 0:
		missing.append("body_size")
	## 判定盒 offset 不做零值判据：偏移 (0,0) 合法，键是否存在由 check_data_contract 判据 B 校验。
	## hurtbox_offset 同理（(0,-11) 之外的 (0,0) 也是合法偏移）。
	return missing
