extends CanvasLayer
## RK-037 玩家血条 HUD（M4 批 7）：60×4 常驻屏幕 (8,8)，只读 HealthComponent 信号。
## 唯一数据来源：HealthComponent.health_changed(current, max_hp)；本脚本不保存 gameplay 数值。
## 60/4/(8,8) 是 UI 表现常量（docs/backlog.md:128），不是 data/*.tres 的可调数值。
## 不改 Player.take_hit / 战斗逻辑；不打印日志（golden 场景不得新增数字 key=value）。
## 同帧语义：health_changed 是 HealthComponent.apply_damage 的同步 emit，信号处理内
## 立即写 FillClip.size.x，take_hit 返回时宽度已是新值；下一次 draw 显示。

const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const TRACK_TEXTURE: Texture2D = preload("res://assets/ui/ui_player_hp_bar_track_60x4.png")
const FULL_TEXTURE: Texture2D = preload("res://assets/ui/ui_player_hp_bar_full_60x4.png")

## UI 常量：60×4 常驻 (8,8)（docs/backlog.md:128）；尺寸/位置不是 gameplay 数值。
const BAR_SIZE: Vector2 = Vector2(60.0, 4.0)
const BAR_POSITION: Vector2 = Vector2(8.0, 8.0)
## 层级：HUD 在所有世界/角色绘制之上；具体 layer 值是工程选择，无 GDD 依据。
const BAR_LAYER: int = 10
## 满血可视宽度；与 BAR_SIZE.x 同值，单列便于宽度映射阅读。
const FILL_MAX: float = 60.0

var _health: HealthComponentRes
var _root: Control
var _track: TextureRect
var _fill_clip: Control
var _fill: TextureRect
var _built: bool = false


func _ready() -> void:
	_ensure_built()


## 由 Player._setup_hud() 在 add_child 后调用；连接信号并立即刷新到当前血量。
## 若 setup 先于 _ready 被调用，_ensure_built 仍会建好节点，不依赖节点树时序。
func setup(health: HealthComponentRes) -> void:
	_health = health
	_ensure_built()
	if _health == null:
		return
	_health.health_changed.connect(_on_health_changed)
	_on_health_changed(_health.current_hp(), _health.max_hp())


## 探针用只读查询：当前血量条的可视宽度（0..60）。
func visual_width() -> float:
	if _fill_clip == null:
		return 0.0
	return _fill_clip.size.x


## 程序化装配：CanvasLayer(Root)→Track / FillClip→Fill；无 .tscn、无 @export。
func _ensure_built() -> void:
	if _built:
		return
	_built = true
	layer = BAR_LAYER
	follow_viewport_enabled = false

	_root = Control.new()
	_root.name = "Root"
	_root.position = BAR_POSITION
	_root.size = BAR_SIZE
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_track = TextureRect.new()
	_track.name = "Track"
	_track.texture = TRACK_TEXTURE
	_track.position = Vector2.ZERO
	_track.size = BAR_SIZE
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_track.stretch_mode = TextureRect.STRETCH_KEEP
	_root.add_child(_track)

	_fill_clip = Control.new()
	_fill_clip.name = "FillClip"
	_fill_clip.position = Vector2.ZERO
	_fill_clip.size = BAR_SIZE
	_fill_clip.clip_contents = true
	_fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fill_clip)

	_fill = TextureRect.new()
	_fill.name = "Fill"
	_fill.texture = FULL_TEXTURE
	_fill.position = Vector2.ZERO
	_fill.size = BAR_SIZE
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill.stretch_mode = TextureRect.STRETCH_KEEP
	_fill_clip.add_child(_fill)


## 同步宽度映射：ratio 夹到 0..1，roundf(60*ratio)；1 HP 仍保留 1 px，0 HP 为 0。
## 无 defer/tween/_process；信号发出者 apply_damage/heal/revive_full 都在同一调用栈。
func _on_health_changed(current: int, max_hp: int) -> void:
	if _fill_clip == null:
		return
	var ratio: float = 0.0
	if max_hp > 0:
		ratio = clampf(float(current) / float(max_hp), 0.0, 1.0)
	var width: float = roundf(FILL_MAX * ratio)
	_fill_clip.size = Vector2(width, BAR_SIZE.y)
	_fill_clip.queue_redraw()
