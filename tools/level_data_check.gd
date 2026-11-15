extends Node
## .tres 关卡数据自检：加载 layout / 道具定义，逐条打印成表，和权威表逐行比对。
## 入口：scenes/tests/level_data_check.tscn（paths 里列要检查的 .tres，或只填 path 一个）。
## 退出码：全部加载成功 0；任一缺失 / 类型不符 1。

const LevelLayoutRes := preload("res://scripts/resources/level_layout.gd")
const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")
const PropDefRes := preload("res://scripts/resources/prop_def.gd")

const RECT_EPSILON: float = 0.001

@export var path: String = ""
@export var paths: PackedStringArray = PackedStringArray()
## 非空时把这个脚本里的 SEGMENTS / ZONES 常量当作权威表，和 layout 逐条对拍（迁移期用，S6 删常量后置空）。
@export var compare_script: String = ""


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
	print("[data] layout path=%s file=%s w=%.0f h=%.0f spawn=(%.1f,%.1f) fall=%.0f skin=%s"
		% [target, target.get_file(), layout.level_width, layout.room_height,
			layout.player_spawn.x, layout.player_spawn.y, layout.fall_limit,
			_path_of(layout.tile_skin)])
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
	return _compare(target, layout)


func _print_prop(prefix: String, prop: PropDefRes) -> void:
	print("[data] prop %sbehavior=%s prop_id=%s node=%s tex=%s open=%s frames=%d frame=(%d,%d) fps=%.1f loop=%s anim=%s offset=(%.1f,%.1f) solid=(%.1f,%.1f) trigger=(%.1f,%.1f)+ (%.1f,%.1f) color=%s visual=(%.0f,%.0f)"
		% [prefix, prop.behavior, prop.prop_id, prop.node_name, _path_of(prop.texture),
			_path_of(prop.open_texture), prop.frames, prop.frame_size.x, prop.frame_size.y,
			prop.fps, str(prop.loop), prop.default_anim, prop.anim_offset.x, prop.anim_offset.y,
			prop.collision_size.x, prop.collision_size.y, prop.trigger_size.x, prop.trigger_size.y,
			prop.trigger_offset.x, prop.trigger_offset.y, prop.debug_color.to_html(true),
			prop.visual_size().x, prop.visual_size().y])


func _path_of(res: Resource) -> String:
	if res == null:
		return "none"
	if res.resource_path != "":
		return res.resource_path
	return "inline"


## 把 layout 和 compare_script 里的 SEGMENTS / ZONES 常量逐条对拍，返回不一致条数。
func _compare(target: String, layout: LevelLayoutRes) -> int:
	if compare_script == "":
		return 0
	var code_script: GDScript = ResourceLoader.load(compare_script) as GDScript
	if code_script == null:
		printerr("[data] compare path=%s error=load script=%s" % [target, compare_script])
		return 1
	var constants: Dictionary = code_script.get_script_constant_map()
	var code_segments: Array = constants.get("SEGMENTS", [])
	var code_zones: Array = constants.get("ZONES", [])
	var diff: int = 0
	if code_segments.size() != layout.segments.size():
		printerr("[data] compare path=%s segments code=%d data=%d error=count"
			% [target, code_segments.size(), layout.segments.size()])
		diff += 1
	var n_seg: int = mini(code_segments.size(), layout.segments.size())
	for i: int in n_seg:
		var code: Dictionary = code_segments[i]
		var seg: LevelSegmentRes = layout.segments[i]
		if not _segment_eq(seg, code):
			printerr("[data] compare path=%s segments i=%d error=mismatch code=%s data=%s kind=%s"
				% [target, i, str(code), _rect_text(seg.rect), seg.kind])
			diff += 1
	if code_zones.size() != layout.zones.size():
		printerr("[data] compare path=%s zones code=%d data=%d error=count"
			% [target, code_zones.size(), layout.zones.size()])
		diff += 1
	var n_zone: int = mini(code_zones.size(), layout.zones.size())
	for i: int in n_zone:
		var code: Dictionary = code_zones[i]
		var zone: LevelZoneRes = layout.zones[i]
		if not _zone_eq(zone, code, layout.room_height):
			printerr("[data] compare path=%s zones i=%d error=mismatch code=%s data=%s name=%s"
				% [target, i, str(code), _rect_text(zone.rect), zone.zone_name])
			diff += 1
	print("[data] compare path=%s script=%s segments=%d zones=%d diff=%d"
		% [target, compare_script, n_seg, n_zone, diff])
	return diff


func _segment_eq(seg: LevelSegmentRes, code: Dictionary) -> bool:
	if seg.kind != String(code.get("kind", "")):
		return false
	return (_close(seg.rect.position.x, code, "x")
		and _close(seg.rect.position.y, code, "y")
		and _close(seg.rect.size.x, code, "w")
		and _close(seg.rect.size.y, code, "h"))


## 区域在代码里只存 x / w，y 恒 0、高度恒为房间高。
func _zone_eq(zone: LevelZoneRes, code: Dictionary, room_height: float) -> bool:
	if zone.zone_name != String(code.get("name", "")):
		return false
	return (_close(zone.rect.position.x, code, "x")
		and absf(zone.rect.position.y) < RECT_EPSILON
		and _close(zone.rect.size.x, code, "w")
		and absf(zone.rect.size.y - room_height) < RECT_EPSILON)


func _close(value: float, code: Dictionary, key: String) -> bool:
	return absf(value - float(code.get(key, 0.0))) < RECT_EPSILON


func _rect_text(rect: Rect2) -> String:
	return "(%.1f,%.1f,%.1f,%.1f)" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
