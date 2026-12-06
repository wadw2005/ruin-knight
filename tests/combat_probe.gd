extends Node
## M3 批 6 战斗探针（RK-025/026/027/028）：headless 跑 C01–C16，退出码判定。
## 用法：godot --headless --path . --scene scenes/tests/combat_probe.tscn
## 每个 case 用新玩家/新苔甲卫，避免血量与中间态串场；断言只读状态与血量事实，不写 res://。
## 招式由探针显式调用（M3 无敌方 AI），判定盒几何/伤害/时长全部来自 .tres。

const PlayerScript = preload("res://scripts/player/player.gd")
const MossguardEnemyScript = preload("res://scripts/enemies/mossguard_enemy.gd")
const PlayerTuning = preload("res://data/player_tuning.tres")
const MossguardStats = preload("res://data/enemies/mossguard_stats.tres")
const HealthComponentScript = preload("res://scripts/components/health_component.gd")

const EXPECTED_TAGS: Array[String] = [
	"C01", "C01L", "C01F", "C02", "C03", "C04", "C05", "C06", "C07", "C08",
	"C09", "C10", "C11", "C12", "C13", "C14", "C15", "C16",
]
const MAX_WAIT_FRAMES: int = 240
const ACTIONS: Array[String] = ["move_left", "move_right", "move_down", "jump", "attack", "block"]

var _fails: int = 0
var _ran: Array[String] = []
var _player: PlayerScript = null
var _mossguard: MossguardEnemyScript = null

## 批 7 修 E（审计 F1/F2/F12）：窗内/窗外采样点与格挡期望血量一律从 .tres 派生，
## 与 m3_probe 同一公式，不在本文件裸写 0.10/0.16/97；命中后余量 <2 帧即判红。
var _dt: float = 0.0
var _parry_sample: float = 0.0
var _block_sample: float = 0.0
var _block_damage_expected: int = -1
const MARGIN_MIN_FRAMES: float = 2.0


func _ready() -> void:
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	_parry_sample = PlayerTuning.parry_window / 3.0
	_block_sample = PlayerTuning.parry_window + 3.0 * _dt
	_block_damage_expected = PlayerTuning.max_hp - HealthComponentScript.reduce_damage(
			MossguardStats.sweep_damage, PlayerTuning.block_damage_mult)
	_build_floor()
	await _p_c01()
	await _p_c01_left()
	await _p_c01_facing_follow()
	await _p_c02()
	await _p_c03()
	await _p_c04()
	await _p_c05()
	await _p_c06()
	await _p_c07()
	await _p_c08()
	await _p_c09()
	await _p_c10()
	await _p_c11()
	await _p_c12()
	await _p_c13()
	await _p_c14()
	await _p_c15()
	await _p_c16()
	_report()


## 只铺一块静态地板（layer 1 world）：玩家 Origin 在脚底，地板顶面 y=0。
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


## 重建玩家 + 苔甲卫（苔甲卫在右侧 8 px，与玩家受击框/攻击框都相交）。
## 等落地硬直结束，避免第一次按攻击被 land 锁吞掉。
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
	## M3-29 判定盒偏移 13 px（GDD:238「出锤方向偏移 13 px」）：苔甲卫站在玩家右侧，
	## 必须朝左（-1）横扫，盒中心才会落在玩家身上；否则 26 px 盒整体右移 26 px 打空。
	_mossguard._facing = -1
	await _wait_until(func() -> bool: return _player.is_on_floor() and _player._land_timer <= 0.0, 30)


## ── 输入与计时 ────────────────────────────────────────────────────────

func _step(frames: int) -> void:
	for index: int in range(frames):
		await get_tree().physics_frame


func _hold(action: String) -> void:
	Input.action_press(action)


func _release_all() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


## 按一下（跨一个物理帧，保证 is_action_just_pressed 被消费）。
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


func _mg_hp() -> int:
	if _mossguard == null or _mossguard._health == null:
		return -1
	return _mossguard._health.current_hp()


## 按住格挡到 block 态，再推进到采样点（调用方从 tuning 派生），返回实际 _block_elapsed。
## 返回值供余量断言用：命中当帧已多走一帧，裸写采样点会贴窗界假红。
func _block_and_wait(min_elapsed: float) -> float:
	_hold("block")
	await _wait_until(func() -> bool: return _player._combat_state == "block", 30)
	await _wait_until(func() -> bool: return _player._block_elapsed >= min_elapsed, 60)
	return _player._block_elapsed


## 三段连击：第 1 段命中 → 0.15 s 按攻击接第 2 段 → 同理接第 3 段。
## 返回三段命中后的苔甲卫血量（未命中保留 -1）。
func _three_hit_chain() -> Array[int]:
	var hps: Array[int] = [-1, -1, -1]
	await _press("attack")
	if not await _wait_until(func() -> bool: return _mg_hp() < 40):
		return hps
	hps[0] = _mg_hp()
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.15)
	await _press("attack")
	if not await _wait_until(func() -> bool: return _player._attack_index == 1):
		return hps
	if not await _wait_until(func() -> bool: return _mg_hp() < hps[0]):
		return hps
	hps[1] = _mg_hp()
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.15)
	await _press("attack")
	if not await _wait_until(func() -> bool: return _player._attack_index == 2):
		return hps
	if not await _wait_until(func() -> bool: return _mg_hp() < hps[1]):
		return hps
	hps[2] = _mg_hp()
	return hps


## ── C01–C16（docs/specs/player-combat.md §2）──────────────────────────

## C01 三段 8/9/18：40 → 32 → 23 → 5。
func _p_c01() -> void:
	await _reset_arena()
	var hps: Array[int] = await _three_hit_chain()
	var ok: bool = hps[0] == 32 and hps[1] == 23 and hps[2] == 5
	_check("C01", ok, "三段 hp=%s" % str(hps))


## C01 朝左：敌人放左侧，先按一次 move_left 转向，再打出同样三段 8/9/18。
func _p_c01_left() -> void:
	await _reset_arena(-8.0)
	await _press("move_left")
	var facing: bool = _player._facing_left
	var hps: Array[int] = await _three_hit_chain()
	var ok: bool = facing and hps[0] == 32 and hps[1] == 23 and hps[2] == 5
	_check("C01L", ok, "facing_left=%s 三段 hp=%s" % [str(facing), str(hps)])


## C01 判定跟随朝向（M3-23 裁定）：挥击中途按反向键 → 精灵翻向的同时判定框偏移镜像。
func _p_c01_facing_follow() -> void:
	await _reset_arena()
	await _press("attack")
	await _step(2)
	var before_x: float = _player._hitbox_shape.position.x
	await _press("move_left")
	await _step(2)
	var after_x: float = _player._hitbox_shape.position.x
	var ok: bool = before_x > 0.0 and after_x < 0.0 and _player._facing_left \
			and _player._combat_state == "attack"
	_release_all()
	_check("C01F", ok, "offset_x %.1f→%.1f facing_left=%s" % [before_x, after_x, str(_player._facing_left)])


## C02 连段窗口：0.15 s 接上第 2 段；0.36 s 再按从第 1 段重来（不是第 3 段）。
func _p_c02() -> void:
	await _reset_arena()
	await _press("attack")
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.15)
	await _press("attack")
	var combo_ok: bool = await _wait_until(func() -> bool: return _player._attack_index == 1)
	await _reset_arena()
	await _press("attack")
	await _wait_until(func() -> bool: return _player._combat_state == "none", 60)
	await _step(4)
	await _press("attack")
	await _step(2)
	var restart_ok: bool = _player._combat_state == "attack" and _player._attack_index == 0
	_check("C02", combo_ok and restart_ok, "combo=%s restart_index=%d" % [str(combo_ok), _player._attack_index])


## C03 attack_3 后摇（0.20–0.42 s）不可取消：jump 不跳、block 不进。
func _p_c03() -> void:
	await _reset_arena()
	var hps: Array[int] = await _three_hit_chain()
	var reached: bool = hps[2] == 5 and _player._attack_index == 2
	await _wait_until(func() -> bool: return _player._attack_elapsed >= 0.26, 60)
	var jumps_before: int = _player.jump_count
	await _press("jump")
	var no_jump: bool = _player.jump_count == jumps_before and _player._combat_state == "attack"
	await _press("block")
	await _step(2)
	var no_block: bool = _player._combat_state == "attack"
	_release_all()
	_check("C03", reached and no_jump and no_block,
			"attack_3 jump=%d→%d state=%s" % [jumps_before, _player.jump_count, _player._combat_state])


## C04 受击无敌：首击 -18 → 82；无敌窗内两次重出刀都不扣血；出窗后正常扣 18。
## 采样点从 .tres 的 hurt_invuln 派生（0.9 s → 54 帧，取 55%/80%），改数据不用改探针。
func _p_c04() -> void:
	await _reset_arena()
	var inv: float = PlayerTuning.hurt_invuln
	var frames_mid: int = int(round(inv * 0.55 * 60.0))
	var frames_late: int = int(round(inv * 0.80 * 60.0))
	_mossguard.sweep()
	var hit1: bool = await _wait_until(func() -> bool: return _hp() == 82, 60)
	## 第一次重出刀（窗内）：框先生成，才谈得上“打上去被无敌挡住”
	_mossguard.sweep()
	var box_mid: bool = _mossguard._live_hitboxes.size() >= 1
	await _step(frames_mid)
	var hp_mid: int = _hp()
	var mid_ok: bool = box_mid and _player._health.is_invulnerable() and hp_mid == 82
	## 第二次重出刀（更靠窗尾）：仍不扣血
	_mossguard.sweep()
	var box_late: bool = _mossguard._live_hitboxes.size() >= 1
	await _step(frames_late - frames_mid)
	var hp_late: int = _hp()
	var late_ok: bool = box_late and _player._health.is_invulnerable() and hp_late == 82
	await _wait_until(func() -> bool: return not _player._health.is_invulnerable(), 120)
	_mossguard.sweep()
	var hit3: bool = await _wait_until(func() -> bool: return _hp() == 64, 60)
	_check("C04", hit1 and mid_ok and late_ok and hit3,
			"hp=82→%d→%d→%d box=%s%s" % [hp_mid, hp_late, _hp(), str(box_mid), str(box_late)])


## C05 格挡进入延迟 0.06 s：延迟前不得进 block，进 block 时 hold 已 ≥ delay。
func _p_c05() -> void:
	await _reset_arena()
	_hold("block")
	var entered_early: bool = false
	var entered_hold: float = -1.0
	for index: int in range(30):
		await get_tree().physics_frame
		if _player._combat_state == "block":
			entered_hold = _player._block_hold
			break
		if _player._block_hold > 0.0 and _player._block_hold >= PlayerTuning.block_enter_delay:
			entered_early = true
	var ok: bool = not entered_early and entered_hold >= PlayerTuning.block_enter_delay
	_release_all()
	_check("C05", ok, "delay=%.2f entered_hold=%.3f" % [PlayerTuning.block_enter_delay, entered_hold])


## C06 格挡已过 0.15 s 被横扫 18 → 扣 int(18×0.20)=3，进 block_recover。
func _p_c06() -> void:
	await _reset_arena()
	var entered: float = await _block_and_wait(_block_sample)
	_mossguard.sweep()
	var hit: bool = await _wait_until(func() -> bool: return _hp() == _block_damage_expected, 60)
	var margin: float = ((entered + _dt) - PlayerTuning.parry_window) * float(Engine.physics_ticks_per_second)
	var ok: bool = hit and _player._combat_state == "block_recover" and margin >= MARGIN_MIN_FRAMES
	_release_all()
	_check("C06", ok, "hp=%d expect_hp=%d state=%s entered=%.4f margin=%.2f" % [
		_hp(), _block_damage_expected, _player._combat_state, entered, margin,
	])


## C07 格挡硬直 0.18 s：以 60 px/s 远离攻击方（苔甲卫在右 → vx=-60），期间不能攻击。
func _p_c07() -> void:
	await _reset_arena()
	var entered: float = await _block_and_wait(_block_sample)
	_mossguard.sweep()
	var hit: bool = await _wait_until(func() -> bool: return _hp() == _block_damage_expected, 60)
	var vx: float = _player.velocity.x
	var away: bool = vx < 0.0 and absf(absf(vx) - PlayerTuning.block_knockback) <= 1.0
	var recovering: bool = _player._combat_state == "block_recover" 			and _player._block_recover_timer <= PlayerTuning.block_hitstun
	await _press("attack")
	await _step(2)
	var no_attack: bool = _player._combat_state == "block_recover"
	var margin: float = ((entered + _dt) - PlayerTuning.parry_window) * float(Engine.physics_ticks_per_second)
	_release_all()
	_check("C07", hit and away and recovering and no_attack and margin >= MARGIN_MIN_FRAMES,
			"vx=%.1f timer=%.2f entered=%.4f margin=%.2f" % [
				vx, _player._block_recover_timer, entered, margin,
			])


## C08 松 block → 下一帧回 movement（combat=none，观测态不再是 block）。
func _p_c08() -> void:
	await _reset_arena()
	await _block_and_wait(2.0 * _dt)
	_release_all()
	await _step(2)
	var ok: bool = _player._combat_state == "none" and _player._current_state != "block"
	_check("C08", ok, "state=%s combat=%s" % [_player._current_state, _player._combat_state])


## C09 格挡中 jump 不跳、attack 不出刀。
func _p_c09() -> void:
	await _reset_arena()
	await _block_and_wait(2.0 * _dt)
	var jumps_before: int = _player.jump_count
	await _press("jump")
	var no_jump: bool = _player.jump_count == jumps_before
	await _press("attack")
	await _step(2)
	var no_attack: bool = _player._combat_state == "block"
	_release_all()
	_check("C09", no_jump and no_attack, "jump=%d→%d combat=%s" % [jumps_before, _player.jump_count, _player._combat_state])


## C10 空中按 block 不进入；落地后重新按才生效。
func _p_c10() -> void:
	await _reset_arena()
	await _press("jump")
	await _wait_until(func() -> bool: return not _player.is_on_floor(), 30)
	_hold("block")
	await _step(3)
	var airborne_ok: bool = _player._combat_state == "none"
	_release_all()
	await _wait_until(func() -> bool: return _player.is_on_floor() and _player._land_timer <= 0.0, 120)
	_hold("block")
	var grounded_ok: bool = await _wait_until(func() -> bool: return _player._combat_state == "block", 30)
	_release_all()
	_check("C10", airborne_ok and grounded_ok, "airborne=%s grounded=%s" % [str(airborne_ok), str(grounded_ok)])


## C11 格挡慢走 1.0 s：90×0.35=31.5 px/s（±2%）。
func _p_c11() -> void:
	await _reset_arena()
	await _block_and_wait(2.0 * _dt)
	_hold("move_right")
	await _step(60)
	var speed: float = absf(_player.velocity.x)
	var target: float = PlayerTuning.max_speed * PlayerTuning.block_move_mult
	var ok: bool = absf(speed - target) <= target * 0.02
	_release_all()
	_check("C11", ok, "speed=%.1f target=%.1f" % [speed, target])


## C12 进入 block 后仍在弹反窗内（采样 = parry_window/3）被横扫 → 弹反：不扣血，苔甲卫 1.10 s 硬直。
func _p_c12() -> void:
	await _reset_arena()
	var entered: float = await _block_and_wait(_parry_sample)
	_mossguard.sweep()
	var parried: bool = await _wait_until(func() -> bool: return _player._combat_state == "parry", 30)
	var margin: float = (PlayerTuning.parry_window - (entered + _dt)) * float(Engine.physics_ticks_per_second)
	var ok: bool = parried and _hp() == PlayerTuning.max_hp and _mossguard._stagger_remaining > 0.9 \
			and margin >= MARGIN_MIN_FRAMES
	_release_all()
	_check("C12", ok, "hp=%d state=%s stagger=%.2f entered=%.4f margin=%.2f" % [
		_hp(), _player._combat_state, _mossguard._stagger_remaining, entered, margin,
	])


## C13 block 已过弹反窗（采样 = parry_window + 3 帧）→ 普通格挡减伤，不弹反。
func _p_c13() -> void:
	await _reset_arena()
	var entered: float = await _block_and_wait(_block_sample)
	_mossguard.sweep()
	var hit: bool = await _wait_until(func() -> bool: return _hp() == _block_damage_expected, 60)
	var margin: float = ((entered + _dt) - PlayerTuning.parry_window) * float(Engine.physics_ticks_per_second)
	var ok: bool = hit and _player._combat_state == "block_recover" \
			and _mossguard._stagger_remaining <= 0.0 and margin >= MARGIN_MIN_FRAMES
	_release_all()
	_check("C13", ok, "hp=%d expect_hp=%d state=%s stagger=%.2f entered=%.4f margin=%.2f" % [
		_hp(), _block_damage_expected, _player._combat_state, _mossguard._stagger_remaining, entered, margin,
	])


## C14 弹反后硬直内三连全中：40 → 5。
func _p_c14() -> void:
	await _reset_arena()
	var entered: float = await _block_and_wait(_parry_sample)
	_mossguard.sweep()
	var parried: bool = await _wait_until(func() -> bool: return _player._combat_state == "parry", 30)
	var stagger_start: float = _mossguard._stagger_remaining
	await _wait_until(func() -> bool: return _player._combat_state == "none", 30)
	var hps: Array[int] = await _three_hit_chain()
	var margin: float = (PlayerTuning.parry_window - (entered + _dt)) * float(Engine.physics_ticks_per_second)
	var ok: bool = parried and hps[2] == 5 and stagger_start > 0.9 and margin >= MARGIN_MIN_FRAMES
	_release_all()
	_check("C14", ok, "parry=%s stagger=%.2f hp=%s entered=%.4f margin=%.2f" % [
		str(parried), stagger_start, str(hps), entered, margin,
	])


## C15 block 被 vertical 震波 20 → 吃满 20，不走格挡/弹反。
func _p_c15() -> void:
	await _reset_arena()
	await _block_and_wait(2.0 * _dt)
	_mossguard.shockwave()
	var hit: bool = await _wait_until(func() -> bool: return _hp() == 80, 60)
	await _step(2)
	## 不可格挡的攻击走 take_hit 普通分支：观测态进 hurt（_current_state），_combat_state 被清 none。
	var ok: bool = hit and _player._current_state == "hurt" and _player._hurt_timer > 0.0
	_release_all()
	_check("C15", ok, "hp=%d state=%s hurt=%.2f" % [_hp(), _player._current_state, _player._hurt_timer])


## C16 block 被 projectile 石弹 12 → 吃满 12，不走格挡/弹反。
func _p_c16() -> void:
	await _reset_arena()
	await _block_and_wait(2.0 * _dt)
	_mossguard.stone()
	var hit: bool = await _wait_until(func() -> bool: return _hp() == 88, 60)
	await _step(2)
	## 不可格挡的攻击走 take_hit 普通分支：观测态进 hurt（_current_state），_combat_state 被清 none。
	var ok: bool = hit and _player._current_state == "hurt" and _player._hurt_timer > 0.0
	_release_all()
	_check("C16", ok, "hp=%d state=%s hurt=%.2f" % [_hp(), _player._current_state, _player._hurt_timer])


## ── 报告 ──────────────────────────────────────────────────────────────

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
