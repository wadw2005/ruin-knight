extends Resource
## 一关的全部数据：地形段 / 区域 / 道具摆放 / 皮肤。改关卡只改这份 .tres。
## 不使用 class_name：项目内跨文件引用统一走 preload。

const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")
const TileSkinRes := preload("res://scripts/resources/tile_skin.gd")

@export_group("关卡")
## 关卡 id（日志用，如 "l1_graybox"）。
@export var level_name: String = ""
## 房间宽度（像素），相机横向限制跟着走。
@export var level_width: float = 3200.0
## 房间高度（像素）。
@export var room_height: float = 180.0
## 出生点（像素）。
@export var player_spawn: Vector2 = Vector2(24.0, 148.0)
## 坠落判定线（像素）：玩家 y 超过它算掉坑。
@export var fall_limit: float = 260.0

@export_group("外观")
## 地形皮肤；为空则只画灰盒色块。
@export var tile_skin: TileSkinRes

@export_group("内容")
## 地形段。
@export var segments: Array[LevelSegmentRes] = []
## 区域。
@export var zones: Array[LevelZoneRes] = []
## 道具摆放。
@export var props: Array[PropPlacementRes] = []
