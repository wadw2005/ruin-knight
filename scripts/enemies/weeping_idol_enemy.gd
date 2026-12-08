extends CharacterBody2D
## 泣石像敌人（RK-032，M4 批 2）：dormant/charge/fire/recover/shatter/break 六态。
## 行为与数值只来自 data/enemies/weeping_idol_stats.tres；脚本零硬编码（宪法 §5）。
## 蓄力入态锁定玩家脚底与朝向（GDD §4.2）；石弹按开发文档 §4.4 抛物线飞 0.9 s / 水平 ≤135 px。
## AI 默认关（ai_enabled=false）：探针/GUT 走「new()+stats+直接调用」确定性契约，
## 自启会自主开火污染既有探针；关卡/探针显式 activate_ai()。AI 关时不检测、不位移。
## 死亡单入口（M3-17）：HealthComponent.died → _on_died；break 只禁用受击框与清弹，不销毁节点。

const WeepingIdolStatsRes = preload("res://scripts/resources/weeping_idol_stats.gd")
const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const HurtboxRes = preload("res://scripts/components/hurtbox.gd")
const StoneBulletRes = preload("res://scripts/enemies/stone_bullet.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const WeepingIdolBodyFrames: SpriteFrames = preload("res://data/sprite_frames/weeping_idol_body_frames.tres")
const TelegraphMarkTexture: Texture2D = preload("res://assets/sprites/fx/fx_telegraph_mark_16x16.png")

const STATE_DORMANT: String = "dormant"
const STATE_CHARGE: String = "charge"
const STATE_FIRE: String = "fire"
const STATE_RECOVER: String = "recover"
const STATE_SHATTER: String = "shatter"
const STATE_BREAK: String = "break"

## AI 开关（M4 批 2）：默认关；关卡/探针调 activate_ai() 打开。
var ai_enabled: bool = false

## 战斗/弹道/察觉数值资源：data/enemies/weeping_idol_stats.tres
@export var stats: WeepingIdolStatsRes

var _health: HealthComponentRes
## 受击框（break 时 set_disabled(true)，M3-18 复用；敌人无重生路径，故无反向恢复）
var _hurtbox: Area2D
var _state: String = STATE_DORMANT
## 当前状态已持续时长（s）：charge/fire/recover/shatter 共用，入态清零。
var _state_elapsed: float = 0.0
var _hurt_stun_remaining: float = 0.0
var _cooldown_remaining: float = 0.0
var _facing: int = 1
## 蓄力入态锁定的瞄准点（玩家脚底世界坐标）、炮口、落点与弹道参数。
var _aim_point: Vector2 = Vector2.ZERO
var _muzzle_point: Vector2 = Vector2.ZERO
var _landing_point: Vector2 = Vector2.ZERO
var _launch_vx: float = 0.0
var _launch_vy: float = 0.0
var _gravity: float = 0.0
## 在飞石弹（本只计数：stone_max 按单只，多只叠加留 RK-039）。
var _live_bullets: Array[Node] = []
## 出生点（RK-034 死亡重生复位）：_ready 时记录，reset_full() 回到此处。
var _spawn_position: Vector2 = Vector2.ZERO
## 视觉层（8A-FIX）：运行时精灵/落点虚影，零场景改动；break 保留尸体姿态。
var _visual_root: Node2D
var _body_sprite: AnimatedSprite2D
var _telegraph_mark: Sprite2D


func _ready() -> void:
	if stats == null:
		push_error("[weeping_idol] stats_missing")
		return
	## 数据契约：18 个 @required 字段缺任一都不许静默退化（0 尺寸受击框/0 时长/0 弹速）。
	var missing: PackedStringArray = stats.missing_fields()
	if missing.size() > 0:
		push_error("[weeping_idol] stats_missing fields=%s" % str(missing))
		return
	collision_layer = 8  # enemy 层（layer 4）
	collision_mask = 1  # 只与 world 层碰撞
	_health = HealthComponentRes.new()
	_health.name = "Health"
	_health.stats = stats
	add_child(_health)
	## M3-17：死亡只经这一个入口
	_health.died.connect(_on_died)
	var hurtbox: Area2D = HurtboxRes.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 8  # enemy 层（layer 4）
	hurtbox.collision_mask = 4  # 只检测玩家攻击框（player_attack，layer 3）
	hurtbox.target_path = NodePath("..")
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(stats.hurtbox_size)
	shape.shape = rect
	shape.position = Vector2(stats.hurtbox_offset)
	hurtbox.add_child(shape)
	add_child(hurtbox)
	_hurtbox = hurtbox
	_build_body()
	_build_visual()
	## RK-034：登记 enemies 组供关卡死亡重生复位；出生点即 _ready 时的摆放位置。
	_spawn_position = global_position
	add_to_group("enemy")


## 身体碰撞盒：脚底中心锚点，尺寸派生自 .tres，不硬编码。
func _build_body() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.name = "Body"
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(stats.body_size)
	shape.shape = rect
	shape.position = Vector2(0.0, -float(stats.body_size.y) * 0.5)
	add_child(shape)


## 视觉层（8A-FIX）：Body 精灵 + 落点虚影。精灵 offset 由首帧 idle 纹理高派生（脚底锚点）。
func _build_visual() -> void:
	_visual_root = Node2D.new()
	_visual_root.name = "Visual"
	add_child(_visual_root)
	_body_sprite = AnimatedSprite2D.new()
	_body_sprite.name = "Body"
	_body_sprite.sprite_frames = WeepingIdolBodyFrames
	_body_sprite.centered = true
	_body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var idle_tex: Texture2D = WeepingIdolBodyFrames.get_frame_texture("idle", 0)
	_body_sprite.offset = Vector2(0.0, -float(idle_tex.get_height()) * 0.5)
	_visual_root.add_child(_body_sprite)
	_telegraph_mark = Sprite2D.new()
	_telegraph_mark.name = "TelegraphMark"
	_telegraph_mark.texture = TelegraphMarkTexture
	_telegraph_mark.centered = true
	_telegraph_mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_telegraph_mark.z_index = 1
	_telegraph_mark.visible = false
	_visual_root.add_child(_telegraph_mark)


## 状态计时与弹体生命周期：计时与 ai_enabled 无关（shatter 在 AI 关时也能走完），
## 只有「察觉→蓄力」这一步要求 ai_enabled。
func _physics_process(delta: float) -> void:
	if stats == null:
		return
	_hurt_stun_remaining = maxf(_hurt_stun_remaining - delta, 0.0)
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
	_prune_bullets()
	match _state:
		STATE_CHARGE:
			_state_elapsed += delta
			if _state_elapsed >= stats.charge_s:
				_enter_state(STATE_FIRE)
		STATE_FIRE:
			_state_elapsed += delta
			if _state_elapsed >= stats.fire_s:
				_enter_state(STATE_RECOVER)
		STATE_RECOVER:
			_state_elapsed += delta
			if _state_elapsed >= stats.recover_s:
				_cooldown_remaining = stats.cooldown_s
				_enter_state(STATE_DORMANT)
		STATE_SHATTER:
			_state_elapsed += delta
			if _state_elapsed >= stats.shatter_s:
				_enter_state(STATE_DORMANT)
		STATE_DORMANT:
			_tick_dormant()
	_update_visual(delta)


## 受击唯一入口：kind 白名单 → 无敌/0 血早退 → 扣血 → 日志 → 状态反应。
## 蓄力中任意实际扣血 → shatter（不出弹）；shatter 中再打只记 hurt_stun、不重置计时。
func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> bool:
	if not CombatConsts.KINDS.has(kind):
		push_error("[weeping_idol] invalid_kind kind=%s" % kind)
		return false
	if _health == null or _health.is_invulnerable():
		return false
	if _health.current_hp() <= 0:
		return false
	var applied: int = _health.apply_damage(damage)
	if applied <= 0:
		return false
	print("[weeping_idol] combat event=hurt damage=%d hp=%d kind=%s" % [applied, _health.current_hp(), kind])
	## 致命伤在 apply_damage 内同步触发 died → _on_died（state=break），不再做受击反应。
	if _state == STATE_BREAK:
		return true
	_hurt_stun_remaining = maxf(_hurt_stun_remaining, stats.hurt_stun)
	if _state == STATE_CHARGE:
		_enter_shatter()
	return true


## 死亡（M3-17 单入口）：清在飞弹、禁受击框（M3-18 复用）、进 break；节点保留（不 queue_free）。
func _on_died() -> void:
	_clear_bullets()
	if _hurtbox != null:
		_hurtbox.set_disabled(true)
	_enter_state(STATE_BREAK)
	print("[weeping_idol] ai event=dead")


## 打开 AI：默认关，见文件头。break 后不可复活。
## 幂等（M4-ACT）：已激活则直接返回——重复调用不得重置状态、清冷却或丢蓄力锁定；
## break 早退保持在前，第一次激活语义（清冷却 + 进 dormant）不变。
func activate_ai() -> void:
	if _state == STATE_BREAK:
		return
	if ai_enabled:
		return
	ai_enabled = true
	_cooldown_remaining = 0.0
	_enter_state(STATE_DORMANT)


## 落点（蓄力入态锁定，供落点虚影/探针查询）。
func get_landing_point() -> Vector2:
	return _landing_point


## 本只在飞石弹数（清理已回收节点后计数）。
func bullets_in_flight() -> int:
	_prune_bullets()
	return _live_bullets.size()


func _tick_dormant() -> void:
	if not ai_enabled or _hurt_stun_remaining > 0.0 or _cooldown_remaining > 0.0:
		return
	var target: Node2D = _target()
	if target == null or not _in_detect_range(target):
		return
	_lock_aim(target)
	_enter_state(STATE_CHARGE)


func _in_detect_range(target: Node2D) -> bool:
	var delta: Vector2 = target.global_position - global_position
	return absf(delta.x) <= float(stats.detect_range.x) and absf(delta.y) <= float(stats.detect_range.y)


## 关卡唤醒半径：取自身探测盒尺寸，避免 level 端按敌人类型分支。
func activation_extent() -> Vector2:
	if stats == null:
		return Vector2.ZERO
	return Vector2(float(stats.detect_range.x), float(stats.detect_range.y))


## 蓄力入态锁定：瞄准点 = 玩家脚底；朝向按水平差；弹道参数按开发文档 §4.4 一次算死。
func _lock_aim(target: Node2D) -> void:
	_aim_point = target.global_position
	_muzzle_point = global_position + Vector2(0.0, -float(stats.body_size.y))
	var dx: float = _aim_point.x - _muzzle_point.x
	if absf(dx) > 0.5:
		_facing = 1 if dx > 0.0 else -1
	var flight_s: float = stats.stone_flight_s
	_launch_vx = clampf(dx / flight_s, -stats.stone_speed, stats.stone_speed)
	var vy_up: float = 4.0 * stats.stone_arc_height / flight_s
	_launch_vy = -vy_up
	var dy: float = _aim_point.y - _muzzle_point.y
	_gravity = 2.0 * (dy + vy_up * flight_s) / (flight_s * flight_s)
	_landing_point = Vector2(_muzzle_point.x + _launch_vx * flight_s, _aim_point.y)


## 出膛：同一帧调用可验证 stone_max 上限；被上限阻断时打印 fire_blocked 且不进新弹。
func _fire_once() -> bool:
	_prune_bullets()
	if _live_bullets.size() >= stats.stone_max:
		print("[weeping_idol] ai event=fire_blocked cap=%d" % stats.stone_max)
		return false
	var bullet: StoneBulletRes = StoneBulletRes.new()
	bullet.name = "StoneBullet"
	add_child(bullet)
	bullet.global_position = _muzzle_point
	bullet.setup(
		stats.stone_damage,
		stats.stone_kind,
		stats.stone_size,
		stats.stone_flight_s,
		Vector2(_launch_vx, _launch_vy),
		_gravity,
		self,
	)
	_live_bullets.append(bullet)
	print("[weeping_idol] ai event=fire")
	return true


func _enter_shatter() -> void:
	_enter_state(STATE_SHATTER)
	print("[weeping_idol] combat event=shatter")


func _enter_state(next: String) -> void:
	if next == _state:
		return
	var previous: String = _state
	_state = next
	_state_elapsed = 0.0
	## 纯字符串日志，不带数字 key（数字 key 会成为新 golden 指标）
	print("[weeping_idol] ai event=state from=%s to=%s" % [previous, next])
	if next == STATE_FIRE:
		_fire_once()
	_update_visual(0.0)


## 动画播放时长由 SpriteFrames 派生，不复制 gameplay 时长常量。
func _anim_duration(frames: SpriteFrames, anim: String) -> float:
	if frames == null or not frames.has_animation(anim):
		return 0.0
	return float(frames.get_frame_count(anim)) / maxf(frames.get_animation_speed(anim), 0.001)


func _ensure_anim(sprite: AnimatedSprite2D, anim: String) -> void:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if sprite.animation != anim:
		sprite.play(anim)


func _hold_last_frame(sprite: AnimatedSprite2D, anim: String) -> void:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	var count: int = sprite.sprite_frames.get_frame_count(anim)
	if count <= 0:
		return
	_ensure_anim(sprite, anim)
	sprite.frame = count - 1
	sprite.pause()


## 每帧同步 state→动画与落点虚影；只读写精灵属性，不改状态/计时/位置。
func _update_visual(_delta: float) -> void:
	if _body_sprite == null:
		return
	_body_sprite.flip_h = _facing < 0
	var body_anim: String = "idle"
	match _state:
		STATE_DORMANT, STATE_RECOVER:
			body_anim = "idle"
		STATE_CHARGE:
			body_anim = "charge"
		STATE_FIRE:
			body_anim = "fire"
		STATE_SHATTER, STATE_BREAK:
			body_anim = "shatter"
	_ensure_anim(_body_sprite, body_anim)
	if _state == STATE_CHARGE:
		_telegraph_mark.visible = true
		_telegraph_mark.global_position = _landing_point
		if _state_elapsed >= _anim_duration(WeepingIdolBodyFrames, body_anim):
			_hold_last_frame(_body_sprite, body_anim)
	elif _state == STATE_SHATTER:
		_telegraph_mark.visible = false
		if _state_elapsed >= stats.shatter_s:
			_hold_last_frame(_body_sprite, body_anim)
	elif _state == STATE_BREAK:
		_telegraph_mark.visible = false
		_hold_last_frame(_body_sprite, body_anim)
	else:
		_telegraph_mark.visible = false


func _target() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _prune_bullets() -> void:
	var index: int = _live_bullets.size() - 1
	while index >= 0:
		if not is_instance_valid(_live_bullets[index]):
			_live_bullets.remove_at(index)
		index -= 1


func _clear_bullets() -> void:
	for bullet: Node in _live_bullets:
		if is_instance_valid(bullet):
			bullet.queue_free()
	_live_bullets.clear()


## 出生点（RK-034）：关卡按 spawn_position().x 过滤「重生点左侧不复活」。
func spawn_position() -> Vector2:
	return _spawn_position


## 复位（RK-034 死亡重生）：满血、清硬直/冷却/计时/在飞弹/瞄准、回出生点、回 dormant。
func reset_full() -> void:
	if _health == null:
		return
	_health.revive_full(0.0)
	_hurt_stun_remaining = 0.0
	_cooldown_remaining = 0.0
	_state_elapsed = 0.0
	_clear_bullets()
	velocity = Vector2.ZERO
	global_position = _spawn_position
	_aim_point = Vector2.ZERO
	_muzzle_point = Vector2.ZERO
	_landing_point = Vector2.ZERO
	_launch_vx = 0.0
	_launch_vy = 0.0
	_gravity = 0.0
	_facing = 1
	if _hurtbox != null:
		_hurtbox.set_disabled(false)
	_enter_state(STATE_DORMANT)
	print("[weeping_idol] ai event=reset")
