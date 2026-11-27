extends Camera2D
## 水平跟随 + 死区 ±16px，垂直锁定房间中心；相机边缘不越出房间。
## 朝向前瞻写在 offset.x（不参与房间 clamp）：速度达到 look_ahead_start_speed 后向移动方向
## 前移 look_ahead，低于该速度则保持当前 offset 不回正；屏幕震动由外部写 shake_offset。
## 重生 / 换房间 / 传送等瞬移交互前调用 reset_look_ahead() 清零，避免镜头带偏；
## change_scene 换场景时相机是新实例，offset 天然为 0，无需调用。

## 水平死区半径（px）：玩家相对屏幕中心偏移超过该值相机才移动
@export var deadzone_x: float = 16.0
## 朝向前瞻距离（px）：达到 look_ahead_start_speed 后前移该距离
@export var look_ahead: float = 12.0
## 前瞻起效速度（px/s）：低于该水平速度时保持当前前瞻量不动，避免停下后回正、点按甩镜头
@export_range(0.0, 400.0, 1.0, "suffix:px/s") var look_ahead_start_speed: float = 45.0
## 朝向前瞻缓动速度（px/s）：换方向时相机滑到另一侧的速度
@export_range(1.0, 600.0, 1.0, "suffix:px/s") var look_ahead_speed: float = 100.0
## 房间总宽（px），关卡脚本通过 set() 注入；0 = 未注入（BUG-026：缺省不许等于 L1 尺寸）
@export var room_width: float = 0.0
## 房间高（px），同时作为垂直锁定线：y = room_height * 0.5；0 = 未注入
@export var room_height: float = 0.0

var target: Node2D = null
## 屏幕震动偏移（px）：外部系统（如 Boss 演出）每帧写入，叠加到最终位置；默认零
var shake_offset: Vector2 = Vector2.ZERO

## 浮点累积的相机中心 x，避免整数对齐后丢失亚像素
var _center_x: float = 0.0
## 朝向前瞻的浮点值，offset.x 由它取整得到
var _look_ahead_x: float = 0.0
## 房间尺寸是否已注入（两个都 > 0）；未注入时拒绝跟随，不许静默套用旧缺省
var _room_valid: bool = false
## room_missing 只报一次，避免每帧刷屏
var _room_warned: bool = false


func _ready() -> void:
	enabled = true
	_center_x = global_position.x
	## 父节点的 _ready 晚于本节点，注入值要等一帧空闲后才是最终值（BUG-026）。
	## ready 日志也放到 _validate_room()：只有那里读到的才是注入后的真实 room（BUG-107）。
	call_deferred("_validate_room")


## 房间尺寸校验：0 = 未注入。缺省不再等于 L1 尺寸，忘 set() 时会显式报错并拒绝跟随。
## 尺寸有效时打印一次 ready（room 取注入后值，BUG-107）；无效时只报一次 room_missing。
func _validate_room() -> void:
	var was_valid: bool = _room_valid
	_room_valid = room_width > 0.0 and room_height > 0.0
	if not _room_valid:
		if _room_warned:
			return
		_room_warned = true
		push_error("[camera] room_missing width=%.0f height=%.0f —— 关卡脚本必须 set(room_width/room_height)" % [room_width, room_height])
		return
	if was_valid:
		return
	print("[camera] ready deadzone=%.1f look_ahead=%.1f start_speed=%.0f room=%.0fx%.0f" % [deadzone_x, look_ahead, look_ahead_start_speed, room_width, room_height])


func _physics_process(delta: float) -> void:
	if not _room_valid:
		_validate_room()
		if not _room_valid:
			return
	if target == null:
		return
	var half_width: float = _half_view_width()
	var target_x: float = target.global_position.x
	if target_x > _center_x + deadzone_x:
		_center_x = target_x - deadzone_x
	elif target_x < _center_x - deadzone_x:
		_center_x = target_x + deadzone_x
	var min_center: float = half_width
	var max_center: float = maxf(room_width - half_width, half_width)
	_center_x = clampf(_center_x, min_center, max_center)
	_update_look_ahead(delta, min_center, max_center)
	## 整数对齐：避免 16x16 瓦片滚动时半像素闪烁（GDD §2.6 P0）
	## BUG-083：先加震动偏移再取整，否则抖动期出现半像素（(160.5, 90.5)）。
	global_position = (Vector2(_center_x, room_height * 0.5) + shake_offset).round()


## 立即清零朝向前瞻与震动，并把镜头中心对准目标：
## 重生 / 换房间 / 传送等瞬移交互前调用，避免传送后镜头带偏。
func reset_look_ahead() -> void:
	_look_ahead_x = 0.0
	offset.x = 0.0
	shake_offset = Vector2.ZERO
	if not _room_valid or target == null:
		return
	var half_width: float = _half_view_width()
	var min_center: float = half_width
	var max_center: float = maxf(room_width - half_width, half_width)
	_center_x = clampf(target.global_position.x, min_center, max_center)
	global_position = Vector2(_center_x, room_height * 0.5).round()


## 半屏宽（px）：随视口尺寸与 zoom 推导，改分辨率或加 zoom 时 clamp 不会错位
func _half_view_width() -> float:
	var zoom_x: float = absf(zoom.x)
	if zoom_x < 0.001:
		return get_viewport_rect().size.x * 0.5
	return get_viewport_rect().size.x * 0.5 / zoom_x


## 朝向前瞻：速度达到 look_ahead_start_speed 时用 move_toward 缓动到「移动方向 × look_ahead」，
## 低于该速度保持当前值（停下不回正）；写入前夹在房间内并取整，避免推出房间或半像素闪烁
func _update_look_ahead(delta: float, min_center: float, max_center: float) -> void:
	var vx: float = _target_velocity_x()
	if absf(vx) >= look_ahead_start_speed:
		var target_offset: float = signf(vx) * look_ahead
		_look_ahead_x = move_toward(_look_ahead_x, target_offset, look_ahead_speed * delta)
	var min_offset: float = min_center - _center_x
	var max_offset: float = maxf(max_center - _center_x, min_offset)
	_look_ahead_x = clampf(_look_ahead_x, min_offset, max_offset)
	offset.x = roundf(_look_ahead_x)


## 目标当前水平速度（px/s）：非 CharacterBody2D 视为静止，不做前瞻
func _target_velocity_x() -> float:
	if target is CharacterBody2D:
		return (target as CharacterBody2D).velocity.x
	return 0.0
