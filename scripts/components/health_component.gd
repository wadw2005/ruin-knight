extends Node
## 受击数据组件（M3 批 2，P3 裁定）：血量 / 无敌计时 / 治疗。
## 数值只读 stats 资源（鸭子类型：player_tuning.tres / mossguard_stats.tres 均可用），
## 本脚本不保存任何血量或无敌时长常量。扣血唯一入口：apply_damage()。

signal damaged(amount: int, current: int)
signal health_changed(current: int, max_hp: int)
signal died

## 角色数值资源：需提供 get("max_hp")；可选 get("hurt_invuln")（缺省视为 0，无无敌）。
@export var stats: Resource

var _hp: int = 0
var _invuln_timer: float = 0.0
var _invuln_time: float = 0.0


## 截断取整（floor）：C06 约定 actual = int(damage × block_damage_mult)，18×0.20→3。
static func reduce_damage(damage: int, mult: float) -> int:
	return int(float(damage) * mult)


func _ready() -> void:
	if stats == null:
		return
	## Godot 4 的 Object.get() 只收一个参数（无默认值），缺键返回 null
	var hp_val: Variant = stats.get("max_hp")
	if hp_val != null:
		_hp = int(hp_val)
	var invuln: Variant = stats.get("hurt_invuln")
	if invuln != null:
		_invuln_time = float(invuln)


func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)


## 扣血（伤害唯一入口）：无敌中或已死返回 0；否则按 mult 截断扣血并刷新无敌。
func apply_damage(damage: int, mult: float = 1.0) -> int:
	if _invuln_timer > 0.0 or _hp <= 0:
		return 0
	var actual: int = reduce_damage(damage, mult)
	if actual <= 0:
		return 0
	_hp = maxi(_hp - actual, 0)
	_invuln_timer = _invuln_time
	damaged.emit(actual, _hp)
	health_changed.emit(_hp, max_hp())
	if _hp <= 0:
		died.emit()
	return actual


func heal(amount: int) -> void:
	if amount <= 0 or _hp >= max_hp():
		return
	_hp = mini(_hp + amount, max_hp())
	health_changed.emit(_hp, max_hp())


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0


func current_hp() -> int:
	return _hp


func max_hp() -> int:
	if stats == null:
		return 0
	var hp_val: Variant = stats.get("max_hp")
	if hp_val == null:
		return 0
	return int(hp_val)
