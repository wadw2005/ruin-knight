extends Node
## RK-034 检查点回血泉死亡重生探针（M4 批 4）：15 tag（14 + 死亡淡出），见 out/exec-m1m2-fix/M4-batch04-dev.md §6。
## M4 批 5B 追加 RS_death_fade（倒地 0.50 s 后线性淡出，参数来自 data/player_tuning.tres）。
## 在内存里给 l1_layout 追加一条 heal 摆放（不落盘），实例化 l1_graybox 走真实关卡路径；
## 敌人由探针自建并加入关卡（L1 场景本身没有敌人，见开发文档 §5.5）。
## 全局 MAXF=5400 帧护栏；fails>0 → exit 1（探针必须自 quit）。
const P = preload("res://scripts/player/player.gd")
const E = preload("res://scripts/enemies/mossguard_enemy.gd")
const L = preload("res://scripts/levels/graybox_level.gd")
const PP = preload("res://scripts/resources/prop_placement.gd")
const HealSpring = preload("res://scripts/levels/heal_spring.gd")
const PlayerTuning = preload("res://data/player_tuning.tres")
const MAXF: int = 5400
const HEAL_X: float = 300.0
const CP_X: float = 1056.0

var dt: float = 0.0
var fails: int = 0
var seen: int = 0
var level: L = null
var p: P = null
var spring: HealSpring = null
var e1: E = null
var e2: E = null
var respawn_frame: int = 0
var unused_mod: Color = Color(1, 1, 1, 1)
var used_mod: Color = Color(0, 0, 0, 0)
var _e1_at_respawn: float = 0.0
var _e1_pre_hp: int = -1
var _e1_boxes_pre: int = 0
var _e2_boxes_pre: int = 0
var _e1_box_active_s: float = 0.0
var _death_frame: int = 0


func _ready() -> void:
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	await _build()
	await _c_gate()
	await _c_checkpoint_light()
	await _c_enemy_prep()
	await _c_death()
	await _c_death_fade()
	await _c_death_terminal()
	await _c_pos()
	await _c_full_hp()
	await _c_hurtbox_on()
	await _c_invuln_1s()
	await _c_enemy_reset()
	await _c_heal_full()
	await _c_heal_dim()
	await _c_heal_once()
	await _c_heal_persist()
	print("[probe] summary fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _build() -> void:
	var layout: Resource = load("res://data/levels/l1_layout.tres")
	var placement: PP = PP.new()
	placement.prop = load("res://data/props/heal_fountain.tres")
	placement.x = HEAL_X
	placement.y = 148.0
	placement.id = 0
	layout.props.append(placement)
	level = load("res://scenes/levels/l1_graybox.tscn").instantiate() as L
	level.layout = layout
	add_child(level)
	p = level._player as P
	await _step(3)
	var stats: Resource = load("res://data/enemies/mossguard_stats.tres")
	e1 = E.new()
	e1.stats = stats
	e1.position = Vector2(1200.0, 148.0)
	level.add_child(e1)
	e2 = E.new()
	e2.stats = stats
	e2.position = Vector2(900.0, 148.0)
	level.add_child(e2)
	await _step(2)
	spring = _find_spring()
	p.velocity = Vector2.ZERO


func _find_spring() -> HealSpring:
	## L1 布局现在自带 1184 的回血泉；探针追加的泉在 x=300，按位置取，避免取错实体。
	for child: Node in level.get_children():
		if child is Area2D and child.has_method("is_used") 			and absf((child as Area2D).position.x - HEAL_X) <= 0.5:
			return child as HealSpring
	return null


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


## 等到死亡后 seconds 秒；用于死亡淡出三点采样。
func _wait_since_death(seconds: float) -> void:
	var target: int = int(ceil(seconds / dt))
	var elapsed: int = seen - _death_frame
	if target > elapsed:
		await _step(target - elapsed)


## 等到 respawn_count 严格大于 before；返回等待帧数，超时 -1。
func _wait_respawn(before: int, maxf: int) -> int:
	for i: int in range(maxf):
		if i > 0:
			await _step(1)
		if level.respawn_count() > before:
			_e1_at_respawn = e1.global_position.x
			return i
	return -1


## RS_gate：初始无重生、玩家活着、泉存在且未使用。
func _c_gate() -> void:
	var ok: bool = level.respawn_count() == 0 and not p._dead 			and spring != null and not spring.is_used()
	_check("RS_gate", ok, "count=%d dead=%s spring=%s used=%s" % [
		level.respawn_count(), str(p._dead), str(spring != null),
		str(spring.is_used()) if spring != null else "n/a"])


## RS_checkpoint_light：踩检查点 → 计数/重生点/亮灯动画（帧数帧率取自 .tres）。
func _c_checkpoint_light() -> void:
	p.global_position = Vector2(1090.0, 148.0)
	await _step(3)
	var pillar: AnimatedSprite2D = level.get_node_or_null("CheckpointPillar1") as AnimatedSprite2D
	var prop: Resource = load("res://data/props/checkpoint_pillar.tres")
	var light_ok: bool = pillar != null and pillar.animation == StringName("light") 			and pillar.sprite_frames.get_frame_count("light") == int(prop.frames) 			and absf(pillar.sprite_frames.get_animation_speed("light") - float(prop.fps)) < 0.01
	var duration_ok: bool = absf(float(prop.frames) / maxf(float(prop.fps), 0.001) - 0.30) <= 0.001
	var width_ok: bool = absf(prop.trigger_size.x - 48.0) <= 0.01
	var ok: bool = level._checkpoint_count == 1 			and level._checkpoint_position.distance_to(Vector2(CP_X, 148.0)) <= 1.0 and light_ok 			and duration_ok and width_ok
	_check("RS_checkpoint_light", ok, "count=%d pos=(%.1f,%.1f) light=%s dur0.3=%s w48=%s" % [
		level._checkpoint_count, level._checkpoint_position.x,
		level._checkpoint_position.y, str(light_ok), str(duration_ok), str(width_ok)])


## 死前把两只敌人都打到 0 血：e1（重生点右侧）应复位，e2（左侧）不应复位。
## e1 手工盒 5.0 s（必须活过 1.2 s 重生延迟），e2 0.5 s 自然到期作负分支；
## 记录 active_s 防止把 e1 改回 0.5 s 造成「盒已自然到期」的假绿。
func _c_enemy_prep() -> void:
	e1.activate_ai()
	e1.take_hit(999, "horizontal")
	e2.take_hit(999, "horizontal")
	_e1_pre_hp = e1._health.current_hp()
	e1._spawn_hitbox("sweep_test", 4, 18, "horizontal", Vector2i(26, 16), Vector2i(13, -10), 5.0)
	e2._spawn_hitbox("sweep_test", 4, 18, "horizontal", Vector2i(26, 16), Vector2i(13, -10), 0.5)
	_e1_boxes_pre = e1._live_hitboxes.size()
	_e2_boxes_pre = e2._live_hitboxes.size()
	if _e1_boxes_pre > 0:
		_e1_box_active_s = float(e1._live_hitboxes[0]["active_s"])
	await _step(10)


## RS_death_detect + RS_combo_clear 的一半：起手攻击后致死，延迟内不复活。
func _c_death() -> void:
	Input.action_press("attack")
	await _step(3)
	var attack_started: bool = p._combat_state.begins_with("attack")
	p.take_hit(999, "horizontal")
	Input.action_release("attack")
	var death_y: float = p.global_position.y
	var ok: bool = attack_started and p._dead and p._health.current_hp() == 0 			and level.respawn_count() == 0
	_check("RS_death_detect", ok, "attack=%s dead=%s hp=%d count=%d death_y=%.1f" % [
		str(attack_started), str(p._dead), p._health.current_hp(),
		level.respawn_count(), death_y])
	## RS_combo_clear：复活前记下死亡点，复活后再查战斗中间态（在 _c_pos 里一起断言）。
	_death_y = death_y
	_death_frame = seen


var _death_y: float = 0.0


## RS_death_fade：倒地 0.50 s 后开始线性淡出；0.85 s 半透明、1.15 s 接近全透明，全程未重生。
func _c_death_fade() -> void:
	var fade_start: float = maxf(PlayerTuning.respawn_delay - PlayerTuning.death_fade_duration, 0.0)
	await _wait_since_death(fade_start)
	var a_start: float = p._body_sprite.modulate.a
	await _wait_since_death(fade_start + PlayerTuning.death_fade_duration * 0.5)
	var a_mid: float = p._body_sprite.modulate.a
	await _wait_since_death(PlayerTuning.respawn_delay - 0.05)
	var a_end: float = p._body_sprite.modulate.a
	var ok: bool = p._dead and level.respawn_count() == 0 			and a_start >= 0.99 and a_mid >= 0.40 and a_mid <= 0.60 and a_end <= 0.10
	_check("RS_death_fade", ok, "start=%.3f mid=%.3f end=%.3f dead=%s count=%d" % [
		a_start, a_mid, a_end, str(p._dead), level.respawn_count()])


## RS_death_terminal：1.15 s（重生点前 0.05 s）仍死亡、0 血、未被传送。
func _c_death_terminal() -> void:
	await _wait_since_death(PlayerTuning.respawn_delay - 0.05)
	var elapsed_ok: bool = (seen - _death_frame) >= int(ceil((PlayerTuning.respawn_delay - 0.05) / dt))
	var ok: bool = p._dead and p._health.current_hp() == 0 			and absf(p.global_position.y - _death_y) <= 1.0 and level.respawn_count() == 0 			and elapsed_ok
	_check("RS_death_terminal", ok, "dead=%s hp=%d dy=%.2f count=%d elapsed=%d" % [
		str(p._dead), p._health.current_hp(),
		p.global_position.y - _death_y, level.respawn_count(), seen - _death_frame])


## RS_pos + RS_combo_clear：延迟到点后回检查点、站地、战斗中间态清零。
func _c_pos() -> void:
	var waited: int = await _wait_respawn(0, 120)
	respawn_frame = seen
	await _step(2)
	var pos: Vector2 = p.global_position
	var combo_clear: bool = p._combat_state == "none" and p._attack_index == -1 			and not p._combo_buffered and p._current_state == "idle" 			and not p._hitbox.monitorable and p.velocity.length() <= 0.01
	var alpha_reset: bool = absf(p._body_sprite.modulate.a - 1.0) <= 0.001
	var ok: bool = waited >= 0 and level.respawn_count() == 1 			and pos.distance_to(Vector2(CP_X, 148.0)) <= 1.0 and p.is_on_floor() and alpha_reset
	_check("RS_pos", ok, "waited=%d count=%d pos=(%.1f,%.1f) floor=%s alpha=%.3f" % [
		waited, level.respawn_count(), pos.x, pos.y, str(p.is_on_floor()), p._body_sprite.modulate.a])
	_check("RS_combo_clear", combo_clear, "combat=%s index=%d buffered=%s state=%s hitbox=%s v=%.2f" % [
		p._combat_state, p._attack_index, str(p._combo_buffered), p._current_state,
		str(p._hitbox.monitorable), p.velocity.length()])


## RS_full_hp：复活满血（revive_full 的 _hp=_max_hp，不走 heal）。
func _c_full_hp() -> void:
	var ok: bool = p._health.current_hp() == p._health.max_hp()
	_check("RS_full_hp", ok, "hp=%d max=%d" % [p._health.current_hp(), p._health.max_hp()])


## RS_hurtbox_on：复活显式开受击框，deferred 落盘后 monitoring=true。
func _c_hurtbox_on() -> void:
	var ok: bool = not p._hurtbox.is_disabled() and p._hurtbox.monitoring
	_check("RS_hurtbox_on", ok, "disabled=%s monitoring=%s" % [
		str(p._hurtbox.is_disabled()), str(p._hurtbox.monitoring)])


## RS_invuln_1s：重生无敌 1.00 s；0.90 s 打不掉血，1.05 s 打会掉 8。
func _c_invuln_1s() -> void:
	var elapsed: int = seen - respawn_frame
	if elapsed < 54:
		await _step(54 - elapsed)
	var hit_early: bool = p.take_hit(8, "horizontal")
	var hp_early: int = p._health.current_hp()
	await _step(9)
	var hit_late: bool = p.take_hit(8, "horizontal")
	var hp_late: int = p._health.current_hp()
	var ok: bool = not hit_early and hp_early == p._health.max_hp() and hit_late and hp_late == hp_early - 8
	_check("RS_invuln_1s", ok, "early=%s hp=%d late=%s hp=%d" % [
		str(hit_early), hp_early, str(hit_late), hp_late])


## RS_enemy_reset：右侧 e1 从 0 血回满/patrol/受击框开；左侧 e2 保持 0 血/DEAD/不复活。
func _c_enemy_reset() -> void:
	var e1_ok: bool = e1._health.current_hp() == e1._health.max_hp() 			and absf(_e1_at_respawn - 1200.0) <= 1.0 			and e1._state == E.STATE_PATROL and not e1._hurtbox.is_disabled() 			and _e1_pre_hp == 0
	var e2_ok: bool = e2._health.current_hp() == 0 			and absf(e2.global_position.x - 900.0) <= 1.0 			and e2._state == E.STATE_DEAD and e2._hurtbox.is_disabled()
	var boxes_ok: bool = _e1_boxes_pre == 1 and _e2_boxes_pre == 1 			and _e1_box_active_s >= 4.99 			and e1._live_hitboxes.is_empty() and e2._live_hitboxes.is_empty()
	_check("RS_enemy_reset", e1_ok and e2_ok and boxes_ok,
		"e1 pre_hp=%d hp=%d x@respawn=%.1f state=%s | e2 hp=%d x=%.1f state=%s | boxes pre=%d/%d active=%.2f now=%d/%d" % [
			_e1_pre_hp, e1._health.current_hp(), _e1_at_respawn, e1._state,
			e2._health.current_hp(), e2.global_position.x, e2._state,
			_e1_boxes_pre, _e2_boxes_pre, _e1_box_active_s,
			e1._live_hitboxes.size(), e2._live_hitboxes.size()])


## RS_heal_full：满血进入不消耗（event=full）；受伤后进入回满并置 used、关 monitoring。
func _c_heal_full() -> void:
	p._health.revive_full(0.0)
	p.global_position = Vector2(HEAL_X, 148.0)
	p.velocity = Vector2.ZERO
	await _step(3)
	var full_not_used: bool = p._health.current_hp() == p._health.max_hp() and not spring.is_used()
	unused_mod = spring._visual.self_modulate
	p.take_hit(8, "horizontal")
	await _step(2)
	var hurt_hp: int = p._health.current_hp()
	p.global_position = Vector2(HEAL_X - 80.0, 148.0)
	await _step(3)
	p.global_position = Vector2(HEAL_X, 148.0)
	p.velocity = Vector2.ZERO
	await _step(3)
	var ok: bool = full_not_used and hurt_hp == p._health.max_hp() - 8 			and p._health.current_hp() == p._health.max_hp() and spring.is_used() 			and not spring.monitoring
	_check("RS_heal_full", ok, "full_not_used=%s hp=%d→%d used=%s monitoring=%s" % [
		str(full_not_used), hurt_hp, p._health.current_hp(),
		str(spring.is_used()), str(spring.monitoring)])


## RS_heal_dim：用掉后贴图压暗——used_modulate 与原色亮度比 <0.6（公式 §5.6）。
func _c_heal_dim() -> void:
	used_mod = spring._visual.self_modulate
	var prop: Resource = load("res://data/props/heal_fountain.tres")
	var channel_ok: bool = absf(used_mod.r - prop.used_modulate.r) <= 0.02 			and absf(used_mod.g - prop.used_modulate.g) <= 0.02 			and absf(used_mod.b - prop.used_modulate.b) <= 0.02
	var ratio: float = used_mod.get_luminance() / maxf(unused_mod.get_luminance(), 0.0001)
	var ok: bool = channel_ok and ratio < 0.6 and used_mod != unused_mod
	_check("RS_heal_dim", ok, "unused=%s used=%s ratio=%.4f" % [
		str(unused_mod), str(used_mod), ratio])


## RS_heal_once：已用泉不再回血（再受伤后往返仍 92、is_used 保持 true）。
func _c_heal_once() -> void:
	## 等 RS_heal_full 里那记 8 点的 0.90 s 受击无敌出窗，否则本段命中会被吞。
	await _step(56)
	p.take_hit(8, "horizontal")
	await _step(2)
	var hp_before: int = p._health.current_hp()
	p.global_position = Vector2(HEAL_X - 80.0, 148.0)
	await _step(3)
	p.global_position = Vector2(HEAL_X, 148.0)
	p.velocity = Vector2.ZERO
	await _step(3)
	var ok: bool = hp_before == p._health.max_hp() - 8 			and p._health.current_hp() == hp_before and spring.is_used()
	_check("RS_heal_once", ok, "hp=%d→%d used=%s" % [
		hp_before, p._health.current_hp(), str(spring.is_used())])


## RS_heal_persist：已拾取的泉不因死亡重生回滚。
func _c_heal_persist() -> void:
	await _step(56)
	p.take_hit(999, "horizontal")
	var waited: int = await _wait_respawn(1, 150)
	await _step(2)
	var ok: bool = waited >= 0 and spring.is_used() and level.respawn_count() == 2 			and p.global_position.distance_to(Vector2(CP_X, 148.0)) <= 1.0
	_check("RS_heal_persist", ok, "waited=%d used=%s count=%d pos=(%.1f,%.1f)" % [
		waited, str(spring.is_used()), level.respawn_count(),
		p.global_position.x, p.global_position.y])
