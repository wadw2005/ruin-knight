extends Node
## RK-032 泣石像探针（M4 批 2）：13 tag（含 M4-ACT 幂等守卫），见 out/exec-m1m2-fix/M4-batch02-dev.md §6。
## 只读状态事实、不写 res://；阈值由 data/enemies/weeping_idol_stats.tres 派生；
## 全局 MAXF=5400 帧护栏；fails>0 → exit 1（探针必须自 quit，否则 run_checks 判超时）。
const E = preload("res://scripts/enemies/weeping_idol_enemy.gd")
const B = preload("res://scripts/enemies/stone_bullet.gd")
const H = preload("res://scripts/components/hitbox.gd")
const P = preload("res://scripts/player/player.gd")
const S = preload("res://data/enemies/weeping_idol_stats.tres")
const MAXF: int = 5400

var dt: float = 0.0
var fails: int = 0
var seen: int = 0
var p: P = null
var e: E = null


func _ready() -> void:
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	_floor()
	await _c_gate()
	await _c_detect()
	await _c_charge()
	await _c_fire()
	await _c_recover()
	await _c_cooldown()
	await _c_shatter()
	await _c_break()
	await _c_flight()
	await _c_shadow()
	await _c_bullet_cap()
	await _c_no_knockback()
	await _c_activate_idempotent()
	print("[probe] summary fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _floor() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	var cs: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(640.0, 8.0)
	cs.shape = rect
	cs.position = Vector2(0.0, 4.0)
	body.add_child(cs)
	add_child(body)


func _step(n: int) -> void:
	for i: int in range(n):
		await get_tree().physics_frame
		seen += 1
		if seen > MAXF:
			_check("MAXF", false, "guard")
			get_tree().quit(1)


func _check(tag: String, ok: bool, detail: String = "") -> void:
	if not ok:
		fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


func _reset(enemy_x: float, enemy_y: float = 0.0, player_x: float = 0.0) -> void:
	if p != null and is_instance_valid(p):
		p.queue_free()
	if e != null and is_instance_valid(e):
		e.queue_free()
	await _step(2)
	p = load("res://scenes/player.tscn").instantiate() as P
	add_child(p)
	p.global_position = Vector2(player_x, 0.0)
	e = E.new()
	e.stats = S
	add_child(e)
	e.global_position = Vector2(enemy_x, enemy_y)
	await _step(2)
	var guard: int = 0
	while not p.is_on_floor() and guard < 60:
		await _step(1)
		guard += 1
	p.velocity = Vector2.ZERO


## 返回「观察到目标状态所花的帧数」；调用时已在该状态返回 0，超时 -1。
func _wait(state: String, maxf: int) -> int:
	for i: int in range(maxf):
		if i > 0:
			await _step(1)
		if e._state == state:
			return i
	return -1


## WI_gate：ai_enabled=false 时永不蓄力/出弹；activate_ai() 后才进 charge。
func _c_gate() -> void:
	await _reset(120.0)
	await _step(30)
	var dormant: bool = e._state == E.STATE_DORMANT and not e.ai_enabled and e.bullets_in_flight() == 0
	e.activate_ai()
	var frames: int = await _wait(E.STATE_CHARGE, 30)
	_check("WI_gate", dormant and frames >= 0,
			"dormant=%s ai=%s frames=%d" % [str(dormant), str(e.ai_enabled), frames])


## WI_detect：超出 detect_range(140 px) 不蓄力；进范围后 1 帧内蓄力。
func _c_detect() -> void:
	await _reset(200.0)
	e.activate_ai()
	await _step(30)
	var far: bool = e._state == E.STATE_DORMANT
	p.global_position = Vector2(120.0, 0.0)
	p.velocity = Vector2.ZERO
	var frames: int = await _wait(E.STATE_CHARGE, 30)
	_check("WI_detect", far and frames >= 0, "far_dormant=%s frames=%d" % [str(far), frames])


## WI_charge：charge 入态锁定瞄准点与朝向；蓄力 0.70 s = 42 帧后进 fire。
func _c_charge() -> void:
	await _reset(120.0)
	e.activate_ai()
	var to_charge: int = await _wait(E.STATE_CHARGE, 30)
	var aim: Vector2 = e._aim_point
	var muzzle: Vector2 = e._muzzle_point
	var facing: int = e._facing
	p.global_position = Vector2(40.0, 0.0)
	p.velocity = Vector2.ZERO
	var to_fire: int = await _wait(E.STATE_FIRE, 120)
	var aim_ok: bool = e._aim_point.distance_to(aim) < 0.01 and e._facing == facing
	var muzzle_ok: bool = muzzle.is_equal_approx(Vector2(120.0, -18.0))
	var timing_ok: bool = to_fire >= 40 and to_fire <= 45
	_check("WI_charge", to_charge >= 0 and aim_ok and muzzle_ok and timing_ok,
			"to_charge=%d aim=(%.1f,%.1f) facing=%d to_fire=%d muzzle=(%.1f,%.1f)" % [
				to_charge, aim.x, aim.y, facing, to_fire, muzzle.x, muzzle.y])


## WI_fire：fire 入态出 1 弹，参数全部来自 .tres（伤害 12 / projectile / 6×6 / layer 32 / 无击退）。
func _c_fire() -> void:
	var count: int = e.bullets_in_flight()
	var ok: bool = false
	var detail: String = "count=%d" % count
	if count == 1:
		var b: B = e._live_bullets[0] as B
		var hb: H = b.get_node_or_null("BulletHitbox") as H
		var size: Vector2 = Vector2.ZERO
		if hb != null:
			var cs: CollisionShape2D = hb.get_node_or_null("Shape") as CollisionShape2D
			if cs != null and cs.shape is RectangleShape2D:
				size = (cs.shape as RectangleShape2D).size
		if hb != null:
			ok = b.damage == S.stone_damage and b.kind == S.stone_kind \
					and is_equal_approx(b.flight_s, S.stone_flight_s) \
					and absf(b.vx - (-120.0 / S.stone_flight_s)) < 0.5 \
					and size == Vector2(S.stone_size) and hb.collision_layer == 32 \
					and is_zero_approx(hb.knockback)
			detail += " vx=%.2f size=(%.0f,%.0f) layer=%d kb=%.2f" % [
				b.vx, size.x, size.y, hb.collision_layer, hb.knockback]
	_check("WI_fire", ok, detail)


## WI_recover：fire 0.10 s（6 帧）→ recover 0.35 s（21 帧）→ dormant，冷却从后摇结束起算 1.60 s。
func _c_recover() -> void:
	var to_recover: int = await _wait(E.STATE_RECOVER, 30)
	var to_dormant: int = await _wait(E.STATE_DORMANT, 60)
	var cooldown: float = e._cooldown_remaining
	var ok: bool = to_recover >= 5 and to_recover <= 7 and to_dormant >= 20 and to_dormant <= 22 \
			and cooldown > 1.5 and cooldown <= 1.6
	_check("WI_recover", ok,
			"to_recover=%d to_dormant=%d cooldown=%.2f" % [to_recover, to_dormant, cooldown])


## WI_cooldown：dormant 后玩家仍在范围内，但须等冷却 1.60 s = 96 帧才再蓄力。
func _c_cooldown() -> void:
	var frames: int = await _wait(E.STATE_CHARGE, 150)
	_check("WI_cooldown", frames >= 94 and frames <= 99, "frames=%d" % frames)


## WI_shatter：蓄力中实际扣血 → shatter 且不出弹；shatter 中再打不重置 0.80 s 计时。
func _c_shatter() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_CHARGE, 30)
	var hit: bool = e.take_hit(1, "horizontal")
	var entered: bool = e._state == E.STATE_SHATTER
	var no_bullet: bool = e.bullets_in_flight() == 0
	await _step(10)
	var elapsed_before: float = e._state_elapsed
	e.take_hit(1, "horizontal")
	var not_reset: bool = e._state == E.STATE_SHATTER and e._state_elapsed >= elapsed_before
	var to_dormant: int = await _wait(E.STATE_DORMANT, 90)
	var ok: bool = hit and entered and no_bullet and not_reset and to_dormant >= 34 and to_dormant <= 42
	_check("WI_shatter", ok,
			"hit=%s state=%s bullets=%d elapsed=%.3f→%.3f to_dormant=%d" % [
				str(hit), e._state, e.bullets_in_flight(), elapsed_before, e._state_elapsed, to_dormant])


## WI_break：died 单入口 → break；受击框禁用、节点保留、activate_ai 不复活、无弹。
func _c_break() -> void:
	await _reset(120.0)
	var hp0: int = e._health.current_hp()
	var h1: bool = e.take_hit(8, "horizontal")
	var h2: bool = e.take_hit(9, "horizontal")
	var h3: bool = e.take_hit(8, "horizontal")
	var broke: bool = e._state == E.STATE_BREAK
	var disabled: bool = e._hurtbox.is_disabled()
	var kept: bool = is_instance_valid(e)
	var no_bullet: bool = e.bullets_in_flight() == 0
	e.activate_ai()
	var no_revive: bool = e._state == E.STATE_BREAK and not e.ai_enabled
	var ok: bool = hp0 == S.max_hp and h1 and h2 and h3 and broke and disabled and kept and no_bullet and no_revive
	_check("WI_break", ok,
			"hp=%d→%d hits=%s/%s/%s state=%s disabled=%s kept=%s revive=%s" % [
				hp0, e._health.current_hp(), str(h1), str(h2), str(h3), e._state,
				str(disabled), str(kept), str(not no_revive)])


## WI_flight：同高差 0 时 vx=clamp(-135/0.9)→-150、水平位移 135、顶点 = 炮口 -24、0.9 s=54 帧回收。
func _c_flight() -> void:
	await _reset(135.0, 18.0)
	e.activate_ai()
	await _wait(E.STATE_CHARGE, 30)
	await _wait(E.STATE_FIRE, 120)
	var b: B = e._live_bullets[0] as B
	var vx: float = b.vx
	var apex: float = b.global_position.y
	var last_x: float = b.global_position.x
	var frames: int = 0
	while is_instance_valid(b) and frames < 120:
		await _step(1)
		frames += 1
		if is_instance_valid(b):
			apex = minf(apex, b.global_position.y)
			last_x = b.global_position.x
	## 回收发生在前一帧末：末次可读位置约 135 - 150*0.85 = 7.5 px（再往后弹体已 free）
	var ok: bool = absf(vx - (-S.stone_speed)) < 0.5 and frames >= 51 and frames <= 57 \
			and absf(apex - (-S.stone_arc_height)) <= 3.0 and last_x >= -1.0 and last_x <= 10.0
	_check("WI_flight", ok,
			"vx=%.2f frames=%d apex=%.2f last_x=%.2f" % [vx, frames, apex, last_x])


## WI_shadow：落点 = 蓄力入态锁定的玩家脚底；玩家之后横移不改落点。
func _c_shadow() -> void:
	await _reset(135.0, 18.0)
	e.activate_ai()
	await _wait(E.STATE_CHARGE, 30)
	var locked: Vector2 = e.get_landing_point()
	var expected: Vector2 = Vector2(0.0, 0.0)
	p.global_position = Vector2(40.0, 0.0)
	p.velocity = Vector2.ZERO
	await _step(2)
	var after: Vector2 = e.get_landing_point()
	var ok: bool = locked.distance_to(expected) <= 1.0 and after.distance_to(locked) < 0.01
	_check("WI_shadow", ok,
			"locked=(%.2f,%.2f) expected=(%.1f,%.1f) after=(%.2f,%.2f)" % [
				locked.x, locked.y, expected.x, expected.y, after.x, after.y])


## WI_bullet_cap：在飞弹达 stone_max(2) 时 _fire_once 返回 false 且打印 fire_blocked。
func _c_bullet_cap() -> void:
	await _reset(120.0, 18.0)
	e.activate_ai()
	await _wait(E.STATE_CHARGE, 30)
	await _wait(E.STATE_FIRE, 120)
	var first: int = e.bullets_in_flight()
	var second: bool = e._fire_once()
	var third: bool = e._fire_once()
	var count: int = e.bullets_in_flight()
	var ok: bool = first == 1 and second and not third and count == S.stone_max
	_check("WI_bullet_cap", ok,
			"first=%d second=%s third=%s count=%d cap=%d" % [
				first, str(second), str(third), count, S.stone_max])


## WI_no_knockback：石弹命中玩家扣 12 点但不给击退（hitbox.knockback=0）。
func _c_no_knockback() -> void:
	await _reset(120.0, 18.0)
	e.activate_ai()
	await _wait(E.STATE_CHARGE, 30)
	await _wait(E.STATE_FIRE, 120)
	var hp_before: int = p._health.current_hp()
	var frames: int = 0
	while frames < 120 and p._health.current_hp() == hp_before:
		await _step(1)
		frames += 1
	var hp_after: int = p._health.current_hp()
	var vx: float = p.velocity.x
	var ok: bool = hp_before - hp_after == S.stone_damage and absf(vx) < 0.5
	_check("WI_no_knockback", ok,
			"hp=%d→%d frames=%d vx=%.3f" % [hp_before, hp_after, frames, vx])


## WI_activate_idempotent（M4-ACT）：已激活后重复 activate_ai() 不得重置状态/清冷却/丢锁定；
## break 路径仍不可复活。删掉守卫后本 tag 必然失败：重复调用会把 state 打回 dormant 并清 _cooldown_remaining。
func _c_activate_idempotent() -> void:
	await _reset(135.0, 18.0)
	e.activate_ai()
	await _wait(E.STATE_CHARGE, 30)
	var state_before: String = e._state
	var elapsed_before: float = e._state_elapsed
	var cooldown_before: float = e._cooldown_remaining
	var aim_before: Vector2 = e._aim_point
	var facing_before: int = e._facing
	e.activate_ai()
	await _step(1)
	var state_after: String = e._state
	var elapsed_after: float = e._state_elapsed
	var cooldown_after: float = e._cooldown_remaining
	var aim_after: Vector2 = e._aim_point
	var facing_after: int = e._facing
	var kept: bool = state_before == E.STATE_CHARGE and state_after == E.STATE_CHARGE \
			and elapsed_after > elapsed_before and elapsed_after - elapsed_before <= 2.0 * dt \
			and absf(cooldown_after - cooldown_before) < 0.001 \
			and aim_after.distance_to(aim_before) < 0.01 and facing_after == facing_before
	## break 路径：死亡后再调 activate_ai() 不得复活/离开 break。
	var hp_before: int = e._health.current_hp()
	e.take_hit(999, "horizontal")
	await _step(1)
	var break_state: String = e._state
	e.activate_ai()
	await _step(1)
	var revived: bool = e._state != E.STATE_BREAK or e._health.current_hp() > 0
	var ok: bool = kept and break_state == E.STATE_BREAK and not revived
	_check("WI_activate_idempotent", ok,
			"state=%s→%s elapsed=%.3f→%.3f cooldown=%.2f→%.2f aim=(%.1f,%.1f)→(%.1f,%.1f) facing=%d→%d break=%s hp=%d→%d" % [
				state_before, state_after, elapsed_before, elapsed_after,
				cooldown_before, cooldown_after, aim_before.x, aim_before.y,
				aim_after.x, aim_after.y, facing_before, facing_after,
				break_state, hp_before, e._health.current_hp()])
