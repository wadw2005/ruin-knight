extends Area2D
## 受击框组件（M3 批 2）：主动检测攻击框（monitoring=true），把 (damage, kind)
## 转交给角色根的 take_hit()。本组件不扣血、不改血量——扣血唯一在 HealthComponent。

## 角色根（默认父节点）：须实现 take_hit(damage: int, kind: String)。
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
	target.take_hit(area.get_damage(), area.get_kind())
