extends Node2D
## 手感测试场（feel_test）：40 格平地、1–5 格刻度柱、2/3/4 格坑、3 格台阶、3 格低天花板。
## 地图全部程序化生成（与 test_room.gd 一致的灰盒做法），不在此写任何手感数值。

const TILE: float = 16.0
const ROOM_WIDTH: float = 1456.0
const GROUND_TOP: float = 160.0
const SPAWN: Vector2 = Vector2(24.0, 160.0)

const LayoutRes := preload("res://scripts/resources/level_layout.gd")

## 房间高度与坠落线不在这里写第二份：手感场要和 L1 用同一组房间度量（GX-10）。
## 横向宽度仍是本场景自己的几何（40 格 + 刻度柱 + 3 个坑），不从 L1 借。
@export var layout: LayoutRes = preload("res://data/levels/l1_layout.tres")

const COLOR_BACKDROP: Color = Color("1a1c2c")
const COLOR_GROUND: Color = Color("4e5b6e")
const COLOR_STEP: Color = Color("6b7a8f")
const COLOR_PIT: Color = Color("333c57")
const COLOR_PILLAR: Color = Color("94b0c2")
const COLOR_TEXT: Color = Color("94b0c2")
const COLOR_NUMBER: Color = Color("ef7d57")
const COLOR_GRID: Color = Color(1.0, 1.0, 1.0, 0.04)

## 地面段 [起点 x, 终点 x]，坑为段间缺口。
const GROUND_SPANS: Array[Vector2] = [
	Vector2(0.0, 848.0),
	Vector2(880.0, 928.0),
	Vector2(976.0, 1024.0),
	Vector2(1088.0, ROOM_WIDTH),
]
## 坑 [起点 x, 终点 x, 宽度格数]。
const PITS: Array[Vector3] = [
	Vector3(848.0, 880.0, 2.0),
	Vector3(928.0, 976.0, 3.0),
	Vector3(1024.0, 1088.0, 4.0),
]

@onready var _player: CharacterBody2D = $Player
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	_build_backdrop()
	_build_grid()
	for span: Vector2 in GROUND_SPANS:
		_build_block(span.x, span.y, GROUND_TOP, 40.0, COLOR_GROUND)
	for pit: Vector3 in PITS:
		_build_pit_visual(pit.x, pit.y)
		_add_label("%d 格坑" % int(pit.z), Vector2((pit.x + pit.y) * 0.5 - 10.0, GROUND_TOP + 4.0), COLOR_TEXT)
	_build_pillars()
	_build_stairs()
	_build_low_ceiling()
	_add_label("40 格平地", Vector2(8.0, GROUND_TOP - 12.0), COLOR_TEXT)
	_add_label("刻度 1格=16px", Vector2(8.0, GROUND_TOP + 4.0), COLOR_TEXT)

	_player.global_position = SPAWN
	_camera.set("target", _player)
	_camera.set("room_width", ROOM_WIDTH)
	_camera.set("room_height", layout.room_height)
	_camera.global_position = Vector2(160.0, layout.room_height * 0.5)
	print("[level] ready name=feel_test width=%.0f pillars=5 pits=3 stairs=3 ceiling=3" % ROOM_WIDTH)


func _physics_process(_delta: float) -> void:
	if _player.global_position.y > layout.fall_limit:
		print("[level] respawn reason=fell x=%.1f" % SPAWN.x)
		_player.global_position = SPAWN
		_player.call("reset_motion_state")
		_camera.call("reset_look_ahead")


func _build_backdrop() -> void:
	var room_h: float = layout.room_height
	var backdrop: Polygon2D = Polygon2D.new()
	backdrop.color = COLOR_BACKDROP
	backdrop.polygon = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(ROOM_WIDTH, 0.0),
		Vector2(ROOM_WIDTH, room_h),
		Vector2(0.0, room_h)
	])
	backdrop.z_index = -20
	add_child(backdrop)


func _build_grid() -> void:
	var room_h: float = layout.room_height
	var columns: int = int(ceilf(ROOM_WIDTH / TILE))
	for i: int in range(columns + 1):
		var x: float = float(i) * TILE
		_add_grid_line(Vector2(x, 0.0), Vector2(x, room_h))
	var rows: int = int(ceilf(room_h / TILE))
	for i: int in range(rows + 1):
		var y: float = float(i) * TILE
		_add_grid_line(Vector2(0.0, y), Vector2(ROOM_WIDTH, y))


func _add_grid_line(from: Vector2, to: Vector2) -> void:
	var line: Line2D = Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 1.0
	line.default_color = COLOR_GRID
	line.z_index = -15
	add_child(line)


func _build_pillars() -> void:
	for i: int in range(5):
		var x: float = 656.0 + float(i) * 32.0
		var height: float = float(i + 1) * TILE
		_build_block(x, x + TILE, GROUND_TOP - height, height, COLOR_PILLAR)
		_add_label("%d" % (i + 1), Vector2(x + 4.0, GROUND_TOP - height - 10.0), COLOR_NUMBER)


func _build_stairs() -> void:
	for i: int in range(3):
		var x: float = 1136.0 + float(i) * TILE
		var top: float = GROUND_TOP - float(i + 1) * TILE
		_build_block(x, x + TILE, top, GROUND_TOP - top, COLOR_STEP)
	_build_block(1184.0, 1232.0, GROUND_TOP - 3.0 * TILE, 3.0 * TILE, COLOR_STEP)
	_add_label("3 格台阶", Vector2(1136.0, GROUND_TOP - 3.0 * TILE - 12.0), COLOR_TEXT)


func _build_low_ceiling() -> void:
	var top: float = GROUND_TOP - 4.0 * TILE
	_build_block(1296.0, ROOM_WIDTH, top, TILE, COLOR_STEP)
	_add_label("3 格低天花板", Vector2(1296.0, top - 12.0), COLOR_TEXT)


func _build_block(x0: float, x1: float, top: float, height: float, color: Color) -> void:
	var w: float = x1 - x0
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x0 + w * 0.5, top + height * 0.5)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, height)
	shape_node.shape = rect
	body.add_child(shape_node)
	var visual: Polygon2D = Polygon2D.new()
	visual.color = color
	visual.polygon = PackedVector2Array([
		Vector2(-w * 0.5, -height * 0.5),
		Vector2(w * 0.5, -height * 0.5),
		Vector2(w * 0.5, height * 0.5),
		Vector2(-w * 0.5, height * 0.5)
	])
	body.add_child(visual)
	add_child(body)


## 坑只画不建碰撞（BUG-087）：坑底若建实心块，玩家停在 y≈176，永远到不了 fall_limit=260，
## 重生分支不可达。视觉从 GROUND_TOP 画到房间底，z=-1 压在网格之上、地面块之下。
func _build_pit_visual(x0: float, x1: float) -> void:
	var bottom: float = layout.room_height
	var visual: Polygon2D = Polygon2D.new()
	visual.color = COLOR_PIT
	visual.z_index = -1
	visual.polygon = PackedVector2Array([
		Vector2(x0, GROUND_TOP),
		Vector2(x1, GROUND_TOP),
		Vector2(x1, bottom),
		Vector2(x0, bottom)
	])
	add_child(visual)


func _add_label(text: String, pos: Vector2, color: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", color)
	label.position = pos
	add_child(label)
