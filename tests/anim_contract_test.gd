extends Node
## RK-022 契约测试：anim_table ↔ SpriteFrames ↔ 攻击步资源 ↔ 场景偏移，四方一致。
## 断言（任一失败即 exit 1）：
##   1. 表里每个 (subject/layer) 都有对应 SpriteFrames；动画集合与表完全一致（无多、无少、无重名）
##   2. 每动画帧数 / fps / loop 与表一致；fps ∈ {4,6,8,10,12}（style-bible §6.1）
##   3. 每帧 AtlasTexture 宽度 = 该层帧宽；锚点按 entry.anchor 分派（§1.20）：
##        feet   → offset.y = -帧高/2，get_rect().end.y == 0
##        center → offset = 0，get_rect().get_center() == 0
##   4. 攻击三段：表里的 fps/帧数 = weapon_rusted_blade.tres 对应步（AUD-01）
##   5. 不存在名为 dead 的动画；player/body 与 mossguard/body 必须有 death（AUD-09）
##   6. 场景里的 AnimatedSprite2D offset 与表一致（手改场景偏移会导致脚底错位，必须红）

const TABLE_PATH := "res://data/anim_table.tres"
const OUT_DIR := "res://data/sprite_frames/"
const WEAPON_PATH := "res://data/weapon_rusted_blade.tres"
## 帧率允许集唯一来源（BUG-112）：不再在这里保存字面量副本。
const AnimConsts = preload("res://scripts/shared/anim_consts.gd")
## 必须存在的层：防止表被清空 / 层被误删后测试假绿
const KNOWN_LAYERS: Array[String] = [
	"player/body", "player/weapon", "mossguard/body", "mossguard/weapon",
	"boss/body", "boss/weapon",
]
## 场景偏移守卫：场景路径 → { 节点名: 层 key }。缺失的场景跳过（out/ 下的临时场景不入守卫）
const SCENE_GUARDS: Dictionary = {
	"res://scenes/player.tscn": {"Sprite": "player/body", "WeaponSprite": "player/weapon"},
	"res://scenes/enemies/mossguard.tscn": {"Body": "mossguard/body", "Weapon": "mossguard/weapon"},
	"res://scenes/enemies/boss.tscn": {"Body": "boss/body", "Weapon": "boss/weapon"},
}

var _fails: int = 0


func _ready() -> void:
	var table: Resource = load(TABLE_PATH)
	_check(table != null, "table_loads", TABLE_PATH)
	if table == null:
		_finish()
		return

	var by_key: Dictionary = {}
	for entry: Resource in table.entries:
		var key: String = "%s/%s" % [entry.subject, entry.layer]
		if not by_key.has(key):
			by_key[key] = []
		by_key[key].append(entry)

	for key: String in KNOWN_LAYERS:
		_check(by_key.has(key), "known_layer_present", key)
	for key: String in by_key:
		_check_layer(key, by_key[key])

	_cross_check_weapon(table)
	_audit_naming(by_key)
	_check_scene_offsets(by_key)
	_finish()


func _check_layer(key: String, entries: Array) -> void:
	var first: Resource = entries[0]
	var frame_size: Vector2i = first.frame_size
	for entry: Resource in entries:
		_check(entry.frame_size == frame_size, "layer_frame_size_uniform", "%s/%s got=%s want=%s" % [
			key, entry.state, entry.frame_size, frame_size,
		])
		_check(entry.anchor == first.anchor, "layer_anchor_uniform", "%s/%s got=%s want=%s" % [
			key, entry.state, entry.anchor, first.anchor,
		])
		_check(entry.offset == first.offset, "layer_offset_uniform", "%s/%s got=%s want=%s" % [
			key, entry.state, entry.offset, first.offset,
		])

	var path: String = OUT_DIR + key.replace("/", "_") + "_frames.tres"
	var frames: SpriteFrames = load(path) as SpriteFrames
	_check(frames != null, "sprite_frames_loads", path)
	if frames == null:
		return

	var anims: PackedStringArray = frames.get_animation_names()
	_check(anims.size() == entries.size(), "anim_count", "%s got=%d want=%d" % [key, anims.size(), entries.size()])

	for entry: Resource in entries:
		var state: String = entry.state
		_check(frames.has_animation(state), "anim_exists", "%s/%s" % [key, state])
		if not frames.has_animation(state):
			continue
		var count: int = frames.get_frame_count(state)
		_check(count == entry.frames, "frame_count", "%s/%s got=%d want=%d" % [key, state, count, entry.frames])
		var fps: float = frames.get_animation_speed(state)
		_check(is_equal_approx(fps, entry.fps), "fps", "%s/%s got=%.2f want=%.2f" % [key, state, fps, entry.fps])
		_check(AnimConsts.FPS_ALLOWED.has(snappedf(fps, 0.001)), "fps_whitelist", "%s/%s fps=%.2f" % [key, state, fps])
		_check(frames.get_animation_loop(state) == entry.loop, "loop", "%s/%s" % [key, state])
		for i: int in range(count):
			var tex: Texture2D = frames.get_frame_texture(state, i)
			_check(tex != null, "frame_texture", "%s/%s f%d" % [key, state, i])
			if tex == null:
				continue
			_check(tex.get_width() == frame_size.x, "frame_width", "%s/%s f%d got=%d want=%d" % [
				key, state, i, tex.get_width(), frame_size.x,
			])
			var probe: Sprite2D = Sprite2D.new()
			probe.texture = tex
			probe.centered = true
			probe.offset = entry.offset
			add_child(probe)
			var rect: Rect2 = probe.get_rect()
			if entry.anchor == "feet":
				_check(is_zero_approx(rect.end.y), "anchor_feet_at_origin", "%s/%s f%d end_y=%.2f" % [
					key, state, i, rect.end.y,
				])
			else:
				_check(rect.get_center().is_zero_approx(), "anchor_center_at_origin", "%s/%s f%d center=%s" % [
					key, state, i, rect.get_center(),
				])
			probe.queue_free()
	print("[anim] layer=%s anims=%d frame=%dx%d anchor=%s ok" % [
		key, entries.size(), frame_size.x, frame_size.y, first.anchor,
	])


func _cross_check_weapon(table: Resource) -> void:
	var weapon: Resource = load(WEAPON_PATH)
	_check(weapon != null, "weapon_loads", WEAPON_PATH)
	if weapon == null:
		return
	for step: Resource in weapon.steps:
		var found: bool = false
		for entry: Resource in table.entries:
			if entry.subject == "player" and entry.layer == "body" and entry.state == step.state_name:
				found = true
				_check(entry.frames == step.body_frames, "aud01_frames", "%s anim=%d weapon=%d" % [
					step.state_name, entry.frames, step.body_frames,
				])
				if step.body_strip != null and step.frame_size.x > 0:
					_check(step.body_strip.get_width() % step.frame_size.x == 0, "aud01_width_divisible", "%s strip=%d frame=%d" % [
						step.state_name, step.body_strip.get_width(), step.frame_size.x,
					])
				_check(is_equal_approx(entry.fps, step.body_fps), "aud01_fps", "%s anim=%.2f weapon=%.2f" % [
					step.state_name, entry.fps, step.body_fps,
				])
		_check(found, "aud01_entry_present", str(step.state_name))


func _audit_naming(by_key: Dictionary) -> void:
	for key: String in by_key:
		_check(not _has_anim(key, "dead"), "aud09_no_dead_anim", key)
	_check(_has_anim("player/body", "death"), "aud09_player_death_present", "player/body")
	_check(_has_anim("mossguard/body", "death"), "aud09_mossguard_death_present", "mossguard/body")


func _has_anim(key: String, state: String) -> bool:
	var frames: SpriteFrames = load(OUT_DIR + key.replace("/", "_") + "_frames.tres") as SpriteFrames
	if frames == null:
		return false
	return frames.has_animation(state)


## 场景偏移守卫：instantiate 但不 add_child（不跑 _ready），只读节点属性
func _check_scene_offsets(by_key: Dictionary) -> void:
	for scene_path: String in SCENE_GUARDS:
		if not ResourceLoader.exists(scene_path):
			print("[anim] skip scene=%s reason=missing" % scene_path)
			continue
		var packed: PackedScene = load(scene_path) as PackedScene
		_check(packed != null, "scene_loads", scene_path)
		if packed == null:
			continue
		var root: Node = packed.instantiate()
		var guards: Dictionary = SCENE_GUARDS[scene_path]
		for node_name: String in guards:
			var key: String = guards[node_name]
			var node: Node = root.find_child(node_name, false, false)
			_check(node is AnimatedSprite2D, "scene_sprite", "%s/%s" % [scene_path, node_name])
			if not (node is AnimatedSprite2D):
				continue
			if not by_key.has(key):
				_check(false, "scene_layer_in_table", "%s/%s" % [scene_path, key])
				continue
			var want: Vector2 = (by_key[key][0] as Resource).offset
			var got: Vector2 = (node as AnimatedSprite2D).offset
			_check(got.is_equal_approx(want), "scene_offset", "%s/%s got=%s want=%s" % [
				scene_path, node_name, got, want,
			])
		root.free()
	print("[anim] scene_guards=%d ok" % SCENE_GUARDS.size())


func _check(condition: bool, label: String, detail: String) -> void:
	if condition:
		return
	_fails += 1
	printerr("[anim] FAIL %s %s" % [label, detail])


func _finish() -> void:
	print("[anim] result fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
