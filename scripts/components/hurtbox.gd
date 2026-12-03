extends Area2D
## 受击框组件（M3 批 2）：主动检测攻击框（monitoring=true），把 (damage, kind)
## 转交给角色根的 take_hit()。本组件不扣血、不改血量——扣血唯一在 HealthComponent。

## kind 允许集唯一来源：scripts/shared/combat_consts.gd
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")

## 角色根（默认父节点）：须实现 take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0)。
@export var target_path: NodePath = NodePath("..")


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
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
	## once_per_swing 记账在 Hitbox：同一次挥击的重复 overlap 在这里被挡掉
	if area.has_method("register_hit") and not area.register_hit(target):
		return
	var knockback: float = 0.0
	if area.has_method("get_knockback"):
		knockback = area.get_knockback()
	target.take_hit(area.get_damage(), kind, area, knockback)
