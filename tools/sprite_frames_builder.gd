extends RefCounted
## RK-022：把 data/anim_table.tres 生成为 SpriteFrames 资源（data/sprite_frames/*.tres）。
## 为什么生成而不是手写：帧数/帧率只有一个来源（anim_table），手写 .tres 会出现
## 「表改了、SpriteFrames 没跟上」的静默漂移。生成产物不要手改，改表后重跑本脚本。
## 用法：godot --headless --path . --script tools/build_sprite_frames.gd
##       （或从场景调用 build()，见 out/rk016/run_build_sprite_frames.tscn）

const AnimTableRes = preload("res://scripts/resources/anim_table.gd")
const TABLE_PATH := "res://data/anim_table.tres"
const OUT_DIR := "res://data/sprite_frames/"
const FPS_ALLOWED: Array[float] = [4.0, 6.0, 8.0, 10.0, 12.0]


## 生成全部 SpriteFrames。返回 { ok, files: {key: path}, counts: {key: anim数}, errors: [] }
## **失败即不落盘**：先全量校验、再统一保存，任一条目非法时一个文件都不写，
## 避免「表里有 11 个动画、产物只剩 10 个」这种静默残缺（2026-11-12 负向测试发现）。
func build(table_path: String = TABLE_PATH, out_dir: String = OUT_DIR) -> Dictionary:
	var errors: Array[String] = []
	var files: Dictionary = {}
	var counts: Dictionary = {}
	var table: Resource = load(table_path)
	if table == null:
		return {"ok": false, "files": files, "counts": counts, "errors": ["load_failed %s" % table_path]}
	if not (table is AnimTableRes):
		return {"ok": false, "files": files, "counts": counts, "errors": ["wrong_type %s" % table_path]}

	var abs_dir: String = ProjectSettings.globalize_path(out_dir)
	var mk_err: int = DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(abs_dir):
		errors.append("mkdir_failed %s err=%d" % [out_dir, mk_err])

	var frames_by_key: Dictionary = {}
	var order: Array[String] = []
	for entry: Resource in table.entries:
		if entry.strip == null:
			errors.append("strip_missing subject=%s layer=%s state=%s" % [entry.subject, entry.layer, entry.state])
			continue
		if entry.frame_size.x <= 0 or entry.frame_size.y <= 0:
			errors.append("frame_size_invalid state=%s" % entry.state)
			continue
		var strip_frames: int = entry.strip.get_width() / entry.frame_size.x
		if strip_frames != entry.frames:
			errors.append("frames_mismatch state=%s strip=%d field=%d" % [entry.state, strip_frames, entry.frames])
			continue
		if entry.strip.get_height() != entry.frame_size.y:
			errors.append("height_mismatch state=%s strip=%d field=%d" % [
				entry.state, entry.strip.get_height(), entry.frame_size.y,
			])
			continue
		if not FPS_ALLOWED.has(snappedf(entry.fps, 0.001)):
			errors.append("fps_not_allowed state=%s fps=%s" % [entry.state, entry.fps])
			continue

		# 锚点与偏移必须自洽（style-bible §1.20）：feet 的 end.y 落在原点，center 居中
		var want_y: float = 0.0
		if entry.anchor == "feet":
			want_y = -float(entry.frame_size.y) * 0.5
		elif entry.anchor != "center":
			errors.append("anchor_unknown state=%s anchor=%s" % [entry.state, entry.anchor])
			continue
		if not is_equal_approx(entry.offset.y, want_y) or (entry.anchor == "center" and not is_zero_approx(entry.offset.x)):
			errors.append("anchor_offset_mismatch state=%s anchor=%s got=%s want_y=%.1f" % [
				entry.state, entry.anchor, entry.offset, want_y,
			])
			continue

		var key: String = "%s/%s" % [entry.subject, entry.layer]
		if not frames_by_key.has(key):
			var fresh: SpriteFrames = SpriteFrames.new()
			if fresh.has_animation("default"):
				fresh.remove_animation("default")
			frames_by_key[key] = fresh
			order.append(key)
		var frames: SpriteFrames = frames_by_key[key]
		if frames.has_animation(entry.state):
			errors.append("duplicate_animation key=%s state=%s" % [key, entry.state])
			continue
		frames.add_animation(entry.state)
		frames.set_animation_speed(entry.state, entry.fps)
		frames.set_animation_loop(entry.state, entry.loop)
		for i: int in range(entry.frames):
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = entry.strip
			atlas.region = Rect2(
				float(i * entry.frame_size.x), 0.0,
				float(entry.frame_size.x), float(entry.frame_size.y),
			)
			frames.add_frame(entry.state, atlas)
		counts[key] = int(counts.get(key, 0)) + 1

	if not errors.is_empty():
		return {"ok": false, "files": {}, "counts": counts, "errors": errors}

	for key: String in order:
		var path: String = out_dir + key.replace("/", "_") + "_frames.tres"
		var save_err: int = ResourceSaver.save(frames_by_key[key], path)
		if save_err != OK:
			errors.append("save_failed %s err=%d" % [path, save_err])
			continue
		files[key] = path

	return {"ok": errors.is_empty(), "files": files, "counts": counts, "errors": errors}
