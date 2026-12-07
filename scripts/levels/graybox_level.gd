extends Node2D
## L1 苔痕前庭：地形段、区域、摆放、出身与坠亡线全部来自 data/levels/<关卡>_layout.tres，
## 本脚本只读数据、不写死关卡数值（宪法 §5）。换关卡 = 换场景上挂的 layout。
## art_skin 两种表现都由数据驱动：true 铺瓦片 + 贴图道具；false 画纯色灰盒块（颜色也来自 layout / prop）。

## 不使用 class_name：项目内跨文件引用统一走 preload（与 scripts/resources/ 下其余资源类一致）。
const LevelLayoutRes := preload("res://scripts/resources/level_layout.gd")
const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropDefRes := preload("res://scripts/resources/prop_def.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")
## 通关结算的标题字体（8x8 像素字体，RK-021）。
const UIFontRes := preload("res://scripts/ui/ui_font_8x8.gd")
## 几何语义（可站立 / 重生点回退）：运行时与 tools/level_data_check.gd 共用同一份判据。
const LevelGeometry := preload("res://scripts/shared/level_geometry.gd")
## 回血泉（RK-034）：一次性回满，trigger 尺寸/压暗色调全部来自 prop_def。
const HealSpringRes := preload("res://scripts/levels/heal_spring.gd")
## RK-035：L1 地形用 temple_tileset 的 Terrain 数据整块刷；碰撞仍由 _add_segment 的 StaticBody2D 提供。
const TEMPLE_TILESET: TileSet = preload("res://assets/tiles/temple/temple_tileset.tres")
## 崩台（RK-038）：16x16 薄平台瓦片，崩台自己显示/隐藏，不进 Terrain。
const TEMPLE_PLATFORM: Texture2D = preload("res://assets/tiles/temple/temple_platform_thin_16x16.png")
## 崩台行为脚本：时序/几何全部由 LevelSegment 字段与段矩形传入。
const CollapsePlatformRes := preload("res://scripts/levels/collapse_platform.gd")

## 换皮（RK-023）：true 时用瓦片铺地形视觉 + 贴图道具，碰撞仍由 StaticBody2D 提供；
## false 时画纯色灰盒块（地形色取 layout.debug_color_for()，道具色取 prop.debug_color），
## 用于排查历史遗留 / 未换皮关卡。瓦片表仍在脚本里（tile_skin 资源类未接线，已按 GX-08 删除）。
@export var art_skin: bool = false
## true 时运行时建 TileMapLayer 并用 set_cells_terrain_connect 整块刷 terrain（RK-035）；
## false 保留旧的逐段 TextureRect skin 路径（test_room / tile_palette_test 的 warm/cold 分支）。
@export var use_terrain: bool = false
## false 时敌人只实例化、不进入战斗：受击框/碰撞层关闭且不激活 AI（l1_traversal_test 用）。
@export var combat_enabled: bool = true

## 敌人唤醒的纵向容差：高台泣石像 y=84 与地面玩家 y=148 差 64 px，
## 若只按敌人自身 detect_range.y（48）判定会永不被唤醒；该常量只用于唤醒判定，不参与战斗结算。
const VERTICAL_WAKE_TOLERANCE: float = 64.0

@export var layout: LevelLayoutRes = null
## 关卡身份：存档只记这个 id（不记 .tres 路径），三关从头搭建时各场景自己填。
@export var level_id: String = "l1"

## 换皮用瓦片：L1 与 L2 共用同一套 temple 图集（RK-023）——L1 从图集里取格平铺，
## L2 用 TileMapLayer 自动拼格，两关表层像素同源，不再各用一套单张地板图。
##   ground / step 表层 ← temple_ground_atlas_4x4_{,cold_}64x64.png 的苔藓格
##   platform       ← temple_named_atlas_4x2_{,cold_}64x32.png 的薄平台格
##   填充 / 地基     ← temple_ground_atlas_4x4_{,cold_}64x64.png 的砖块格
##   ceiling        ← temple_ceiling_under_16x16.png：图集里没有「底面」格，两套配色共用同一张
## 两套配色由 layout.tile_palette 选择：warm = 原暖棕图集（Boss 关橙色地形），cold = 冷石灰图集（L1 / L2）。
## 冷色图集由 tools/recolor_tiles.py 从暖色原件派生，暖色原件不动。
const ATLAS_GROUND_WARM: Texture2D = preload("res://assets/tiles/temple/temple_ground_atlas_4x4_64x64.png")
const ATLAS_GROUND_COLD: Texture2D = preload("res://assets/tiles/temple/temple_ground_atlas_4x4_cold_64x64.png")
const ATLAS_NAMED_WARM: Texture2D = preload("res://assets/tiles/temple/temple_named_atlas_4x2_64x32.png")
const ATLAS_NAMED_COLD: Texture2D = preload("res://assets/tiles/temple/temple_named_atlas_4x2_cold_64x32.png")
const SKIN_CEILING: Texture2D = preload("res://assets/tiles/temple/temple_ceiling_under_16x16.png")
## 图集格坐标（一格 16x16，与 L2 的 temple_*_tileset.tres 指向同一批像素）。
const CELL_GROUND := Vector2i(3, 1)
const CELL_STEP := Vector2i(2, 1)
const CELL_FILL := Vector2i(3, 3)
const CELL_PLATFORM := Vector2i(2, 1)
## 地面段只有 1 格高时，向下多铺几格填充砖当地基（纯视觉，碰撞不动），
## 免得地表下方直接露出背景岩层；Boss 关暖色同样适用。
const FOUNDATION_ROWS: int = 3
const SKIN_TILE: float = 16.0
## 道具 / 检查点柱 / 终点门的绘制层（BUG-080）：背景在 -10、玩家在 0，
## 道具压到 -1 既不会被背景吞掉，也不会像之前那样盖住站在道具前的玩家。
const PROP_Z: int = -1
## 通关结算的表现参数（纯 UI，不是 gameplay 数值）。
const SETTLE_LAYER: int = 10
const SETTLE_FADE_S: float = 0.35
const SETTLE_DIM_COLOR: Color = Color(0.031, 0.043, 0.071, 0.55)

@onready var _player: CharacterBody2D = $Player
@onready var _camera: Camera2D = $Camera2D

var _checkpoint_position: Vector2 = Vector2.ZERO
var _checkpoint_count: int = 0
var _goal_reached: bool = false
var _active_zone: String = ""
var _respawn_count: int = 0
## 终点门：节点名、开门贴图、锚点全部来自摆放数据。
var _goal_node_name: String = "GoalDoor"
var _goal_open_texture: Texture2D = null
var _goal_center: Vector2 = Vector2.ZERO
## 换皮配色解析结果（warm / cold），_ready 里解一次，避免每块瓦片都重复告警。
var _cold_palette: bool = false
## 通关结算层（BUG-081）：门开后压暗画面、打出通关标题与本局统计，只建一次。
var _settlement_layer: CanvasLayer = null
## 本局开始时刻（毫秒）：结算里的用时是运行时计时，不是调参数值。
var _run_start_msec: int = 0
## 死亡重生（RK-034）：died 只置标记，延迟 respawn_delay 后再落位（不在信号回调里传送）。
var _respawn_pending: bool = false
var _respawn_timer: float = 0.0
## 本关实例化的敌人（RK-035）：只在玩家靠近时激活，combat_enabled=false 时不参与战斗。
var _spawned_enemies: Array[Node2D] = []
## 本关建造的崩台（RK-038）：重生时统一 reset_now()，防止回到空坑连续坠落。
var _collapse_platforms: Array[Node] = []


func _ready() -> void:
	if layout == null:
		push_error("[level] missing_layout id=%s" % level_id)
		return
	if not _config_ok():
		return
	_cold_palette = _resolve_cold_palette()
	_run_start_msec = Time.get_ticks_msec()
	_build_segments()
	_build_terrain()
	_build_markers()
	_build_zones()
	_build_checkpoints()
	_build_goal()
	_build_heal_springs()
	## BUG-023：未过存档点时的重生点就是关卡出生点（不是 (0,0)）；
	## 过存档点后由 _on_checkpoint_body_entered 覆盖。
	_checkpoint_position = _resolved_respawn(layout.player_spawn, "spawn")
	_player.global_position = _checkpoint_position
	## RK-034：死亡重生入口——玩家 died 信号（单一广播），关卡延迟后复活。
	if _player != null and _player.has_signal("died"):
		_player.died.connect(_on_player_died)
	_camera.set("target", _player)
	_camera.set("room_width", layout.level_width)
	_camera.set("room_height", layout.room_height)
	_camera.global_position = Vector2(_half_view_width(), layout.room_height * 0.5)
	print("[level] ready id=%s width=%.0f segments=%d checkpoints=%d art_skin=%s"
		% [level_id, layout.level_width, layout.segments.size(), _checkpoint_total(),
			"on" if art_skin else "off"])


## 关卡级配置校验（GX-04）：.tres 的默认值全是 0 / 零向量，忘写就报错，
## 而不是静默沿用 L1 的 3200x180 / (24,148) / 260 —— 那样新关卡看着能跑、其实是 L1 的骨架。
## 灰盒（art_skin = false）还要 6 个 debug 色齐全，否则色块全透明（BUG-017）。
func _config_ok() -> bool:
	var problems: PackedStringArray = PackedStringArray()
	if layout.level_width <= 0.0:
		problems.append("level_width")
	if layout.room_height <= 0.0:
		problems.append("room_height")
	if layout.fall_limit <= 0.0:
		problems.append("fall_limit")
	if layout.player_spawn == Vector2.ZERO:
		problems.append("player_spawn")
	if not art_skin:
		for field: String in layout.missing_debug_colors():
			problems.append(field)
	if not problems.is_empty():
		push_error("[level] bad_layout id=%s missing=%s" % [level_id, ",".join(problems)])
		return false
	return true


## 相机初始位置的横向基线：逻辑视口宽度的一半（320 / 2 = 160），让开场镜头贴住关卡左边界。
## 取 ProjectSettings 而不是运行时视口：窗口物理尺寸（1280x720）与逻辑宽度（320x180）是两回事。
func _half_view_width() -> float:
	var w: float = float(ProjectSettings.get_setting("display/window/size/viewport_width", 320))
	return w * 0.5


func _physics_process(delta: float) -> void:
	if layout == null or not is_instance_valid(_player):
		return
	## RK-034：死亡后先走延迟计时，期间不判断坠落/通关，避免二次传送。
	if _respawn_pending:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_apply_death_respawn()
		return
	if _goal_reached:
		## 通关即锁（BUG-081）：门开之后不再计数重生，掉出房间也拉回门口，避免无限下坠。
		_keep_in_arena()
		return
	if combat_enabled:
		_activate_nearby_enemies()
	if _player.global_position.y > layout.fall_limit:
		_respawn_count += 1
		## CAND-2-03：检查点重生点不再直接信任 (x - trigger_offset.x, floor_y)——
		## 该点可能落在实体段里（cp2 的 2176 就在台阶 1840..2200 内部），直接传回去会
		## 反复「掉出→传回实体→再掉出」。落点统一过 LevelGeometry 校验，越界回退。
		var target: Vector2 = _resolved_respawn(_checkpoint_position, "respawn")
		print("[level] respawn reason=fell x=%.1f fallback=%s"
			% [_checkpoint_position.x, "false" if target.is_equal_approx(_checkpoint_position) else "true"])
		_reset_collapse_platforms()
		_player.global_position = target
		_player.call("reset_motion_state")
		_camera.call("reset_look_ahead")


## 玩家死亡（RK-034）：只置标记与计时，落位在 _physics_process 里做。
## 延迟只用于表现预留（当前无倒地演出），不得在信号回调里直接传送。
func _on_player_died() -> void:
	_respawn_pending = true
	_respawn_timer = float(_player.call("respawn_delay")) if _player.has_method("respawn_delay") else 0.0
	print("[level] player_dead")


## 死亡重生落位：检查点位置 → player.resurrect（满血/无敌/开受击框/复位）→ 敌人复位。
## 与坠落重生分开打日志：reason=death 与 reason=fell 可各自计数。
func _apply_death_respawn() -> void:
	_respawn_pending = false
	_respawn_timer = 0.0
	_respawn_count += 1
	var target: Vector2 = _resolved_respawn(_checkpoint_position, "respawn")
	_reset_collapse_platforms()
	if is_instance_valid(_player) and _player.has_method("resurrect"):
		_player.call("resurrect", target)
	_reset_enemies(target.x)
	print("[level] respawn reason=death")


## 敌人复位（RK-034，单层）：只复位出生 x ≥ 重生点的敌人——重生点左侧已清过的区域不复活。
## 多层关卡（RK-038/039）需要按楼层/区域过滤，本批不支持，见开发文档 §11。
func _reset_enemies(anchor_x: float) -> void:
	## combat_enabled=false 时敌人受击框被禁用；reset_full 会重新打开，必须整段跳过。
	if not combat_enabled:
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy):
			continue
		if not enemy.has_method("reset_full") or not enemy.has_method("spawn_position"):
			continue
		if float(enemy.call("spawn_position").x) + 0.5 < anchor_x:
			continue
		enemy.call("reset_full")


## 落点整形：能站就原样返回；放不下时按 LevelGeometry 的规则回退并留日志。
## where 只是日志字段（spawn / respawn），不参与判定。
## 回退也失败时（数据连出生点都站不住）必须 push_error 留痕——绝不静默把玩家摆到
## 未经验证的位置，否则又会退化成 CAND-2-03 那种「无限坠落」且日志只有 reason=fell。
func _resolved_respawn(point: Vector2, where: String) -> Vector2:
	var target: Vector2 = LevelGeometry.resolve_respawn(layout, point)
	if not LevelGeometry.can_stand(layout, target):
		push_error("[level] respawn_unstandable where=%s pos=(%.1f,%.1f)"
			% [where, target.x, target.y])
		return target
	if target.is_equal_approx(point):
		return point
	push_warning("[level] respawn_fallback where=%s from=(%.1f,%.1f) to=(%.1f,%.1f)"
		% [where, point.x, point.y, target.x, target.y])
	return target


## 通关后的兜底：玩家若从终点门口掉出房间边界，直接摆回门口（不计重生次数、不重播结算）。
func _keep_in_arena() -> void:
	if _player.global_position.y <= layout.fall_limit:
		return
	## 与重生同一条判据：终点落点若被数据改成不可站立，也要回退并留日志（R5-03）。
	var target: Vector2 = _resolved_respawn(_goal_center, "goal")
	_player.global_position = target
	_player.call("reset_motion_state")
	## 打印实际落点（回退时 x 会偏离 _goal_center.x，日志要说真话）。
	print("[level] settle_guard x=%.0f" % target.x)


func is_goal_reached() -> bool:
	return _goal_reached


func respawn_count() -> int:
	return _respawn_count


## 检查点总数：日志用（摆放数据里 behavior=checkpoint 的条数）。
func _checkpoint_total() -> int:
	var count: int = 0
	for placement: PropPlacementRes in layout.props:
		if placement.prop != null and placement.prop.behavior == "checkpoint":
			count += 1
	return count


# --- 地形 -------------------------------------------------------------------

## 地形段：逐条读 segments（rect + kind + hole）。
## hole 是物理语义（不建碰撞），kind 只是材质/形状；两者正交（BUG-100）。
func _build_segments() -> void:
	for seg: LevelSegmentRes in layout.segments:
		if seg.collapse:
			if seg.hole:
				push_error("[level] collapse_hole_conflict")
				continue
			## collapse=true 时两个时序必须由数据给出；不在脚本里兜底 0.60/2.00。
			if seg.collapse_delay <= 0.0 or seg.collapse_reset_delay <= 0.0:
				push_error("[level] collapse_delay_missing")
				continue
			_add_collapse_platform(seg)
			continue
		_add_segment(seg.rect.position, seg.rect.size, seg.kind, seg.hole, seg.one_way)


## 崩台：节点中心=段中心；视觉用 16x16 薄平台瓦片（换皮）或灰盒色，传感器/碰撞由
## collapse_platform.gd 自己按段尺寸建。时序字段原样传入，脚本不读默认值。
func _add_collapse_platform(seg: LevelSegmentRes) -> void:
	var rect: Rect2 = seg.rect
	var platform: Node = CollapsePlatformRes.new()
	platform.name = "Collapse_%.0f_%.0f" % [rect.position.x, rect.position.y]
	platform.position = Vector2(rect.position.x + rect.size.x * 0.5,
		rect.position.y + rect.size.y * 0.5)
	var texture: Texture2D = TEMPLE_PLATFORM if art_skin else null
	platform.call("setup", rect.size, seg.collapse_delay, seg.collapse_reset_delay,
		texture, layout.debug_color_for(seg.kind))
	add_child(platform)
	_collapse_platforms.append(platform)


## 重生兜底：把所有已塌/未塌的崩台恢复到可站状态（未塌的也清计时）。
func _reset_collapse_platforms() -> void:
	for platform: Node in _collapse_platforms:
		if is_instance_valid(platform) and platform.has_method("reset_now"):
			platform.call("reset_now")


## 单段地形：碰撞盒 + 视觉（换皮时瓦片平铺，未换皮时纯色块）。
## hole = true 的段不建碰撞、也不换皮，只画一块深色竖井（掉下去由 fall_limit 判重生）。
func _add_segment(top_left: Vector2, size: Vector2, kind: String, hole: bool, one_way: bool) -> void:
	var x: float = top_left.x
	var y: float = top_left.y
	var w: float = size.x
	var h: float = size.y
	if hole:
		add_child(_hole_visual(x, y, w, h))
		return
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x + w * 0.5, y + h * 0.5)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, h)
	if one_way:
		## 单向平台：layer 8（128）、顶 4px 单向条——从上方可站、下方可上跳穿过、下+跳可穿下。
		body.collision_layer = 128
		body.position = Vector2(x + w * 0.5, y + 2.0)
		rect.size = Vector2(w, 4.0)
		shape_node.one_way_collision = true
	shape_node.shape = rect
	body.add_child(shape_node)
	var segment_visual: Node2D = _segment_visual(w, h, kind)
	if one_way and not art_skin:
		## 灰盒单向平台：body 原点在 4px 碰撞条中线（数据 rect 顶下 2px），
		## 色块仍要盖满整个数据 rect（y..y+16）：视觉下移 h*0.5-2，16px 段即 6px。
		segment_visual.position = Vector2(0.0, h * 0.5 - 2.0)
	body.add_child(segment_visual)
	add_child(body)
	if art_skin and not use_terrain:
		_add_skin(x, y, w, h, kind)


## 段视觉：换皮时返回空占位（瓦片由 _add_skin 铺在 Control 层）；灰盒时画纯色 Polygon2D。
## 纯色取 layout.debug_color_for(kind)——不再有 COLOR_* 常量，换关卡要换配色只改 .tres。
func _segment_visual(w: float, h: float, kind: String) -> Node2D:
	if art_skin:
		return Node2D.new()
	var visual: Polygon2D = Polygon2D.new()
	visual.color = layout.debug_color_for(kind)
	visual.polygon = PackedVector2Array([
		Vector2(-w * 0.5, -h * 0.5),
		Vector2(w * 0.5, -h * 0.5),
		Vector2(w * 0.5, h * 0.5),
		Vector2(-w * 0.5, h * 0.5)
	])
	return visual


## 坑视觉：只有一块深色 Polygon2D（无碰撞、无换皮），z 压到道具层下方。
## 颜色来自 layout.debug_color_for_hole()，不再有 COLOR_* 常量。
func _hole_visual(x: float, y: float, w: float, h: float) -> Node2D:
	var visual: Polygon2D = Polygon2D.new()
	visual.name = "Hole_%.0f_%.0f" % [x, y]
	visual.color = layout.debug_color_for_hole()
	visual.position = Vector2(x + w * 0.5, y + h * 0.5)
	visual.polygon = PackedVector2Array([
		Vector2(-w * 0.5, -h * 0.5),
		Vector2(w * 0.5, -h * 0.5),
		Vector2(w * 0.5, h * 0.5),
		Vector2(-w * 0.5, h * 0.5)
	])
	visual.z_index = PROP_Z
	return visual


func _skin_ground_atlas() -> Texture2D:
	return ATLAS_GROUND_COLD if _cold_palette else ATLAS_GROUND_WARM


func _skin_named_atlas() -> Texture2D:
	return ATLAS_NAMED_COLD if _cold_palette else ATLAS_NAMED_WARM


## 从图集裁出一格当可平铺纹理：TextureRect 的 STRETCH_TILE 对 AtlasTexture 仍按 region 平铺，
## 所以 L1 能和 L2 用同一批像素，而不用为每格再导出一张单图。
func _atlas_cell(atlas: Texture2D, cell: Vector2i) -> AtlasTexture:
	var tex: AtlasTexture = AtlasTexture.new()
	tex.atlas = atlas
	tex.region = Rect2(float(cell.x) * SKIN_TILE, float(cell.y) * SKIN_TILE, SKIN_TILE, SKIN_TILE)
	return tex


## RK-035：运行时 Terrain 整块刷（A 方案）。只处理 ground/step/platform/ceiling；
## 碰撞不交给 TileMapLayer（collision_enabled=false），避免与 _add_segment 的 StaticBody2D 双碰撞。
func _build_terrain() -> void:
	if not use_terrain:
		return
	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = "Terrain"
	layer.tile_set = TEMPLE_TILESET
	## 格子行 9 的顶 = 4 + 9*16 = 148（与 data/levels/l1_layout.tres 的地面顶一致）。
	layer.position = Vector2(0.0, 4.0)
	layer.z_index = -2
	layer.collision_enabled = false
	var terrain_cells: Array[Vector2i] = []
	var terrain_seen: Dictionary = {}
	var special_cells: Array[Dictionary] = []
	for seg: LevelSegmentRes in layout.segments:
		## 坑与崩台都不进 Terrain：坑无碰撞，崩台要能整体隐藏/恢复。
		if seg.hole or seg.collapse:
			continue
		var rect: Rect2 = seg.rect
		if not _terrain_rect_on_grid(rect, seg.kind):
			continue
		var x0: int = int(round(rect.position.x / SKIN_TILE))
		var y0: int = int(round((rect.position.y - 4.0) / SKIN_TILE))
		var x1: int = int(round((rect.position.x + rect.size.x) / SKIN_TILE)) - 1
		var y1: int = int(round((rect.position.y + rect.size.y - 4.0) / SKIN_TILE)) - 1
		match seg.kind:
			"ground", "step":
				for cy: int in range(y0, y1 + 1):
					for cx: int in range(x0, x1 + 1):
						_add_terrain_cell(terrain_cells, terrain_seen, Vector2i(cx, cy))
				if seg.kind == "ground" and rect.size.y <= SKIN_TILE:
					for row: int in range(FOUNDATION_ROWS):
						for cx: int in range(x0, x1 + 1):
							_add_terrain_cell(terrain_cells, terrain_seen,
								Vector2i(cx, y1 + 1 + row))
			"platform":
				for cx: int in range(x0, x1 + 1):
					special_cells.append({"cell": Vector2i(cx, y0), "atlas": Vector2i(2, 1)})
			"ceiling":
				for cx: int in range(x0, x1 + 1):
					special_cells.append({"cell": Vector2i(cx, y0), "atlas": Vector2i(3, 1)})
	if not terrain_cells.is_empty():
		layer.set_cells_terrain_connect(terrain_cells, 0, 0)
	for entry: Dictionary in special_cells:
		layer.set_cell(entry["cell"], 1, entry["atlas"], 0)
	add_child(layer)


## 16 px 网格守卫：Terrain 不能落半格；布局数据越界时报错并跳过该段，不静默贴错。
func _terrain_rect_on_grid(rect: Rect2, kind: String) -> bool:
	## 横向 0 起算，纵向 4 起算：地面顶 y=148 必须保持（148 = 4 + 9*16），TileMapLayer 原点也在 y=4。
	var x_ok: bool = absf(rect.position.x - round(rect.position.x / SKIN_TILE) * SKIN_TILE) <= 0.01
	var y_ok: bool = absf((rect.position.y - 4.0) - round((rect.position.y - 4.0) / SKIN_TILE) * SKIN_TILE) <= 0.01
	var w_ok: bool = absf(rect.size.x - round(rect.size.x / SKIN_TILE) * SKIN_TILE) <= 0.01
	var h_ok: bool = absf(rect.size.y - round(rect.size.y / SKIN_TILE) * SKIN_TILE) <= 0.01
	if x_ok and y_ok and w_ok and h_ok:
		return true
	push_error("[level] terrain_off_grid kind=%s rect=%s" % [kind, str(rect)])
	return false


func _add_terrain_cell(cells: Array[Vector2i], seen: Dictionary, cell: Vector2i) -> void:
	if seen.has(cell):
		return
	seen[cell] = true
	cells.append(cell)


## 段首行贴哪一格：地表用带苔藓帽的苔藓格，薄平台用 named 图集的平台格，天花板没有图集格可用。
func _skin_top_texture(kind: String) -> Texture2D:
	match kind:
		"ground":
			return _atlas_cell(_skin_ground_atlas(), CELL_GROUND)
		"step":
			return _atlas_cell(_skin_ground_atlas(), CELL_STEP)
		"platform":
			return _atlas_cell(_skin_named_atlas(), CELL_PLATFORM)
		"ceiling":
			return SKIN_CEILING
		_:
			## 未知 kind 不再静默当 ceiling（GX-15 / BUG-100）：说清值并报警。
			push_warning("[level] unknown_skin_kind kind=%s fallback=ceiling" % kind)
			return SKIN_CEILING


func _skin_fill_texture() -> Texture2D:
	return _atlas_cell(_skin_ground_atlas(), CELL_FILL)


## layout.tile_palette 只认 warm / cold；写错不静默套用（GX-04 的口径：配置错要看得见）。
func _resolve_cold_palette() -> bool:
	var palette: String = layout.tile_palette if layout != null else "warm"
	if palette == "cold":
		return true
	if palette != "warm":
		push_warning("[level] unknown_tile_palette value=%s fallback=warm" % palette)
	return false


func _add_skin(x: float, y: float, w: float, h: float, kind: String) -> void:
	var cap: float = minf(SKIN_TILE, h)
	_add_skin_rect("SkinTop_%s_%.0f_%.0f" % [kind, x, y], x, y, w, cap, _skin_top_texture(kind))
	if h > cap:
		_add_skin_rect("SkinFill_%s_%.0f_%.0f" % [kind, x, y], x, y + cap, w, h - cap, _skin_fill_texture())
	if kind == "ground" and h <= SKIN_TILE:
		var fill: Texture2D = _skin_fill_texture()
		for row: int in range(FOUNDATION_ROWS):
			_add_skin_rect("SkinFoundation_%s_%.0f_%.0f_%d" % [kind, x, y, row],
					x, y + SKIN_TILE * float(row + 1), w, SKIN_TILE, fill)


## 铺一块瓦片矩形：外层 Control 用 clip_contents 精确裁切到段落像素边界，
## 内层 TextureRect 水平按全局 16 网格相位平铺（相邻段落砖缝左右对齐），
## 垂直不套相位、从段落顶部起铺——否则地表第一格顶部的苔藓帽会被裁掉（RK-023）。
func _add_skin_rect(node_name: String, x: float, y: float, w: float, h: float,
		texture: Texture2D) -> void:
	var clip: Control = Control.new()
	clip.name = node_name
	clip.clip_contents = true
	clip.position = Vector2(x, y)
	clip.size = Vector2(w, h)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rect: TextureRect = TextureRect.new()
	rect.name = "Tiles"
	rect.texture = texture
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rect.stretch_mode = TextureRect.STRETCH_TILE
	rect.position = Vector2(-fmod(x, SKIN_TILE), 0.0)
	rect.size = Vector2(w + SKIN_TILE, h + SKIN_TILE)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(rect)
	add_child(clip)


# --- 区域 -------------------------------------------------------------------

## 触发区：逐条读 zones（区域名 + rect）。
func _build_zones() -> void:
	for zone: LevelZoneRes in layout.zones:
		_add_zone(zone.zone_name, zone.rect)


func _add_zone(zone_name: String, area_rect: Rect2) -> void:
	# 高度 <= 0 表示“满高”：区域垂直方向铺满房间，改 room_height 时不必逐条回改数据。
	var size: Vector2 = area_rect.size
	if size.y <= 0.0:
		size = Vector2(size.x, layout.room_height)
	var area: Area2D = Area2D.new()
	area.collision_layer = 64
	area.collision_mask = 2
	area.position = area_rect.position + size * 0.5
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	area.add_child(shape_node)
	area.body_entered.connect(_on_zone_body_entered.bind(zone_name))
	## BUG-027：离开区域要清零 _active_zone，否则回访时 body_entered 被
	## `_active_zone == zone_name` 吞掉、zone_enter 不再打点。
	area.body_exited.connect(_on_zone_body_exited.bind(zone_name))
	add_child(area)


func _on_zone_body_entered(body: Node2D, zone_name: String) -> void:
	if body != _player:
		return
	if _active_zone == zone_name:
		return
	_active_zone = zone_name
	print("[level] zone_enter name=%s" % zone_name)


func _on_zone_body_exited(body: Node2D, zone_name: String) -> void:
	if body != _player:
		return
	if _active_zone != zone_name:
		return
	_active_zone = ""
	print("[level] zone_exit name=%s" % zone_name)


# --- 摆放项 -----------------------------------------------------------------

## 摆放项分三段建（markers → zones → checkpoints → goal），与灰盒时代的节点顺序逐字一致：
## dump 用子节点序号路径做 key，顺序一动对拍就会全漂。props 是单数组，按 behavior 过滤取各段。
func _build_markers() -> void:
	for placement: PropPlacementRes in layout.props:
		var prop: PropDefRes = placement.prop
		if prop == null:
			push_error("[level] placement_missing_prop x=%.0f" % placement.x)
			continue
		if prop.behavior == "checkpoint" or prop.behavior == "goal" or prop.behavior == "heal":
			continue
		_add_marker_prop(placement, prop)


## 单条 marker 摆放：character 走角色动画节点，其余走通用道具精灵（灰盒时走纯色块）。
func _add_marker_prop(placement: PropPlacementRes, prop: PropDefRes) -> void:
	_check_prop_data(prop, "x=%.0f" % placement.x)
	if prop.behavior == "character":
		if prop.enemy_script != null:
			_add_enemy(prop, placement.x, placement.y)
			return
		_add_character_marker(prop.node_name, placement.x, placement.y,
			prop.sprite_frames, prop.default_anim, prop.anim_offset)
		return
	var size: Vector2 = prop.visual_size()
	_add_marker(placement.x, placement.y, size.x, size.y,
		prop.collision_size != Vector2.ZERO, prop.texture, prop.debug_color)


## 回血泉（RK-034）：视觉复用通用 marker（换皮贴图 / 灰盒色块），碰撞与触发在 heal_spring.gd。
## 触发盒位置 = 摆放锚点 + prop.trigger_offset（盒中心），尺寸 = prop.trigger_size。
func _build_heal_springs() -> void:
	for placement: PropPlacementRes in layout.props:
		var prop: PropDefRes = placement.prop
		if prop == null or prop.behavior != "heal":
			continue
		_check_prop_data(prop, "x=%.0f" % placement.x)
		var size: Vector2 = prop.visual_size()
		var visual: Node2D = _add_marker(placement.x, placement.y, size.x, size.y,
			false, prop.texture, prop.debug_color)
		var spring: Area2D = HealSpringRes.new()
		spring.configure(prop, _player, visual)
		spring.position = Vector2(placement.x + prop.trigger_offset.x,
			placement.y + prop.trigger_offset.y)
		add_child(spring)


## 场景标记：左缘对齐 x - w/2、帧底贴地；换皮且有贴图时画道具精灵，否则画灰盒色块。
## solid 时额外挂一个 1 层 StaticBody2D 挡路（石碑就是这条路）。
func _add_marker(x: float, base_y: float, w: float, h: float,
		solid: bool, texture: Texture2D, debug_color: Color) -> Node2D:
	var visual: Node2D = null
	if art_skin and texture != null:
		var prop: Sprite2D = _add_prop_sprite(_prop_node_name(texture, x), texture,
			Vector2(x - w * 0.5, base_y - h))
		print("[level] prop name=%s x=%.0f w=%.0f h=%.0f" % [prop.name, x, w, h])
		visual = prop
	else:
		visual = _add_marker_box(x, base_y, w, h, debug_color)
	if not solid:
		return visual
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x, base_y - h * 0.5)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape_node.shape = rect
	body.add_child(shape_node)
	add_child(body)
	return visual


## 灰盒色块：左缘 x - w/2、底边 base_y（与精灵的锚点口径一致，两种表现可以逐像素叠合）。
func _add_marker_box(x: float, base_y: float, w: float, h: float, color: Color) -> Polygon2D:
	var marker: Polygon2D = Polygon2D.new()
	marker.color = color
	marker.z_index = PROP_Z
	marker.polygon = PackedVector2Array([
		Vector2(x - w * 0.5, base_y - h),
		Vector2(x + w * 0.5, base_y - h),
		Vector2(x + w * 0.5, base_y),
		Vector2(x - w * 0.5, base_y)
	])
	add_child(marker)
	return marker


## 道具精灵：centered = false，position 就是物件左上角、帧底行贴地（style-bible §1.3 props 锚点通则）。
func _add_prop_sprite(node_name: String, texture: Texture2D, top_left: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = top_left
	sprite.z_index = PROP_Z
	add_child(sprite)
	return sprite


## 节点名：贴图文件名（去 .png）+ 横坐标，保证同种道具摆多个时不撞名。
func _prop_node_name(texture: Texture2D, x: float) -> String:
	return "Prop_%s_%.0f" % [texture.resource_path.get_file().get_basename(), x]


## 从条带切第 index 帧：AtlasTexture 只改采样区域，不复制像素。
func _strip_frame(texture: Texture2D, index: int, frame_w: int, frame_h: int) -> AtlasTexture:
	var frame: AtlasTexture = AtlasTexture.new()
	frame.atlas = texture
	frame.region = Rect2(float(index * frame_w), 0.0, float(frame_w), float(frame_h))
	return frame


## 检查点柱双动画：off（单帧、speed 取 prop.idle_fps、不循环）与 light（亮起 prop.frames 帧 @ prop.fps，不循环、停在末帧）。
## off 的 speed 走数据而不是 fps：单帧动画的 speed 会进 dump，它与亮起帧率是两件事（GX-02）。
func _build_checkpoint_frames(prop: PropDefRes) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("off")
	frames.set_animation_loop("off", false)
	frames.set_animation_speed("off", prop.idle_fps)
	frames.add_frame("off", _strip_frame(prop.texture, 0, prop.frame_size.x, prop.frame_size.y))
	frames.add_animation("light")
	frames.set_animation_loop("light", false)
	frames.set_animation_speed("light", prop.fps)
	for i: int in prop.frames:
		frames.add_frame("light", _strip_frame(prop.texture, i, prop.frame_size.x, prop.frame_size.y))
	return frames


## 换皮：把原来的纯色方块换成一个播放指定动画的角色（不参与碰撞、不参与 AI）。
func _add_character_marker(node_name: String, x: float, base_y: float,
		frames: SpriteFrames, state: String, offset: Vector2) -> void:
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.name = node_name
	sprite.sprite_frames = frames
	sprite.offset = offset
	sprite.global_position = Vector2(x, base_y)
	sprite.z_index = PROP_Z
	add_child(sprite)
	if frames != null and frames.has_animation(state):
		sprite.play(state)
	else:
		push_error("[level] character_anim_missing name=%s state=%s" % [node_name, state])
	print("[level] character name=%s state=%s x=%.0f y=%.0f" % [node_name, state, x, base_y])


## 敌人实例化（RK-035）：character prop 带 enemy_script 时直接生成 AI 实体，
## 视觉由敌人脚本自己的 _build_visual() 建；不再额外叠一个动画 marker（避免双份视觉）。
func _add_enemy(prop: PropDefRes, x: float, base_y: float) -> void:
	if prop.enemy_stats == null:
		push_error("[level] enemy_stats_missing prop=%s x=%.0f" % [prop.prop_id, x])
		return
	var enemy: Node2D = prop.enemy_script.new() as Node2D
	if enemy == null:
		push_error("[level] enemy_script_invalid prop=%s x=%.0f" % [prop.prop_id, x])
		return
	enemy.name = "%s_%.0f" % [prop.node_name, x]
	enemy.set("stats", prop.enemy_stats)
	enemy.position = Vector2(x, base_y)
	add_child(enemy)
	_spawned_enemies.append(enemy)
	if not combat_enabled:
		_disable_enemy_combat(enemy)
	print("[level] enemy spawn name=%s x=%.0f y=%.0f combat=%s"
		% [enemy.name, x, base_y, "on" if combat_enabled else "off"])


## 只关战斗相关：碰撞层归零 + 受击框禁用；AI 本身在 ai_enabled=false 时已静止。
func _disable_enemy_combat(enemy: Node2D) -> void:
	enemy.set("collision_layer", 0)
	enemy.set("collision_mask", 0)
	var hurtbox: Node = enemy.get_node_or_null("Hurtbox")
	if hurtbox is Area2D:
		var area: Area2D = hurtbox as Area2D
		area.collision_layer = 0
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = false
		if area.has_method("set_disabled"):
			area.call("set_disabled", true)


## 近距离激活：按各敌人自身探测盒（activation_extent）唤醒，避免全图敌人一起追玩家。
## 纵向至少保留 VERTICAL_WAKE_TOLERANCE，保证高台敌人在玩家从下方经过时也能被唤醒。
func _activate_nearby_enemies() -> void:
	for enemy: Node2D in _spawned_enemies:
		if not is_instance_valid(enemy):
			continue
		if not enemy.has_method("activate_ai"):
			continue
		if bool(enemy.get("ai_enabled")):
			continue
		var delta: Vector2 = enemy.global_position - _player.global_position
		var extent: Vector2 = enemy.call("activation_extent")
		if absf(delta.x) <= extent.x and absf(delta.y) <= maxf(extent.y, VERTICAL_WAKE_TOLERANCE):
			enemy.call("activate_ai")


# --- 检查点与终点 -----------------------------------------------------------

func _build_checkpoints() -> void:
	for placement: PropPlacementRes in layout.props:
		if placement.prop != null and placement.prop.behavior == "checkpoint":
			_add_checkpoint(placement.id, placement.x, placement.y, placement.prop)


## 检查点：判定盒比视觉宽（数据里 trigger 48x64 vs 视觉 16x40），是手感口径，不要「改齐」。
## 视觉两种表现都在同一位序：换皮时 AnimatedSprite2D，灰盒时 Polygon2D（几何由 visual_size 推导）。
func _add_checkpoint(id: int, x: float, floor_y: float, prop: PropDefRes) -> void:
	_check_prop_data(prop, "id=%d" % id)
	var offset: Vector2 = prop.trigger_offset
	var visual: Vector2 = prop.visual_size()
	var area: Area2D = Area2D.new()
	area.collision_layer = 64
	area.collision_mask = 2
	area.position = Vector2(x + offset.x, floor_y + offset.y)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = prop.trigger_size
	shape_node.shape = rect
	area.add_child(shape_node)
	area.body_entered.connect(_on_checkpoint_body_entered.bind(id, x, floor_y, offset, prop))
	add_child(area)

	if art_skin:
		var pillar_sprite: AnimatedSprite2D = AnimatedSprite2D.new()
		pillar_sprite.name = "CheckpointPillar%d" % id
		pillar_sprite.sprite_frames = _build_checkpoint_frames(prop)
		pillar_sprite.centered = false
		pillar_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pillar_sprite.position = Vector2(x - visual.x * 0.5, floor_y - visual.y)
		pillar_sprite.z_index = PROP_Z
		add_child(pillar_sprite)
		pillar_sprite.play("off")
		print("[level] prop name=checkpoint_pillar id=%d frames=%d fps=%.0f x=%.0f"
			% [id, prop.frames, prop.fps, x])
		return
	var half_w: float = visual.x * 0.5
	var pillar: Polygon2D = Polygon2D.new()
	pillar.name = "CheckpointPillar%d" % id
	pillar.color = prop.debug_color
	pillar.z_index = PROP_Z
	pillar.polygon = PackedVector2Array([
		Vector2(x - half_w, floor_y - visual.y),
		Vector2(x + half_w, floor_y - visual.y),
		Vector2(x + half_w, floor_y),
		Vector2(x - half_w, floor_y)
	])
	add_child(pillar)


func _on_checkpoint_body_entered(body: Node2D, id: int, x: float, floor_y: float,
		offset: Vector2, prop: PropDefRes) -> void:
	if body != _player:
		return
	if _checkpoint_count >= id:
		## BUG-029：回碰低号检查点不静默——重生点保持最高 id 不回退（设计），
		## 但灯要亮并留下 checkpoint_keep 日志，玩家能看到「已激活」反馈。
		_light_checkpoint(id, prop)
		print("[level] checkpoint_keep state=kept id=%d active_id=%d x=%.0f" % [id, _checkpoint_count, x])
		return
	_checkpoint_count = id
	_checkpoint_position = Vector2(x - offset.x, floor_y)
	_light_checkpoint(id, prop)
	print("[level] checkpoint id=%d x=%.0f active=true" % [id, x])


## 点亮检查点柱：换皮走 light 动画（帧率 <= 0 守护），灰盒改色；
## 激活与回访共用这一处，避免两条路径各写一份点亮逻辑（BUG-029）。
func _light_checkpoint(id: int, prop: PropDefRes) -> void:
	var pillar: Node = get_node_or_null("CheckpointPillar%d" % id)
	if pillar is AnimatedSprite2D:
		var pillar_sprite: AnimatedSprite2D = pillar
		var frames: SpriteFrames = pillar_sprite.sprite_frames
		## BUG-021：先确认有 light 再取帧数/帧率；帧率 <= 0 时报警并跳过动画，
		## 绝不做 float(light_count) / light_fps —— 除零会让整局崩掉。
		if frames != null and frames.has_animation("light"):
			var light_fps: float = frames.get_animation_speed("light")
			if light_fps <= 0.0:
				push_error("[level] checkpoint_light_fps_invalid id=%d fps=%.3f" % [id, light_fps])
			else:
				pillar_sprite.play("light")
				var light_count: int = frames.get_frame_count("light")
				print("[level] checkpoint_light id=%d frames=%d fps=%.0f dur=%.2fs"
					% [id, light_count, light_fps, float(light_count) / light_fps])
	elif pillar is Polygon2D:
		(pillar as Polygon2D).color = prop.debug_color_on


func _build_goal() -> void:
	for placement: PropPlacementRes in layout.props:
		if placement.prop != null and placement.prop.behavior == "goal":
			_add_goal(placement.x, placement.y, placement.prop)


## 终点门：触发盒由 trigger_size / trigger_offset 推导，视觉按 visual_size 帧底贴地。
func _add_goal(x: float, floor_y: float, prop: PropDefRes) -> void:
	_check_prop_data(prop, "x=%.0f" % x)
	_goal_center = Vector2(x, floor_y)
	if prop.node_name != "":
		_goal_node_name = prop.node_name
	_goal_open_texture = prop.open_texture
	var area: Area2D = Area2D.new()
	area.collision_layer = 64
	area.collision_mask = 2
	area.position = Vector2(x + prop.trigger_offset.x, floor_y + prop.trigger_offset.y)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = prop.trigger_size
	shape_node.shape = rect
	area.add_child(shape_node)
	area.body_entered.connect(_on_goal_body_entered)
	add_child(area)

	var size: Vector2 = prop.visual_size()
	if art_skin:
		_add_prop_sprite(_goal_node_name, prop.texture, Vector2(x - size.x * 0.5, floor_y - size.y))
		print("[level] prop name=goal_gate state=closed x=%.0f" % x)
		return
	var half_w: float = size.x * 0.5
	var door: Polygon2D = Polygon2D.new()
	door.name = _goal_node_name
	door.color = prop.debug_color
	door.z_index = PROP_Z
	door.polygon = PackedVector2Array([
		Vector2(x - half_w, floor_y - size.y),
		Vector2(x + half_w, floor_y - size.y),
		Vector2(x + half_w, floor_y),
		Vector2(x - half_w, floor_y)
	])
	add_child(door)


func _on_goal_body_entered(body: Node2D) -> void:
	if body != _player or _goal_reached:
		return
	_goal_reached = true
	var door: Node = get_node_or_null(_goal_node_name)
	if door is Sprite2D:
		if _goal_open_texture != null:
			(door as Sprite2D).texture = _goal_open_texture
		print("[level] prop name=goal_gate state=open")
	elif door is Polygon2D:
		print("[level] prop name=goal_gate state=open")
	print("[level] goal_reached x=%.0f" % _goal_center.x)
	_lock_player()
	_play_settlement()


## 通关即锁（BUG-081）：玩家输入、跳跃与攻击全部停掉，只保留重力落地；
## 关卡侧的坠落重生已在 _physics_process 里改走 _keep_in_arena()，不再计数。
func _lock_player() -> void:
	if is_instance_valid(_player) and _player.has_method("lock_control"):
		_player.call("lock_control")


## 通关结算（BUG-081）：门开后压暗画面，居中打出通关标题与本局统计。
## 只做表现：右侧两个数值都是运行时统计（重生次数、用时），不是可调数值。
func _play_settlement() -> void:
	if _settlement_layer != null:
		return
	var elapsed_s: float = float(Time.get_ticks_msec() - _run_start_msec) / 1000.0
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Settlement"
	layer.layer = SETTLE_LAYER
	add_child(layer)
	_settlement_layer = layer

	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = SETTLE_DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var font: FontFile = UIFontRes.build()
	var title: Label = _settle_label("TEMPLE CLEARED", font, 68.0)
	var stats: Label = _settle_label(
		"RESPAWNS %d   TIME %s" % [_respawn_count, _format_clock(elapsed_s)], font, 88.0)
	root.add_child(title)
	root.add_child(stats)

	dim.modulate.a = 0.0
	title.modulate.a = 0.0
	stats.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(dim, "modulate:a", 1.0, SETTLE_FADE_S)
	tween.parallel().tween_property(title, "modulate:a", 1.0, SETTLE_FADE_S)
	tween.parallel().tween_property(stats, "modulate:a", 1.0, SETTLE_FADE_S)
	print("[level] goal_settled respawns=%d" % _respawn_count)


## 结算文字：整屏宽、水平居中，字体取 8x8 像素字体（字号也取 8，避免缩放插值）。
func _settle_label(text: String, font: FontFile, y: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(0.0, y)
	label.size = Vector2(_half_view_width() * 2.0, 12.0)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		label.add_theme_font_override("font", font)
	return label


## 用时显示：mm:ss（分钟不进位到小时，单关不会跑那么久）。
func _format_clock(seconds: float) -> String:
	var total: int = int(floorf(seconds))
	return "%02d:%02d" % [total / 60, total % 60]


# --- 数据体检 ---------------------------------------------------------------

## 一次性告警的 key 集合：同一处配置问题只报一次，避免每实例刷屏。
var _warn_keys: PackedStringArray = PackedStringArray()


## 摆放项的数据体检（GX-15）：只在数据真正被用到时才告警——
## 按 behavior 缺必填字段 → push_error（永远点不亮/无贴图，属配置错误）；
## 灰盒模式下颜色全透明（未配置） → push_warning（色块看不见，看不出是什么）。
## 角色不画色块，所以不查 debug_color，避免误报（R3）。
func _check_prop_data(prop: PropDefRes, where: String) -> void:
	var missing: PackedStringArray = prop.missing_fields()
	if not missing.is_empty():
		_warn_once("prop_fields:%s:%s" % [prop.prop_id, where],
			"[level] prop_fields_missing prop=%s at=%s fields=%s"
			% [prop.prop_id, where, ",".join(missing)], true)
	if art_skin or prop.behavior == "character":
		return
	if prop.debug_color.a <= 0.0:
		_warn_once("debug_color:%s:%s" % [prop.prop_id, where],
			"[level] prop_debug_color_missing prop=%s at=%s" % [prop.prop_id, where], false)


func _warn_once(key: String, message: String, is_error: bool) -> void:
	if _warn_keys.has(key):
		return
	_warn_keys.append(key)
	if is_error:
		push_error(message)
	else:
		push_warning(message)
