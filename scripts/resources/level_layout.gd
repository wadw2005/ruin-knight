extends Resource
## 一关的全部数据：地形段 / 区域 / 道具摆放 / 皮肤。改关卡只改这份 .tres。
## 不使用 class_name：项目内跨文件引用统一走 preload。

const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")

@export_group("关卡")
## 房间宽度（像素），相机横向限制跟着走。0 = 未配置，加载时报错（不静默套用别关的数值）。
## @required
@export var level_width: float = 0.0
## 房间高度（像素）。0 = 未配置，加载时报错。
## @required
@export var room_height: float = 0.0
## 出生点（像素）。零向量 = 未配置，加载时报错。
## @required
@export var player_spawn: Vector2 = Vector2.ZERO
## 坠落判定线（像素）：玩家 y 超过它算掉坑。0 = 未配置，加载时报错。
## @required
@export var fall_limit: float = 0.0

@export_group("灰盒配色")
## art_skin = false 时的地形段纯色，按 kind 取用（地面 / 台阶 / 平台 / 天花板 / 坑）。
## 全透明 = 未配置：灰盒模式缺色由 missing_debug_colors() 报错（BUG-017）。
## @required
@export var debug_ground: Color = Color(0, 0, 0, 0)
## @required
@export var debug_step: Color = Color(0, 0, 0, 0)
## @required
@export var debug_platform: Color = Color(0, 0, 0, 0)
## @required
@export var debug_ceiling: Color = Color(0, 0, 0, 0)
## 坑（可坠落竖井）的纯色；test_room 用它画深色竖井。
## @required
@export var debug_pit: Color = Color(0, 0, 0, 0)
## 关卡背景色（Camera2D 背后的整块底色）；灰盒与换皮共用。
## @required
@export var debug_backdrop: Color = Color(0, 0, 0, 0)

@export_group("美术皮肤")
## 瓦片配色（RK-023）。warm = 原暖棕瓦片，Boss 关保留橙色地形；cold = 冷石灰庭院瓦片，室外关（L1 / L2）使用。
## 加了 @required 后不再有「缺省 warm」：每份 .tres 都必须显式写 warm 或 cold（BUG-092）。
## @required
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


## 灰盒模式下缺色的字段名（空数组 = 完整）。只在 art_skin == false 时有意义。
func missing_debug_colors() -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	for field: String in ["debug_ground", "debug_step", "debug_platform",
			"debug_ceiling", "debug_pit", "debug_backdrop"]:
		var color: Color = get(field)
		if color.a <= 0.0:
			missing.append(field)
	return missing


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
		"pit":
			return debug_pit
		_:
			if not _warned_kinds.has(kind):
				_warned_kinds.append(kind)
				push_warning("[level] unknown_segment_kind kind=%s fallback=ground" % kind)
			return debug_ground
