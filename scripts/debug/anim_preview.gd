extends Node2D
## RK-022 动画预览：LEFT/RIGHT 换动画，SPACE 播放/暂停，UP/DOWN 单帧步进。
## 只用于看条带、锚点与身体/武器层的同步，不含 AI（苔甲卫状态机在 M4 RK-031）。

@export var body_path: NodePath = ^"Body"
@export var weapon_path: NodePath = ^"Weapon"

## 批 5 t73：golden 数值指标真源（data/anim_table.tres，只读不改玩法）。
const ANIM_TABLE_PATH: String = "res://data/anim_table.tres"

var _names: Array[String] = []
var _index: int = 0


func _ready() -> void:
	var body: AnimatedSprite2D = get_node(body_path) as AnimatedSprite2D
	if body == null or body.sprite_frames == null:
		push_error("[anim_preview] body_missing")
		return
	for name: StringName in body.sprite_frames.get_animation_names():
		_names.append(String(name))
	_names.sort()
	_index = maxi(_names.find("idle"), 0)
	_show_current()
	print("[anim_preview] animations=%s" % [str(_names)])
	_print_anim_table_metrics()


func _unhandled_input(event: InputEvent) -> void:
	if _names.is_empty():
		return
	var body: AnimatedSprite2D = get_node(body_path) as AnimatedSprite2D
	if event.is_action_pressed("ui_right"):
		_index = (_index + 1) % _names.size()
		_show_current()
	elif event.is_action_pressed("ui_left"):
		_index = (_index - 1 + _names.size()) % _names.size()
		_show_current()
	elif event.is_action_pressed("ui_accept"):
		body.playing = not body.playing
		if body.playing:
			body.play()
		print("[anim_preview] playing=%s" % str(body.playing))
	elif event.is_action_pressed("ui_up"):
		body.playing = false
		body.frame = (body.frame + 1) % body.sprite_frames.get_frame_count(body.animation)
		print("[anim_preview] frame=%d" % body.frame)
	elif event.is_action_pressed("ui_down"):
		body.playing = false
		var count: int = body.sprite_frames.get_frame_count(body.animation)
		body.frame = (body.frame - 1 + count) % count
		print("[anim_preview] frame=%d" % body.frame)


func _show_current() -> void:
	var body: AnimatedSprite2D = get_node(body_path) as AnimatedSprite2D
	var weapon: AnimatedSprite2D = get_node_or_null(weapon_path) as AnimatedSprite2D
	var state: String = _names[_index]
	body.play(state)
	var weapon_state: String = "missing"
	if weapon != null and weapon.sprite_frames != null and weapon.sprite_frames.has_animation(state):
		weapon.visible = true
		weapon.play(state)
		weapon_state = "on"
	elif weapon != null:
		weapon.visible = false
	print("[anim_preview] state=%s frames=%d fps=%.0f loop=%s weapon=%s" % [
		state,
		body.sprite_frames.get_frame_count(state),
		body.sprite_frames.get_animation_speed(state),
		str(body.sprite_frames.get_animation_loop(state)),
		weapon_state,
	])


## 批 5 t73：打印本场景 subject 的 body 层各状态帧数（[anim_table] state=… frames=…）。
## subject 从 Body 的 SpriteFrames 资源路径推导（<subject>_body_frames.tres）。
## 只在自身作为主场景运行时打印：被测试场景实例化时 current_scene 是测试根，
## 不打印，避免向其它 golden 场景日志泄漏指标。
func _print_anim_table_metrics() -> void:
	if get_tree().current_scene != self:
		return
	var body: AnimatedSprite2D = get_node_or_null(body_path) as AnimatedSprite2D
	if body == null or body.sprite_frames == null or body.sprite_frames.resource_path.is_empty():
		return
	var stem: String = body.sprite_frames.resource_path.get_file().trim_suffix(".tres")
	var subject: String = stem.trim_suffix("_body_frames")
	if subject == stem:
		return
	var table: Resource = load(ANIM_TABLE_PATH)
	if table == null:
		push_error("[anim_table] table_missing")
		return
	for entry: Resource in table.entries:
		if String(entry.subject) != subject or String(entry.layer) != "body":
			continue
		print("[anim_table] state=%s frames=%d" % [String(entry.state), int(entry.frames)])
