extends Node
## 受击数据组件（M3 批 2，P3 裁定）：血量 / 无敌计时 / 治疗。
## 数值只读 stats 资源（鸭子类型：player_tuning.tres / mossguard_stats.tres 均可用），
## 本脚本不保存任何血量或无敌时长常量。扣血唯一入口：apply_damage()。

signal damaged(amount: int, current: int)
signal health_changed(current: int, max_hp: int)
signal died

## 角色数值资源：需提供 get("max_hp")；可选 get("hurt_invuln")（缺省视为 0，无无敌）。
## 运行期替换请调用 set_stats()；直接赋值 stats 不会刷新缓存的 _max_hp。
@export var stats: Resource

var _hp: int = 0
var _max_hp: int = 0
var _invuln_timer: float = 0.0
var _invuln_time: float = 0.0
var _valid: bool = false


## 截断取整（floor）：C06 约定 actual = int(damage × block_damage_mult)，18×0.20→3。
static func reduce_damage(damage: int, mult: float) -> int:
	return int(float(damage) * mult)


## 初始化即校验：stats 缺失/max_hp<=0/hurt_invuln<0 时 _valid=false，
## 后续扣血/治疗全部拒绝（fail-closed，不把 0 当合法血量静默放行）。
func _ready() -> void:
	_valid = false
	if not _apply_stats(stats):
		return
	_hp = _max_hp


## 校验并应用 stats；全部校验通过后才写字段，失败保留旧状态。
func _apply_stats(new_stats: Resource) -> bool:
	if new_stats == null:
		push_error("[health] stats_missing")
		return false
	## Godot 4 的 Object.get() 只收一个参数（无默认值），缺键返回 null
	var hp_val: Variant = new_stats.get("max_hp")
	if hp_val == null or int(hp_val) <= 0:
		push_error("[health] max_hp_invalid value=%s" % str(hp_val))
		return false
	var invuln: Variant = new_stats.get("hurt_invuln")
	var invuln_time: float = 0.0
	if invuln != null:
		invuln_time = float(invuln)
		if invuln_time < 0.0:
			push_error("[health] hurt_invuln_invalid value=%s" % str(invuln))
			return false
	stats = new_stats
	_max_hp = int(hp_val)
	_invuln_time = invuln_time
	_valid = true
	return true


## 运行期替换 stats：成功刷新 max_hp/hurt_invuln，并把当前 hp 夹到新上限。
## 无效 stats 返回 false，保留旧 stats 与旧血量；调用方必须处理 false。
func set_stats(new_stats: Resource) -> bool:
	var old_max: int = _max_hp
	var old_hp: int = _hp
	if not _apply_stats(new_stats):
		return false
	if _hp > _max_hp:
		_hp = _max_hp
	if _invuln_timer > _invuln_time:
		_invuln_timer = _invuln_time
	if _hp != old_hp or _max_hp != old_max:
		health_changed.emit(_hp, _max_hp)
	return true


func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)


## 扣血（伤害唯一入口）：组件未通过初始化、无敌中或已死返回 0；
## 否则按 mult 截断扣血并刷新无敌。
## apply_invuln：扣血后是否进入受击无敌（hurt_invuln）。
## 默认 true（受击路径）；格挡减伤传 false——格挡是持续防御，吃 20% 伤害后
## 不得进入 0.90s 无敌，否则连扫第二刀被无敌吞掉、格挡/弹反失效（M3 批 3）。
func apply_damage(damage: int, mult: float = 1.0, apply_invuln: bool = true) -> int:
	if not _valid or _invuln_timer > 0.0 or _hp <= 0:
		return 0
	var actual: int = reduce_damage(damage, mult)
	if actual <= 0:
		return 0
	## M3-14：致命伤返回实际扣血量（min(actual, _hp)），damaged.amount 同步；溢出部分不返回
	var applied: int = mini(actual, _hp)
	_hp -= applied
	if apply_invuln:
		_invuln_timer = _invuln_time
	damaged.emit(applied, _hp)
	health_changed.emit(_hp, _max_hp)
	if _hp <= 0:
		died.emit()
	return applied


## 治疗（M3-15）：死亡（_hp<=0）后不可回血；重生不走本函数（见 revive_full）。
func heal(amount: int) -> void:
	if not _valid or amount <= 0 or _hp <= 0 or _hp >= _max_hp:
		return
	_hp = mini(_hp + amount, _max_hp)
	health_changed.emit(_hp, _max_hp)


## 重生/复位专用满血入口（M4 批 4 RK-034）：与 heal 分离——heal 在 _hp<=0 时拒绝（M3-15），
## 这里允许从 0 回到满血。无敌计时覆盖写入（不与旧残窗取 max），0 表示清掉残窗。
func revive_full(invuln_s: float = 0.0) -> void:
	if not _valid:
		return
	_hp = _max_hp
	_invuln_timer = maxf(invuln_s, 0.0)
	health_changed.emit(_hp, _max_hp)


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0


## 组件是否通过初始化校验；false 时 apply_damage/heal 均为 no-op。
func is_valid() -> bool:
	return _valid


func current_hp() -> int:
	return _hp


func max_hp() -> int:
	return _max_hp
