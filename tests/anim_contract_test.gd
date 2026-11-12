extends Node
## RK-022 契约测试：anim_table ↔ SpriteFrames ↔ 攻击步资源 三方一致，外加帧锚点与命名审计。
## 断言（任一失败即 exit 1）：
##   1. 4 层 SpriteFrames 存在，动画集合与 anim_table 完全一致（无多、无少、无重名）
##   2. 每动画帧数 / fps / loop 与表一致；fps ∈ {4,6,8,10,12}（style-bible §6.1）
##   3. 每帧 AtlasTexture 区域宽度 = 该层帧宽；所有帧 get_rect().end.y == 0（§1.20）
##   4. 攻击三段：表里的 fps/帧数 = weapon_rusted_blade.tres 对应步（AUD-01）
##   5. 不存在名为 dead 的动画；player/body 与 mossguard/body 必须有 death（AUD-09）

const TABLE_PATH := "res://data/anim_table.tres"
const OUT_DIR := "res://data/sprite_frames/"
const WEAPON_PATH := "res://data/weapon_rusted_blade.tres"
const FPS_ALLOWED: Array[float] = [4.0, 6.0, 8.0, 10.0, 12.0]
## 层 → 帧宽（帧高恒 32）
const LAYER_WIDTHS: Dictionary = {
	"player/body": 32,
	"player/weapon": 48,
	"mossguard/body": 32,
	"mossguard/weapon": 96,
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

	for key: String in LAYER_WIDTHS:
		_check(by_key.has(key), "table_has_layer", key)
		if by_key.has(key):
			_check_layer(key, int(LAYER_WIDTHS[key]), by_key[key])

	_cross_check_weapon(table)
	_audit_naming(table)
	_finish()


func _check_layer(key: String, frame_w: int, entries: Array) -> void:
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
		_check(FPS_ALLOWED.has(snappedf(fps, 0.001)), "fps_whitelist", "%s/%s fps=%.2f" % [key, state, fps])
		_check(frames.get_animation_loop(state) == entry.loop, "loop", "%s/%s" % [key, state])
		for i: int in range(count):
			var tex: Texture2D = frames.get_frame_texture(state, i)
			_check(tex != null, "frame_texture", "%s/%s f%d" % [key, state, i])
			if tex == null:
				continue
			_check(tex.get_width() == frame_w, "frame_width", "%s/%s f%d got=%d want=%d" % [
				key, state, i, tex.get_width(), frame_w,
			])
			var probe: Sprite2D = Sprite2D.new()
			probe.texture = tex
			probe.centered = true
			probe.offset = Vector2(0.0, -16.0)
			add_child(probe)
			var feet: float = probe.get_rect().end.y
			_check(is_zero_approx(feet), "feet_at_origin", "%s/%s f%d end_y=%.2f" % [key, state, i, feet])
			probe.queue_free()
	print("[anim] layer=%s anims=%d ok" % [key, entries.size()])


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
				_check(is_equal_approx(entry.fps, step.body_fps), "aud01_fps", "%s anim=%.2f weapon=%.2f" % [
					step.state_name, entry.fps, step.body_fps,
				])
		_check(found, "aud01_entry_present", str(step.state_name))


func _audit_naming(table: Resource) -> void:
	var keys: Array[String] = ["player/body", "player/weapon", "mossguard/body", "mossguard/weapon"]
	for key: String in keys:
		var frames: SpriteFrames = load(OUT_DIR + key.replace("/", "_") + "_frames.tres") as SpriteFrames
		if frames == null:
			continue
		_check(not frames.has_animation("dead"), "aud09_no_dead_anim", key)
	_check(_has_entry(table, "player", "body", "death"), "aud09_player_death_present", "player/body")
	_check(_has_entry(table, "mossguard", "body", "death"), "aud09_mossguard_death_present", "mossguard/body")


func _has_entry(table: Resource, subject: String, layer: String, state: String) -> bool:
	for entry: Resource in table.entries:
		if entry.subject == subject and entry.layer == layer and entry.state == state:
			return true
	return false


func _check(condition: bool, label: String, detail: String) -> void:
	if condition:
		return
	_fails += 1
	printerr("[anim] FAIL %s %s" % [label, detail])


func _finish() -> void:
	print("[anim] result fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
