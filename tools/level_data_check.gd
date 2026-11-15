extends Node
## .tres 关卡数据自检：加载 layout，把段 / 区域 / 道具逐条打印成表，和权威表逐行比对。
## 入口：scenes/tests/level_data_check.tscn（改场景里的 path 指向要检查的 .tres）。

const LevelLayoutRes := preload("res://scripts/resources/level_layout.gd")
const LevelSegmentRes := preload("res://scripts/resources/level_segment.gd")
const LevelZoneRes := preload("res://scripts/resources/level_zone.gd")
const PropPlacementRes := preload("res://scripts/resources/prop_placement.gd")
const PropDefRes := preload("res://scripts/resources/prop_def.gd")

@export var path: String = "res://data/levels/l1_layout.tres"


func _ready() -> void:
	if path == "":
		printerr("[data] error=no_path")
		get_tree().quit(1)
		return
	if not ResourceLoader.exists(path):
		printerr("[data] error=missing path=%s" % path)
		get_tree().quit(1)
		return
	var res: Resource = ResourceLoader.load(path)
	if not res is LevelLayoutRes:
		printerr("[data] error=type_mismatch path=%s class=%s"
			% [path, "null" if res == null else res.get_class()])
		get_tree().quit(1)
		return
	var layout: LevelLayoutRes = res
	print("[data] layout name=%s w=%.0f h=%.0f spawn=(%.1f,%.1f) fall=%.0f skin=%s"
		% [layout.level_name, layout.level_width, layout.room_height, layout.player_spawn.x,
			layout.player_spawn.y, layout.fall_limit, _path_of(layout.tile_skin)])
	for i: int in layout.segments.size():
		var seg: LevelSegmentRes = layout.segments[i]
		print("[data] segment i=%d rect=(%.1f,%.1f,%.1f,%.1f) kind=%s"
			% [i, seg.rect.position.x, seg.rect.position.y, seg.rect.size.x, seg.rect.size.y, seg.kind])
	for i: int in layout.zones.size():
		var zone: LevelZoneRes = layout.zones[i]
		print("[data] zone i=%d name=%s rect=(%.1f,%.1f,%.1f,%.1f)"
			% [i, zone.zone_name, zone.rect.position.x, zone.rect.position.y,
				zone.rect.size.x, zone.rect.size.y])
	for i: int in layout.props.size():
		var place: PropPlacementRes = layout.props[i]
		_print_prop(i, place)
	print("[data] ok path=%s segments=%d zones=%d props=%d"
		% [path, layout.segments.size(), layout.zones.size(), layout.props.size()])
	get_tree().quit(0)


func _print_prop(index: int, place: PropPlacementRes) -> void:
	var prop: PropDefRes = place.prop
	if prop == null:
		printerr("[data] prop i=%d error=null_prop x=%.1f" % [index, place.x])
		return
	print("[data] prop i=%d x=%.1f y=%.1f id=%d behavior=%s prop_id=%s node=%s tex=%s open=%s frames=%d frame=(%d,%d) fps=%.1f loop=%s anim=%s offset=(%.1f,%.1f) solid=(%.1f,%.1f) trigger=(%.1f,%.1f)+ (%.1f,%.1f) color=%s"
		% [index, place.x, place.y, place.id, prop.behavior, prop.prop_id, prop.node_name,
			_path_of(prop.texture), _path_of(prop.open_texture), prop.frames,
			prop.frame_size.x, prop.frame_size.y, prop.fps, str(prop.loop), prop.default_anim,
			prop.anim_offset.x, prop.anim_offset.y, prop.collision_size.x, prop.collision_size.y,
			prop.trigger_size.x, prop.trigger_size.y, prop.trigger_offset.x, prop.trigger_offset.y,
			prop.debug_color.to_html(true)])


func _path_of(res: Resource) -> String:
	if res == null:
		return "none"
	if res.resource_path != "":
		return res.resource_path
	return "inline"
