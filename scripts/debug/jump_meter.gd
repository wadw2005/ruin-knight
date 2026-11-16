extends Node
## 跳跃手感计测节点：挂在玩家下（Player/JumpMeter）。
## 离地记起点，追最高点：高度 = 起点 y − 空中最小 y（节点原点即脚底）。
## 落地时打印一次 [jump_result] apex= t_apex= air=，并在离地帧打印 [jump] source= t=
## （模块名 2026-11-15 起统一小写，见 .github/copilot-instructions.md §5）。

## 完成一次完整「起跳→落地」测量时发出。
signal landed(apex: float, t_apex: float, air: float, dx: float)

## 最近一次测量结果（叠加层读取）。
var last_apex: float = 0.0
var last_t_apex: float = 0.0
var last_air: float = 0.0
var last_dx: float = 0.0
var has_result: bool = false
var result_serial: int = 0

var _player: CharacterBody2D
var _tuning: Resource
var _last_jump_count: int = 0
var _measuring: bool = false
var _airborne: bool = false
var _start_y: float = 0.0
var _start_x: float = 0.0
var _min_y: float = 0.0
var _t_apex: float = 0.0
var _air_elapsed: float = 0.0
var _prev_y: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	add_to_group("jump_meter")
	_player = get_parent() as CharacterBody2D
	if _player == null:
		push_error("[jump_meter] parent_not_characterbody")
		set_physics_process(false)
		return
	_tuning = _player.get("tuning") as Resource
	_prev_y = _player.global_position.y
	_last_jump_count = int(_player.get("jump_count"))
	print("[jump_meter] ready player=%s" % _player.name)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_elapsed += delta
	var y: float = _player.global_position.y
	var jump_count: int = int(_player.get("jump_count"))
	if jump_count != _last_jump_count:
		_last_jump_count = jump_count
		_begin(y, delta)
		_prev_y = y
		return
	if _measuring:
		_air_elapsed += delta
		_min_y = minf(_min_y, y)
		if _t_apex <= 0.0 and _player.velocity.y >= 0.0:
			_t_apex = _air_elapsed
		if not _player.is_on_floor():
			_airborne = true
		elif _airborne:
			_finish()
	_prev_y = y


func _begin(y: float, delta: float) -> void:
	var kind: String = str(_player.get("last_jump_kind"))
	_measuring = true
	_airborne = false
	_start_y = y if kind == "coyote" else _prev_y
	_start_x = _player.global_position.x
	_min_y = minf(_start_y, y)
	_air_elapsed = delta
	_t_apex = 0.0
	print("[jump] source=%s t=%.2f" % [kind, _elapsed])


func _finish() -> void:
	_measuring = false
	_airborne = false
	if _t_apex <= 0.0:
		_t_apex = _air_elapsed
	last_apex = _start_y - _min_y
	last_t_apex = _t_apex
	last_air = _air_elapsed
	last_dx = _player.global_position.x - _start_x
	has_result = true
	result_serial += 1
	print("[jump_result] apex=%.1f t_apex=%.3f air=%.3f" % [last_apex, last_t_apex, last_air])
	landed.emit(last_apex, last_t_apex, last_air, last_dx)


## 设计目标高度（px），来自玩家手感资源。
func get_target_apex() -> float:
	if _tuning == null:
		return 0.0
	return float(_tuning.get("jump_height"))


## 设计目标到顶时间（s）。
func get_target_time_to_apex() -> float:
	if _tuning == null:
		return 0.0
	return float(_tuning.get("time_to_apex"))


## 设计目标总滞空（s）= 到顶时间 + 下落时间。
func get_target_air_time() -> float:
	if _tuning == null:
		return 0.0
	var height: float = float(_tuning.get("jump_height"))
	var fall_gravity: float = float(_tuning.call("get_fall_gravity"))
	return float(_tuning.get("time_to_apex")) + sqrt(2.0 * height / maxf(fall_gravity, 0.001))
