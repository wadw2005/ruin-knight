extends Node
## .tres 关卡数据自检：加载 layout / 道具定义，打印字段表，并对关卡几何做语义校验。
## 迁移期「与脚本常量逐行对拍」的机制已随 S6 删除（GX-12）；2026-11-29 之后这里补上
## 静态判据（CAND-2-03 / CAND-3-01）：出生点与检查点重生点必须可站立、坠落线必须真的在
## 房间下方、地形段与触发盒必须在房间内——判据与运行时共用 scripts/shared/level_geometry.gd，
## 不另写一份（两处各写一份就等于没有判据）。
## 入口：scenes/tests/level_data_check.tscn（paths 里列要检查的 .tres，或只填 path 一个）。
## 覆盖面：默认自动扫描 res://data/levels/，把未列进 paths 的布局一并检查——布局是「目录即
## 清单」，新增关卡不必记得改场景文件（2026-11-29 复查 R5-01：当时 paths 只列 l1_layout，
## 唯一带 hole 段的 test_room_layout 从未被门禁检查）。目录里的 `.tres` 必须是可加载的
## LevelLayoutRes：加载失败或类型不符一律判红（fail-closed，2026-11-29 复查 R6-01：
## 坏布局曾被静默跳过，门禁仍然全绿）。
## 退出码：全部通过 0；任一缺失 / 类型不符 / 几何违规 1。

const LevelLayoutRes := preload("res://scripts/resources/level_layout.gd")
const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")
const PropDefRes := preload("res://scripts/resources/prop_def.gd")
const LevelGeometry := preload("res://scripts/shared/level_geometry.gd")

## 判定容差（像素）：只用来吸收导出时的小数截断，不放宽语义。
const ROOM_EPSILON: float = 0.5
## 布局目录：scan_layouts 打开时整个目录都是检查对象（覆盖判据）。
const LAYOUT_DIR: String = "res://data/levels"

@export var path: String = ""
@export var paths: PackedStringArray = PackedStringArray()
## 夹具隔离用：夹具场景把 data/levels 的真实布局混进来时设为 false。
@export var scan_layouts: bool = true
## 扫描目录时发现的坏文件数（加载失败 / 非布局），与路径检查的 failures 合并。
var _discover_failures: int = 0


func _ready() -> void:
	var targets: PackedStringArray = paths
	if targets.is_empty() and path != "":
		targets = PackedStringArray([path])
	if targets.is_empty():
		printerr("[data] error=no_path")
		get_tree().quit(1)
		return
	if scan_layouts:
		targets = _with_discovered_layouts(targets)
	var failures: int = _discover_failures
	for target: String in targets:
		failures += _check(target)
	print("[data] done count=%d failed=%d" % [targets.size(), failures])
	get_tree().quit(0 if failures == 0 else 1)


## 把 data/levels 下所有「未列进 targets 的布局」追加进来；加载失败 / 非布局的 .tres
## 计入 _discover_failures（不静默跳过）。打印 found/added 便于在日志与 golden 里
## 确认覆盖面（found 应等于目录里的布局数）。
func _with_discovered_layouts(targets: PackedStringArray) -> PackedStringArray:
	var merged: PackedStringArray = targets
	var found: int = 0
	var added: int = 0
	for file_name: String in DirAccess.get_files_at(LAYOUT_DIR):
		if not file_name.ends_with(".tres"):
			continue
		var target: String = LAYOUT_DIR.path_join(file_name)
		## 目录即清单：不是「跳过不属于我的文件」，而是「这个目录只许放布局」。
		## 坏 .tres 若静默跳过，新关卡文件写坏时门禁不会红（R6-01）。
		var res: Resource = ResourceLoader.load(target) if ResourceLoader.exists(target) else null
		if res == null:
			printerr("[data] geom_error path=%s rule=layout_load_failed detail=(dir_scan)" % target)
			_discover_failures += 1
			continue
		if not res is LevelLayoutRes:
			printerr("[data] geom_error path=%s rule=layout_wrong_type detail=(class=%s)"
				% [target, res.get_class()])
			_discover_failures += 1
			continue
		found += 1
		if merged.has(target):
			continue
		merged.append(target)
		added += 1
	print("[data] discover dir=%s found=%d added=%d" % [LAYOUT_DIR, found, added])
	return merged


func _check(target: String) -> int:
	if not ResourceLoader.exists(target):
		printerr("[data] error=missing path=%s" % target)
		return 1
	var res: Resource = ResourceLoader.load(target)
	if res is LevelLayoutRes:
		return _dump_layout(target, res as LevelLayoutRes)
	if res is PropDefRes:
		var prop_res: PropDefRes = res as PropDefRes
		_print_prop("path=%s " % target, prop_res)
		if not prop_res.is_known_behavior():
			return _geom_error(target, "behavior_unknown", "value(%s)" % prop_res.behavior)
		return 0
	printerr("[data] error=type_mismatch path=%s class=%s"
		% [target, "null" if res == null else res.get_class()])
	return 1


func _dump_layout(target: String, layout: LevelLayoutRes) -> int:
	print("[data] layout path=%s file=%s w=%.0f h=%.0f spawn=(%.1f,%.1f) fall=%.0f"
		% [target, target.get_file(), layout.level_width, layout.room_height,
			layout.player_spawn.x, layout.player_spawn.y, layout.fall_limit])
	for i: int in layout.segments.size():
		var seg: LevelSegmentRes = layout.segments[i]
		print("[data] segment i=%d rect=(%.1f,%.1f,%.1f,%.1f) kind=%s hole=%s"
			% [i, seg.rect.position.x, seg.rect.position.y,
				seg.rect.size.x, seg.rect.size.y, seg.kind, str(seg.hole)])
	for i: int in layout.zones.size():
		var zone: LevelZoneRes = layout.zones[i]
		print("[data] zone i=%d name=%s rect=(%.1f,%.1f,%.1f,%.1f)"
			% [i, zone.zone_name, zone.rect.position.x, zone.rect.position.y,
				zone.rect.size.x, zone.rect.size.y])
	var failures: int = 0
	for i: int in layout.props.size():
		var place: PropPlacementRes = layout.props[i]
		if place.prop == null:
			## 空引用不是「打印一下就好」：运行时 _build_markers 会 push_error 并少建一个道具，
			## 门禁必须一起判红，否则 stderr 有错、退出码却是 0（2026-11-29 复核发现）。
			printerr("[data] prop i=%d error=null_prop x=%.1f" % [i, place.x])
			failures += 1
			continue
		_print_prop("i=%d x=%.1f y=%.1f id=%d " % [i, place.x, place.y, place.id], place.prop)
	failures += _check_geometry(target, layout)
	print("[data] geom path=%s state=%s" % [target, "ok" if failures == 0 else "bad"])
	return failures


## 几何语义校验：与运行时同一份判据（LevelGeometry），只判「数据是否可能把玩家卡死」。
func _check_geometry(target: String, layout: LevelLayoutRes) -> int:
	var failures: int = 0
	if layout.fall_limit <= layout.room_height:
		failures += _geom_error(target, "fall_limit_not_below_room",
			"fall(%.1f) room(%.1f)" % [layout.fall_limit, layout.room_height])
	if layout.fall_limit <= layout.player_spawn.y:
		failures += _geom_error(target, "fall_limit_not_below_spawn",
			"fall(%.1f) spawn_y(%.1f)" % [layout.fall_limit, layout.player_spawn.y])
	if not LevelGeometry.can_stand(layout, layout.player_spawn):
		failures += _geom_error(target, "spawn_unstandable",
			"spawn(%.1f,%.1f)" % [layout.player_spawn.x, layout.player_spawn.y])
	for i: int in layout.segments.size():
		var seg: LevelSegmentRes = layout.segments[i]
		var rect_text: String = "i(%d) rect(%.1f,%.1f,%.1f,%.1f)" % [i, seg.rect.position.x,
			seg.rect.position.y, seg.rect.size.x, seg.rect.size.y]
		if seg.rect.size.x <= 0.0 or seg.rect.size.y <= 0.0:
			failures += _geom_error(target, "segment_bad_size", rect_text)
		# hole 段运行时只画 z=-1 坑洞多边形、不建碰撞（BUG-100），允许越出房间做坑洞视觉。
		if not seg.hole and not _rect_in_room(layout, seg.rect):
			failures += _geom_error(target, "segment_out_of_room", rect_text)
	for i: int in layout.zones.size():
		var zone: LevelZoneRes = layout.zones[i]
		if zone.rect.size.x <= 0.0:
			failures += _geom_error(target, "zone_bad_size",
				"i(%d) name(%s) rect(%.1f,%.1f,%.1f,%.1f)" % [i, zone.zone_name,
					zone.rect.position.x, zone.rect.position.y, zone.rect.size.x, zone.rect.size.y])
		if zone.rect.position.x < -ROOM_EPSILON \
				or zone.rect.end.x > layout.level_width + ROOM_EPSILON:
			failures += _geom_error(target, "zone_out_of_room",
				"i(%d) name(%s) x(%.1f..%.1f)" % [i, zone.zone_name,
					zone.rect.position.x, zone.rect.end.x])
		## 高度 <= 0 是「满高」的合法写法（graybox_level.gd 的 _add_zone 会用 room_height
		## 补满高度、并从 rect.position.y 起算），所以纵向判据要按运行时实际盒算：
		## 底边 = rect.y + (size.y > 0 ? size.y : room_height)，不能因为「高度 0」就跳过纵向。
		var zone_effective_bottom: float = zone.rect.position.y \
				+ (zone.rect.size.y if zone.rect.size.y > 0.0 else layout.room_height)
		if zone.rect.position.y < -ROOM_EPSILON \
				or zone_effective_bottom > layout.room_height + ROOM_EPSILON:
			failures += _geom_error(target, "zone_out_of_room",
				"i(%d) name(%s) y(%.1f..%.1f)" % [i, zone.zone_name,
					zone.rect.position.y, zone_effective_bottom])
	for i: int in layout.props.size():
		var place: PropPlacementRes = layout.props[i]
		if place.prop == null:
			continue
		failures += _check_placement(target, layout, i, place)
	return failures


## 单个摆放项：behavior 合法、触发盒在房间内、检查点有效重生点可站立。
func _check_placement(target: String, layout: LevelLayoutRes, index: int,
		place: PropPlacementRes) -> int:
	var prop: PropDefRes = place.prop
	var failures: int = 0
	if not prop.is_known_behavior():
		## 未知 behavior 没有可信的触发语义（运行时也只能当普通装饰），后面的判据不再成立。
		return _geom_error(target, "behavior_unknown",
			"i(%d) x(%.1f) value(%s)" % [index, place.x, prop.behavior])
	if prop.behavior != "checkpoint" and prop.behavior != "goal":
		return 0
	if prop.trigger_size.x <= 0.0 or prop.trigger_size.y <= 0.0:
		return _geom_error(target, "trigger_bad_size",
			"i(%d) behavior(%s) size(%.1f,%.1f)" % [index, prop.behavior,
				prop.trigger_size.x, prop.trigger_size.y])
	var center: Vector2 = Vector2(place.x + prop.trigger_offset.x, place.y + prop.trigger_offset.y)
	var box: Rect2 = Rect2(center - prop.trigger_size * 0.5, prop.trigger_size)
	if not _rect_in_room(layout, box):
		failures += _geom_error(target, "trigger_out_of_room",
			"i(%d) behavior(%s) rect(%.1f,%.1f,%.1f,%.1f)" % [index, prop.behavior,
				box.position.x, box.position.y, box.size.x, box.size.y])
	if prop.behavior == "goal":
		## 终点兜底（_keep_in_arena）会把玩家直接摆到 _goal_center = (x, floor_y)，
		## 这个落点和重生点同样是「传送目标」，必须可站立，否则通关后会反复掉出。
		if not LevelGeometry.can_stand(layout, Vector2(place.x, place.y)):
			failures += _geom_error(target, "goal_center_unstandable",
				"i(%d) center(%.1f,%.1f)" % [index, place.x, place.y])
		return failures
	if prop.behavior != "checkpoint":
		return failures
	## 名义重生点 = x - trigger_offset.x、y = 地面线（与运行时同一公式）。
	## 有效点必须可站立；允许回退，但必须打印出来，不能静默（D1 裁定：接受有效点）。
	var nominal: Vector2 = Vector2(place.x - prop.trigger_offset.x, place.y)
	var used: Vector2 = LevelGeometry.resolve_respawn(layout, nominal)
	if not LevelGeometry.can_stand(layout, used):
		failures += _geom_error(target, "checkpoint_respawn_unstandable",
			"id(%d) nominal(%.1f,%.1f) used(%.1f,%.1f)" % [place.id,
				nominal.x, nominal.y, used.x, used.y])
	elif not used.is_equal_approx(nominal):
		print("[data] geom_fallback path=%s id(%d) nominal(%.1f,%.1f) used(%.1f,%.1f)"
			% [target, place.id, nominal.x, nominal.y, used.x, used.y])
	return failures


## 矩形是否整个落在房间内（容差只吸收导出截断）。
func _rect_in_room(layout: LevelLayoutRes, rect: Rect2) -> bool:
	return rect.position.x >= -ROOM_EPSILON and rect.position.y >= -ROOM_EPSILON \
		and rect.end.x <= layout.level_width + ROOM_EPSILON \
		and rect.end.y <= layout.room_height + ROOM_EPSILON


func _geom_error(target: String, rule: String, detail: String) -> int:
	printerr("[data] geom_error path=%s rule=%s detail=(%s)" % [target, rule, detail])
	return 1


func _print_prop(prefix: String, prop: PropDefRes) -> void:
	print("[data] prop %sbehavior=%s prop_id=%s node=%s tex=%s open=%s frames=%d frame=(%d,%d) fps=%.1f idle_fps=%.1f loop=%s anim=%s offset=(%.1f,%.1f) solid=(%.1f,%.1f) trigger=(%.1f,%.1f)+ (%.1f,%.1f) color=%s visual=(%.0f,%.0f)"
		% [prefix, prop.behavior, prop.prop_id, prop.node_name, _path_of(prop.texture),
			_path_of(prop.open_texture), prop.frames, prop.frame_size.x, prop.frame_size.y,
			prop.fps, prop.idle_fps, str(prop.loop), prop.default_anim, prop.anim_offset.x, prop.anim_offset.y,
			prop.collision_size.x, prop.collision_size.y, prop.trigger_size.x, prop.trigger_size.y,
			prop.trigger_offset.x, prop.trigger_offset.y, prop.debug_color.to_html(true),
			prop.visual_size().x, prop.visual_size().y])


func _path_of(res: Resource) -> String:
	if res == null:
		return "none"
	if res.resource_path != "":
		return res.resource_path
	return "inline"


## 说明：迁移期曾用 compare_script 把 layout 与脚本里的 SEGMENTS / ZONES 常量对拍；
## S6 删掉常量后没有第二份参照，对拍机制一并移除（GX-12）。数据正确性由本文件的
## 几何判据 + graybox_dump 对拍 + traversal 兜住。
