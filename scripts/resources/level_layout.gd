extends Resource
## 一关的全部数据：地形段 / 区域 / 道具摆放 / 皮肤。改关卡只改这份 .tres。
## 不使用 class_name：项目内跨文件引用统一走 preload。

const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")

@export_group("关卡")
## 房间宽度（像素），相机横向限制跟着走。0 = 未配置，加载时报错（不静默套用别关的数值）。
@export var level_width: float = 0.0
## 房间高度（像素）。0 = 未配置，加载时报错。
@export var room_height: float = 0.0
## 出生点（像素）。零向量 = 未配置，加载时报错。
@export var player_spawn: Vector2 = Vector2.ZERO
## 坠落判定线（像素）：玩家 y 超过它算掉坑。0 = 未配置，加载时报错。
@export var fall_limit: float = 0.0

@export_group("灰盒配色")
## art_skin = false 时的地形段纯色，按 kind 取用（地面 / 台阶 / 平台 / 天花板）。
@export var debug_ground: Color = Color("4e5b6e")
@export var debug_step: Color = Color("6b7a8f")
@export var debug_platform: Color = Color("8b9bb4")
@export var debug_ceiling: Color = Color("2f3542")

@export_group("美术皮肤")
## 瓦片配色（RK-023）。warm = 原暖棕瓦片，Boss 关保留橙色地形；cold = 冷石灰庭院瓦片，室外关（L1 / L2）使用。
## 缺省 warm：新关卡什么都不写就是暖色，只有明确要冷色的关才填 cold。
@export var tile_palette: String = "warm"


@export_group("内容")
## 地形段。
@export var segments: Array[LevelSegmentRes] = []
## 区域。
@export var zones: Array[LevelZoneRes] = []
## 道具摆放。
@export var props: Array[PropPlacementRes] = []


## 灰盒纯色：按地形段 kind 取用，未知 kind 回退到地面色并告警一次（GX-15：静默降级会藏住拼写错误）。
var _warned_kinds: PackedStringArray = PackedStringArray()


func debug_color_for(kind: String) -> Color:
	match kind:
		"ground":
			return debug_ground
		"step":
			return debug_step
		"platform":
			return debug_platform
		"ceiling":
			return debug_ceiling
		_:
			if not _warned_kinds.has(kind):
				_warned_kinds.append(kind)
				push_warning("[level] unknown_segment_kind kind=%s fallback=ground" % kind)
			return debug_ground
