extends Node
## 灰盒结构快照：实例化关卡，把运行时构建出的节点整表落盘，供迁移前后逐字节对拍。
##
## 入口场景：scenes/tests/graybox_dump.tscn
## 输出：res://out/graybox_tres/dump.txt（**默认 dry-run 不写盘**；显式 write=true 才落盘）
## 用法：改 level_scene / out_path 两个 @export 即可快照其它关卡（boss / l2）。
## 为什么默认 dry-run：这个场景进了 noheadless 回归，旧版每次跑都往 out/ 写 24KB，
## 把「只验证结构」的探针变成有副作用的生成器（BUG 条目：默认写 out/）。
##
## 只收录关卡脚本 new 出来的节点；.tscn 原始子节点（Player / Camera2D / FpsMonitor /
## Background）不入表——它们不由关卡数据驱动，位置会随输入漂移。
##
## 两段格式：
##   [dump.pos]   path=子节点序号路径（不含被跳过节点），几何 / 碰撞 / 纹理 / 动画全量
##   [dump.named] 显式命名节点（CheckpointPillar1 / GoalDoor / Prop_* / Skin* / Tiles），
##                按名字排序，用来捕捉改名
## 序号路径而非节点名：Godot 对同名兄弟自动改名（@StaticBody2D@12），名字会随构建顺序漂移；
## 序号路径只随结构漂移，正好是我们想抓的东西。

@export var level_scene: String = "res://scenes/levels/l1_graybox.tscn"
@export var out_path: String = "res://out/graybox_tres/dump.txt"
## 默认 false = 只打印节点数、不落盘；需要对拍再在场景里勾上或写 true。
@export var write: bool = false

const SKIP_NAMES: Array[String] = ["Player", "Camera2D", "FpsMonitor", "Background"]
const F: String = "%.3f"

var _pos_lines: PackedStringArray = PackedStringArray()
var _named_lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var packed: PackedScene = load(level_scene) as PackedScene
	if packed == null:
		printerr("[dump] error=load_failed scene=%s" % level_scene)
		get_tree().quit(1)
		return
	var level: Node = packed.instantiate()
	add_child(level)
	# add_child 同步跑完关卡 _ready：地形 / 道具 / 区域 / 检查点 / 门全部建好，一帧未过。
	_walk_children(level, "")
	var wrote: bool = _write() if write else false
	var ok: bool = wrote if write else true
	print("[dump] scene=%s pos=%d named=%d out=%s ok=%s mode=%s"
		% [level_scene, _pos_lines.size(), _named_lines.size(),
			out_path if write else "-", str(ok), "write" if write else "dry_run"])
	get_tree().quit(0 if ok else 1)


func _walk_children(node: Node, prefix: String) -> void:
	var index: int = 0
	for child: Node in node.get_children():
		if SKIP_NAMES.has(String(child.name)):
			continue
		var path: String = str(index) if prefix == "" else "%s.%d" % [prefix, index]
		index += 1
		_pos_lines.append(_node_line(child, path))
		var node_name: String = String(child.name)
		if not node_name.begins_with("@") and node_name != child.get_class():
			_named_lines.append("[dump.named] name=%s type=%s path=%s"
				% [node_name, child.get_class(), path])
		_walk_children(child, path)


func _node_line(node: Node, path: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("path=%s" % path)
	parts.append("type=%s" % node.get_class())
	if node is Control:
		var control: Control = node
		parts.append("pos=%s" % _vec(control.position))
		parts.append("size=%s" % _vec(control.size))
		parts.append("clip=%s" % str(control.clip_contents))
	elif node is Node2D:
		parts.append("pos=%s" % _vec((node as Node2D).position))
	if node is StaticBody2D:
		parts.append("layer=%d mask=%d" % [(node as StaticBody2D).collision_layer, (node as StaticBody2D).collision_mask])
	elif node is Area2D:
		parts.append("layer=%d mask=%d" % [(node as Area2D).collision_layer, (node as Area2D).collision_mask])
	if node is CollisionShape2D:
		var shape_node: CollisionShape2D = node
		parts.append("disabled=%s" % str(shape_node.disabled))
		var shape: Shape2D = shape_node.shape
		if shape is RectangleShape2D:
			parts.append("shape=rect size=%sx%s" % [F % (shape as RectangleShape2D).size.x, F % (shape as RectangleShape2D).size.y])
		else:
			parts.append("shape=%s" % ("none" if shape == null else shape.get_class()))
	if node is Polygon2D:
		var poly: Polygon2D = node
		parts.append("color=%s" % poly.color.to_html(true))
		parts.append("points=%s" % _points(poly.polygon))
	if node is Sprite2D:
		var sprite: Sprite2D = node
		parts.append("tex=%s" % _tex(sprite.texture))
		parts.append("centered=%s" % str(sprite.centered))
		parts.append("offset=%s" % _vec(sprite.offset))
		parts.append("filter=%d" % sprite.texture_filter)
	if node is TextureRect:
		var rect_node: TextureRect = node
		parts.append("tex=%s" % _tex(rect_node.texture))
		parts.append("stretch=%d repeat=%d filter=%d"
			% [rect_node.stretch_mode, rect_node.texture_repeat, rect_node.texture_filter])
	if node is AnimatedSprite2D:
		var anim_sprite: AnimatedSprite2D = node
		parts.append("anims=%s" % _frames(anim_sprite.sprite_frames))
		parts.append("centered=%s" % str(anim_sprite.centered))
		parts.append("offset=%s" % _vec(anim_sprite.offset))
		parts.append("filter=%d" % anim_sprite.texture_filter)
		parts.append("playing=%s" % str(anim_sprite.is_playing()))
	return "[dump.pos] " + " ".join(parts)


func _vec(value: Vector2) -> String:
	return "%s,%s" % [F % value.x, F % value.y]


func _points(points: PackedVector2Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for point: Vector2 in points:
		parts.append("(%s)" % _vec(point))
	return ";".join(parts)


func _tex(texture: Texture2D) -> String:
	if texture == null:
		return "none"
	if texture is AtlasTexture:
		var atlas: AtlasTexture = texture
		return "atlas(%s)@%s" % [_tex(atlas.atlas), _vec(atlas.region.position) + "+" + _vec(atlas.region.size)]
	if texture.resource_path != "":
		return texture.resource_path
	return "inline(%dx%d)" % [texture.get_width(), texture.get_height()]


func _frames(frames: SpriteFrames) -> String:
	if frames == null:
		return "none"
	var anim_names: PackedStringArray = frames.get_animation_names()
	anim_names.sort()
	var anims: PackedStringArray = PackedStringArray()
	for anim: String in anim_names:
		var frames_desc: PackedStringArray = PackedStringArray()
		for i: int in frames.get_frame_count(anim):
			frames_desc.append(_tex(frames.get_frame_texture(anim, i)))
		anims.append("%s[loop=%s speed=%.2f n=%d (%s)]" % [anim, str(frames.get_animation_loop(anim)),
			frames.get_animation_speed(anim), frames.get_frame_count(anim), ", ".join(frames_desc)])
	return "|".join(anims)


func _write() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path.get_base_dir()))
	var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_line("# graybox dump scene=%s nodes=%d" % [level_scene, _pos_lines.size()])
	file.store_line("# pos 段 = 子节点序号路径；named 段 = 显式命名节点（排序后）")
	for line: String in _pos_lines:
		file.store_line(line)
	file.store_line("# --- named ---")
	var named_sorted: PackedStringArray = _named_lines.duplicate()
	named_sorted.sort()
	for line: String in named_sorted:
		file.store_line(line)
	file.close()
	return true
