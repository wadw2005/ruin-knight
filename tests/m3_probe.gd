extends Node
## M3 批 7 状态矩阵与单向平台探针（RK-024 S13 / GDD §3.1 13 态）。
## - 13 态矩阵：逐态驱动玩家并断言 _current_state 命中（状态清单以 GDD:164 为准）。
## - S13 单向平台四态（GDD:156）：上方落下站住 / 下方上跳穿过 / 下+跳穿下 / 穿下后恢复碰撞。
## 用法：godot --headless --path . --scene scenes/tests/m3_probe.tscn
## 断言只读状态事实，不写 res://；时间阈值从 data/player_tuning.tres 派生，物理帧率由 ENV_tps 断言。

const PlayerScript = preload("res://scripts/player/player.gd")
const MossguardEnemyScript = preload("res://scripts/enemies/mossguard_enemy.gd")
const PlayerTuning = preload("res://data/player_tuning.tres")
const MossguardStats = preload("res://data/enemies/mossguard_stats.tres")
const HealthComponentScript = preload("res://scripts/components/health_component.gd")

const EXPECTED_TAGS: Array[String] = [
	"ENV_tps",
	"S13_a", "S13_b", "S13_c", "S13_d",
	"M_idle", "M_run", "M_jump_rise", "M_jump_fall", "M_land",
	"M_air_attack_rise", "M_air_attack_fall",
	"M_attack_1", "M_attack_2", "M_attack_3", "M_combo_early",
	"M_attack_fx", "M_parry_fx", "M_parry_cooldown",
	"M_block", "M_parry", "M_block_recover", "M_hurt", "M_dead",
]
const MAX_WAIT_FRAMES: int = 240
const ACTIONS: Array[String] = ["move_left", "move_right", "move_down", "jump", "attack", "block"]

## 单向平台（layer 8 one_way）：顶面 y=-40，中心 x=200。
const ONE_WAY_X: float = 200.0
const ONE_WAY_TOP_Y: float = -40.0

## 批 7 修 A/B：弹反/格挡采样点与余量门槛（时间阈值从 tuning 派生，不再裸写 0.10/0.16）。
## parry 采样在窗内 1/3 处、block_recover 采样在窗外 +3 帧；实测命中当帧离窗界各 5 帧。
var _dt: float = 0.0
var _parry_sample: float = 0.0
var _block_sample: float = 0.0
var _block_damage_expected: int = -1
const MARGIN_MIN_FRAMES: float = 2.0

var _fails: int = 0
var _ran: Array[String] = []
var _player: PlayerScript = null
var _mossguard: MossguardEnemyScript = null


func _ready() -> void:
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	_parry_sample = PlayerTuning.parry_window / 3.0
	_block_sample = PlayerTuning.parry_window + 3.0 * _dt
	_block_damage_expected = PlayerTuning.max_hp - HealthComponentScript.reduce_damage(
		MossguardStats.sweep_damage, PlayerTuning.block_damage_mult)
	await _p_env_tps()
	_build_floor()
	_build_one_way()
	## §9：先确认 one_way 物理方向，再跑 13 态矩阵
	await _p_s13_a()
	await _p_s13_b()
	await _p_s13_c()
	await _p_s13_d()
	await _p_m_idle()
	await _p_m_run()
	await _p_m_jump_rise()
	await _p_m_jump_fall()
	await _p_m_air_attack_rise()
	await _p_m_air_attack_fall()
	await _p_m_land()
	await _p_m_attack_1()
	await _p_m_attack_2()
	await _p_m_attack_3()
	await _p_m_combo_early()
	await _p_m_attack_fx()
	await _p_m_block()
	await _p_m_parry()
	await _p_m_block_recover()
	await _p_m_hurt()
	await _p_m_dead()
	_report()


## 世界地面（layer 1 world）：顶面 y=0。
func _build_floor() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Floor"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(640.0, 8.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 4.0)
	body.add_child(shape)
	add_child(body)


## 单向平台（layer 8 one_way，one_way_collision）：顶面 y=-40。
## GDD:156：从上方可站、下方可上跳穿过、下+跳穿下。
func _build_one_way() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "OneWay"
	## layer 8 one_way 的位掩码是 128（层号 8 ≠ 掩码值 8；掩码 8 是 layer 4 enemy）
	body.collision_layer = 128
	body.collision_mask = 0
	body.position = Vector2(ONE_WAY_X, ONE_WAY_TOP_Y)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(64.0, 8.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 4.0)
	shape.one_way_collision = true
	body.add_child(shape)
	add_child(body)


## 重建玩家 + 苔甲卫（默认 x=8）；等落地硬直结束。
func _reset_arena(enemy_x: float = 8.0) -> void:
	_release_all()
	if _player != null:
		_player.queue_free()
		_player = null
	if _mossguard != null:
		_mossguard.queue_free()
		_mossguard = null
	await _step(2)
	var instance: Node = load("res://scenes/player.tscn").instantiate()
	add_child(instance)
	_player = instance as PlayerScript
	_player.global_position = Vector2.ZERO
	_player.velocity = Vector2.ZERO
	_mossguard = MossguardEnemyScript.new()
	_mossguard.stats = MossguardStats
	add_child(_mossguard)
	_mossguard.global_position = Vector2(enemy_x, 0.0)
	## M3-29 判定盒偏移 13 px（GDD:238）：敌人在玩家右侧站桩，须朝左横扫才与玩家受击框相交。
	_mossguard._facing = -1
	await _wait_until(func() -> bool: return _player.is_on_floor() and _player._land_timer <= 0.0, 30)


## 传送到指定位置并清中间态（速度/跳跃/战斗计时）。
func _place_at(x: float, y: float) -> void:
	_player.global_position = Vector2(x, y)
	_player.velocity = Vector2.ZERO
	_player.reset_motion_state()


func _step(frames: int) -> void:
	for index: int in range(frames):
		await get_tree().physics_frame


func _hold(action: String) -> void:
	Input.action_press(action)


func _release_all() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame


func _wait_until(cond: Callable, max_frames: int = MAX_WAIT_FRAMES) -> bool:
	for index: int in range(max_frames):
		if bool(cond.call()):
			return true
		await get_tree().physics_frame
	return bool(cond.call())


func _hp() -> int:
	if _player == null or _player._health == null:
		return -1
	return _player._health.current_hp()


## 压住 block 并等到 _block_elapsed ≥ 采样点（由 tuning 派生），返回实际 elapsed 供余量断言。
func _block_and_wait(min_elapsed: float) -> float:
	_hold("block")
	await _wait_until(func() -> bool: return _player._combat_state == "block", 60)
	await _wait_until(func() -> bool: return _player._block_elapsed >= min_elapsed, 60)
	return _player._block_elapsed


func _check(tag: String, ok: bool, detail: String) -> void:
	_ran.append(tag)
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


func _report() -> void:
	for tag: String in EXPECTED_TAGS:
		if not _ran.has(tag):
			_fails += 1
			print("[probe] check tag=%s ok=false not_run" % tag)
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## 帧预算与采样点按 60 Hz 设计：把物理 tick 假设钉成显式用例（B）。
func _p_env_tps() -> void:
	_check("ENV_tps", Engine.physics_ticks_per_second == 60,
		"tps=%d dt=%.5f" % [Engine.physics_ticks_per_second, _dt])


## ── S13 单向平台四态 ──────────────────────────────────────────────

## S13-a 上方落下站住：从平台上方落下，落在顶面不穿透。
func _p_s13_a() -> void:
	await _reset_arena()
	_place_at(ONE_WAY_X, -80.0)
	await _step(2)
	var landed: bool = await _wait_until(func() -> bool: return _player.is_on_floor(), 120)
	var on_top: bool = landed and absf(_player.global_position.y - ONE_WAY_TOP_Y) <= 1.5
	_check("S13_a", on_top, "y=%.1f floor=%s" % [_player.global_position.y, str(_player.is_on_floor())])


## S13-b 下方上跳穿过：从下方起跳，不被平台顶住，落回时站到平台顶面。
func _p_s13_b() -> void:
	await _reset_arena()
	_place_at(ONE_WAY_X, 0.0)
	await _step(2)
	await _wait_until(func() -> bool: return _player.is_on_floor(), 30)
	var jumps_before: int = _player.jump_count
	await _press("jump")
	var passed: bool = await _wait_until(func() -> bool: return _player.global_position.y < ONE_WAY_TOP_Y, 90)
	var rising: bool = _player.velocity.y < 0.0
	await _wait_until(func() -> bool: return _player.is_on_floor() and _player._land_timer <= 0.0, 180)
	var re_landed: bool = absf(_player.global_position.y - ONE_WAY_TOP_Y) <= 1.5
	var ok: bool = passed and rising and _player.jump_count > jumps_before and re_landed
	_check("S13_b", ok, "passed=%s rising=%s jumps=%d y=%.1f" % [
		str(passed), str(rising), _player.jump_count - jumps_before, _player.global_position.y,
	])


## S13-c 下+跳穿下：站在平台上按下+跳，缺省碰撞位后落到世界地面。
func _p_s13_c() -> void:
	await _reset_arena()
	_place_at(ONE_WAY_X, ONE_WAY_TOP_Y)
	await _step(2)
	await _wait_until(func() -> bool: return _player.is_on_floor(), 30)
	_hold("move_down")
	await _press("jump")
	var started: bool = (_player._dropping and not _player.get_collision_mask_value(8)
		and _player.velocity.y >= 0.0)
	var landed: bool = await _wait_until(func() -> bool: return _player.is_on_floor() and not _player._dropping, 180)
	var restored: bool = _player.get_collision_mask_value(8)
	var on_floor: bool = absf(_player.global_position.y) <= 1.5
	_release_all()
	_check("S13_c", started and landed and restored and on_floor, "started=%s landed=%s restored=%s y=%.1f" % [
		str(started), str(landed), str(restored), _player.global_position.y,
	])


## S13-d 穿下后恢复碰撞：穿下落地后 one_way 位恢复，再次从上方落下能站住。
func _p_s13_d() -> void:
	await _reset_arena()
	_place_at(ONE_WAY_X, ONE_WAY_TOP_Y)
	await _step(2)
	await _wait_until(func() -> bool: return _player.is_on_floor(), 30)
	_hold("move_down")
	await _press("jump")
	await _wait_until(func() -> bool: return _player.is_on_floor() and not _player._dropping, 180)
	_release_all()
	var restored: bool = _player.get_collision_mask_value(8)
	_place_at(ONE_WAY_X, -80.0)
	await _step(2)
	var relanded: bool = await _wait_until(func() -> bool: return _player.is_on_floor(), 120)
	var on_platform: bool = relanded and absf(_player.global_position.y - ONE_WAY_TOP_Y) <= 1.5
	_check("S13_d", restored and on_platform, "restored=%s y=%.1f" % [str(restored), _player.global_position.y])


## ── 13 态矩阵（GDD:164）──────────────────────────────────────────

func _p_m_idle() -> void:
	await _reset_arena()
	await _step(2)
	_check("M_idle", _player._current_state == "idle", "state=%s" % _player._current_state)


func _p_m_run() -> void:
	await _reset_arena()
	_hold("move_right")
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "run", 60)
	var detail: String = "state=%s vx=%.1f" % [_player._current_state, _player.velocity.x]
	_release_all()
	_check("M_run", ok, detail)


func _p_m_jump_rise() -> void:
	await _reset_arena()
	await _press("jump")
	await _step(2)
	_check("M_jump_rise", _player._current_state == "jump_rise", "state=%s vy=%.1f" % [_player._current_state, _player.velocity.y])


func _p_m_jump_fall() -> void:
	await _reset_arena()
	await _press("jump")
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "jump_fall", 120)
	var detail: String = "state=%s vy=%.1f" % [_player._current_state, _player.velocity.y]
	await _wait_until(func() -> bool: return _player.is_on_floor() and _player._land_timer <= 0.0, 180)
	_check("M_jump_fall", ok, detail)


func _p_m_air_attack_rise() -> void:
	await _reset_arena()
	await _press("jump")
	var in_air: bool = await _wait_until(
		func() -> bool: return not _player.is_on_floor() and _player.velocity.y < 0.0, 60)
	await _press("attack")
	await _step(2)
	var ok: bool = (in_air and _player._combat_state == "attack" and _player._current_state == "attack_1"
		and _player.last_state == "attack_1" and not _player.is_on_floor())
	var detail: String = "air=%s state=%s last=%s combat=%s vy=%.1f" % [
		str(in_air), _player._current_state, _player.last_state, _player._combat_state, _player.velocity.y,
	]
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	_check("M_air_attack_rise", ok, detail)


func _p_m_air_attack_fall() -> void:
	await _reset_arena()
	await _press("jump")
	var falling: bool = await _wait_until(
		func() -> bool: return _player._current_state == "jump_fall" and not _player.is_on_floor(), 120)
	await _press("attack")
	await _step(2)
	var ok: bool = (falling and _player._combat_state == "attack" and _player._current_state == "attack_1"
		and _player.last_state == "attack_1" and not _player.is_on_floor())
	var detail: String = "fall=%s state=%s last=%s combat=%s vy=%.1f" % [
		str(falling), _player._current_state, _player.last_state, _player._combat_state, _player.velocity.y,
	]
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	_check("M_air_attack_fall", ok, detail)


func _p_m_land() -> void:
	await _reset_arena()
	await _press("jump")
	await _wait_until(func() -> bool: return not _player.is_on_floor(), 30)
	await _wait_until(func() -> bool: return _player.is_on_floor(), 180)
	var ok: bool = _player._current_state == "land" and _player._land_timer > 0.0 and _player.last_state == "land"
	var detail: String = "state=%s last=%s land=%.3f" % [_player._current_state, _player.last_state, _player._land_timer]
	await _wait_until(func() -> bool: return _player._land_timer <= 0.0, 30)
	_check("M_land", ok, detail)


func _p_m_attack_1() -> void:
	await _reset_arena()
	await _press("attack")
	await _step(2)
	var ok: bool = (_player._combat_state == "attack" and _player._current_state == "attack_1"
		and _player.last_state == "attack_1")
	var detail: String = "state=%s last=%s combat=%s" % [
		_player._current_state, _player.last_state, _player._combat_state,
	]
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	_check("M_attack_1", ok, detail)


func _p_m_attack_2() -> void:
	await _reset_arena()
	await _press("attack")
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.15, 60)
	await _press("attack")
	await _wait_until(func() -> bool: return _player._attack_index == 1, 60)
	await _step(2)
	var ok: bool = _player._current_state == "attack_2" and _player.last_state == "attack_2"
	var detail: String = "state=%s last=%s idx=%d" % [
		_player._current_state, _player.last_state, _player._attack_index,
	]
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	_check("M_attack_2", ok, detail)


func _p_m_attack_3() -> void:
	await _reset_arena()
	await _press("attack")
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.15, 60)
	await _press("attack")
	await _wait_until(func() -> bool: return _player._attack_index == 1, 60)
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.15, 60)
	await _press("attack")
	await _wait_until(func() -> bool: return _player._attack_index == 2, 60)
	await _step(2)
	var ok: bool = _player._current_state == "attack_3" and _player.last_state == "attack_3"
	var detail: String = "state=%s last=%s idx=%d" % [
		_player._current_state, _player.last_state, _player._attack_index,
	]
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	_check("M_attack_3", ok, detail)


## 批 8A-FIX t76：连段容错——攻击动画整个持续时间内按下攻击都要缓存下一段。
## 旧实现只认 active+combo_window 与末段 attack_buffer 前输入，attack_1 前摇早段（0.03s）按攻击会
## 直接被丢弃，出现「只打出第一段」。本用例在前摇早段第二次按攻击，断言缓存成立且段末进入 attack_2。
func _p_m_combo_early() -> void:
	await _reset_arena()
	await _press("attack")
	await _step(1)
	var elapsed_before: float = _player._attack_elapsed
	var windup: float = _player.weapon.steps[0].windup_s
	await _press("attack")
	var buffered: bool = _player._combo_buffered
	var early: bool = elapsed_before > 0.0 and elapsed_before < windup
	var entered: bool = await _wait_until(func() -> bool: return _player._current_state == "attack_2", 60)
	var ok: bool = buffered and early and entered
	var detail: String = "elapsed0=%.3f windup=%.3f buffered=%s state=%s" % [
		elapsed_before, windup, str(buffered), _player._current_state,
	]
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	_check("M_combo_early", ok, detail)


## 8A-FIX：三段攻击刀光走段条带（attack_1 = 3 帧），结束必须隐藏（不留残影）。
func _p_m_attack_fx() -> void:
	await _reset_arena()
	await _press("attack")
	await _step(2)
	var fx: Sprite2D = _player._attack_fx
	var step: Resource = _player.weapon.steps[0]
	var frames_ok: bool = _player.weapon.steps.size() >= 3 \
			and int(_player.weapon.steps[0].fx_frames) == 3 \
			and int(_player.weapon.steps[1].fx_frames) == 3 \
			and int(_player.weapon.steps[2].fx_frames) == 5 \
			and _player.weapon.steps[0].fx_strip != null \
			and _player.weapon.steps[1].fx_strip != null \
			and _player.weapon.steps[2].fx_strip != null
	var shown: bool = frames_ok and fx != null and fx.visible and fx.texture == step.fx_strip and fx.hframes == int(step.fx_frames)
	await _wait_until(func() -> bool: return _player._combat_state == "none", 120)
	var hidden: bool = fx != null and not fx.visible
	_check("M_attack_fx", shown and hidden, "steps3/3/5=%s shown=%s hidden=%s hframes=%d" % [
		str(frames_ok), str(shown), str(hidden), fx.hframes if fx != null else -1,
	])


func _p_m_block() -> void:
	await _reset_arena()
	_hold("block")
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "block", 60)
	ok = ok and _player.last_state == "block"
	var detail: String = "state=%s last=%s" % [_player._current_state, _player.last_state]
	_release_all()
	await _wait_until(func() -> bool: return _player._combat_state == "none", 30)
	_check("M_block", ok, detail)


func _p_m_parry() -> void:
	await _reset_arena()
	if PlayerTuning.parry_window < 4.0 * _dt:
		_check("M_parry", false, "window_too_small=%.3f dt=%.5f" % [PlayerTuning.parry_window, _dt])
		_check("M_parry_fx", false, "window_too_small")
		_check("M_parry_cooldown", false, "window_too_small")
		return
	var entered: float = await _block_and_wait(_parry_sample)
	_mossguard.sweep()
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "parry", 30)
	var margin: float = (PlayerTuning.parry_window - (entered + _dt)) * float(Engine.physics_ticks_per_second)
	var cd_ok: bool = _mossguard._cooldown_remaining >= MossguardStats.attack_cooldown - 0.02
	_check("M_parry_cooldown", cd_ok, "cd=%.2f expect=%.2f" % [_mossguard._cooldown_remaining, MossguardStats.attack_cooldown])
	ok = ok and _player.last_state == "parry" and _hp() == PlayerTuning.max_hp and margin >= MARGIN_MIN_FRAMES
	var detail: String = "state=%s last=%s hp=%d entered=%.4f margin=%.2f cd=%.2f" % [
		_player._current_state, _player.last_state, _hp(), entered, margin, _mossguard._cooldown_remaining,
	]
	var fx_on: bool = _player._parry_fx != null and _player._parry_fx.visible
	await _step(18)
	var fx_off: bool = _player._parry_fx != null and not _player._parry_fx.visible
	_check("M_parry_fx", fx_on and fx_off, "on=%s off_after=0.30s=%s" % [str(fx_on), str(fx_off)])
	_release_all()
	_check("M_parry", ok, detail)


func _p_m_block_recover() -> void:
	await _reset_arena()
	var entered: float = await _block_and_wait(_block_sample)
	_mossguard.sweep()
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "block_recover", 30)
	var margin: float = ((entered + _dt) - PlayerTuning.parry_window) * float(Engine.physics_ticks_per_second)
	ok = ok and _player.last_state == "block_recover" and _hp() == _block_damage_expected and margin >= MARGIN_MIN_FRAMES
	var detail: String = "state=%s last=%s hp=%d expect_hp=%d entered=%.4f margin=%.2f" % [
		_player._current_state, _player.last_state, _hp(), _block_damage_expected, entered, margin,
	]
	_release_all()
	_check("M_block_recover", ok, detail)


func _p_m_hurt() -> void:
	await _reset_arena()
	_mossguard.sweep()
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "hurt", 30)
	ok = ok and _player.last_state == "hurt"
	var detail: String = "state=%s last=%s hp=%d" % [_player._current_state, _player.last_state, _hp()]
	_check("M_hurt", ok, detail)


## dead 终态冻结（批 7 修 D）：进 dead 后输入与物理帧都不得改变状态、血量或跳跃计数，
## 受击接口必须拒绝。否则「死亡后可动/可再掉血」只靠单元层直推，运行时无断言。
func _p_m_dead() -> void:
	await _reset_arena()
	_player.take_hit(PlayerTuning.max_hp, "horizontal")
	var ok: bool = await _wait_until(func() -> bool: return _player._current_state == "dead" and _player._dead, 30)
	var jumps_before: int = _player.jump_count
	var x_before: float = _player.global_position.x
	_hold("move_right")
	await _press("attack")
	await _press("jump")
	await _step(3)
	_release_all()
	await _step(5)
	var frozen: bool = _player.jump_count == jumps_before \
			and _player._combat_state == "none" \
			and absf(_player.velocity.x) <= 0.01 \
			and absf(_player.global_position.x - x_before) <= 0.01
	var rejected: bool = not _player.take_hit(10, "horizontal")
	ok = ok and _player.last_state == "dead" and _hp() == 0 and frozen and rejected
	_check("M_dead", ok, "state=%s last=%s dead=%s hp=%d jumps=%d→%d vx=%.2f frozen=%s rejected=%s" % [
		_player._current_state, _player.last_state, str(_player._dead), _hp(),
		jumps_before, _player.jump_count, _player.velocity.x, str(frozen), str(rejected),
	])