extends Node2D
## RK-010 灰盒测试房：16x16 色块、3 格坑、台阶、帧率自检。

const LayoutRes := preload("res://scripts/resources/level_layout.gd")

## 房间尺寸、出生点与坠落线读自己的数据（GX-10）：测试房不是 L1，不能借 L1 的数值。
@export var layout: LayoutRes = preload("res://data/levels/test_room_layout.tres")

const COLOR_BACKDROP: Color = Color("1a1c2c")
const COLOR_GROUND: Color = Color("4e5b6e")
const COLOR_STEP: Color = Color("6b7a8f")
const COLOR_PIT: Color = Color("333c57")

const BLOCKS: Array[Dictionary] = [
	{"x": 0.0, "y": 148.0, "w": 160.0, "h": 16.0, "kind": "ground"},
	{"x": 160.0, "y": 180.0, "w": 48.0, "h": 16.0, "kind": "pit"},
	{"x": 208.0, "y": 148.0, "w": 432.0, "h": 16.0, "kind": "ground"},
	{"x": 256.0, "y": 132.0, "w": 64.0, "h": 16.0, "kind": "step"},
	{"x": 320.0, "y": 116.0, "w": 64.0, "h": 32.0, "kind": "step"}
]

@onready var _player: CharacterBody2D = $Player
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	_build_backdrop()
	for block: Dictionary in BLOCKS:
		_build_block(block)
	_player.global_position = layout.player_spawn
	_camera.set("target", _player)
	_camera.set("room_width", layout.level_width)
	_camera.set("room_height", layout.room_height)
	_camera.global_position = Vector2(160.0, layout.room_height * 0.5)
	print("[level] ready name=test_room width=%.0f pit=48" % layout.level_width)


func _physics_process(_delta: float) -> void:
	if _player.global_position.y > layout.fall_limit:
		print("[level] respawn reason=fell x=%.1f" % layout.player_spawn.x)
		_player.global_position = layout.player_spawn
		_player.velocity = Vector2.ZERO
		_camera.call("reset_look_ahead")


func _build_backdrop() -> void:
	var room_w: float = layout.level_width
	var room_h: float = layout.room_height
	var backdrop: Polygon2D = Polygon2D.new()
	backdrop.color = COLOR_BACKDROP
	backdrop.polygon = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(room_w, 0.0),
		Vector2(room_w, room_h),
		Vector2(0.0, room_h)
	])
	backdrop.z_index = -10
	add_child(backdrop)


func _build_block(block: Dictionary) -> void:
	var x: float = block["x"]
	var y: float = block["y"]
	var w: float = block["w"]
	var h: float = block["h"]
	var kind: String = block["kind"]
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x + w * 0.5, y + h * 0.5)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape_node.shape = rect
	body.add_child(shape_node)
	var visual: Polygon2D = Polygon2D.new()
	visual.color = COLOR_PIT if kind == "pit" else (COLOR_STEP if kind == "step" else COLOR_GROUND)
	visual.polygon = PackedVector2Array([
		Vector2(-w * 0.5, -h * 0.5),
		Vector2(w * 0.5, -h * 0.5),
		Vector2(w * 0.5, h * 0.5),
		Vector2(-w * 0.5, h * 0.5)
	])
	body.add_child(visual)
	add_child(body)
