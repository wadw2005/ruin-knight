extends CharacterBody2D
## M1 灰盒玩家控制器：地面移动、跳跃曲线、土狼时间、跳跃缓冲、拐角修正。
## 观测位置统一使用碰撞盒底部中点（脚底），碰撞盒 8x14 位于节点上方。

## 手感参数资源（scripts/resources/player_tuning.gd）：数值全部来自该资源，本脚本不再保存。
const PlayerTuningRes = preload("res://scripts/resources/player_tuning.gd")

## 资源默认值即 M1 验收值，见 data/player_tuning.tres。
@export var tuning: PlayerTuningRes

## 武器资源（scripts/resources/weapon_data.gd）：三段攻击的伤害、判定、击退、时长、帧率、
## 条带引用全部来自该资源，本脚本不保存任何攻击数值。默认指向唯一武器。
const WeaponDataRes = preload("res://scripts/resources/weapon_data.gd")

## 玩家唯一武器：data/weapon_rusted_blade.tres
@export var weapon: WeaponDataRes = preload("res://data/weapon_rusted_blade.tres")

## 灰盒开关（RK-022）：两个 Polygon2D 只作调试对照，默认隐藏、改用 AnimatedSprite2D。
@export var show_graybox: bool = false

## 动画层（RK-022）：帧数与帧率来自 data/anim_table.tres 生成的 SpriteFrames，
## 本脚本只决定"播哪个动画"，不保存任何帧数/帧率数值。
@onready var _body_sprite: AnimatedSprite2D = $Sprite
@onready var _weapon_sprite: AnimatedSprite2D = $WeaponSprite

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
	_validate_weapon()
	_apply_graybox_visibility()
	_play_state("idle")


## 灰盒可见性：默认关（看精灵），调试时把 show_graybox 打开做位置对照。
func _apply_graybox_visibility() -> void:
	var body: Polygon2D = get_node_or_null("Body") as Polygon2D
	var head: Polygon2D = get_node_or_null("Head") as Polygon2D
	if body != null:
		body.visible = show_graybox
	if head != null:
		head.visible = show_graybox


## 武器资源自检：条带宽度/高度、帧数、帧率表、刀光同帧序、判定盒合法性。
## 资源写错时立刻 push_error，不让错值静默进入战斗。
func _validate_weapon() -> void:
	if weapon == null:
		push_error("[weapon] missing")
		return
	var count: int = weapon.steps.size()
	if count != 3:
		push_error("[weapon] step_count expect=3 got=%d" % count)
	for i in count:
		var step: Resource = weapon.steps[i]
		var step_name: String = step.state_name
		print("[weapon] step i=%d state=%s damage=%d hitbox=%s knockback=%.0f total_s=%.2f" % [
			i, step_name, step.damage, step.hitbox_size,
			step.knockback, step.windup_s + step.active_s + step.recover_s,
		])
		if step.hitbox_size.x <= 0 or step.hitbox_size.y <= 0:
			push_error("[weapon] hitbox_invalid step=%s size=%s" % [step_name, step.hitbox_size])
		if step.body_strip == null:
			push_error("[weapon] body_missing step=%s" % step_name)
			continue
		if step.frame_size.x <= 0 or step.frame_size.y <= 0:
			push_error("[weapon] frame_size_invalid step=%s size=%s" % [step_name, step.frame_size])
			continue
		var strip_frames: int = step.body_strip.get_width() / step.frame_size.x
		if strip_frames != step.body_frames:
			push_error("[weapon] body_frames_mismatch step=%s strip=%d field=%d" % [
				step_name, strip_frames, step.body_frames,
			])
		if step.body_strip.get_height() != step.frame_size.y:
			push_error("[weapon] body_height_mismatch step=%s strip=%d field=%d" % [
				step_name, step.body_strip.get_height(), step.frame_size.y,
			])
		if not _is_fps_allowed(step.body_fps):
			push_error("[weapon] fps_not_allowed step=%s fps=%s" % [step_name, step.body_fps])
		if step.fx_strip != null and step.fx_frames != step.body_frames:
			push_error("[weapon] fx_frames_mismatch step=%s fx=%d body=%d" % [
				step_name, step.fx_frames, step.body_frames,
			])
	print("[weapon] loaded name=%s steps=%d combo_window=%.2f attack_buffer=%.2f" % [
		weapon.display_name, count, weapon.combo_window, weapon.attack_buffer,
	])


## 帧率表（style-bible §6.1）：只允许 4 / 6 / 8 / 10 / 12 fps。
func _is_fps_allowed(fps: float) -> bool:
	return [4.0, 6.0, 8.0, 10.0, 12.0].has(snappedf(fps, 0.001))


func _physics_process(delta: float) -> void:
	var grounded: bool = is_on_floor()
	if grounded:
		_coyote_timer = tuning.coyote_time
		_air_elapsed = 0.0
		_jump_used = false
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
		_air_elapsed += delta

	_update_buffer(delta)
	_handle_horizontal(delta, grounded)
	_handle_jump_input(grounded)

	## 半步重力（速度 Verlet）：帧内先累积半帧重力再位移，位移后补另半帧，抵消离散误差。
	_apply_gravity(delta * 0.5, grounded)
	## 位移起点的竖直速度：落地帧用它作接触速度，比帧首速度少算半帧重力。
	var pre_move_vy: float = velocity.y
	move_and_slide()
	_correct_ceiling()
	_apply_gravity(delta * 0.5, is_on_floor())
	_post_move(pre_move_vy)
	_sync_animation()


## 动画选择（RK-022 最小接线）：空中按升降分两帧，地面按速度分 idle/run。
## 攻击/受击/死亡等状态动画由 M3 状态机（RK-024/025）接管，本脚本不越界。
func _sync_animation() -> void:
	if _body_sprite == null:
		return
	if not is_on_floor():
		_play_state("jump_rise" if velocity.y < 0.0 else "jump_fall")
	elif absf(velocity.x) > 5.0:
		_play_state("run")
	else:
		_play_state("idle")


## 播放指定状态；身体与武器层同帧序（style-bible §6.7），朝向用 flip_h（§1.22）。
func _play_state(state: String) -> void:
	if _body_sprite == null or _body_sprite.sprite_frames == null:
		return
	if _body_sprite.sprite_frames.has_animation(state) and _body_sprite.animation != StringName(state):
		_body_sprite.play(state)
	if _weapon_sprite != null and _weapon_sprite.sprite_frames != null:
		if _weapon_sprite.sprite_frames.has_animation(state):
			if _weapon_sprite.animation != StringName(state):
				_weapon_sprite.play(state)
		var facing_left: bool = absf(velocity.x) > 1.0 and velocity.x < 0.0
		_body_sprite.flip_h = facing_left
		_weapon_sprite.flip_h = facing_left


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
		var accel: float = tuning.acceleration if grounded else tuning.air_acceleration
		velocity.x = move_toward(velocity.x, dir * tuning.max_speed, accel * delta)
		_sliding = false
		if grounded and absf(velocity.x) >= tuning.max_speed - 0.001 and not _accel_logged:
			_accel_logged = true
			print("[player] accel_to_max speed=%.1f" % absf(velocity.x))
	elif grounded:
		_accel_logged = false
		if velocity.x != 0.0:
			if not _sliding:
				_sliding = true
				_slide_start_x = global_position.x
			velocity.x = move_toward(velocity.x, 0.0, tuning.friction * delta)
			if velocity.x == 0.0:
				print("[player] stop slide=%.2f speed=0.0" % absf(global_position.x - _slide_start_x))
				_sliding = false


func _apply_gravity(delta: float, grounded: bool) -> void:
	if grounded and not _jump_used:
		if velocity.y > 0.0:
			velocity.y = 0.0
		return
	var gravity: float = tuning.get_jump_gravity() if velocity.y < 0.0 else tuning.get_fall_gravity()
	velocity.y = minf(velocity.y + gravity * delta, tuning.max_fall_speed)


func _handle_jump_input(grounded: bool) -> void:
	if Input.is_action_just_pressed("jump"):
		if _jump_used and not grounded:
			last_denied_reason = "airborne"
			print("[player] jump_denied reason=airborne")
			_buffer_timer = tuning.jump_buffer_time
			_buffer_reason = "airborne"
			_buffer_denial_logged = true
		else:
			_buffer_timer = tuning.jump_buffer_time
			_buffer_denial_logged = false
			if _air_elapsed < tuning.coyote_time + tuning.denial_reason_grace:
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
		var elapsed: float = tuning.jump_buffer_time - _buffer_timer
		_do_jump("buffered")
		last_buffered_elapsed = elapsed
		print("[player] jump_buffered elapsed=%.3f" % elapsed)
		_buffer_timer = 0.0


func _do_jump(kind: String) -> void:
	velocity.y = -tuning.get_jump_velocity()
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
	print("[player] jump_start v0=%.1f kind=%s" % [tuning.get_jump_velocity(), kind])
	if kind == "coyote":
		last_coyote_elapsed = _air_elapsed
		print("[player] jump_coyote elapsed=%.3f" % _air_elapsed)


func _correct_ceiling() -> void:
	if not is_on_ceiling():
		return
	var steps: int = int(roundf(tuning.corner_correction))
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
