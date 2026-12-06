extends Area2D
## 回血泉（RK-034，M4 批 4）：一次性回满血量；满血进入不消耗（开发文档 §5.6）。
## 触发盒尺寸/偏移与压暗色调全部来自 data/props/heal_fountain.tres（prop_def），脚本零硬编码。
## 视觉节点由 graybox_level 的 _add_marker 生成（换皮贴图或灰盒色块），本脚本只在用掉后压暗。

const PropDefRes := preload("res://scripts/resources/prop_def.gd")

var _prop: PropDefRes
var _player: Node2D
var _visual: CanvasItem
var _used: bool = false


## 由关卡在 add_child 前调用：装配触发盒并连 body_entered。
## visual 是 props 的显示节点（Sprite2D / Polygon2D），用 self_modulate 压暗不叠加父级。
func configure(prop: PropDefRes, player: Node2D, visual: CanvasItem) -> void:
	_prop = prop
	_player = player
	_visual = visual
	## Layer 7 = trigger（GDD:155），mask 只检测玩家（layer 2）。
	collision_layer = 64
	collision_mask = 2
	monitorable = false
	monitoring = true
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = prop.trigger_size
	shape_node.shape = rect
	add_child(shape_node)
	body_entered.connect(_on_body_entered)
	if _visual != null:
		_visual.self_modulate = Color(1, 1, 1, 1)


## 真正回血才消耗：满血进入只打纯字符串日志，不置 used、不改视觉、不关 monitoring。
func _on_body_entered(body: Node2D) -> void:
	if _used or body != _player or _player == null:
		return
	if not _player.has_method("heal_full"):
		return
	if not bool(_player.call("heal_full")):
		print("[level] heal_spring event=full")
		return
	_used = true
	set_deferred("monitoring", false)
	if _visual != null and _prop != null:
		_visual.self_modulate = _prop.used_modulate
	print("[level] heal_spring event=used")


## 探针查询；死亡重生不回滚（GDD:537 已拾取不回滚）。
func is_used() -> bool:
	return _used
