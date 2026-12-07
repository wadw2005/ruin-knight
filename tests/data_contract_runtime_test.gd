extends Node
## B 组补证 B-2b：把三个一次性运行时探针固化成场景（BUG-099 / BUG-021 / BUG-019 / BUG-085 / BUG-018）。
## 全部由 data/*.tres 驱动，任何一项退化即 exit 1：
##   P1 checkpoint_light_guard：light 动画帧率被压到 0 时必须【跳过播放】并报警，恢复帧率后必须播并打印时长
##      —— 覆盖 BUG-021「fps=0 无条件做 float(light_count)/light_fps」。
##   P2 test_room_pit：坑段没有碰撞体，玩家掉到 fall_limit 以下后回出生点
##      —— 覆盖 BUG-019（布局落盘）与 BUG-085（坑曾是实心块）。
##   P4 graybox_hole：level_segment.hole=true 的段在 L1 建造器里也必须【不建碰撞、不换皮、画坑色】
##      —— 覆盖 BUG-100（坑曾是 kind 的一个值，只有 test_room 认识，graybox 照旧当实心块）。
##   P3 sprite_frames_parity：builder dry-run 的 ok/files 与 anim_table 的层数、data/sprite_frames 的动画名一致
##      —— 覆盖 BUG-018（Boss 16 条入表后产物必须跟上）。
## 反向自证（每条都实测过真红）：把 data/props/checkpoint_pillar.tres 的 fps 改 0、
## 把 test_room 的坑段 hole 去掉、删掉 graybox_level.gd 的 fps<=0 分支、删掉它的 hole 分支、
## 把洞的颜色改成地面色、或让洞也走换皮，本场景都必须 FAIL。

const LevelScene: PackedScene = preload("res://scenes/levels/l1_graybox.tscn")
const TestRoomScene: PackedScene = preload("res://scenes/levels/test_room.tscn")
const SegmentRes: GDScript = preload("res://scripts/resources/level_segment.gd")
const BuilderScript: GDScript = preload("res://tools/sprite_frames_builder.gd")
const TABLE_PATH: String = "res://data/anim_table.tres"
const OUT_DIR: String = "res://data/sprite_frames/"
const EXPECTED_LAYERS: int = 8
## P4 的哨兵坑色：L1 数据里没有坑段也没有 debug_pit，探针给 layout 副本注入这个值，
## 断言「洞上画的就是 debug_pit 字段」而不是回落到地面色。
const PROBE_PIT_COLOR: Color = Color(0.2, 0.235294, 0.341176, 1.0)

var _fails: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await _probe_checkpoint_light()
	await _probe_test_room_pit()
	_probe_sprite_frames()
	await _probe_graybox_hole()
	print("[test] data_contract_runtime result fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## P1：检查点亮起动画的 fps 守护（BUG-021）。
func _probe_checkpoint_light() -> void:
	var level: Node2D = LevelScene.instantiate() as Node2D
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var pillar: AnimatedSprite2D = level.get_node_or_null("CheckpointPillar1") as AnimatedSprite2D
	_check("P1_pillar", pillar != null, "node=CheckpointPillar1")
	if pillar == null:
		level.queue_free()
		return
	var frames: SpriteFrames = pillar.sprite_frames
	var has_light: bool = frames != null and frames.has_animation("light")
	var light_fps: float = frames.get_animation_speed("light") if has_light else -1.0
	_check("P1_data", has_light and light_fps > 0.0,
		"has_light=%s fps=%.3f" % [str(has_light), light_fps])

	## 触发盒几何只从数据取（placement.x/y + prop.trigger_offset/size），不写死坐标。
	var center: Vector2 = Vector2.ZERO
	var size: Vector2 = Vector2.ZERO
	for placement: Resource in level.get("layout").props:
		if placement.prop != null and placement.prop.behavior == "checkpoint" and placement.id == 1:
			center = Vector2(placement.x, placement.y) + placement.prop.trigger_offset
			size = placement.prop.trigger_size
	_check("P1_geometry", size.x > 0.0 and size.y > 0.0,
		"center=%s size=%s" % [str(center), str(size)])
	var player: CharacterBody2D = level.get_node("Player") as CharacterBody2D

	## 退化输入：帧率 0 —— 守护必须跳过 play 与除法（否则 dur=inf，动画永远停在首帧）。
	frames.set_animation_speed("light", 0.0)
	player.global_position = center
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("P1_fps0_skip", pillar.animation != "light" and int(level.get("_checkpoint_count")) == 1,
		"anim=%s checkpoint_count=%d" % [str(pillar.animation), int(level.get("_checkpoint_count"))])

	## 恢复帧率与激活计数后重新进入：必须真的播放 light（证明守护不是「永远跳过」）。
	frames.set_animation_speed("light", light_fps)
	level.set("_checkpoint_count", 0)
	player.global_position = center + Vector2(-200.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.global_position = center
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("P1_fps_ok_play", pillar.animation == "light" and pillar.is_playing(),
		"anim=%s playing=%s fps=%.1f" % [str(pillar.animation), str(pillar.is_playing()), light_fps])
	level.queue_free()
	await get_tree().process_frame


## P2：测试房的坑是真洞，掉下去回出生点（BUG-019 / BUG-085）。
func _probe_test_room_pit() -> void:
	var room: Node2D = TestRoomScene.instantiate() as Node2D
	add_child(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var layout: Resource = room.get("layout")
	var spawn: Vector2 = layout.player_spawn
	var fall_limit: float = layout.fall_limit
	var pit_rect: Rect2 = Rect2()
	for segment: Resource in layout.segments:
		if segment.hole:
			pit_rect = segment.rect
	_check("P2_layout", spawn.x > 0.0 and fall_limit > spawn.y and pit_rect.size.x > 0.0,
		"spawn=%s fall_limit=%.1f pit=%s" % [str(spawn), fall_limit, str(pit_rect)])
	var player: CharacterBody2D = room.get_node("Player") as CharacterBody2D
	var drop_at: Vector2 = Vector2(pit_rect.position.x + pit_rect.size.x * 0.5, pit_rect.position.y - 8.0)
	player.global_position = drop_at
	player.velocity = Vector2.ZERO
	var crossed_fall_limit: bool = false
	var deepest: float = drop_at.y
	for i: int in range(240):
		await get_tree().physics_frame
		deepest = maxf(deepest, player.global_position.y)
		if player.global_position.y > fall_limit:
			crossed_fall_limit = true
			break
	_check("P2_pit_is_hole", crossed_fall_limit,
		"drop_at=%s deepest=%.1f fall_limit=%.1f" % [str(drop_at), deepest, fall_limit])
	await get_tree().physics_frame
	await get_tree().physics_frame
	var back: Vector2 = player.global_position
	_check("P2_respawn", absf(back.x - spawn.x) <= 1.0 and absf(back.y - spawn.y) <= 2.0,
		"back=%s spawn=%s" % [str(back), str(spawn)])
	room.queue_free()
	await get_tree().process_frame


## P3：anim_table → SpriteFrames 产物一致性（BUG-018）。
func _probe_sprite_frames() -> void:
	var table: Resource = load(TABLE_PATH)
	_check("P3_table", table != null, "path=%s" % TABLE_PATH)
	if table == null:
		return
	var wanted: Dictionary = {}
	for entry: Resource in table.entries:
		var key: String = "%s/%s" % [entry.subject, entry.layer]
		if not wanted.has(key):
			wanted[key] = []
		(wanted[key] as Array).append(entry.state)
	var builder: RefCounted = BuilderScript.new()
	var result: Dictionary = builder.build(TABLE_PATH, OUT_DIR, false)
	var errors: Array = result.get("errors", [])
	_check("P3_build_ok", bool(result.get("ok", false)) and errors.is_empty(),
		"ok=%s errors=%s" % [str(result.get("ok")), str(errors)])
	var files: Dictionary = result.get("files", {})
	_check("P3_layer_count", files.size() == EXPECTED_LAYERS and files.size() == wanted.size(),
		"files=%d table=%d expected=%d" % [files.size(), wanted.size(), EXPECTED_LAYERS])
	var mismatch: Array[String] = []
	for key: String in wanted.keys():
		if not files.has(key):
			mismatch.append("no_file:%s" % key)
			continue
		var path: String = str(files[key])
		if not ResourceLoader.exists(path):
			mismatch.append("missing:%s" % key)
			continue
		var produced: SpriteFrames = load(path) as SpriteFrames
		if produced == null:
			mismatch.append("load_fail:%s" % key)
			continue
		var states: Array = wanted[key]
		for state: String in states:
			if not produced.has_animation(state):
				mismatch.append("anim:%s/%s" % [key, state])
		if produced.get_animation_names().size() != states.size():
			mismatch.append("count:%s got=%d want=%d" % [key, produced.get_animation_names().size(), states.size()])
	_check("P3_files_match", mismatch.is_empty(), "mismatch=%s" % str(mismatch))


## P4：坑的物理语义来自 level_segment.hole，两个建造器必须同义（BUG-100 / G-09）。
## 手法：用「只有一段」的 layout 副本各建一次灰盒关卡，比对 实心 vs 坑 的碰撞/视觉增量，
## 这样道具节点在两边都存在、互相抵消，断言不依赖 L1 的段数与道具表。
func _probe_graybox_hole() -> void:
	var solid: Dictionary = await _graybox_with_segments(false, false)
	var hole: Dictionary = await _graybox_with_segments(true, false)
	var solid_skin: Dictionary = await _graybox_with_segments(false, true)
	var hole_skin: Dictionary = await _graybox_with_segments(true, true)
	## 旧纹理路径（use_terrain=false）独立留一组，保证 P4 双路判据都被真实执行。
	var legacy_solid: Dictionary = await _graybox_with_segments(false, false, false)
	var legacy_hole: Dictionary = await _graybox_with_segments(true, false, false)
	var legacy_solid_skin: Dictionary = await _graybox_with_segments(false, true, false)
	var legacy_hole_skin: Dictionary = await _graybox_with_segments(true, true, false)
	var layout: Variant = solid["layout"]
	_check("P4_base_solid", int(solid["bodies"]) >= 1 and int(solid["shapes"]) >= 1,
		"bodies=%d shapes=%d" % [int(solid["bodies"]), int(solid["shapes"])])
	_check("P4_hole_is_hole", int(hole["bodies"]) == int(solid["bodies"]) - 1,
		"hole_bodies=%d solid_bodies=%d" % [int(hole["bodies"]), int(solid["bodies"])])
	_check("P4_hole_no_shape", int(hole["shapes"]) == int(solid["shapes"]) - 1,
		"hole_shapes=%d solid_shapes=%d" % [int(hole["shapes"]), int(solid["shapes"])])
	var pit_color: Color = PROBE_PIT_COLOR
	var ground_color: Color = layout.debug_color_for("ground")
	_check("P4_hole_visual", (hole["polygons"] as Array).has(pit_color),
		"want=%s got=%s" % [str(pit_color), str(hole["polygons"])])
	_check("P4_solid_visual", (solid["polygons"] as Array).has(ground_color),
		"want=%s got=%s" % [str(ground_color), str(solid["polygons"])])
	## Terrain 路径：坑段不能刷瓦片，且实心段必须真的刷出瓦片。
	var terrain_ok: bool = int(solid["tiles"]) > 0 \
		and int(hole["tiles"]) == 0 \
		and int(hole_skin["tiles"]) == int(hole["tiles"])
	## 旧纹理路径：沿用原判据（坑不换皮，实心换皮后 TextureRect 增量 > 0）。
	var legacy_ok: bool = int(legacy_hole_skin["textures"]) == int(legacy_hole["textures"]) \
		and int(legacy_solid_skin["textures"]) > int(legacy_solid["textures"])
	_check("P4_hole_no_skin", terrain_ok and legacy_ok,
		"terrain: hole_skin_tiles=%d hole_tiles=%d solid_tiles=%d; legacy: hole_skin_textures=%d hole_textures=%d solid_skin_textures=%d solid_textures=%d; textures: hole_skin=%d hole=%d solid_skin=%d solid=%d" % [
			int(hole_skin["tiles"]), int(hole["tiles"]), int(solid["tiles"]),
			int(legacy_hole_skin["textures"]), int(legacy_hole["textures"]),
			int(legacy_solid_skin["textures"]), int(legacy_solid["textures"]),
			int(hole_skin["textures"]), int(hole["textures"]),
			int(solid_skin["textures"]), int(solid["textures"])])


## 用单段 layout 副本实例化 L1 灰盒关卡，返回碰撞体 / 碰撞形状 / 换皮矩形数 / 瓦片数 / 多边形颜色。
func _graybox_with_segments(hole: bool, art_skin: bool, use_terrain: bool = true) -> Dictionary:
	var level: Node2D = LevelScene.instantiate() as Node2D
	var base: Resource = level.get("layout")
	var copy: Resource = base.duplicate()
	var seg: Resource = SegmentRes.new()
	## 纵向 100 = 4 + 16*6，与 _build_terrain 的 16 px 网格（原点 y=4）对齐；
	## 若用 96，terrain 守卫会判 off-grid 并跳过，P4 的 tiles 分支就永远取不到正值。
	seg.set("rect", Rect2(64.0, 100.0, 32.0, 32.0))
	seg.set("kind", "ground")
	seg.set("hole", hole)
	var segs: Array = (copy.get("segments") as Array).duplicate()
	segs.clear()
	segs.append(seg)
	copy.set("segments", segs)
	copy.set("debug_pit", PROBE_PIT_COLOR)
	level.set("layout", copy)
	level.set("art_skin", art_skin)
	level.set("use_terrain", use_terrain)
	add_child(level)
	await get_tree().process_frame
	var info: Dictionary = {
		"layout": copy,
		"bodies": _count_class(level, "StaticBody2D"),
		"shapes": _count_class(level, "CollisionShape2D"),
		"textures": _count_class(level, "TextureRect"),
		"tiles": _count_tiles(level),
		"polygons": _polygon_colors(level),
	}
	level.queue_free()
	await get_tree().process_frame
	return info


func _count_class(node: Node, cls: String) -> int:
	var total: int = 1 if node.get_class() == cls else 0
	for child: Node in node.get_children():
		total += _count_class(child, cls)
	return total


## TileMapLayer 已用格数（递归）；没有 Terrain 层时返回 0，供 P4 选判据口径。
func _count_tiles(node: Node) -> int:
	var total: int = 0
	if node is TileMapLayer:
		total += (node as TileMapLayer).get_used_cells().size()
	for child: Node in node.get_children():
		total += _count_tiles(child)
	return total


func _polygon_colors(node: Node) -> Array:
	var colors: Array = []
	if node is Polygon2D:
		colors.append((node as Polygon2D).color)
	for child: Node in node.get_children():
		colors.append_array(_polygon_colors(child))
	return colors


func _check(check_name: String, ok: bool, detail: String) -> void:
	if ok:
		print("[test] name=%s result=PASS detail=%s" % [check_name, detail])
	else:
		_fails += 1
		print("[test] name=%s result=FAIL detail=%s" % [check_name, detail])
