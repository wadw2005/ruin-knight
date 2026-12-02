extends Node2D
## 批 5 t73：l2_temple 场景 golden 数值指标（场景自身数据推导，只读不改玩法）。
## 指标格式遵循 compare_golden 口径（[tag] key=数值）：行首 tag + 非数值判别键 + 数值键。
## 只在自身作为主场景运行时打印（tests/tile_palette_test.gd 会实例化本场景，
## 当前场景根是测试场景，不打印，避免向其它 golden 日志泄漏指标）。

const GROUND_NODE: String = "Ground"


func _ready() -> void:
	if get_tree().current_scene != self:
		return
	var tiles: int = 0
	var ground: TileMapLayer = get_node_or_null(GROUND_NODE) as TileMapLayer
	if ground != null:
		tiles = ground.get_used_cells().size()
	var spawns: int = 0
	for child: Node in get_children():
		if String(child.name).begins_with("Spawn") or child.is_in_group("spawn"):
			spawns += 1
	print("[l2_temple] subject=tiles tiles=%d spawns=%d" % [tiles, spawns])
