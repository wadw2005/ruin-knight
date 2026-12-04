extends Node2D
## 苔甲卫敌人桩（M3 批 5 受击接口 + 批 6 三招判定框/弹反硬直）。无 AI、无招式选择/冷却：
## 三招由外部（M4 AI 或探针）显式调用；数值全部来自 data/enemies/mossguard_stats.tres，
## 脚本不硬编码任何伤害/尺寸/时长（R1）。以脚本实体交付（不在 scenes/ 建 .tscn）：
## tools/check_coverage.py 对 scenes/**/*.tscn 目录枚举断言每个场景 ∈ golden∪runtime∪白名单，
## 新建未覆盖场景会 FAIL；实体化走脚本 .new()，与玩家组件程序化装配同一惯例。

const MossguardStatsRes = preload("res://scripts/resources/mossguard_stats.gd")
const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const HurtboxRes = preload("res://scripts/components/hurtbox.gd")
const HitboxRes = preload("res://scripts/components/hitbox.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")

## 战斗数值资源：data/enemies/mossguard_stats.tres（max_hp 40 / hurtbox 16×22 / 三招数值）
@export var stats: MossguardStatsRes

var _health: HealthComponentRes
## 硬直剩余时长（s）：受击写 stats.hurt_stun、弹反由玩家 _resolve_parry 调 stagger() 写入（取较大值）；M3 起 _can_attack() 在硬直期间挡住三招，M4 AI 复用同门。
var _stagger_remaining: float = 0.0
## 在飞判定框：{node: Hitbox, elapsed: float, active_s: float}，active 结束即回收（D6-2）。
var _live_hitboxes: Array[Dictionary] = []


func _ready() -> void:
	if stats == null:
		push_error("[mossguard] stats_missing")
		return
	## 数据契约（M3 批 5 R3）：21 个 @required 字段缺任一都不许静默退化——
	## hurtbox_size 缺失会得到 0 尺寸受击框（打不中），三招数值/判定盒缺失会得到 0 伤害或 0 尺寸框。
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


## 每帧推进弹反硬直计时与判定框生命周期（M3 批 6）。D6-2：招式 spawn 即 active，
## 因此 hitbox 的 windup/recover 传 0，attack_phase 只用来判 active 窗口结束。
func _physics_process(delta: float) -> void:
	if _stagger_remaining > 0.0:
		_stagger_remaining = maxf(_stagger_remaining - delta, 0.0)
	var index: int = _live_hitboxes.size() - 1
	while index >= 0:
		var entry: Dictionary = _live_hitboxes[index]
		entry["elapsed"] = float(entry["elapsed"]) + delta
		if attack_phase(float(entry["elapsed"]), 0.0, float(entry["active_s"]), 0.0) != 1:
			var node: Node = entry["node"]
			_live_hitboxes.remove_at(index)
			if is_instance_valid(node):
				node.queue_free()
		index -= 1


## 受击唯一入口（由玩家 Hitbox → Hurtbox 转交）：kind 白名单 → 无敌早退 → 扣血 → 日志。
## 返回 true 表示实际扣血（供 Hitbox 吃 once_per_swing）。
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
	## 普通受击硬直（A1 子项：0.12 s）：取与弹反硬直较长者，不覆盖 1.10 s。
	_stagger_remaining = maxf(_stagger_remaining, stats.hurt_stun)
	return true


## 出招门（M3 批 6 修，A1 契约）：0 血不回招（R1）、受击硬直期间不回招（hurt_stun）。
## 击退 40 px/s 需要物理体，敌人当前是 Node2D，留 M4（M3-27）。
func _can_attack() -> bool:
	return (
		_health != null
		and stats != null
		and _health.current_hp() > 0
		and _stagger_remaining <= 0.0
	)


## ── 三招（M3 批 6，D6-2：spawn 即 active，前摇/后摇留 M4 AI）──────────────
## 每招只做：读 .tres → 生成一个被动 Hitbox（立刻 active）→ active_s 到点自动回收。
## 判定盒尺寸/偏移/伤害/击退全部来自 data/enemies/mossguard_stats.tres（R1 脚本零硬编码）。

## 横扫（horizontal，可格挡可弹反）：collision_layer 16 = enemy_attack（layer 5）。
func sweep() -> HitboxRes:
	if not _can_attack():
		return null
	return _spawn_hitbox(
		"AttackHitboxSweep",
		16,
		stats.sweep_damage,
		stats.sweep_kind,
		stats.sweep_hitbox_size,
		stats.sweep_hitbox_offset,
		stats.sweep_active_s,
	)


## 锈足震波（vertical，不可格挡不可弹反）：collision_layer 16 = enemy_attack（layer 5）。
func shockwave() -> HitboxRes:
	if not _can_attack():
		return null
	return _spawn_hitbox(
		"AttackHitboxShockwave",
		16,
		stats.shockwave_damage,
		stats.shockwave_kind,
		stats.shockwave_hitbox_size,
		stats.shockwave_hitbox_offset,
		stats.shockwave_active_s,
	)


## 石弹（projectile，不可格挡不可弹反）：collision_layer 32 = projectile（layer 6）。
## M3 不模拟飞行，判定盒即弹体；M4 泣石像接入时改为挂到 Projectile 场景上。
func stone() -> HitboxRes:
	if not _can_attack():
		return null
	return _spawn_hitbox(
		"AttackHitboxStone",
		32,
		stats.stone_damage,
		stats.stone_kind,
		stats.stone_hitbox_size,
		stats.stone_hitbox_offset,
		stats.stone_active_s,
	)


## 弹反硬直（C12/C14，RK-028 消费者）：玩家 _resolve_parry 调本方法，时长由 .tres 传入。
func stagger(duration: float) -> void:
	_stagger_remaining = maxf(_stagger_remaining, duration)
	print("[mossguard] combat event=stagger duration=%.2f" % duration)


## 招式阶段纯函数（M3 批 6，与 player.is_active_window 同层）：0=前摇 1=active 2=后摇 3=结束；
## 边界下沿含、上沿不含。M4 AI 用同一函数驱动三阶段，不重写时间判定。
static func attack_phase(elapsed: float, windup_s: float, active_s: float, recover_s: float) -> int:
	if elapsed < windup_s:
		return 0
	if elapsed < windup_s + active_s:
		return 1
	if elapsed < windup_s + active_s + recover_s:
		return 2
	return 3


## 生成一个被动攻击框（monitoring=false / monitorable=true），立刻 active 并登记回收。
func _spawn_hitbox(
	hitbox_name: String,
	layer: int,
	damage: int,
	kind: String,
	size: Vector2i,
	offset: Vector2i,
	active_s: float,
) -> HitboxRes:
	var hitbox: HitboxRes = HitboxRes.new()
	hitbox.name = hitbox_name
	hitbox.collision_layer = layer
	hitbox.collision_mask = 0  # 被动攻击框：由玩家 Hurtbox 检测，本框不扫任何层
	hitbox.damage = damage
	hitbox.kind = kind
	hitbox.knockback = stats.knockback
	hitbox.attacker_path = NodePath("..")
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(size)
	shape.shape = rect
	shape.position = Vector2(offset)
	hitbox.add_child(shape)
	add_child(hitbox)
	_live_hitboxes.append({"node": hitbox, "elapsed": 0.0, "active_s": active_s})
	return hitbox
