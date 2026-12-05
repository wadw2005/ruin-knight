extends Area2D
## 受击框组件（M3 批 2）：主动检测攻击框（monitoring=true），把 (damage, kind)
## 转交给角色根的 take_hit()。本组件不扣血、不改血量——扣血唯一在 HealthComponent。

## kind 允许集唯一来源：scripts/shared/combat_consts.gd
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")

## 角色根（默认父节点）：须实现 take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0)。
@export var target_path: NodePath = NodePath("..")

## 死亡等终态禁用受击盒：先置即时标志（回调内立刻不再转发），monitoring 用 deferred 落盘，
## 避免在物理回调栈内改 Area2D 状态触发「Function blocked during in/out signal」。
var _disabled: bool = false


func set_disabled(disabled: bool) -> void:
	if _disabled == disabled:
		return
	_disabled = disabled
	set_deferred("monitoring", not disabled)


func is_disabled() -> bool:
	return _disabled


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if _disabled:
		return
	if not area.has_method("get_damage") or not area.has_method("get_kind"):
		return
	var target: Node = get_node_or_null(target_path)
	if target == null or not target.has_method("take_hit"):
		return
	## kind 白名单：空串/拼写错误（如 horizonal）在记账前拒绝，避免消费掉一次挥击
	var kind: String = area.get_kind()
	if not CombatConsts.KINDS.has(kind):
		push_error("[hurtbox] invalid_kind kind=%s" % kind)
		return
	## 先预检、后结算：目标无敌/已死时 take_hit 返回 false，不消费这次挥击
	if area.has_method("register_hit"):
		if not area.has_method("can_hit") or not area.can_hit(target):
			return
	var knockback: float = 0.0
	if area.has_method("get_knockback"):
		knockback = area.get_knockback()
	## source 取攻击者根而不是 Hitbox：日志/硬直/击退方向都需要敌人根。
	## 没有 get_attacker 的旧实现（含测试假框）退回 area，保持兼容。
	var source: Node = area
	if area.has_method("get_attacker"):
		var attacker: Node = area.get_attacker()
		if attacker != null:
			source = attacker
	var applied: Variant = target.take_hit(area.get_damage(), kind, source, knockback)
	if not bool(applied):
		return
	## 只有实际命中才记账，避免无敌/已死目标吃掉 once_per_swing 窗口
	if area.has_method("register_hit"):
		area.register_hit(target)
