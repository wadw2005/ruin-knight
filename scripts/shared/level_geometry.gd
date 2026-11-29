extends RefCounted
## 关卡几何语义的唯一来源：玩家包围盒、可站立判定、重生点回退。
##
## 为什么单独成文件：运行时（scripts/levels/graybox_level.gd）与静态门禁
## （tools/level_data_check.gd）必须共用同一套判据——重生点 / 出生点只要落在实体段里，
## 玩家会被反复传送回同一个非法位置造成软锁，而任何一侧各写一份判据都会重新引入
## CAND-2-03 的静默分叉（运行时放不下的位置、门禁却说数据合法）。
## 统一走 preload 引用，不使用 class_name（与项目内其他脚本一致）。

## 与 scenes/player.tscn 的 CollisionShape2D（8x14，中心 (0,-7)）保持一致：
## 脚底 = 节点 y，左右各 4 px。玩家碰撞盒改尺寸时这里必须同步（respawn_fallback 探针会判）。
const PLAYER_HALF_WIDTH: float = 4.0
const PLAYER_HEIGHT: float = 14.0
## 与 scenes/player.tscn 的 CharacterBody2D.floor_snap_length 一致：脚底下方 4 px
## 内有地面就算站得住；判得比引擎严会把正常贴地误判成悬空。
const FLOOR_SNAP: float = 4.0
## 回退扫描：沿 x 轴先右后左、8 px 一步、最多 ±64 px。
## 8 px = 玩家半宽 x 2，保证至少跨过一整块包围盒；64 px 覆盖一整个台阶宽。
const SCAN_STEP: float = 8.0
const SCAN_LIMIT: float = 64.0


## 所有实心地形段。hole 段不建碰撞（BUG-100），所以也不能站。
static func solid_rects(layout: Resource) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if layout == null:
		return rects
	for seg: Resource in layout.get("segments"):
		if seg == null or bool(seg.get("hole")):
			continue
		var rect: Rect2 = seg.get("rect")
		rects.append(rect)
	return rects


## 玩家在某个节点位置时的包围盒：脚底 = pos.y，头顶 = pos.y - 14。
static func player_aabb(pos: Vector2) -> Rect2:
	return Rect2(pos.x - PLAYER_HALF_WIDTH, pos.y - PLAYER_HEIGHT,
			PLAYER_HALF_WIDTH * 2.0, PLAYER_HEIGHT)


## 包围盒是否整个落在房间内（左右不越界、不穿地板下沿、不高于顶部）。
static func inside_room(layout: Resource, box: Rect2) -> bool:
	if layout == null:
		return false
	return box.position.x >= 0.0 and box.end.x <= float(layout.get("level_width")) \
			and box.position.y >= 0.0 and box.end.y <= float(layout.get("room_height"))


## 该位置能否站住：包围盒不与任何实心段相交，且脚底正下方 FLOOR_SNAP 内有实心段顶面。
static func can_stand(layout: Resource, pos: Vector2) -> bool:
	if layout == null:
		return false
	var box: Rect2 = player_aabb(pos)
	if not inside_room(layout, box):
		return false
	var support: bool = false
	for rect: Rect2 in solid_rects(layout):
		## include_borders = false：脚底贴地面顶边是正常站立，不算相交。
		if box.intersects(rect, false):
			return false
		var top: float = rect.position.y
		if top >= pos.y and top <= pos.y + FLOOR_SNAP \
				and rect.position.x < box.end.x and rect.end.x > box.position.x:
			support = true
	return support


## 重生点整形：能站就原样返回；否则沿 x 轴左右交替找最近能站的点；再不行退回出生点。
## 全部失败时原样返回，由调用方 push_error —— 绝不静默换到未经验证的位置。
static func resolve_respawn(layout: Resource, point: Vector2) -> Vector2:
	if can_stand(layout, point):
		return point
	var steps: int = int(SCAN_LIMIT / SCAN_STEP)
	for index: int in range(1, steps + 1):
		var delta: float = SCAN_STEP * float(index)
		if can_stand(layout, Vector2(point.x + delta, point.y)):
			return Vector2(point.x + delta, point.y)
		if can_stand(layout, Vector2(point.x - delta, point.y)):
			return Vector2(point.x - delta, point.y)
	if layout != null:
		var spawn: Vector2 = layout.get("player_spawn")
		if can_stand(layout, spawn):
			return spawn
	return point
