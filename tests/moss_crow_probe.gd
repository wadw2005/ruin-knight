extends Node
## RK-033 苔鸦探针（M4 批 3 + 8A-FIX）：15 tag，见 out/exec-m1m2-fix/M4-batch03-dev.md §6。
## M4 批 5B 追加 MC_ground_raycast（激活时向下探测层 1；无命中回退 _ready 缓存）。
## 只读状态事实、不写 res://；阈值由 data/enemies/moss_crow_stats.tres 派生；
## 全局 MAXF=5400 帧护栏；fails>0 → exit 1（探针必须自 quit，否则 run_checks 判超时）。
const E = preload("res://scripts/enemies/moss_crow_enemy.gd")
const H = preload("res://scripts/components/hitbox.gd")
const P = preload("res://scripts/player/player.gd")
const S = preload("res://data/enemies/moss_crow_stats.tres")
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
	await _c_ground_raycast()
	await _c_hover()
	await _c_detect()
	await _c_detect_vertical()
	await _c_telegraph()
	await _c_shadow()
	await _c_dive()
	await _c_climb()
	await _c_stagger()
	await _c_cooldown()
	await _c_death()
	await _c_dead_fall()
	await _c_dive_miss()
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


## 重建场地：苔鸦摆在「地面投影 - hover_height」（单层地面，见开发文档 §4.2）；
## position 在 add_child 前设置，_ready 的 _cache_ground() 才拿到正确地面。
func _reset(crow_x: float, ground_y: float = 0.0, player_x: float = 0.0) -> void:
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
	e.position = Vector2(crow_x, ground_y - float(S.hover_height))
	add_child(e)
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


## MC_gate：AI 默认关——不盘旋、不察觉、不位移；activate_ai() 后才开。
func _c_gate() -> void:
	await _reset(130.0)
	var start: Vector2 = e.global_position
	await _step(30)
	var moved: float = e.global_position.distance_to(start)
	var ok: bool = not e.ai_enabled and e._state == E.STATE_HOVER and moved < 0.01
	e.activate_ai()
	ok = ok and e.ai_enabled
	_check("MC_gate", ok, "ai=%s state=%s moved=%.2f" % [str(e.ai_enabled), e._state, moved])


## MC_ground_raycast：激活时向下 raycast 层 1，命中点 y 作地面顶；无命中回退 _ready 缓存。
## 命中用例把旧缓存预置为 8（哨兵），否则旧缓存 0 与新地面 0 相同，证明不了 raycast 生效。
func _c_ground_raycast() -> void:
	await _reset(130.0)
	e.global_position = Vector2(130.0, -40.0)
	e._ground_y = 8.0
	e.activate_ai()
	await _step(1)
	var hit_y: float = e._ground_y
	var landing_y: float = e.get_dive_landing_point().y
	var hit_ok: bool = absf(hit_y) <= 0.01 and absf(landing_y) <= 0.01
	await _reset(400.0)
	e.global_position = Vector2(400.0, -40.0)
	e._ground_y = 8.0
	e.activate_ai()
	await _step(1)
	var fallback_y: float = e._ground_y
	var no_body_shape: bool = true
	for child: Node in e.get_children():
		if child is CollisionShape2D:
			no_body_shape = false
	var fallback_ok: bool = absf(fallback_y - 8.0) <= 0.01
	var ok: bool = hit_ok and fallback_ok and no_body_shape and e._ground_ready
	_check("MC_ground_raycast", ok,
			"hit=%.2f landing=%.2f fallback=%.2f body_shape=%s ready=%s" % [
				hit_y, landing_y, fallback_y, str(no_body_shape), str(e._ground_ready)])


## MC_hover：±amplitude 正弦盘旋，周期 hover_s，x 不动。
func _c_hover() -> void:
	await _reset(130.0)
	e.activate_ai()
	var xs: float = e.global_position.x
	var ys: Array[float] = []
	for i: int in range(200):
		await _step(1)
		ys.append(e.global_position.y)
	var y_min: float = ys[0]
	var y_max: float = ys[0]
	for y: float in ys:
		y_min = minf(y_min, y)
		y_max = maxf(y_max, y)
	var peaks: Array[int] = []
	for i: int in range(1, ys.size() - 1):
		if ys[i] > ys[i - 1] and ys[i] >= ys[i + 1]:
			peaks.append(i)
	var anchor: float = e._ground_y - float(S.hover_height)
	var peak1: int = peaks[0] if peaks.size() > 0 else -1
	var period: int = (peaks[1] - peaks[0]) if peaks.size() > 1 else -1
	var x_moved: float = absf(e.global_position.x - xs)
	var ok: bool = absf(y_max - (anchor + float(S.hover_amplitude))) <= 1.0 \
			and absf(y_min - (anchor - float(S.hover_amplitude))) <= 1.0 \
			and absf(float(peak1) - 24.0) <= 2.0 and absf(float(period) - 96.0) <= 2.0 \
			and x_moved < 0.5
	_check("MC_hover", ok,
			"y=[%.2f,%.2f] anchor=%.1f peak1=%d period=%d x_moved=%.2f" % [
				y_min, y_max, anchor, peak1, period, x_moved])


## MC_detect：水平 120 px 门限（x=130 不察觉；进 120 内 ≤2 帧转前摇）。
func _c_detect() -> void:
	await _reset(130.0)
	e.activate_ai()
	await _step(60)
	var far_hover: bool = e._state == E.STATE_HOVER
	## 玩家按真实站地位放置（y=0），不再抬到 -16 掩盖纵向门限；纵向最差情形由 MC_detect_vertical 专测。
	p.global_position = Vector2(120.0, 0.0)
	p.velocity = Vector2.ZERO
	var frames: int = await _wait(E.STATE_TELEGRAPH, 5)
	var ok: bool = far_hover and frames >= 0
	_check("MC_detect", ok, "far_hover=%s frames=%d" % [str(far_hover), frames])


## MC_detect_vertical（8A-FIX repair）：玩家站地（y=0），苔鸦悬停最低点 = hover_height + amplitude = 72 px，
## 仍须落在 detect_range.y 内并真实触发前摇；回退 y=64 时本用例必红。
func _c_detect_vertical() -> void:
	await _reset(130.0)
	e.activate_ai()
	p.global_position = Vector2(100.0, 0.0)
	p.velocity = Vector2.ZERO
	## 相位取 sin=-1（elapsed=1.2 s）的下一帧，让悬停位置精确落在最低点。
	e._state_elapsed = 1.2 - dt
	await _step(1)
	var delta_y: float = absf(p.global_position.y - e.global_position.y)
	var expected: float = float(S.hover_height) + float(S.hover_amplitude)
	var ok: bool = absf(delta_y - expected) <= 0.5 and e._state == E.STATE_TELEGRAPH
	_check("MC_detect_vertical", ok,
			"delta_y=%.1f expect=%.1f limit=%d state=%s" % [
				delta_y, expected, S.detect_range.y, e._state])


## MC_telegraph：0.40 s = 24 帧、下沉 telegraph_sink、前摇无判定盒、落点全程锁定。
func _c_telegraph() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_TELEGRAPH, 5)
	var entry_y: float = e.global_position.y
	var landing: Vector2 = e.get_dive_landing_point()
	var drift: float = 0.0
	var hb_seen: bool = false
	for i: int in range(10):
		await _step(1)
		drift = maxf(drift, landing.distance_to(e.get_dive_landing_point()))
		if e.get_node_or_null("DiveHitbox") != null:
			hb_seen = true
	var to_dive: int = await _wait(E.STATE_DIVE, 60)
	var total: int = 10 + to_dive
	var sink: float = e.global_position.y - entry_y
	var ok: bool = absf(float(total) - S.telegraph_s * 60.0) <= 1.0 and drift < 0.001 \
			and not hb_seen and absf(sink - float(S.telegraph_sink)) <= 1.0
	_check("MC_telegraph", ok,
			"frames=%d sink=%.2f drift=%.4f hb_seen=%s" % [total, sink, drift, str(hb_seen)])


## MC_shadow：前摇入态即锁定落点 = x + dir*(ground_y - y)，玩家横移不改；到 dive 仍不变。
func _c_shadow() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_TELEGRAPH, 5)
	var entry_y: float = e.global_position.y
	var landing: Vector2 = e.get_dive_landing_point()
	var expected_x: float = e.global_position.x + float(e._facing) * (e._ground_y - entry_y)
	var ok: bool = absf(landing.x - expected_x) <= 2.0 and absf(landing.y - e._ground_y) < 0.01 \
			and absf(landing.x - e.global_position.x) <= float(S.dive_max_distance) + 0.01
	p.global_position.x = e.global_position.x - 60.0
	await _step(2)
	ok = ok and landing.distance_to(e.get_dive_landing_point()) < 0.001
	await _wait(E.STATE_DIVE, 60)
	ok = ok and landing.distance_to(e.get_dive_landing_point()) < 0.001
	_check("MC_shadow", ok,
			"landing=(%.2f,%.2f) expected_x=%.2f" % [landing.x, landing.y, expected_x])


## MC_dive：45° 分解速度 ±2%；判定盒 12×10/layer 16/vertical/damage 10/knockback 0。
func _c_dive() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_DIVE, 60)
	await _step(2)
	var v: Vector2 = e.velocity
	var axis: float = S.dive_speed * cos(deg_to_rad(float(S.dive_angle_deg)))
	var ok: bool = absf(absf(v.x) - axis) <= S.dive_speed * 0.02 \
			and absf(absf(v.y) - axis) <= S.dive_speed * 0.02
	var hb: H = e.get_node_or_null("DiveHitbox") as H
	if hb != null:
		var cs: CollisionShape2D = hb.get_child(0) as CollisionShape2D
		var size: Vector2 = (cs.shape as RectangleShape2D).size
		ok = ok and hb.collision_layer == 16 and hb.damage == S.dive_damage \
				and hb.kind == S.dive_kind and absf(hb.knockback) < 0.001 \
				and size == Vector2(S.dive_hitbox_size)
	else:
		ok = false
	_check("MC_dive", ok, "v=(%.2f,%.2f) axis=%.2f hb=%s" % [v.x, v.y, axis, str(hb != null)])


## MC_climb：climb 段受击框开启（take_hit 生效 → HP 20→12）；正常 climb 30 帧。
func _c_climb() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_DIVE, 60)
	await _wait(E.STATE_CLIMB, 60)
	var hp_before: int = e._health.current_hp()
	var hit: bool = e.take_hit(8, "horizontal")
	var state_after: String = e._state
	var hp_after: int = e._health.current_hp()
	await _wait(E.STATE_CLIMB, 60)
	var climb_frames: int = await _wait(E.STATE_HOVER, 60)
	var ok: bool = hit and hp_before - hp_after == 8 and state_after == E.STATE_STAGGER \
			and absf(float(climb_frames) - S.climb_s * 60.0) <= 1.0
	_check("MC_climb", ok,
			"hp=%d→%d state=%s climb_frames=%d" % [hp_before, hp_after, state_after, climb_frames])


## MC_stagger：dive 中受击立即硬直、判定盒回收、stagger 0.15 s = 9 帧后回升。
func _c_stagger() -> void:
	await _reset(120.0)
	e.activate_ai()
	var dive_frames: int = await _wait(E.STATE_DIVE, 60)
	## 判别力前提：必须真的进入 dive 且判定盒已生成，否则 hb==null 恒真会假绿。
	var hb_before: Node = e.get_node_or_null("DiveHitbox")
	## 先固化「受击前盒已存在」：受击后该引用随 queue_free 失效，之后再比会恒为 null。
	var hb_ready: bool = hb_before != null
	var y_before: float = e.global_position.y
	var hit: bool = e.take_hit(8, "horizontal")
	var state_immediate: String = e._state
	var sink: float = e.global_position.y - y_before
	await _step(1)
	var hb: Node = e.get_node_or_null("DiveHitbox")
	## 必须在等 climb 之前判定：climb 入态本身也会回收盒，否则受击后残留盒会被后续状态掩盖。
	var hb_cleared: bool = hb == null
	var to_climb: int = await _wait(E.STATE_CLIMB, 40)
	var stagger_frames: int = 1 + to_climb
	var ok: bool = dive_frames >= 0 and hb_ready and hit \
			and state_immediate == E.STATE_STAGGER and hb_cleared \
			and absf(sink - float(S.stagger_sink)) <= 1.0 \
			and absf(float(stagger_frames) - S.hurt_stun * 60.0) <= 1.0
	_check("MC_stagger", ok,
			"dive_frames=%d hb_before=%s state=%s sink=%.2f hb=%s stagger_frames=%d" % [
				dive_frames, str(hb_ready), state_immediate, sink, str(hb_cleared), stagger_frames])


## MC_cooldown：climb 结束后 2.00 s = 120 帧才允许再次前摇。
func _c_cooldown() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_DIVE, 60)
	await _wait(E.STATE_CLIMB, 60)
	await _wait(E.STATE_HOVER, 60)
	var frames: int = await _wait(E.STATE_TELEGRAPH, 140)
	var ok: bool = frames >= 0 and absf(float(frames) - S.cooldown_s * 60.0) <= 2.0
	_check("MC_cooldown", ok, "frames=%d" % frames)


## MC_death：died 单入口——禁受击框、is_valid=false、节点保留、不再移动/复活。
func _c_death() -> void:
	await _reset(120.0)
	e.activate_ai()
	var hit: bool = e.take_hit(999, "horizontal")
	var ok: bool = hit and e._state == E.STATE_DEAD and e._hurtbox.is_disabled() \
			and e.is_inside_tree() and e._health.current_hp() == 0
	await _step(60)
	ok = ok and e._state == E.STATE_DEAD and e.is_inside_tree()
	e.activate_ai()
	await _step(1)
	ok = ok and e._state == E.STATE_DEAD and e._health.current_hp() == 0
	_check("MC_death", ok,
			"state=%s disabled=%s hp=%d in_tree=%s" % [
				e._state, str(e._hurtbox.is_disabled()), e._health.current_hp(),
				str(e.is_inside_tree())])


## MC_dead_fall（8A-FIX）：死亡不再悬空——下坠到地面投影，落地后播完 death 再隐藏精灵。
func _c_dead_fall() -> void:
	await _reset(120.0)
	e.activate_ai()
	var y0: float = e.global_position.y
	e.take_hit(999, "horizontal")
	var guard: int = 0
	while not e._dead_landed and guard < 180:
		await _step(1)
		guard += 1
	var rest_y: float = e._ground_y - float(S.hurtbox_size.y) * 0.5
	var fell: bool = e._dead_landed and e.global_position.y > y0 \
			and absf(e.global_position.y - rest_y) <= 0.5
	var visible_on_land: bool = e._body_sprite != null and e._body_sprite.visible
	await _step(int(0.35 / dt))
	var hidden_after: bool = e._body_sprite != null and not e._body_sprite.visible
	_check("MC_dead_fall", fell and visible_on_land and hidden_after,
			"y=%.1f->%.1f rest=%.1f landed=%s visible=%s hidden=%s" % [
				y0, e.global_position.y, rest_y, str(e._dead_landed),
				str(visible_on_land), str(hidden_after)])


## MC_dive_miss：玩家在落点外（x 偏移 200）→ 全程无命中，仍正常收招进 climb。
func _c_dive_miss() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_DIVE, 60)
	p.global_position = Vector2(400.0, 0.0)
	p.velocity = Vector2.ZERO
	var hp_before: int = p._health.current_hp()
	await _wait(E.STATE_CLIMB, 60)
	await _step(1)
	var hb: Node = e.get_node_or_null("DiveHitbox")
	var ok: bool = p._health.current_hp() == hp_before and e._state == E.STATE_CLIMB and hb == null
	_check("MC_dive_miss", ok,
			"player_hp=%d→%d state=%s hb=%s" % [
				hp_before, p._health.current_hp(), e._state, str(hb == null)])


## MC_activate_idempotent：重复 activate_ai() 不清状态/冷却/落点锁定；dead 不可复活。
func _c_activate_idempotent() -> void:
	await _reset(120.0)
	e.activate_ai()
	await _wait(E.STATE_TELEGRAPH, 5)
	var state_before: String = e._state
	var elapsed_before: float = e._state_elapsed
	var landing_before: Vector2 = e.get_dive_landing_point()
	var facing_before: int = e._facing
	var cooldown_before: float = e._cooldown_remaining
	e.activate_ai()
	await _step(1)
	var kept: bool = e._state == state_before and e._state == E.STATE_TELEGRAPH \
			and e._state_elapsed > elapsed_before and e._state_elapsed - elapsed_before <= 2.0 * dt \
			and e.get_dive_landing_point().distance_to(landing_before) < 0.001 \
			and e._facing == facing_before and absf(e._cooldown_remaining - cooldown_before) < 0.001
	e.take_hit(999, "horizontal")
	await _step(1)
	e.activate_ai()
	await _step(1)
	var dead_kept: bool = e._state == E.STATE_DEAD and e._health.current_hp() == 0
	_check("MC_activate_idempotent", kept and dead_kept,
			"state=%s→%s elapsed=%.3f→%.3f landing=(%.2f,%.2f) facing=%d→%d dead_kept=%s" % [
				state_before, e._state, elapsed_before, e._state_elapsed,
				landing_before.x, landing_before.y, facing_before, e._facing, str(dead_kept)])
