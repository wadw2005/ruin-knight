extends Node
## RK-037 玩家血条 HUD 探针（M4 批 7）：8 个 tag，见 out/exec-m1m2-fix/M4-batch07-dev.md §5。
## 只读 HUD 节点/宽度/信号结果，不写 res://，不依赖截图；MAXF 护栏；fails>0 → exit 1。
const P = preload("res://scripts/player/player.gd")
const PlayerScene = preload("res://scenes/player.tscn")
const HUD = preload("res://scripts/ui/player_hp_bar.gd")
const HEALTH = preload("res://scripts/components/health_component.gd")
const MAXF: int = 600
const BAR_SIZE: Vector2 = Vector2(60.0, 4.0)
const BAR_POS: Vector2 = Vector2(8.0, 8.0)

var fails: int = 0
var seen: int = 0
var p: P = null
var health: HEALTH = null
var hud: HUD = null
var root: Control = null
var track: TextureRect = null
var fill_clip: Control = null
var fill: TextureRect = null


func _ready() -> void:
	await _build()
	if hud == null or health == null or root == null or track == null or fill_clip == null or fill == null:
		_check("HB_build", false, "missing_nodes")
		_finish()
		return
	await _c_place()
	await _c_full()
	await _c_damage_1f()
	await _c_heal()
	await _c_no_extra()
	await _c_layer()
	await _c_zero()
	await _c_resurrect()
	_finish()


func _build() -> void:
	p = PlayerScene.instantiate() as P
	add_child(p)
	await _step(2)
	health = p.get("_health") as HEALTH
	hud = p.get_node_or_null("PlayerHpBar") as HUD
	if hud == null:
		return
	root = hud.get_node_or_null("Root") as Control
	track = hud.get_node_or_null("Root/Track") as TextureRect
	fill_clip = hud.get_node_or_null("Root/FillClip") as Control
	fill = hud.get_node_or_null("Root/FillClip/Fill") as TextureRect


func _step(n: int) -> void:
	for i: int in range(n):
		await get_tree().physics_frame
		seen += 1
		if seen > MAXF:
			_check("HB_MAXF", false, "seen=%d" % seen)
			get_tree().quit(1)
			return


func _check(tag: String, ok: bool, detail: String = "") -> void:
	if not ok:
		fails += 1
	print("[probe] check tag=%s ok=%s detail=(%s)" % [tag, str(ok), detail])


func _finish() -> void:
	print("[probe] summary fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _vec_eq(a: Vector2, b: Vector2) -> bool:
	return absf(a.x - b.x) <= 0.01 and absf(a.y - b.y) <= 0.01


func _num_eq(a: float, b: float) -> bool:
	return absf(a - b) <= 0.01


func _tex_path(t: Texture2D) -> String:
	return t.resource_path if t != null else ""


func _c_place() -> void:
	var layer_ok: bool = hud is CanvasLayer and (hud as CanvasLayer).layer == 10
	var parent_ok: bool = hud.get_parent() == p
	var root_ok: bool = _vec_eq(root.position, BAR_POS) and _vec_eq(root.size, BAR_SIZE)
	var track_ok: bool = _vec_eq(track.position, Vector2.ZERO) and _vec_eq(track.size, BAR_SIZE)
	var clip_ok: bool = fill_clip.clip_contents and _vec_eq(fill_clip.position, Vector2.ZERO) and _vec_eq(fill_clip.size, BAR_SIZE)
	var fill_ok: bool = _vec_eq(fill.position, Vector2.ZERO) and _vec_eq(fill.size, BAR_SIZE)
	var mouse_ok: bool = root.mouse_filter == Control.MOUSE_FILTER_IGNORE and track.mouse_filter == Control.MOUSE_FILTER_IGNORE and fill_clip.mouse_filter == Control.MOUSE_FILTER_IGNORE and fill.mouse_filter == Control.MOUSE_FILTER_IGNORE
	var filter_ok: bool = track.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and fill.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
	var tex_ok: bool = _tex_path(track.texture).ends_with("ui_player_hp_bar_track_60x4.png") and _tex_path(fill.texture).ends_with("ui_player_hp_bar_full_60x4.png")
	var order_ok: bool = root.get_child_count() == 2 and String(root.get_child(0).name) == "Track" and String(root.get_child(1).name) == "FillClip" and fill_clip.get_child_count() == 1
	var ok: bool = layer_ok and parent_ok and root_ok and track_ok and clip_ok and fill_ok and mouse_ok and filter_ok and tex_ok and order_ok
	_check("HB_place", ok, "layer=%s parent=%s root_pos=%s root_size=%s order=%s mouse=%s filter=%s tex=%s clip=%s" % [
		str(layer_ok), str(parent_ok), str(root.position), str(root.size), str(order_ok),
		str(mouse_ok), str(filter_ok), str(tex_ok), str(clip_ok),
	])


func _c_full() -> void:
	var w: float = hud.visual_width()
	var ok: bool = health.current_hp() == health.max_hp() and _num_eq(w, 60.0) and _num_eq(fill_clip.size.x, 60.0) and _num_eq(track.size.x, 60.0) and _num_eq(fill.size.x, 60.0)
	_check("HB_full", ok, "hp=%d/%d visual=%.1f clip=%.1f track=%.1f fill=%.1f" % [
		health.current_hp(), health.max_hp(), w, fill_clip.size.x, track.size.x, fill.size.x,
	])


func _c_damage_1f() -> void:
	var before: int = health.current_hp()
	var hit: bool = p.take_hit(10, "horizontal", null)
	var immediate: float = hud.visual_width()
	var hp_mid: int = health.current_hp()
	await _step(1)
	var later: float = hud.visual_width()
	var ok: bool = hit and before == 100 and hp_mid == 90 and _num_eq(immediate, 54.0) and _num_eq(later, 54.0)
	_check("HB_damage_1f", ok, "hit=%s before=%d hp=%d immediate=%.1f next=%.1f" % [
		str(hit), before, hp_mid, immediate, later,
	])


func _c_heal() -> void:
	health.heal(10)
	var w: float = hud.visual_width()
	var ok: bool = health.current_hp() == 100 and _num_eq(w, 60.0)
	_check("HB_heal", ok, "hp=%d visual=%.1f" % [health.current_hp(), w])


func _c_no_extra() -> void:
	var textures: int = hud.find_children("*", "TextureRect", true, false).size()
	var labels: int = hud.find_children("*", "Label", true, false).size()
	var bars: int = hud.find_children("*", "ProgressBar", true, false).size()
	var tbars: int = hud.find_children("*", "TextureProgressBar", true, false).size()
	var bad_names: String = ""
	for node: Node in hud.find_children("*", "", true, false):
		var nm: String = String(node.name).to_lower()
		if nm.contains("enemy") or nm.contains("boss") or nm.contains("damage") or nm.contains("combo"):
			bad_names += String(node.name) + ","
	var ok: bool = textures == 2 and labels == 0 and bars == 0 and tbars == 0 and bad_names == ""
	_check("HB_no_extra", ok, "textures=%d labels=%d bars=%d tbars=%d bad=%s" % [textures, labels, bars, tbars, bad_names])


func _c_layer() -> void:
	var before: Vector2 = root.position
	p.global_position = Vector2(500.0, 100.0)
	await _step(1)
	var after: Vector2 = root.position
	var ok: bool = (hud as CanvasLayer).layer == 10 and not (hud as CanvasLayer).follow_viewport_enabled and _vec_eq(after, before) and _vec_eq(after, BAR_POS)
	_check("HB_layer", ok, "layer=%d follow=%s before=%s after=%s" % [
		(hud as CanvasLayer).layer, str((hud as CanvasLayer).follow_viewport_enabled), str(before), str(after),
	])


func _c_zero() -> void:
	health.revive_full(0.0)
	var applied: int = health.apply_damage(999, 1.0, false)
	var w: float = hud.visual_width()
	var ok: bool = applied == 100 and health.current_hp() == 0 and _num_eq(w, 0.0) and _num_eq(fill_clip.size.x, 0.0) and _num_eq(track.size.x, 60.0)
	_check("HB_zero", ok, "applied=%d hp=%d visual=%.1f clip=%.1f track=%.1f" % [
		applied, health.current_hp(), w, fill_clip.size.x, track.size.x,
	])


## 复活路径：death 经 take_hit → HUD 同帧 0；resurrect → revive_full → HUD 同帧满格。
func _c_resurrect() -> void:
	health.revive_full(0.0)
	var dead_hit: bool = p.take_hit(999, "horizontal", null)
	var zero_w: float = hud.visual_width()
	p.resurrect(Vector2(24.0, 148.0))
	var hp: int = health.current_hp()
	var full_w: float = hud.visual_width()
	var ok: bool = dead_hit and hp == health.max_hp() and _num_eq(zero_w, 0.0) and _num_eq(full_w, 60.0)
	_check("HB_resurrect", ok, "dead_hit=%s zero=%.1f hp=%d full=%.1f" % [
		str(dead_hit), zero_w, hp, full_w,
	])
