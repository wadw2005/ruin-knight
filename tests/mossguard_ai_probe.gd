extends Node
## RK-031 苔甲卫 AI 探针（M4 批 1 + 8A-FIX）：17 个 tag，见 out/exec-m1m2-fix/M4-batch01-dev.md §6。
## 只读状态事实、不写 res://；阈值由 .tres 派生；全局帧护栏；fails>0 → exit 1。
const E = preload("res://scripts/enemies/mossguard_enemy.gd")
const P = preload("res://scripts/player/player.gd")
const S = preload("res://data/enemies/mossguard_stats.tres")
const T = preload("res://data/player_tuning.tres")
const MAXF: int = 3600
var dt: float = 0.0
var fails: int = 0
var seen: int = 0
var p: P = null
var e: E = null
func _ready() -> void:
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	_floor()
	await _c_gate_patrol()
	await _c_attack()
	await _c_stagger2()
	await _c_stagger3()
	await _c_hurt_kb()
	await _c_death()
	await _c_parry()
	await _c_facing_lock()
	await _c_vertical_dodge()
	await _c_parry_cooldown()
	await _c_stagger_dormant()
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
func _frames(s: float) -> int:
	return int(round(s * float(Engine.physics_ticks_per_second)))
func _boxes() -> int:
	return (e._live_hitboxes as Array).size()
func _reset(enemy_x: float) -> void:
	if p != null and is_instance_valid(p):
		p.queue_free()
	if e != null and is_instance_valid(e):
		e.queue_free()
	await _step(2)
	p = load("res://scenes/player.tscn").instantiate() as P
	add_child(p)
	p.global_position = Vector2.ZERO
	e = E.new()
	e.stats = S
	add_child(e)
	e.global_position = Vector2(enemy_x, 0.0)
	await _step(2)
	while not p.is_on_floor():
		await _step(1)
func _wait(state: String, maxf: int, advance: bool = false) -> int:
	for i: int in range(maxf):
		if advance or i > 0:
			await _step(1)
		if e._state == state:
			return i + 1 if advance else i
	return -1
func _windup(enemy_x: float) -> int:
	await _reset(enemy_x)
	e.activate_ai()
	return await _wait("windup", 240)
func _c_gate_patrol() -> void:
	await _reset(160.0)
	var x0: float = e.global_position.x
	await _step(60)
	_check("AI_gate", not e.ai_enabled and absf(e.global_position.x - x0) < 0.01, "ai_off")
	e.activate_ai()
	await _step(30)
	_check("AI_gate", e.ai_enabled and absf(e.global_position.x - x0) > 5.0, "ai_on")
	await _step(2)
	x0 = e.global_position.x
	await _step(20)
	var vx: float = (e.global_position.x - x0) / (20.0 * dt)
	var moff: float = 0.0
	var right: bool = false
	var left: bool = false
	for i: int in range(150):
		var prev: float = e.global_position.x
		await _step(1)
		var dx: float = e.global_position.x - prev
		right = right or dx > 0.0
		left = left or dx < 0.0
		moff = maxf(moff, absf(e.global_position.x - 160.0))
	_check("AI_patrol", absf(vx - S.patrol_speed) <= S.patrol_speed * 0.02, "v=%.2f" % vx)
	_check("AI_patrol", absf(moff - S.patrol_range) <= 2.0 and right and left, "max_off=%.2f" % moff)
func _c_attack() -> void:
	await _reset(80.0)
	e.activate_ai()
	var to_alert: int = await _wait("alert", 10)
	var to_chase_alert: int = await _wait("chase", 240, true)
	_check("AI_alert", to_alert >= 0 and absi(to_chase_alert - _frames(S.alert_duration)) <= 1
		and absf(e.global_position.x - 80.0) < 0.01, "to_chase=%d" % to_chase_alert)
	if await _wait("chase", 240) < 0:
		_check("AI_chase", false, "no_chase")
		return
	var x0: float = e.global_position.x
	await _step(10)
	var vx: float = (e.global_position.x - x0) / (10.0 * dt)
	var to_windup: int = await _wait("windup", 240)
	var dist: float = absf(e.global_position.x - p.global_position.x)
	_check("AI_chase", absf(absf(vx) - S.chase_speed) <= S.chase_speed * 0.02 and to_windup >= 0
		and absf(dist - float(S.attack_range.x)) <= 2.0, "v=%.2f dist=%.2f" % [vx, dist])
	if to_windup < 0:
		return
	var boxes: int = _boxes()
	var to_active: int = await _wait("active", 180, true)
	_check("AI_windup", boxes == 0 and absi(to_active - _frames(S.sweep_windup)) <= 1, "boxes=%d to_active=%d" % [boxes, to_active])
	var facing: int = e._facing
	boxes = _boxes()
	var geom: bool = false
	if boxes == 1:
		var hb: Node = e._live_hitboxes[0]["node"]
		var cs: CollisionShape2D = hb.get_child(0) as CollisionShape2D
		var rect: RectangleShape2D = cs.shape as RectangleShape2D
		var want: Vector2 = Vector2(float(S.sweep_hitbox_offset.x * facing), float(S.sweep_hitbox_offset.y))
		geom = rect.size.is_equal_approx(Vector2(S.sweep_hitbox_size)) and cs.position.is_equal_approx(want)
	await _step(4)
	var hp: int = p._health.current_hp()
	var to_recover: int = 4 + await _wait("recover", 60, true)
	_check("AI_active", boxes == 1 and geom, "boxes=%d facing=%d geom=%s" % [boxes, facing, str(geom)])
	_check("AI_active", hp == T.max_hp - S.sweep_damage and absf(p.velocity.x) < 1.0
		and absi(to_recover - _frames(S.sweep_active_s)) <= 1, "hp=%d vx=%.2f to_recover=%d" % [hp, p.velocity.x, to_recover])
	var hit_ok: bool = e.take_hit(1, "horizontal")
	var still: bool = e._state == "recover"
	var to_chase: int = await _wait("chase", 120, true)
	_check("AI_recover", hit_ok and still and absi(to_chase - _frames(S.sweep_recover)) <= 1, "hit=%s to_chase=%d" % [str(hit_ok), to_chase])
	_check("AI_cooldown", absi(await _wait("windup", 240, true) - _frames(S.attack_cooldown)) <= 1, "ok")
func _c_stagger2() -> void:
	if await _windup(20.0) < 0:
		_check("AI_stagger2", false, "no_windup")
		return
	e.take_hit(1, "horizontal")
	e.take_hit(1, "horizontal")
	var still: bool = e._state == "windup"
	_check("AI_stagger2", still and await _wait("active", 180, true) >= 0, "still=%s" % str(still))
func _c_stagger3() -> void:
	if await _windup(20.0) < 0:
		_check("AI_stagger3", false, "no_windup")
		return
	for i: int in range(3):
		e.take_hit(1, "horizontal")
	var st: String = e._state
	var rem: float = e._stagger_remaining
	var cancel: bool = e._attack_elapsed == 0.0 and _boxes() == 0
	var active: bool = false
	for i: int in range(20):
		await _step(1)
		active = active or e._state == "active"
	_check("AI_stagger3", st == "stagger" and absf(rem - S.stagger_duration) <= dt and cancel and not active,
		"state=%s remaining=%.2f" % [st, rem])
func _c_hurt_kb() -> void:
	await _reset(160.0)
	e.activate_ai()
	await _step(5)
	var src: Node2D = Node2D.new()
	add_child(src)
	src.global_position = Vector2(e.global_position.x - 20.0, 0.0)
	var start: float = e.global_position.x
	var hit: bool = e.take_hit(1, "horizontal", src)
	await _step(8)
	_check("AI_hurt_kb", hit and absf((e.global_position.x - start) - S.knockback * S.hurt_stun) <= 1.0
		and e.global_position.x > start, "moved=%.2f" % (e.global_position.x - start))
func _c_death() -> void:
	await _reset(160.0)
	e.activate_ai()
	e.take_hit(8, "horizontal")
	e.take_hit(9, "horizontal")
	e.take_hit(18, "horizontal")
	var hp_before: int = e._health.current_hp()
	var lethal: bool = e.take_hit(8, "horizontal")
	var dead: bool = e._state == "dead" and e._hurtbox.is_disabled()
	var no_atk: bool = e.sweep() == null and e.shockwave() == null and e.stone() == null
	await _step(20)
	_check("AI_death", hp_before == 5 and lethal and dead and no_atk and e._state == "dead",
		"hp=%d lethal=%s dead=%s" % [hp_before, str(lethal), str(dead)])
## F3：ai_enabled=false（休眠/探针态）时 stagger 到期不得自行转 chase/windup/active，也不得位移。
## 8A-FIX：WINDUP/ACTIVE/RECOVER 锁定朝向——前摇中玩家换边不得甩头。
func _c_facing_lock() -> void:
	if await _windup(20.0) < 0:
		_check("AI_facing_lock", false, "no_windup")
		return
	var facing0: int = e._facing
	p.global_position = Vector2(40.0, 0.0)
	await _step(5)
	var windup_ok: bool = facing0 == -1 and e._facing == facing0 and e._state == "windup"
	await _wait("active", 120, true)
	var active_ok: bool = e._facing == facing0 and e._state == "active"
	await _wait("recover", 60, true)
	var recover_ok: bool = e._facing == facing0 and e._state == "recover"
	_check("AI_facing_lock", windup_ok and active_ok and recover_ok,
		"facing=%d->%d windup=%s active=%s recover=%s" % [facing0, e._facing, str(windup_ok), str(active_ok), str(recover_ok)])


## 8A-FIX：贴地横扫的纵向容差 16 px——站在 64 px 高处不被打中。
func _c_vertical_dodge() -> void:
	if await _windup(20.0) < 0:
		_check("AI_vertical_dodge", false, "no_windup")
		return
	p.global_position = Vector2(0.0, -64.0)
	p.velocity = Vector2.ZERO
	p.set_physics_process(false)
	var hp0: int = p._health.current_hp()
	await _wait("active", 180, true)
	await _step(4)
	_check("AI_vertical_dodge", p._health.current_hp() == hp0,
		"hp=%d->%d state=%s" % [hp0, p._health.current_hp(), e._state])


## 8A-FIX：弹反写满额冷却，且 STAGGER 期间冷却冻结——硬直结束仍剩 attack_cooldown。
func _c_parry_cooldown() -> void:
	if await _windup(20.0) < 0:
		_check("AI_parry_cooldown", false, "no_windup")
		return
	e.apply_attack_cooldown()
	e.stagger(T.parry_stagger)
	for i: int in range(_frames(T.parry_stagger) + 12):
		if e._state != "stagger":
			break
		await _step(1)
	var rem: float = e._cooldown_remaining
	var frozen: bool = absf(rem - S.attack_cooldown) <= 0.02
	var to_windup: int = await _wait("windup", 240, true)
	var waited: bool = to_windup >= _frames(S.attack_cooldown) - 2
	_check("AI_parry_cooldown", frozen and waited and e._state == "windup",
		"rem=%.3f expect=%.3f to_windup=%d" % [rem, S.attack_cooldown, to_windup])


func _c_stagger_dormant() -> void:
	await _reset(160.0)
	var x0: float = e.global_position.x
	e.stagger(S.stagger_duration)
	await _step(_frames(S.stagger_duration) + 6)
	var st: String = e._state
	_check("AI_stagger_dormant", not e.ai_enabled and st != "chase" and st != "windup" and st != "active"
		and e.velocity == Vector2.ZERO and absf(e.global_position.x - x0) < 0.01 and _boxes() == 0,
		"state=%s v=%s" % [st, str(e.velocity)])
func _c_parry() -> void:
	if await _windup(20.0) < 0:
		_check("AI_parry", false, "no_windup")
		return
	e.stagger(T.parry_stagger)
	var ok: bool = absf(e._stagger_remaining - T.parry_stagger) <= dt and e._attack_elapsed == 0.0 and _boxes() == 0
	_check("AI_parry", ok and absi(await _wait("chase", 180, true) - _frames(T.parry_stagger)) <= 1, "ok=%s" % str(ok))
