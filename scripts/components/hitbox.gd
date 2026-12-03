extends Area2D
## 攻击框组件（M3 批 2）：只带伤害数据，不主动判定（monitoring=false 被动）。
## 由受击框 Hurtbox 检测后转交角色 take_hit；命中簿记（once_per_swing）批 5/6 才消费。

signal hit_landed(target: Node)

## 伤害（点）
@export var damage: int = 0
## 攻击种类（horizontal/vertical/projectile，敌人侧，RK-029）
@export var kind: String = ""
## 命中后施加给目标的击退速度（px/s）
@export var knockback: float = 0.0
## 同一次挥击是否只命中同一目标一次
@export var once_per_swing: bool = true
## 攻击者根（用于日志/硬直/击退方向）；空则取场景 owner，再退回父节点。
@export var attacker_path: NodePath = NodePath("")

var _hit_ids: Dictionary = {}


func _ready() -> void:
	monitoring = false
	monitorable = true


func get_damage() -> int:
	return damage


func get_kind() -> String:
	return kind


func get_knockback() -> float:
	return knockback


## 攻击者根：优先 attacker_path，其次场景 owner，最后父节点。
## 批 6 敌人攻击框默认位于敌人场景，owner 即敌人根；动态框可显式设 attacker_path。
func get_attacker() -> Node:
	if not attacker_path.is_empty():
		var node: Node = get_node_or_null(attacker_path)
		if node != null:
			return node
	if owner != null:
		return owner
	return get_parent()


## 预检：当前挥击是否还能命中该目标；只读，不记账。
func can_hit(target: Node) -> bool:
	return not once_per_swing or not _hit_ids.has(target.get_instance_id())


## 一次挥击只记一次命中：同目标重复命中返回 false（调用方据此跳过伤害）。
## 返回 true 表示本次命中已记账并发出 hit_landed。
func register_hit(target: Node) -> bool:
	if not can_hit(target):
		return false
	_hit_ids[target.get_instance_id()] = true
	hit_landed.emit(target)
	return true


func reset_swing() -> void:
	_hit_ids.clear()
