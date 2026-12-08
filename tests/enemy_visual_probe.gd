extends Node
## M4 批 5A 敌人表现探针（RK031-VIS + RK033-VIS）：只断 state→animation / 播放 / flip / hold / 闪 / 资产橙。
## 不依赖画面像素；武器橙由烘焙条带静态像素断言，运行时武器层必须零染色（Captain m02004）。
## 用法：godot --headless --path . --scene scenes/tests/enemy_visual_probe.tscn；自 quit(1 if fails>0)。

const MG = preload("res://scripts/enemies/mossguard_enemy.gd")
const MC = preload("res://scripts/enemies/moss_crow_enemy.gd")
const WI = preload("res://scripts/enemies/weeping_idol_enemy.gd")
const MG_STATS = preload("res://data/enemies/mossguard_stats.tres")
const MC_STATS = preload("res://data/enemies/moss_crow_stats.tres")
const WI_STATS = preload("res://data/enemies/weeping_idol_stats.tres")
const MG_BODY = preload("res://data/sprite_frames/mossguard_body_frames.tres")
const MG_WEAPON = preload("res://data/sprite_frames/mossguard_weapon_frames.tres")
const MC_BODY = preload("res://data/sprite_frames/moss_crow_body_frames.tres")
const WI_BODY = preload("res://data/sprite_frames/weeping_idol_body_frames.tres")

const EXPECTED_TAGS: Array[String] = [
	"EV_MG_build", "EV_MG_patrol", "EV_MG_flip", "EV_MG_alert", "EV_MG_chase",
	"EV_MG_windup_hold", "EV_MG_active", "EV_MG_recover", "EV_MG_stagger",
	"EV_MG_dead", "EV_MG_parry_asset",
	"EV_MC_build", "EV_MC_telegraph_hold", "EV_MC_dive_hold", "EV_MC_climb_hold",
	"EV_MC_dead",
	"EV_WI_build", "EV_WI_states", "EV_WI_mark", "EV_WI_bullet",
]
const MAXF: int = 5400
const PARRY_ORANGE := Color("f77622")
const FLASH_COLOR := Color(1.6, 1.6, 1.6, 1.0)

var _dt: float = 0.0
var _fails: int = 0
var _seen: int = 0
var _seen_tags: Array[String] = []
var _mg: MG = null
var _mc: MC = null
var _wi: WI = null
var _mock: Node2D = null


func _ready() -> void:
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	await _c_mg_build_flip()
	await _c_mg_patrol()
	await _c_mg_alert_chase()
	await _c_mg_attack_cycle()
	await _c_mg_stagger()
	await _c_mg_dead()
	await _c_mg_parry_asset()
	await _c_mc_build()
	await _c_mc_telegraph_dive_climb()
	await _c_mc_dead()
	await _c_wi_build()
	await _c_wi_states()
	await _c_wi_mark_bullet()
	_report()


func _c_mg_build_flip() -> void:
	await _reset_mg(Vector2(100.0, 0.0), Vector2(400.0, 0.0))
	var body: AnimatedSprite2D = _mg._body_sprite
	var weapon: AnimatedSprite2D = _mg._weapon_sprite
	var ok: bool = body != null and weapon != null
	if ok:
		ok = body.sprite_frames == MG_BODY and weapon.sprite_frames == MG_WEAPON
		ok = ok and body.centered and weapon.centered
		ok = ok and body.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		ok = ok and weapon.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		ok = ok and body.offset.is_equal_approx(Vector2(0.0, -16.0))
		ok = ok and weapon.offset.is_equal_approx(Vector2(0.0, -16.0))
		ok = ok and absf(_sprite_rect(body, String(body.animation), body.frame).end.y) < 0.01
		ok = ok and weapon.z_index == -1
		ok = ok and String(body.animation) == "idle"
		ok = ok and String(weapon.animation) == "idle"
		ok = ok and body.is_playing()
		ok = ok and _mg._state == MG.STATE_PATROL
		ok = ok and weapon.visible
		ok = ok and _color_eq(weapon.modulate, Color.WHITE)
	_check("EV_MG_build", ok, "body=%s weapon=%s offset=%s" % [str(body != null), str(weapon != null), str(body.offset if body != null else Vector2.ZERO)])
	var flip_ok: bool = false
	if body != null and weapon != null:
		_mg._facing = -1
		await _step(1)
		flip_ok = body.flip_h and weapon.flip_h
		_mg._facing = 1
		await _step(1)
		flip_ok = flip_ok and not body.flip_h and not weapon.flip_h
	_check("EV_MG_flip", flip_ok, "facing_left=%s" % str(flip_ok))


func _c_mg_patrol() -> void:
	await _reset_mg(Vector2(100.0, 0.0), Vector2(400.0, 0.0))
	_mg.activate_ai()
	await _step(1)
	var body: AnimatedSprite2D = _mg._body_sprite
	var weapon: AnimatedSprite2D = _mg._weapon_sprite
	var frame0: int = body.frame
	await _step(8)
	var ok: bool = _mg._state == MG.STATE_PATROL
	ok = ok and String(body.animation) == "walk"
	ok = ok and body.is_playing()
	ok = ok and String(weapon.animation) == "walk"
	ok = ok and body.frame != frame0
	ok = ok and _mg.velocity.x > 0.0
	_check("EV_MG_patrol", ok, "anim=%s frame=%d->%d vx=%.1f" % [String(body.animation), frame0, body.frame, _mg.velocity.x])


func _c_mg_alert_chase() -> void:
	await _reset_mg(Vector2(100.0, 0.0), Vector2(120.0, 0.0))
	_mg.activate_ai()
	var alert_ok: bool = await _wait_mg(MG.STATE_ALERT, 120)
	await _step(1)
	var body: AnimatedSprite2D = _mg._body_sprite
	var alert_anim: bool = String(body.animation) == "idle"
	var alert_fine: bool = alert_ok and _mg._state == MG.STATE_ALERT and alert_anim and _mg._alert_remaining > 0.0
	_check("EV_MG_alert", alert_fine, "state=%s anim=%s alert=%.2f" % [_mg._state, String(body.animation), _mg._alert_remaining])
	var chase_ok: bool = await _wait_mg(MG.STATE_CHASE, 120)
	var chase_fine: bool = chase_ok and _mg._state == MG.STATE_CHASE and String(body.animation) == "walk" and body.is_playing()
	_check("EV_MG_chase", chase_fine, "state=%s anim=%s" % [_mg._state, String(body.animation)])


func _c_mg_attack_cycle() -> void:
	await _reset_mg(Vector2(100.0, 0.0), Vector2(120.0, 0.0))
	_mg.activate_ai()
	var windup_ok: bool = await _wait_mg(MG.STATE_WINDUP, 180)
	await _step(1)
	var body: AnimatedSprite2D = _mg._body_sprite
	var weapon: AnimatedSprite2D = _mg._weapon_sprite
	var pre_ok: bool = windup_ok and _mg._state == MG.STATE_WINDUP
	pre_ok = pre_ok and String(body.animation) == "windup"
	pre_ok = pre_ok and String(weapon.animation) == "windup"
	pre_ok = pre_ok and weapon.visible
	pre_ok = pre_ok and _color_eq(weapon.modulate, Color.WHITE)
	pre_ok = pre_ok and _mg._live_hitboxes.is_empty()
	pre_ok = pre_ok and not _mg._windup_hold_active
	var hold_dur: float = _mg._anim_duration(MG_BODY, "windup")
	var hold_seen: bool = false
	var hold_frame: bool = false
	var hold_paused: bool = false
	var flash_white: bool = false
	var flash_boost: bool = false
	for i in range(120):
		if _mg._state != MG.STATE_WINDUP:
			break
		if _mg._attack_elapsed >= hold_dur:
			hold_seen = true
			hold_frame = body.frame == 2
			hold_paused = not body.is_playing()
			if _color_eq(body.modulate, Color.WHITE):
				flash_white = true
			elif _color_eq(body.modulate, FLASH_COLOR):
				flash_boost = true
			await _step(1)
			if _color_eq(body.modulate, Color.WHITE):
				flash_white = true
			elif _color_eq(body.modulate, FLASH_COLOR):
				flash_boost = true
			break
		await _step(1)
	var hold_len: float = _mg.stats.sweep_windup - hold_dur
	var hold_len_ok: bool = absf(hold_len - 0.05) <= _dt + 0.001
	var hold_ok: bool = pre_ok and hold_seen and hold_frame and hold_paused and hold_len_ok
	hold_ok = hold_ok and _mg._windup_hold_active
	hold_ok = hold_ok and flash_white and flash_boost
	hold_ok = hold_ok and _color_eq(weapon.modulate, Color.WHITE)
	hold_ok = hold_ok and _mg._state == MG.STATE_WINDUP and _mg._windup_hold_active and body.frame == 2
	_check("EV_MG_windup_hold", hold_ok, "dur=%.2f holdLen=%.3f hold=%s frame=%s paused=%s flashW=%s flashB=%s" % [hold_dur, hold_len, str(hold_seen), str(hold_frame), str(hold_paused), str(flash_white), str(flash_boost)])
	var active_ok: bool = await _wait_mg(MG.STATE_ACTIVE, 120)
	await _step(1)
	var hb: Area2D = _mg.get_node_or_null("AttackHitboxSweep") as Area2D
	var shape_ok: bool = false
	if hb != null and hb.get_child_count() > 0:
		var cs: CollisionShape2D = hb.get_child(0) as CollisionShape2D
		if cs != null and cs.shape is RectangleShape2D:
			var rect: RectangleShape2D = cs.shape as RectangleShape2D
			shape_ok = rect.size.is_equal_approx(Vector2(26.0, 20.0))
			shape_ok = shape_ok and cs.position.is_equal_approx(Vector2(13.0 * float(_mg._facing), -10.0))
	var active_fine: bool = active_ok and _mg._state == MG.STATE_ACTIVE
	active_fine = active_fine and String(body.animation) == "sweep"
	active_fine = active_fine and body.is_playing()
	active_fine = active_fine and String(weapon.animation) == "sweep"
	active_fine = active_fine and _color_eq(weapon.modulate, Color.WHITE)
	active_fine = active_fine and _mg._live_hitboxes.size() == 1
	active_fine = active_fine and shape_ok
	_check("EV_MG_active", active_fine, "state=%s boxes=%d shape=%s" % [_mg._state, _mg._live_hitboxes.size(), str(shape_ok)])
	var recover_ok: bool = await _wait_mg(MG.STATE_RECOVER, 120)
	await _step(1)
	var recover_orange: int = _count_orange_frame(MG_WEAPON, String(weapon.animation), weapon.frame)
	var recover_fine: bool = recover_ok and _mg._state == MG.STATE_RECOVER
	recover_fine = recover_fine and String(body.animation) == "idle"
	recover_fine = recover_fine and String(body.animation) != "stagger"
	recover_fine = recover_fine and body.frame == 0
	recover_fine = recover_fine and not body.is_playing()
	recover_fine = recover_fine and String(weapon.animation) == "stagger"
	recover_fine = recover_fine and weapon.frame == 0
	recover_fine = recover_fine and not weapon.is_playing()
	recover_fine = recover_fine and _color_eq(weapon.modulate, Color.WHITE)
	recover_fine = recover_fine and recover_orange == 0
	recover_fine = recover_fine and _mg._live_hitboxes.is_empty()
	recover_fine = recover_fine and not _mg._windup_hold_active
	_check("EV_MG_recover", recover_fine, "state=%s body=%s frame=%d weapon=%s weapon_frame=%d orange=%d boxes=%d" % [_mg._state, body.animation, body.frame, weapon.animation, weapon.frame, recover_orange, _mg._live_hitboxes.size()])


func _c_mg_stagger() -> void:
	await _reset_mg(Vector2(100.0, 0.0), Vector2(400.0, 0.0))
	_mg.stagger(0.40)
	await _step(1)
	var body: AnimatedSprite2D = _mg._body_sprite
	var weapon: AnimatedSprite2D = _mg._weapon_sprite
	var ok: bool = _mg._state == MG.STATE_STAGGER
	ok = ok and String(body.animation) == "stagger"
	ok = ok and _color_eq(body.modulate, Color.WHITE)
	ok = ok and _color_eq(weapon.modulate, Color.WHITE)
	ok = ok and weapon.visible
	ok = ok and not _mg._windup_hold_active
	_check("EV_MG_stagger", ok, "state=%s anim=%s" % [_mg._state, String(body.animation)])


func _c_mg_dead() -> void:
	await _reset_mg(Vector2(100.0, 0.0), Vector2(400.0, 0.0))
	_mg.take_hit(999, "horizontal")
	await _step(1)
	var body: AnimatedSprite2D = _mg._body_sprite
	var weapon: AnimatedSprite2D = _mg._weapon_sprite
	var ok: bool = _mg._state == MG.STATE_DEAD
	ok = ok and String(body.animation) == "death"
	ok = ok and not weapon.visible
	ok = ok and _mg._hurtbox.is_disabled()
	await _step(int(0.55 / _dt))
	ok = ok and body.frame == 4 and not body.is_playing()
	_check("EV_MG_dead", ok, "state=%s anim=%s frame=%d" % [_mg._state, String(body.animation), body.frame])


func _c_mg_parry_asset() -> void:
	await _clear_actors()
	var windup: int = _count_orange(MG_WEAPON, "windup")
	var sweep: int = _count_orange(MG_WEAPON, "sweep")
	var idle: int = _count_orange(MG_WEAPON, "idle")
	var ok: bool = windup > 0 and sweep > 0 and idle == 0
	ok = ok and MG_STATS.sweep_kind == "horizontal"
	ok = ok and MG_STATS.shockwave_kind != "horizontal"
	ok = ok and MG_STATS.stone_kind != "horizontal"
	_check("EV_MG_parry_asset", ok, "orange windup=%d sweep=%d idle=%d kinds=%s/%s/%s" % [windup, sweep, idle, MG_STATS.sweep_kind, MG_STATS.shockwave_kind, MG_STATS.stone_kind])


func _c_mc_build() -> void:
	await _reset_mc(Vector2(100.0, -48.0), Vector2(400.0, -48.0))
	var body: AnimatedSprite2D = _mc._body_sprite
	var ok: bool = body != null
	if ok:
		ok = body.sprite_frames == MC_BODY and body.centered
		ok = ok and body.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		ok = ok and body.offset.is_equal_approx(Vector2.ZERO)
		ok = ok and _sprite_rect(body, String(body.animation), body.frame).get_center().is_equal_approx(Vector2.ZERO)
		ok = ok and String(body.animation) == "hover"
		ok = ok and body.is_playing()
		ok = ok and _mc._state == MC.STATE_HOVER
		ok = ok and _mc.get_node_or_null("Visual/Weapon") == null
		ok = ok and _color_eq(body.modulate, Color.WHITE)
	var flip_ok: bool = false
	if body != null:
		_mc._facing = -1
		await _step(1)
		flip_ok = body.flip_h
		_mc._facing = 1
		await _step(1)
		flip_ok = flip_ok and not body.flip_h
	_check("EV_MC_build", ok and flip_ok, "flip_ok=%s" % str(flip_ok))


func _c_mc_telegraph_dive_climb() -> void:
	await _reset_mc(Vector2(100.0, -48.0), Vector2(160.0, -48.0))
	_mc.activate_ai()
	var tele_ok: bool = await _wait_mc(MC.STATE_TELEGRAPH, 120)
	await _step(1)
	var body: AnimatedSprite2D = _mc._body_sprite
	var tele_pre: bool = tele_ok and _mc._state == MC.STATE_TELEGRAPH
	tele_pre = tele_pre and String(body.animation) == "telegraph"
	tele_pre = tele_pre and body.is_playing()
	var tele_dur: float = _mc._anim_duration(MC_BODY, "telegraph")
	var tele_seen: bool = false
	var tele_frame: bool = false
	var tele_paused: bool = false
	for i in range(120):
		if _mc._state != MC.STATE_TELEGRAPH:
			break
		if _mc._state_elapsed >= tele_dur:
			tele_seen = true
			tele_frame = body.frame == 2
			tele_paused = not body.is_playing()
			break
		await _step(1)
	var tele_fine: bool = tele_pre and tele_seen and tele_frame and tele_paused
	tele_fine = tele_fine and _mc.get_node_or_null("DiveHitbox") == null
	_check("EV_MC_telegraph_hold", tele_fine, "dur=%.3f hold=%s frame=%s paused=%s" % [tele_dur, str(tele_seen), str(tele_frame), str(tele_paused)])
	var dive_ok: bool = await _wait_mc(MC.STATE_DIVE, 120)
	await _step(1)
	var dive_pre: bool = dive_ok and _mc._state == MC.STATE_DIVE
	dive_pre = dive_pre and String(body.animation) == "dive"
	dive_pre = dive_pre and _mc.get_node_or_null("DiveHitbox") != null
	var dive_dur: float = _mc._anim_duration(MC_BODY, "dive")
	var dive_seen: bool = false
	var dive_frame: bool = false
	var dive_paused: bool = false
	for i in range(120):
		if _mc._state != MC.STATE_DIVE:
			break
		if _mc._state_elapsed >= dive_dur:
			dive_seen = true
			dive_frame = body.frame == 1
			dive_paused = not body.is_playing()
			break
		await _step(1)
	var dive_fine: bool = dive_pre and dive_seen and dive_frame and dive_paused
	_check("EV_MC_dive_hold", dive_fine, "dur=%.3f hold=%s frame=%s paused=%s" % [dive_dur, str(dive_seen), str(dive_frame), str(dive_paused)])
	var climb_ok: bool = await _wait_mc(MC.STATE_CLIMB, 120)
	await _step(1)
	var climb_pre: bool = climb_ok and _mc._state == MC.STATE_CLIMB
	climb_pre = climb_pre and String(body.animation) == "climb"
	var climb_dur: float = _mc._anim_duration(MC_BODY, "climb")
	var climb_seen: bool = false
	var climb_frame: bool = false
	var climb_paused: bool = false
	for i in range(120):
		if _mc._state != MC.STATE_CLIMB:
			break
		if _mc._state_elapsed >= climb_dur:
			climb_seen = true
			climb_frame = body.frame == 1
			climb_paused = not body.is_playing()
			break
		await _step(1)
	var climb_fine: bool = climb_pre and climb_seen and climb_frame and climb_paused
	_check("EV_MC_climb_hold", climb_fine, "dur=%.3f hold=%s frame=%s paused=%s" % [climb_dur, str(climb_seen), str(climb_frame), str(climb_paused)])


func _c_mc_dead() -> void:
	await _reset_mc(Vector2(100.0, -48.0), Vector2(400.0, -48.0))
	_mc.take_hit(999, "vertical")
	await _step(1)
	var body: AnimatedSprite2D = _mc._body_sprite
	var ok: bool = _mc._state == MC.STATE_DEAD
	ok = ok and String(body.animation) == "death"
	ok = ok and _mc._hurtbox.is_disabled()
	await _step(int(0.35 / _dt))
	ok = ok and body.frame == 2 and not body.is_playing()
	_check("EV_MC_dead", ok, "state=%s anim=%s frame=%d" % [_mc._state, String(body.animation), body.frame])


## 8A-FIX：泣石像视觉层——Body 精灵（idle 4f）+ 蓄力落点虚影 + 石弹贴图。
func _c_wi_build() -> void:
	await _reset_wi(Vector2(100.0, 0.0), Vector2(120.0, 0.0))
	var body: AnimatedSprite2D = _wi._body_sprite
	var mark: Sprite2D = _wi._telegraph_mark
	var ok: bool = body != null and mark != null
	if ok:
		ok = body.sprite_frames == WI_BODY and body.centered
		ok = ok and body.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		ok = ok and body.offset.is_equal_approx(Vector2(0.0, -16.0))
		ok = ok and absf(_sprite_rect(body, String(body.animation), body.frame).end.y) < 0.01
		ok = ok and String(body.animation) == "idle"
		ok = ok and _wi._state == WI.STATE_DORMANT
		ok = ok and mark.texture != null and not mark.visible
	_check("EV_WI_build", ok, "body=%s anim=%s offset=%s" % [
		str(body != null), String(body.animation), str(body.offset if body != null else Vector2.ZERO)])


## 8A-FIX：六态→动画映射（dormant/recover=idle、charge/fire、shatter/break）。
func _c_wi_states() -> void:
	await _reset_wi(Vector2(100.0, 0.0), Vector2(120.0, 0.0))
	_wi.activate_ai()
	var body: AnimatedSprite2D = _wi._body_sprite
	var charge_ok: bool = await _wait_wi(WI.STATE_CHARGE, 120)
	await _step(1)
	var charge_anim: bool = String(body.animation) == "charge"
	var fire_ok: bool = await _wait_wi(WI.STATE_FIRE, 120)
	await _step(1)
	var fire_anim: bool = String(body.animation) == "fire"
	var recover_ok: bool = await _wait_wi(WI.STATE_RECOVER, 60)
	await _step(1)
	var recover_anim: bool = String(body.animation) == "idle"
	_check("EV_WI_states", charge_ok and charge_anim and fire_ok and fire_anim and recover_ok and recover_anim,
		"charge=%s/%s fire=%s/%s recover=%s/%s" % [
			str(charge_ok), str(charge_anim), str(fire_ok), str(fire_anim), str(recover_ok), str(recover_anim)])


## 8A-FIX：蓄力期落点虚影贴在锁定落点，出弹/后摇隐藏；石弹带 6×6 贴图。
func _c_wi_mark_bullet() -> void:
	await _reset_wi(Vector2(100.0, 0.0), Vector2(120.0, 0.0))
	_wi.activate_ai()
	var mark: Sprite2D = _wi._telegraph_mark
	var charge_ok: bool = await _wait_wi(WI.STATE_CHARGE, 120)
	await _step(2)
	var landing: Vector2 = _wi.get_landing_point()
	var mark_ok: bool = charge_ok and mark.visible and mark.global_position.distance_to(landing) <= 0.01
	var fire_ok: bool = await _wait_wi(WI.STATE_FIRE, 120)
	await _step(1)
	var bullet: Node = _wi.get_node_or_null("StoneBullet")
	var bullet_sprite: Sprite2D = null
	if bullet != null:
		bullet_sprite = bullet.get_node_or_null("Sprite") as Sprite2D
	var bullet_ok: bool = fire_ok and bullet_sprite != null and bullet_sprite.texture != null \
			and bullet_sprite.texture.get_size() == Vector2(6.0, 6.0)
	var recover_ok: bool = await _wait_wi(WI.STATE_RECOVER, 60)
	await _step(1)
	var hidden: bool = not mark.visible
	_check("EV_WI_mark", mark_ok and recover_ok and hidden,
		"mark=%s landing=%s hidden_after=%s" % [str(mark_ok), str(landing), str(hidden)])
	_check("EV_WI_bullet", bullet_ok, "fire=%s bullet=%s" % [str(fire_ok), str(bullet_sprite != null)])


func _reset_wi(enemy_pos: Vector2, target_pos: Vector2) -> void:
	await _clear_actors()
	_wi = WI.new()
	_wi.stats = WI_STATS
	_wi.position = enemy_pos
	add_child(_wi)
	await _step(2)
	_spawn_mock(target_pos)
	await _step(1)


func _reset_mg(enemy_pos: Vector2, target_pos: Vector2) -> void:
	await _clear_actors()
	_mg = MG.new()
	_mg.stats = MG_STATS
	_mg.position = enemy_pos
	add_child(_mg)
	await _step(2)
	_spawn_mock(target_pos)
	await _step(1)


func _reset_mc(enemy_pos: Vector2, target_pos: Vector2) -> void:
	await _clear_actors()
	_mc = MC.new()
	_mc.stats = MC_STATS
	_mc.position = enemy_pos
	add_child(_mc)
	await _step(2)
	_spawn_mock(target_pos)
	await _step(1)


func _spawn_mock(pos: Vector2) -> void:
	_mock = Node2D.new()
	_mock.name = "PlayerMock"
	add_child(_mock)
	_mock.global_position = pos
	_mock.add_to_group("player")


func _clear_actors() -> void:
	if _mg != null and is_instance_valid(_mg):
		_mg.queue_free()
	if _mc != null and is_instance_valid(_mc):
		_mc.queue_free()
	if _wi != null and is_instance_valid(_wi):
		_wi.queue_free()
	if _mock != null and is_instance_valid(_mock):
		_mock.remove_from_group("player")
		_mock.queue_free()
	_mg = null
	_mc = null
	_wi = null
	_mock = null
	await _step(2)


func _wait_mg(state: String, maxf: int) -> bool:
	for i in range(maxf):
		if _mg._state == state:
			return true
		await _step(1)
	return _mg._state == state


func _wait_mc(state: String, maxf: int) -> bool:
	for i in range(maxf):
		if _mc._state == state:
			return true
		await _step(1)
	return _mc._state == state


func _wait_wi(state: String, maxf: int) -> bool:
	for i in range(maxf):
		if _wi._state == state:
			return true
		await _step(1)
	return _wi._state == state


func _step(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame
		_seen += 1
		if _seen > MAXF:
			_check("MAXF", false, "frame_guard")
			get_tree().quit(1)
			return


func _check(tag: String, ok: bool, detail: String = "") -> void:
	if not _seen_tags.has(tag):
		_seen_tags.append(tag)
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


func _report() -> void:
	for tag in EXPECTED_TAGS:
		if not _seen_tags.has(tag):
			_check(tag, false, "not_run")
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _sprite_rect(sprite: AnimatedSprite2D, anim: String, frame_index: int) -> Rect2:
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(anim, frame_index)
	if texture == null:
		return Rect2()
	var size: Vector2 = texture.get_size()
	var origin: Vector2 = -size * 0.5 if sprite.centered else Vector2.ZERO
	return Rect2(origin + sprite.offset, size)


func _color_eq(a: Color, b: Color) -> bool:
	return a.is_equal_approx(b)


func _count_orange(frames: SpriteFrames, anim: String) -> int:
	var count: int = 0
	for index in range(frames.get_frame_count(anim)):
		count += _count_orange_frame(frames, anim, index)
	return count


func _count_orange_frame(frames: SpriteFrames, anim: String, frame_index: int) -> int:
	if frames == null or not frames.has_animation(anim):
		return 0
	if frame_index < 0 or frame_index >= frames.get_frame_count(anim):
		return 0
	var image: Image = _frame_image(frames.get_frame_texture(anim, frame_index))
	if image == null:
		return 0
	var count: int = 0
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color: Color = image.get_pixel(x, y)
			if color.a > 0.0 and _is_orange(color):
				count += 1
	return count


func _frame_image(texture: Texture2D) -> Image:
	if texture == null:
		return null
	if texture is AtlasTexture:
		var atlas: AtlasTexture = texture as AtlasTexture
		if atlas.atlas == null:
			return null
		var base: Image = atlas.atlas.get_image()
		if base == null:
			return null
		if base.is_compressed():
			base.decompress()
		var region: Rect2 = atlas.region
		var out: Image = Image.create(int(region.size.x), int(region.size.y), false, base.get_format())
		out.blit_rect(base, Rect2i(int(region.position.x), int(region.position.y), int(region.size.x), int(region.size.y)), Vector2i.ZERO)
		return out
	var image: Image = texture.get_image()
	if image != null and image.is_compressed():
		image.decompress()
	return image


func _is_orange(color: Color) -> bool:
	return absf(color.r - PARRY_ORANGE.r) <= 0.02 and absf(color.g - PARRY_ORANGE.g) <= 0.02 and absf(color.b - PARRY_ORANGE.b) <= 0.02

