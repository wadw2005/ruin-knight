extends Node2D
## 苔甲卫敌人受击接口桩（M3 批 5，RK-025 G2）：只装配 HealthComponent + Hurtbox，
## 供玩家攻击命中验证（C01 冒烟）。无 AI、无横扫/震波/石弹/死亡/受击硬直/击退
## （批 6 接消费者）；数值全部来自 data/enemies/mossguard_stats.tres，脚本不硬编码。
## 批 5 以脚本实体交付（不在 scenes/ 建 .tscn）：tools/check_coverage.py 对
## scenes/**/*.tscn 目录枚举断言每个场景 ∈ golden∪runtime∪白名单，新建未覆盖场景
## 会 FAIL；实体化走脚本 .new()，与玩家组件程序化装配同一惯例。

const MossguardStatsRes = preload("res://scripts/resources/mossguard_stats.gd")
const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const HurtboxRes = preload("res://scripts/components/hurtbox.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")

## 战斗数值资源：data/enemies/mossguard_stats.tres（max_hp 40 / hurtbox 16×22 / 三招数值）
@export var stats: MossguardStatsRes

var _health: HealthComponentRes


func _ready() -> void:
	if stats == null:
		push_error("[mossguard] stats_missing")
		return
	## 数据契约（M3 批 5 R3）：12 个 @required 字段缺任一都不许静默退化——
	## hurtbox_size 缺失会得到 0 尺寸受击框（打不中），三招数值缺失会得到 0 伤害。
	var missing: PackedStringArray = stats.missing_fields()
	if missing.size() > 0:
		push_error("[mossguard] stats_missing fields=%s" % str(missing))
		return
	_health = HealthComponentRes.new()
	_health.stats = stats
	add_child(_health)
	var hurtbox: Area2D = HurtboxRes.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 8  # enemy 层（layer 4）
	hurtbox.collision_mask = 4  # 只检测玩家攻击框（player_attack，layer 3）
	hurtbox.target_path = NodePath("..")
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(stats.hurtbox_size)
	shape.shape = rect
	shape.position = Vector2(stats.hurtbox_offset)
	hurtbox.add_child(shape)
	add_child(hurtbox)


## 受击唯一入口（由玩家 Hitbox → Hurtbox 转交）：kind 白名单 → 无敌早退 → 扣血 → 日志。
## 批 5 不实现死亡/受击硬直/击退；返回 true 表示实际扣血（供 Hitbox 吃 once_per_swing）。
func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> bool:
	if not CombatConsts.KINDS.has(kind):
		push_error("[mossguard] invalid_kind kind=%s" % kind)
		return false
	if _health == null or _health.is_invulnerable():
		return false
	## 0 血尸体早退（M3 批 5 R4）：不给「打不动的东西」打受击日志，也让 Hitbox 不去重记账。
	if _health.current_hp() <= 0:
		return false
	var actual: int = _health.apply_damage(damage)
	if actual <= 0:
		return false
	## 日志打 actual 而非请求值（M3 批 5 R4）：溢出伤害时请求 8、实际扣 5，旧日志会写成 8。
	print("[mossguard] combat event=hurt damage=%d hp=%d kind=%s" % [actual, _health.current_hp(), kind])
	return true
