extends Node
## S01-S12 自动化验收：在 headless 下注入输入，测量玩家状态并断言。
## BUG-030：阈值从 data/player_tuning.tres 推导，测试不复制设计数值。

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const TUNING_PATH: String = "res://data/player_tuning.tres"
const ACTIONS: Array[String] = ["move_left", "move_right", "move_down", "jump", "attack", "block", "pause"]

var _player: CharacterBody2D
var _world: Node2D
var _fails: int = 0
var _tuning: Resource = null


func _ready() -> void:
	_tuning = load(TUNING_PATH)
	if _tuning == null:
		push_error("[test] movement tuning_missing path=%s" % TUNING_PATH)
		get_tree().quit(1)
		return
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	add_child(_player)
	_world = Node2D.new()
	add_child(_world)
	await _step(3)
	await _run_all()
	print("[test] result fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _run_all() -> void:
	await _test_s01()
	await _test_s02()
	await _test_s03_s05()
	await _test_s06()
	await _test_s07()
	await _test_s08()
	await _test_s09()
	await _test_s10()
	await _test_s11()
	await _test_s12()
	await _test_l01_land_lock()
	await _test_l02_buffered_land_skip()
	await _test_corner_correction()


func _step(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame
		await get_tree().process_frame


func _release_all() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _new_world() -> void:
	for child: Node in _world.get_children():
		## BUG-030：物理帧内不许 free()（会打断正在进行的物理查询），用 queue_free。
		child.queue_free()


## 从调参资源取一个 gameplay 数值；测试只做「推导」，不复制设计值。
func _t(prop_name: String) -> float:
	return float(_tuning.get(prop_name))


func _add_floor(x: float, w: float, top: float) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x + w * 0.5, top + 8.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, 16.0)
	shape_node.shape = rect
	body.add_child(shape_node)
	_world.add_child(body)


func _reset(x: float, top: float) -> void:
	_release_all()
	_player.global_position = Vector2(x, top)
	_player.call("reset_motion_state")
	await _step(3)


func _check(check_name: String, ok: bool, detail: String) -> void:
	if ok:
		print("[test] name=%s result=PASS detail=%s" % [check_name, detail])
	else:
		_fails += 1
		print("[test] name=%s result=FAIL detail=%s" % [check_name, detail])


## CAND-1-03：v²/(2a) 是连续积分值；60 Hz 下逐帧离散积分会多出约一帧的速度量，
## S01 的期望位移必须用同一离散公式推导，否则 ±1px 容差刚好盖住真实偏差（实测差 0.75px）。
func _expected_run_dx(frames: int) -> float:
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var accel: float = _t("acceleration")
	var max_speed: float = _t("max_speed")
	var v: float = 0.0
	var total: float = 0.0
	for i: int in range(frames):
		v = minf(v + accel * dt, max_speed)
		total += v * dt
	return total


func _test_s01() -> void:
	_new_world()
	_add_floor(-200.0, 600.0, 0.0)
	await _reset(100.0, 0.0)
	var x0: float = _player.global_position.x
	Input.action_press("move_right")
	await _step(6)
	var vx: float = _player.velocity.x
	var dx: float = _player.global_position.x - x0
	var expect_dx: float = _expected_run_dx(6)
	_check("S01", absf(vx - _t("max_speed")) <= 1.8 and absf(dx - expect_dx) <= 0.5,
			"vx=%.2f dx=%.2f expect_dx=%.2f" % [vx, dx, expect_dx])
	Input.action_release("move_right")


func _test_s02() -> void:
	await _reset(100.0, 0.0)
	Input.action_press("move_right")
	var guard: int = 0
	while _player.velocity.x < 89.9 and guard < 30:
		await _step(1)
		guard += 1
	var x0: float = _player.global_position.x
	Input.action_release("move_right")
	await _step(6)
	var vx: float = _player.velocity.x
	var slide: float = _player.global_position.x - x0
	## 摩擦匀减速滑行 = v²/(2·friction)；同样留 ±1px 离散容差。
	var expect_slide: float = _t("max_speed") * _t("max_speed") / (2.0 * _t("friction"))
	_check("S02", absf(vx) <= 0.1 and absf(slide - expect_slide) <= 1.0,
			"vx=%.2f slide=%.2f expect_slide=%.2f" % [vx, slide, expect_slide])


func _test_s03_s05() -> void:
	await _reset(300.0, 0.0)
	_player.last_apex_frames = 0
	_player.last_apex_height = 0.0
	_player.last_land_vy = 0.0
	_player.last_land_dx = 0.0
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	var guard: int = 0
	while _player.last_apex_frames == 0 and guard < 60:
		await _step(1)
		guard += 1
	var apex_frames: int = _player.last_apex_frames
	var apex_height: float = _player.last_apex_height
	var fall_frames: int = 0
	while not _player.is_on_floor() and fall_frames < 120:
		await _step(1)
		fall_frames += 1
	await _step(2)
	var land_vy: float = _player.last_land_vy
	var fall_gravity: float = float(_tuning.call("get_fall_gravity"))
	var expect_apex_frames: int = roundi(_t("time_to_apex") * 60.0)
	## 从跳跃高度与下落重力推导滞空时间与落地速度：t=√(2h/g)，vy=g·t。
	var expect_fall: float = sqrt(2.0 * _t("jump_height") / fall_gravity)
	var expect_land_vy: float = fall_gravity * expect_fall
	_check("S03", absi(apex_frames - expect_apex_frames) <= 1, "apex_frames=%d expect=%d" % [apex_frames, expect_apex_frames])
	_check("S04", absf(apex_height - _t("jump_height")) <= 3.0, "apex_height=%.2f target=%.2f" % [apex_height, _t("jump_height")])
	var fall_seconds: float = float(fall_frames) / 60.0
	_check("S05", absf(fall_seconds - expect_fall) <= 0.03 and absf(land_vy - expect_land_vy) <= expect_land_vy * 0.03,
			"fall=%.3fs expect=%.3fs land_vy=%.1f expect_vy=%.1f" % [fall_seconds, expect_fall, land_vy, expect_land_vy])


func _test_s06() -> void:
	_new_world()
	_add_floor(-200.0, 200.0, 0.0)
	_add_floor(48.0, 252.0, 0.0)
	await _reset(-40.0, 0.0)
	Input.action_press("move_right")
	var guard: int = 0
	while _player.global_position.x < -2.0 and guard < 200:
		await _step(1)
		guard += 1
	var jump_x: float = _player.global_position.x
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	guard = 0
	while not _player.is_on_floor() and guard < 200:
		await _step(1)
		guard += 1
	var dx: float = _player.global_position.x - jump_x
	# 附录 A 允许离散实现留余量：半步重力实测 57.02，上界 58.7 用来容纳朴素顺序的 58.5–58.7。
	_check("S06", _player.global_position.x > 48.0 and dx >= 54.4 and dx <= 58.7 and absf(_player.global_position.y) <= 0.5, "x=%.1f dx=%.2f y=%.1f" % [_player.global_position.x, dx, _player.global_position.y])
	Input.action_release("move_right")


func _test_s07() -> void:
	_new_world()
	_add_floor(-200.0, 200.0, 0.0)
	_add_floor(64.0, 236.0, 0.0)
	_add_floor(-100.0, 500.0, 100.0)
	await _reset(-40.0, 0.0)
	Input.action_press("move_right")
	var guard: int = 0
	while _player.global_position.x < -2.0 and guard < 200:
		await _step(1)
		guard += 1
	var jump_x: float = _player.global_position.x
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	guard = 0
	var first_fall_x: float = _player.global_position.x
	while _player.global_position.y < 30.0 and guard < 200:
		await _step(1)
		guard += 1
	first_fall_x = _player.global_position.x
	var dx: float = first_fall_x - jump_x
	print("[test] S07 fell dx=%.2f x=%.1f y=%.1f" % [dx, first_fall_x, _player.global_position.y])
	_check("S07", first_fall_x < 64.0 and _player.global_position.y > 30.0, "x=%.1f dx=%.2f y=%.1f" % [first_fall_x, dx, _player.global_position.y])
	Input.action_release("move_right")


func _ledge_world(lower_top: float) -> void:
	_new_world()
	_add_floor(-200.0, 200.0, 0.0)
	_add_floor(0.0, 300.0, lower_top)


func _walk_off() -> void:
	Input.action_press("move_right")
	var guard: int = 0
	while _player.is_on_floor() and guard < 200:
		await _step(1)
		guard += 1


func _test_s08() -> void:
	await _ledge_world(200.0)
	await _reset(-60.0, 0.0)
	await _walk_off()
	await _step(4)
	_player.last_jump_kind = ""
	_player.last_coyote_elapsed = 0.0
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	await _step(1)
	var elapsed: float = _player.last_coyote_elapsed
	_check("S08", _player.last_jump_kind == "coyote" and elapsed >= 0.05 and elapsed <= 0.1, "kind=%s elapsed=%.3f" % [_player.last_jump_kind, elapsed])
	Input.action_release("move_right")


func _test_s09() -> void:
	await _ledge_world(300.0)
	await _reset(-60.0, 0.0)
	await _walk_off()
	await _step(9)
	var jumps_before: int = _player.jump_count
	_player.last_denied_reason = ""
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	await _step(8)
	_check("S09", _player.jump_count == jumps_before and _player.last_denied_reason == "coyote_expired", "jumps=%d reason=%s" % [_player.jump_count - jumps_before, _player.last_denied_reason])
	Input.action_release("move_right")


func _test_s10() -> void:
	await _ledge_world(_t("jump_height"))
	await _reset(-30.0, 0.0)
	Input.action_press("move_right")
	var guard: int = 0
	var pressed: bool = false
	while guard < 120:
		await _step(1)
		guard += 1
		if _player.velocity.y > 0.0:
			var predicted: float = _player.global_position.y + absf(_player.velocity.y) * 0.09
			if predicted >= _t("jump_height"):
				_player.last_buffered_elapsed = 0.0
				Input.action_press("jump")
				pressed = true
				break
	Input.action_release("jump")
	guard = 0
	while _player.last_buffered_elapsed == 0.0 and guard < 60:
		await _step(1)
		guard += 1
	var elapsed: float = _player.last_buffered_elapsed
	_check("S10", pressed and elapsed >= 0.04 and elapsed <= 0.1, "elapsed=%.3f" % elapsed)
	Input.action_release("move_right")


func _test_s11() -> void:
	await _ledge_world(160.0)
	await _reset(-30.0, 0.0)
	Input.action_press("move_right")
	var guard: int = 0
	var pressed: bool = false
	while guard < 120:
		await _step(1)
		guard += 1
		if _player.velocity.y > 0.0:
			var predicted: float = _player.global_position.y + absf(_player.velocity.y) * 0.2
			if predicted >= 160.0:
				_player.last_denied_reason = ""
				Input.action_press("jump")
				pressed = true
				break
	Input.action_release("jump")
	var jumps_before: int = _player.jump_count
	guard = 0
	while not _player.is_on_floor() and guard < 120:
		await _step(1)
		guard += 1
	await _step(3)
	_check("S11", pressed and _player.jump_count == jumps_before and _player.last_denied_reason == "buffer_expired", "jumps=%d reason=%s" % [_player.jump_count - jumps_before, _player.last_denied_reason])
	Input.action_release("move_right")


func _test_s12() -> void:
	_new_world()
	_add_floor(-200.0, 600.0, 0.0)
	await _reset(200.0, 0.0)
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	await _step(10)
	var jumps_before: int = _player.jump_count
	_player.last_denied_reason = ""
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	await _step(1)
	_check("S12", _player.jump_count == jumps_before and _player.last_denied_reason == "airborne", "jumps=%d reason=%s" % [_player.jump_count - jumps_before, _player.last_denied_reason])


## L01：无缓冲落地进入 land 硬直；land 期间跳跃被拒，硬直结束后恢复。
func _test_l01_land_lock() -> void:
	_new_world()
	_add_floor(-200.0, 600.0, 0.0)
	await _reset(0.0, 0.0)
	## 传送后 _was_on_floor=true；先离地，让落地沿重新有效
	_player.global_position = Vector2(0.0, -120.0)
	await _step(2)
	var guard: int = 0
	while not (_player.is_on_floor() and float(_player.get("_land_timer")) > 0.0) and guard < 180:
		await _step(1)
		guard += 1
	var entered: bool = _player.last_state == "land" and float(_player.get("_land_timer")) > 0.0
	var jumps_before: int = _player.jump_count
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	var locked: bool = _player.jump_count == jumps_before and float(_player.get("_land_timer")) > 0.0
	guard = 0
	while float(_player.get("_land_timer")) > 0.0 and guard < 30:
		await _step(1)
		guard += 1
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	var recovered: bool = _player.jump_count == jumps_before + 1
	var ok: bool = entered and locked and recovered
	_check("L01", ok, "land_enter_locked_recovered" if ok else "land=%s locked=%s recovered=%s" % [entered, locked, recovered])


## L02：落地沿有跳跃缓冲时同帧起跳，不进入 land。
func _test_l02_buffered_land_skip() -> void:
	_new_world()
	_add_floor(-200.0, 600.0, 0.0)
	await _reset(0.0, 0.0)
	_player.global_position = Vector2(0.0, -100.0)
	await _step(2)
	var guard: int = 0
	var pressed: bool = false
	while guard < 180:
		await _step(1)
		guard += 1
		if _player.velocity.y > 0.0:
			var predicted: float = _player.global_position.y + absf(_player.velocity.y) * 0.09
			if predicted >= 0.0:
				_player.last_buffered_elapsed = 0.0
				Input.action_press("jump")
				pressed = true
				break
	Input.action_release("jump")
	var jumps_before: int = _player.jump_count
	guard = 0
	while _player.last_buffered_elapsed == 0.0 and guard < 60:
		await _step(1)
		guard += 1
	var buffered: bool = _player.last_buffered_elapsed > 0.0
	var skipped_land: bool = float(_player.get("_land_timer")) == 0.0
	var jumped: bool = _player.jump_count == jumps_before + 1
	var ok: bool = pressed and buffered and skipped_land and jumped
	_check("L02", ok, "buffered_land_skipped" if ok else "pressed=%s buffered=%s skipped=%s jumped=%s" % [pressed, buffered, skipped_land, jumped])


func _test_corner_correction() -> void:
	_new_world()
	_add_floor(-200.0, 600.0, 0.0)
	_add_floor(100.0, 200.0, -_t("jump_height"))
	await _reset(97.0, 0.0)
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	await _step(20)
	var corrected_x: float = _player.global_position.x
	await _reset(200.0, 0.0)
	Input.action_press("jump")
	await _step(1)
	Input.action_release("jump")
	await _step(20)
	var direct_x: float = _player.global_position.x
	_check("corner", corrected_x <= 96.5 and corrected_x >= 94.0 and absf(direct_x - 200.0) <= 0.5, "corrected_x=%.1f direct_x=%.1f" % [corrected_x, direct_x])
