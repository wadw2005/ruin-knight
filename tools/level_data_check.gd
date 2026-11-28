extends Node
## .tres 关卡数据自检：加载 layout / 道具定义并把字段逐条打印成表。
## 只做加载与类型检查，**不与任何「权威表」逐行比对**（旧注释如此声称，实现从来没有对拍；
## 数据正确性由 graybox_dump 对拍 + traversal 兜住，见文件末尾说明）。
## 入口：scenes/tests/level_data_check.tscn（paths 里列要检查的 .tres，或只填 path 一个）。
## 退出码：全部加载成功 0；任一缺失 / 类型不符 1。

const LevelLayoutRes := preload("res://scripts/resources/level_layout.gd")
const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")
const PropDefRes := preload("res://scripts/resources/prop_def.gd")

@export var path: String = ""
@export var paths: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var targets: PackedStringArray = paths
	if targets.is_empty() and path != "":
		targets = PackedStringArray([path])
	if targets.is_empty():
		printerr("[data] error=no_path")
		get_tree().quit(1)
		return
	var failures: int = 0
	for target: String in targets:
		failures += _check(target)
	print("[data] done count=%d failed=%d" % [targets.size(), failures])
	get_tree().quit(0 if failures == 0 else 1)


func _check(target: String) -> int:
	if not ResourceLoader.exists(target):
		printerr("[data] error=missing path=%s" % target)
		return 1
	var res: Resource = ResourceLoader.load(target)
	if res is LevelLayoutRes:
		return _dump_layout(target, res as LevelLayoutRes)
	if res is PropDefRes:
		_print_prop("path=%s " % target, res as PropDefRes)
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
		print("[data] segment i=%d rect=(%.1f,%.1f,%.1f,%.1f) kind=%s"
			% [i, seg.rect.position.x, seg.rect.position.y,
				seg.rect.size.x, seg.rect.size.y, seg.kind])
	for i: int in layout.zones.size():
		var zone: LevelZoneRes = layout.zones[i]
		print("[data] zone i=%d name=%s rect=(%.1f,%.1f,%.1f,%.1f)"
			% [i, zone.zone_name, zone.rect.position.x, zone.rect.position.y,
				zone.rect.size.x, zone.rect.size.y])
	for i: int in layout.props.size():
		var place: PropPlacementRes = layout.props[i]
		if place.prop == null:
			printerr("[data] prop i=%d error=null_prop x=%.1f" % [i, place.x])
			continue
		_print_prop("i=%d x=%.1f y=%.1f id=%d " % [i, place.x, place.y, place.id], place.prop)
	return 0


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
## S6 删掉常量后没有第二份参照，对拍机制一并移除（GX-12）。数据正确性由 graybox_dump 对拍 + traversal 兜住。
