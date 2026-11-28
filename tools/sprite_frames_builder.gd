extends RefCounted
## RK-022：把 data/anim_table.tres 生成为 SpriteFrames 资源（data/sprite_frames/*.tres）。
## 为什么生成而不是手写：帧数/帧率只有一个来源（anim_table），手写 .tres 会出现
## 「表改了、SpriteFrames 没跟上」的静默漂移。生成产物不要手改，改表后重跑本脚本。
## 用法：godot --headless --path . --script tools/build_sprite_frames.gd（write=true，真落盘）
##       godot --headless --path . scenes/tests/sprite_frames_build.tscn（默认 dry-run，只校验不写盘）
## **默认 dry-run**：2026-11-15 实测发现「跑一次生成器就改写 4 个 .tres 并剥掉全部 uid」，
## 把生成脚本放进门禁/回归会静默污染工作区，所以写盘必须显式 write=true。
## 写盘时先 load 已存在的 .tres 再原地覆盖，并在保存后把 gd_resource 头与每条 ext_resource 的
## uid 写回去（ResourceSaver 在无编辑器导入缓存时不写 uid）。**剩下的已知差异**：Godot 为
## sub_resource 重新生成的随机 id（AtlasTexture_xxxx）与动画数组顺序（按 anim_table 条目顺序重建），
## 语义等价、不被外部引用，属预期噪声。

const AnimTableRes = preload("res://scripts/resources/anim_table.gd")
## 帧率允许集唯一来源（BUG-112）：与运行时/合同测试/门禁共用 scripts/shared/anim_consts.gd。
const AnimConsts = preload("res://scripts/shared/anim_consts.gd")
const TABLE_PATH := "res://data/anim_table.tres"
const OUT_DIR := "res://data/sprite_frames/"


## 生成全部 SpriteFrames。返回 { ok, files: {key: path}, counts: {key: anim数}, errors: [] }
## **失败即不落盘**：先全量校验、再统一保存，任一条目非法时一个文件都不写，
## 避免「表里有 11 个动画、产物只剩 10 个」这种静默残缺（2026-11-12 负向测试发现）。
## 判据只在 validate_table() 里写一次：build_sprite_frames.gd 与 _runner.gd 两个入口都只调 build()。
func build(table_path: String = TABLE_PATH, out_dir: String = OUT_DIR, write: bool = false) -> Dictionary:
	var files: Dictionary = {}
	var table: Resource = load(table_path)
	if table == null:
		return {"ok": false, "files": files, "counts": {}, "errors": ["load_failed %s" % table_path]}
	if not (table is AnimTableRes):
		return {"ok": false, "files": files, "counts": {}, "errors": ["wrong_type %s" % table_path]}

	var abs_dir: String = ProjectSettings.globalize_path(out_dir)
	var mk_err: int = DirAccess.make_dir_recursive_absolute(abs_dir)

	var check: Dictionary = validate_table(table)
	var errors: Array[String] = check["errors"]
	var counts: Dictionary = check["counts"]
	var frames_by_key: Dictionary = check["frames_by_key"]
	var order: Array[String] = check["order"]
	if mk_err != OK and not DirAccess.dir_exists_absolute(abs_dir):
		errors.append("mkdir_failed %s err=%d" % [out_dir, mk_err])
	if not errors.is_empty():
		return {"ok": false, "files": {}, "counts": counts, "errors": errors}

	for key: String in order:
		var path: String = out_dir + key.replace("/", "_") + "_frames.tres"
		if not write:
			files[key] = path
			continue
		var frames: SpriteFrames = frames_by_key[key]
		# 原地覆盖已存在的资源：新建对象直接 save 会让 .tres 丢掉 uid（实测 35 行 diff）
		if ResourceLoader.exists(path):
			var existing: SpriteFrames = load(path) as SpriteFrames
			if existing != null:
				_overwrite(existing, frames)
				frames = existing
		var save_err: int = _save_keep_uid(path, frames)
		if save_err != OK:
			errors.append("save_failed %s err=%d" % [path, save_err])
			continue
		files[key] = path

	return {"ok": errors.is_empty(), "files": files, "counts": counts, "errors": errors}


## 校验整张 anim_table，返回 { errors, frames_by_key, counts, order }。
## 帧宽整除判据必须在 int 除法之前：32/31 先截断成 1 会假通过（BUG 条目：FPS/整除口径）。
func validate_table(table: Resource) -> Dictionary:
	var errors: Array[String] = []
	var frames_by_key: Dictionary = {}
	var counts: Dictionary = {}
	var order: Array[String] = []
	for entry: Resource in table.entries:
		if entry.strip == null:
			errors.append("strip_missing subject=%s layer=%s state=%s" % [entry.subject, entry.layer, entry.state])
			continue
		if entry.frame_size.x <= 0 or entry.frame_size.y <= 0:
			errors.append("frame_size_invalid state=%s" % entry.state)
			continue
		if entry.strip.get_width() % entry.frame_size.x != 0:
			errors.append("width_not_divisible state=%s strip_w=%d frame_w=%d" % [
				entry.state, entry.strip.get_width(), entry.frame_size.x,
			])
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
		if not AnimConsts.FPS_ALLOWED.has(snappedf(entry.fps, 0.001)):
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
	return {"errors": errors, "frames_by_key": frames_by_key, "counts": counts, "order": order}


## 保存并恢复 uid 属性。
## Godot 的 ResourceSaver.save 在无编辑器导入缓存时不会写 uid（实测 gd_resource 头与
## 每条 ext_resource 的 uid 全被剥掉），所以先记下旧文件的 uid，落盘后按 path 写回去。
func _save_keep_uid(path: String, frames: SpriteFrames) -> int:
	var prev_text: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var prev_uids: Dictionary = _read_ext_uids(prev_text)
	var prev_header: String = _read_header_uid(prev_text)
	var err: int = ResourceSaver.save(frames, path)
	if err != OK:
		return err
	if prev_uids.is_empty() and prev_header.is_empty():
		return OK
	var fresh_text: String = FileAccess.get_file_as_string(path)
	var lines: PackedStringArray = fresh_text.split("\n")
	for i: int in range(lines.size()):
		lines[i] = _restore_uid_line(lines[i], prev_uids, prev_header)
	var out: String = "\n".join(lines)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(out)
	f.close()
	return OK


func _read_ext_uids(text: String) -> Dictionary:
	var out: Dictionary = {}
	var re_path := RegEx.new()
	re_path.compile("path=\"(?<p>[^\"]+)\"")
	var re_uid := RegEx.new()
	re_uid.compile("uid=\"(?<u>uid://[a-z0-9]+)\"")
	for line: String in text.split("\n"):
		if not line.begins_with("[ext_resource"):
			continue
		var m_path: RegExMatch = re_path.search(line)
		var m_uid: RegExMatch = re_uid.search(line)
		if m_path != null and m_uid != null:
			out[m_path.get_string("p")] = m_uid.get_string("u")
	return out


func _read_header_uid(text: String) -> String:
	var re := RegEx.new()
	re.compile("uid=\"(?<u>uid://[a-z0-9]+)\"")
	for line: String in text.split("\n"):
		if line.begins_with("[gd_resource"):
			var m: RegExMatch = re.search(line)
			return m.get_string("u") if m != null else ""
	return ""


func _restore_uid_line(line: String, ext_uids: Dictionary, header_uid: String) -> String:
	if not line.ends_with("]") or line.contains("uid=\""):
		return line
	if line.begins_with("[gd_resource") and not header_uid.is_empty():
		return line.substr(0, line.length() - 1) + " uid=\"%s\"]" % header_uid
	if not line.begins_with("[ext_resource"):
		return line
	var re_path := RegEx.new()
	re_path.compile("path=\"(?<p>[^\"]+)\"")
	var m: RegExMatch = re_path.search(line)
	if m == null:
		return line
	var uid: String = str(ext_uids.get(m.get_string("p"), ""))
	if uid.is_empty():
		return line
	# Godot 的规范顺序是 type= / uid= / path= / id=，uid 必须插在 path 之前，否则整行都算改动
	var path_attr: String = "path=\"%s\"" % m.get_string("p")
	return line.replace(path_attr, "uid=\"%s\" %s" % [uid, path_attr])


## 把 src 的全部动画搬进 dst（清空后逐条重建），保持 dst 的资源身份不变。
func _overwrite(dst: SpriteFrames, src: SpriteFrames) -> void:
	for anim: StringName in dst.get_animation_names():
		dst.remove_animation(anim)
	for anim: StringName in src.get_animation_names():
		dst.add_animation(anim)
		dst.set_animation_speed(anim, src.get_animation_speed(anim))
		dst.set_animation_loop(anim, src.get_animation_loop(anim))
		for i: int in range(src.get_frame_count(anim)):
			dst.add_frame(anim, src.get_frame_texture(anim, i))
