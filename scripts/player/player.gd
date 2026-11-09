extends CharacterBody2D
## M1 灰盒玩家控制器：地面移动、跳跃曲线、土狼时间、跳跃缓冲、拐角修正。
## 观测位置统一使用碰撞盒底部中点（脚底），碰撞盒 8x14 位于节点上方。

## 水平手感参数：暴露到 Inspector，便于边跑边调；默认值与 M1 验收一致。
## 水平最大速度（px/s）
@export_range(0.0, 400.0, 1.0) var max_speed: float = 90.0
## 地面加速度（px/s²）
@export_range(0.0, 5000.0, 10.0) var acceleration: float = 900.0
## 地面摩擦减速度（px/s²）
@export_range(0.0, 8000.0, 10.0) var friction: float = 1200.0
## 空中加速度（px/s²）
@export_range(0.0, 5000.0, 10.0) var air_acceleration: float = 700.0
## 最大下落速度（px/s）
@export_range(0.0, 1200.0, 10.0) var max_fall_speed: float = 420.0
## 土狼时间（s）
@export_range(0.0, 0.5, 0.005) var coyote_time: float = 0.10
## 跳跃缓冲时间（s）
@export_range(0.0, 0.5, 0.005) var jump_buffer_time: float = 0.10
## 拐角修正的最大水平偏移（px）
@export_range(0.0, 8.0, 0.5) var corner_correction: float = 3.0

const JUMP_HEIGHT: float = 56.0
const TIME_TO_APEX: float = 0.35
const FALL_GRAVITY_MULTIPLIER: float = 1.6

## 派生常量：v0 = 2h/t，g_up = v0/t，g_down = g_up * 1.6。
const JUMP_VELOCITY: float = 2.0 * JUMP_HEIGHT / TIME_TO_APEX
const GRAVITY_UP: float = JUMP_VELOCITY / TIME_TO_APEX
const GRAVITY_DOWN: float = GRAVITY_UP * FALL_GRAVITY_MULTIPLIER

## 供自动化验收读取的最近一次观测值。
var last_jump_kind: String = ""
var last_apex_frames: int = 0
var last_apex_height: float = 0.0
var last_land_vy: float = 0.0
var last_land_dx: float = 0.0
var last_coyote_elapsed: float = 0.0
var last_buffered_elapsed: float = 0.0
var last_denied_reason: String = ""
var jump_count: int = 0

var _coyote_timer: float = 0.0
var _air_elapsed: float = 0.0
var _buffer_timer: float = 0.0
var _buffer_reason: String = ""
var _buffer_denial_logged: bool = false
var _jump_used: bool = false
var _is_jumping: bool = false
var _apex_logged: bool = false
var _jump_frames: int = 0
var _jump_start_x: float = 0.0
var _jump_start_y: float = 0.0
var _was_on_floor: bool = true
var _sliding: bool = false
var _slide_start_x: float = 0.0
var _accel_logged: bool = false


func _ready() -> void:
	add_to_group("player")


func _physics_process(delta: float) -> void:
	var grounded: bool = is_on_floor()
	if grounded:
		_coyote_timer = coyote_time
		_air_elapsed = 0.0
		_jump_used = false
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
		_air_elapsed += delta

	_update_buffer(delta)
	_handle_horizontal(delta, grounded)
	_handle_jump_input(grounded)

	var pre_move_vy: float = velocity.y
	move_and_slide()
	_correct_ceiling()
	_apply_gravity(delta, is_on_floor())
	_post_move(pre_move_vy)


func _update_buffer(delta: float) -> void:
	if _buffer_timer <= 0.0:
		return
	_buffer_timer = maxf(_buffer_timer - delta, 0.0)
	if _buffer_timer == 0.0 and not _buffer_denial_logged:
		last_denied_reason = _buffer_reason
		print("[player] jump_denied reason=%s" % _buffer_reason)
		_buffer_denial_logged = true


func _handle_horizontal(delta: float, grounded: bool) -> void:
	var dir: float = Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		var accel: float = acceleration if grounded else air_acceleration
		velocity.x = move_toward(velocity.x, dir * max_speed, accel * delta)
		_sliding = false
		if grounded and absf(velocity.x) >= max_speed - 0.001 and not _accel_logged:
			_accel_logged = true
			print("[player] accel_to_max speed=%.1f" % absf(velocity.x))
	elif grounded:
		_accel_logged = false
		if velocity.x != 0.0:
			if not _sliding:
				_sliding = true
				_slide_start_x = global_position.x
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
			if velocity.x == 0.0:
				print("[player] stop slide=%.2f speed=0.0" % absf(global_position.x - _slide_start_x))
				_sliding = false


func _apply_gravity(delta: float, grounded: bool) -> void:
	if grounded and not _jump_used:
		if velocity.y > 0.0:
			velocity.y = 0.0
		return
	var gravity: float = GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func _handle_jump_input(grounded: bool) -> void:
	if Input.is_action_just_pressed("jump"):
		if _jump_used and not grounded:
			last_denied_reason = "airborne"
			print("[player] jump_denied reason=airborne")
			_buffer_timer = jump_buffer_time
			_buffer_reason = "airborne"
			_buffer_denial_logged = true
		else:
			_buffer_timer = jump_buffer_time
			_buffer_denial_logged = false
			if _air_elapsed < coyote_time + 0.08:
				_buffer_reason = "coyote_expired"
			else:
				_buffer_reason = "buffer_expired"
			if grounded:
				_do_jump("ground")
				_buffer_timer = 0.0
			elif _coyote_timer > 0.0:
				_do_jump("coyote")
				_buffer_timer = 0.0

	if _buffer_timer > 0.0 and grounded and not _jump_used:
		var elapsed: float = jump_buffer_time - _buffer_timer
		_do_jump("buffered")
		last_buffered_elapsed = elapsed
		print("[player] jump_buffered elapsed=%.3f" % elapsed)
		_buffer_timer = 0.0


func _do_jump(kind: String) -> void:
	velocity.y = -JUMP_VELOCITY
	_jump_used = true
	_is_jumping = true
	_apex_logged = false
	_jump_frames = 0
	_jump_start_x = global_position.x
	_jump_start_y = global_position.y
	last_jump_kind = kind
	last_apex_frames = 0
	last_apex_height = 0.0
	jump_count += 1
	print("[player] jump_start v0=%.1f kind=%s" % [JUMP_VELOCITY, kind])
	if kind == "coyote":
		last_coyote_elapsed = _air_elapsed
		print("[player] jump_coyote elapsed=%.3f" % _air_elapsed)


func _correct_ceiling() -> void:
	if not is_on_ceiling():
		return
	var steps: int = int(roundf(corner_correction))
	for step: int in range(1, steps + 1):
		for direction: float in [1.0, -1.0]:
			var offset: float = float(step) * direction
			var shifted: Transform2D = global_transform.translated(Vector2(offset, 0.0))
			if not test_move(shifted, Vector2(0.0, -2.0)):
				global_position.x += offset
				print("[player] ceiling_correct offset=%.1f" % offset)
				return


func _post_move(pre_move_vy: float) -> void:
	if _is_jumping and not _apex_logged:
		_jump_frames += 1
		if velocity.y >= -0.001:
			_apex_logged = true
			last_apex_frames = _jump_frames
			last_apex_height = _jump_start_y - global_position.y
			print("[player] apex frames=%d height=%.1f" % [last_apex_frames, last_apex_height])

	var grounded_now: bool = is_on_floor()
	if grounded_now and not _was_on_floor:
		last_land_vy = absf(pre_move_vy)
		last_land_dx = global_position.x - _jump_start_x
		if _is_jumping:
			var apex_text: String = ("%.2f" % last_apex_height) if _apex_logged else "unknown"
			print("[player] land vy=%.1f dx=%.1f apex=%s" % [last_land_vy, last_land_dx, apex_text])
		_is_jumping = false
		_jump_used = false
		velocity.y = 0.0
	_was_on_floor = grounded_now
