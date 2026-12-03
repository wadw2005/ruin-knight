extends Node2D
## RK-010 灰盒测试房：地形全部来自 data/levels/test_room_layout.tres（GX-10 / BUG-019 / BUG-085）。
## 脚本里不再有硬编码块坐标与配色：段位置、尺寸、kind、hole、灰盒色都读 .tres。
## 坑段（hole = true）只画深色竖井、不建碰撞——它是真的洞，掉下去由 fall_limit 判重生。
## hole 与 kind 正交：坑的 kind 仍是 ground，物理由 hole 表达（BUG-100）。

const LayoutRes := preload("res://scripts/resources/level_layout.gd")
const SegmentRes := preload("res://scripts/resources/level_segment.gd")

## 房间尺寸、出生点、坠落线、地形段、配色都读自己的数据：测试房不是 L1，不借 L1 的数值。
@export var layout: LayoutRes = preload("res://data/levels/test_room_layout.tres")

@onready var _player: CharacterBody2D = $Player
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	if layout == null:
		push_error("[level] missing_layout name=test_room")
		return
	var missing: PackedStringArray = layout.missing_debug_colors()
	if not missing.is_empty():
		push_error("[level] bad_layout id=test_room missing=%s" % ",".join(missing))
		return
	if layout.segments.is_empty():
		push_error("[level] no_segments name=test_room")
		return
	## 背景色是测试房自铺的，不再是全局必填（BUG-100）——这里自己校验。
	if layout.debug_backdrop.a <= 0.0:
		push_error("[level] bad_layout id=test_room missing=debug_backdrop")
		return
	_build_backdrop()
	var pit_width: float = 0.0
	for segment: SegmentRes in layout.segments:
		if segment.hole:
			pit_width += segment.rect.size.x
			_build_pit(segment)
		else:
			_build_block(segment)
	_player.global_position = layout.player_spawn
	_camera.set("target", _player)
	_camera.set("room_width", layout.level_width)
	_camera.set("room_height", layout.room_height)
	_camera.global_position = Vector2(160.0, layout.room_height * 0.5)
	print("[level] ready name=test_room width=%.0f pit=%.0f" % [layout.level_width, pit_width])


func _physics_process(_delta: float) -> void:
	if layout == null:
		return
	if _player.global_position.y > layout.fall_limit:
		print("[level] respawn reason=fell x=%.1f" % layout.player_spawn.x)
		_player.global_position = layout.player_spawn
		_player.call("reset_motion_state")
		_camera.call("reset_look_ahead")


## 背景：整块房间底色（与灰盒色同源，换皮时改 .tres 即可）。
func _build_backdrop() -> void:
	var room_w: float = layout.level_width
	var room_h: float = layout.room_height
	var backdrop: Polygon2D = Polygon2D.new()
	backdrop.color = layout.debug_backdrop
	backdrop.polygon = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(room_w, 0.0),
		Vector2(room_w, room_h),
		Vector2(0.0, room_h)
	])
	backdrop.z_index = -10
	add_child(backdrop)


## 实体段：StaticBody2D + 同形状色块；颜色按 kind 从 .tres 取（未知 kind 回退地面色并告警）。
## 只要 hole = false 就走这里，坑不会进来（BUG-100）。
func _build_block(segment: SegmentRes) -> void:
	var size: Vector2 = segment.rect.size
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = segment.rect.position + size * 0.5
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	body.add_child(shape_node)
	var visual: Polygon2D = Polygon2D.new()
	visual.color = layout.debug_color_for(segment.kind)
	visual.polygon = _local_rect_polygon(size)
	body.add_child(visual)
	add_child(body)


## 坑段：只有深色竖井，没有碰撞体（BUG-085：旧版这里放了实心块，掉坑永远掉不下去）。
## 竖井画在背景之上（z = -1）、玩家之下；多边形用父节点局部坐标，位置只在父节点设一次。
func _build_pit(segment: SegmentRes) -> void:
	var pit: Polygon2D = Polygon2D.new()
	pit.color = layout.debug_color_for_hole()
	pit.polygon = _local_rect_polygon(segment.rect.size)
	pit.position = segment.rect.position + segment.rect.size * 0.5
	pit.z_index = -1
	add_child(pit)


## 以中心为原点的矩形多边形（像素坐标；父节点负责平移）。
func _local_rect_polygon(size: Vector2) -> PackedVector2Array:
	var half: Vector2 = size * 0.5
	return PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y)
	])
