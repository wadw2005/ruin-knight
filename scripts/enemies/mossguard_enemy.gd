extends CharacterBody2D
## 苔甲卫敌人（M3 批 5 受击接口 + 批 6 三招判定框/弹反硬直；M4 批 1 RK-031 AI 状态机 + 实体化）。
## 三招由 AI 在 active 窗沿调度（探针仍可显式调用）；数值全部来自 data/enemies/mossguard_stats.tres，
## 脚本不硬编码任何伤害/尺寸/时长（R1）。以脚本实体交付（不在 scenes/ 建 .tscn）：
## tools/check_coverage.py 对 scenes/**/*.tscn 目录枚举断言每个场景 ∈ golden∪runtime∪白名单，
## 新建未覆盖场景会 FAIL；实体化走脚本 .new()，与玩家组件程序化装配同一惯例。
## AI 默认关（ai_enabled=false）：M3 的 GUT/探针走「new()+stats+直调 sweep()/take_hit()」确定性契约，
## 自启会自主追打玩家污染 C01–C16；关卡/探针显式 activate_ai()。AI 关时不施重力、不 move_and_slide。
## 死亡单入口（M3-17）：只经 HealthComponent.died → _on_died；玩家侧保持 take_hit 内部 _enter_dead。

const MossguardStatsRes = preload("res://scripts/resources/mossguard_stats.gd")
const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const HurtboxRes = preload("res://scripts/components/hurtbox.gd")
const HitboxRes = preload("res://scripts/components/hitbox.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const MossguardBodyFrames = preload("res://data/sprite_frames/mossguard_body_frames.tres")
const MossguardWeaponFrames = preload("res://data/sprite_frames/mossguard_weapon_frames.tres")

## 前摇 hold 期 body 临界闪：只提亮，不改色相（style-bible §6.9）；武器层运行时零染色。
const WINDUP_FLASH_COLOR := Color(1.6, 1.6, 1.6, 1.0)

const STATE_PATROL: String = "patrol"
const STATE_ALERT: String = "alert"
const STATE_CHASE: String = "chase"
const STATE_WINDUP: String = "windup"
const STATE_ACTIVE: String = "active"
const STATE_RECOVER: String = "recover"
const STATE_STAGGER: String = "stagger"
const STATE_DEAD: String = "dead"

## AI 开关（M4 批 1）：默认关；关卡/探针调 activate_ai() 打开（见文件头）。
var ai_enabled: bool = false

## 战斗与 AI 数值资源：data/enemies/mossguard_stats.tres（max_hp 40 / hurtbox 16×22 / 三招数值 / AI 参数）
@export var stats: MossguardStatsRes

var _health: HealthComponentRes
## 受击框（死亡时 set_disabled(true)，M3-18 复用；敌人无重生路径，故无反向恢复）
var _hurtbox: Area2D
## 硬直剩余时长（s）：受击写 stats.hurt_stun、弹反由玩家 _resolve_parry 调 stagger() 写入（取较大值）；M3 起 _can_attack() 在硬直期间挡住三招，M4 AI 复用同门。
var _stagger_remaining: float = 0.0
## 在飞判定框：{node: Hitbox, elapsed: float, active_s: float}，active 结束即回收（D6-2）。
var _live_hitboxes: Array[Dictionary] = []
var _state: String = STATE_PATROL
var _facing: int = 1
var _attack_elapsed: float = 0.0
var _windup_hits: int = 0
var _cooldown_remaining: float = 0.0
var _alert_remaining: float = 0.0
var _patrol_dir: int = 1
var _patrol_origin_x: float = 0.0
## 自身受击击退（M3-27）：方向 + 剩余时长（= stats.hurt_stun），在 stagger 期间写回 velocity。
var _knockback_dir: int = 1
var _knockback_remaining: float = 0.0
## 出生点（RK-034 死亡重生复位）：_ready 时记录，reset_full() 回到此处。
var _spawn_position: Vector2 = Vector2.ZERO
## 视觉层（M4 批 5A 方案 A）：运行时节点，不建 .tscn、不改预览场景；Visual 容器避让 CollisionShape2D 的 Body。
var _visual_root: Node2D
var _body_sprite: AnimatedSprite2D
var _weapon_sprite: AnimatedSprite2D
## windup 末帧 hold 是否生效（探针判别用；视觉状态，不参与行为）。
var _windup_hold_active: bool = false


func _ready() -> void:
	if stats == null:
		push_error("[mossguard] stats_missing")
		return
	## 数据契约（M3 批 5 R3）：33 个 @required 字段缺任一都不许静默退化——
	## hurtbox_size 缺失会得到 0 尺寸受击框（打不中），三招数值/判定盒/AI 参数缺失会得到 0 行为。
	var missing: PackedStringArray = stats.missing_fields()
	if missing.size() > 0:
		push_error("[mossguard] stats_missing fields=%s" % str(missing))
		return
	collision_layer = 8  # enemy 层（layer 4）
	collision_mask = 1  # 只与 world 层碰撞：地面巡逻/受击位移
	_health = HealthComponentRes.new()
	_health.stats = stats
	add_child(_health)
	## M3-17：敌人死亡只经这一个入口；玩家侧不加 died 监听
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
	_update_visual(0.0)
	_patrol_origin_x = global_position.x
	## RK-034：登记 enemies 组供关卡死亡重生复位；出生点即 _ready 时的摆放位置。
	_spawn_position = global_position
	add_to_group("enemy")


## 身体碰撞盒（GDD:134 14×20）：脚底中心锚点，尺寸派生自 .tres，不硬编码。
func _build_body() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.name = "Body"
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(stats.body_size)
	shape.shape = rect
	shape.position = Vector2(0.0, -float(stats.body_size.y) * 0.5)
	add_child(shape)


## 视觉接入（方案 A）：运行时建 Visual 容器 + Body/Weapon 精灵，零场景改动。
## 容器必须存在：上面 _build_body() 的 CollisionShape2D 已命名 Body，直接挂同名精灵会冲突。
func _build_visual() -> void:
	_visual_root = Node2D.new()
	_visual_root.name = "Visual"
	add_child(_visual_root)
	_body_sprite = AnimatedSprite2D.new()
	_body_sprite.name = "Body"
	_body_sprite.sprite_frames = MossguardBodyFrames
	_body_sprite.centered = true
	_body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body_sprite.offset = _sprite_offset(MossguardBodyFrames, "idle")
	_visual_root.add_child(_body_sprite)
	_weapon_sprite = AnimatedSprite2D.new()
	_weapon_sprite.name = "Weapon"
	_weapon_sprite.sprite_frames = MossguardWeaponFrames
	_weapon_sprite.centered = true
	_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_sprite.offset = _sprite_offset(MossguardWeaponFrames, "idle")
	_weapon_sprite.z_index = -1
	_visual_root.add_child(_weapon_sprite)


## feet 锚点：offset.y = -帧高/2（style-bible §1.20），由 SpriteFrames 首帧派生，不写字面量。
func _sprite_offset(frames: SpriteFrames, anim: String) -> Vector2:
	var texture: Texture2D = frames.get_frame_texture(anim, 0)
	if texture == null:
		return Vector2.ZERO
	return Vector2(0.0, -texture.get_size().y * 0.5)


## 动画播放时长全部由 SpriteFrames 派生；脚本不复制 gameplay 时长常量。
func _anim_duration(frames: SpriteFrames, anim: String) -> float:
	if frames == null or not frames.has_animation(anim):
		return 0.0
	return float(frames.get_frame_count(anim)) / maxf(frames.get_animation_speed(anim), 0.001)


func _ensure_anim(sprite: AnimatedSprite2D, anim: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim:
		sprite.play(anim)


func _hold_frame(sprite: AnimatedSprite2D, anim: String, frame_index: int) -> void:
	if sprite == null:
		return
	_ensure_anim(sprite, anim)
	var count: int = sprite.sprite_frames.get_frame_count(anim)
	sprite.frame = clampi(frame_index, 0, count - 1)
	sprite.pause()


func _hold_last_frame(sprite: AnimatedSprite2D, anim: String) -> void:
	if sprite == null:
		return
	_hold_frame(sprite, anim, sprite.sprite_frames.get_frame_count(anim) - 1)


## §6.9 临界闪：只作用于 body，亮度在 WHITE/1.6× 间逐物理帧切换；不碰武器层。
func _apply_windup_flash(active: bool) -> void:
	if _body_sprite == null:
		return
	if not active:
		_body_sprite.modulate = Color.WHITE
		return
	_body_sprite.modulate = WINDUP_FLASH_COLOR if Engine.get_physics_frames() % 2 == 0 else Color.WHITE


## 每帧同步 state→动画；只读写精灵属性，不改 velocity/_state/_state_elapsed/hitbox/health。
## 武器橙由烘焙帧提供（windup/sweep 条带已含 #f77622），运行时零染色，避免整层染色。
func _update_visual(_delta: float) -> void:
	if _body_sprite == null or _weapon_sprite == null:
		return
	_body_sprite.flip_h = _facing < 0
	_weapon_sprite.flip_h = _facing < 0
	_weapon_sprite.visible = _state != STATE_DEAD
	_weapon_sprite.modulate = Color.WHITE
	_windup_hold_active = false
	var body_anim: String = "idle"
	match _state:
		STATE_PATROL:
			body_anim = "walk" if ai_enabled else "idle"
		STATE_ALERT:
			body_anim = "idle"
		STATE_CHASE:
			body_anim = "walk"
		STATE_WINDUP:
			body_anim = "windup"
			_ensure_anim(_body_sprite, body_anim)
			_ensure_anim(_weapon_sprite, body_anim)
			if _attack_elapsed >= _anim_duration(MossguardBodyFrames, body_anim):
				_windup_hold_active = true
				_hold_last_frame(_body_sprite, body_anim)
				_hold_last_frame(_weapon_sprite, body_anim)
				_apply_windup_flash(true)
			else:
				_apply_windup_flash(false)
			return
		STATE_ACTIVE:
			body_anim = "sweep"
		STATE_RECOVER:
			## 收招卸力：body 用 idle 站姿（frame0 hold），weapon 仍 stagger（0 橙）；与 STAGGER 区分。
			body_anim = "idle"
		STATE_STAGGER:
			body_anim = "stagger"
		STATE_DEAD:
			body_anim = "death"
		_:
			body_anim = "idle"
	_apply_windup_flash(false)
	_ensure_anim(_body_sprite, body_anim)
	if _state == STATE_DEAD:
		return
	var weapon_anim: String = body_anim
	if _state == STATE_RECOVER:
		weapon_anim = "stagger"
	_ensure_anim(_weapon_sprite, weapon_anim)
	if _state == STATE_RECOVER:
		_hold_frame(_body_sprite, body_anim, 0)
		_hold_frame(_weapon_sprite, weapon_anim, 0)


## 每帧推进弹反硬直计时与判定框生命周期（M3 批 6）。D6-2：招式 spawn 即 active，
## 因此 hitbox 的 windup/recover 传 0，attack_phase 只用来判 active 窗口结束。
func _physics_process(delta: float) -> void:
	if _stagger_remaining > 0.0:
		_stagger_remaining = maxf(_stagger_remaining - delta, 0.0)
	var index: int = _live_hitboxes.size() - 1
	while index >= 0:
		var entry: Dictionary = _live_hitboxes[index]
		entry["elapsed"] = float(entry["elapsed"]) + delta
		if attack_phase(float(entry["elapsed"]), 0.0, float(entry["active_s"]), 0.0) != 1:
			var node: Node = entry["node"]
			_live_hitboxes.remove_at(index)
			if is_instance_valid(node):
				node.queue_free()
		index -= 1
	_ai_tick(delta)
	_update_visual(delta)


## 受击唯一入口（由玩家 Hitbox → Hurtbox 转交）：kind 白名单 → 无敌早退 → 扣血 → 日志 → 反应。
## 返回 true 表示实际扣血（供 Hitbox 吃 once_per_swing）。
func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> bool:
	if not CombatConsts.KINDS.has(kind):
		push_error("[mossguard] invalid_kind kind=%s" % kind)
		return false
	if _health == null or _health.is_invulnerable():
		return false
	## 0 血尸体早退（M3 批 5 R4）：不给「打不动的东西」打受击日志，也让 Hitbox 不去重记账。
	if _health.current_hp() <= 0:
		return false
	var actual: int = _health.apply_damage(damage)
	if actual <= 0:
		return false
	## 日志打 actual 而非请求值（M3 批 5 R4）：溢出伤害时请求 8、实际扣 5，旧日志会写成 8。
	print("[mossguard] combat event=hurt damage=%d hp=%d kind=%s" % [actual, _health.current_hp(), kind])
	## 死亡副作用由 died → _on_died 单入口完成（M3-17），此处只处理存活时的受击反应。
	if _health.current_hp() > 0:
		_apply_hit_reaction(source)
	return true


## 受击反应（M4 批 1）：前摇内累计达 stats.stagger_hits 才打断（GDD:227「3 段以上」），1–2 段只吃
## hurt_stun；active/recover 霸体（GDD:242）只记 hurt_stun、不切状态；其它状态进 stagger(hurt_stun)。
## M3-27：击退只取 stats.knockback（自身属性），玩家传入值不参与（刻意不对称）。
func _apply_hit_reaction(source: Node) -> void:
	if _state == STATE_WINDUP:
		_windup_hits += 1
		if _windup_hits >= stats.stagger_hits:
			stagger(stats.stagger_duration)
			return
		_stagger_remaining = maxf(_stagger_remaining, stats.hurt_stun)
		_apply_self_knockback(source)
		return
	if _state == STATE_ACTIVE or _state == STATE_RECOVER:
		_stagger_remaining = maxf(_stagger_remaining, stats.hurt_stun)
		_apply_self_knockback(source)
		return
	_apply_self_knockback(source)
	stagger(stats.hurt_stun)


## M3-27：自身受击击退（GDD:241 受击硬直 0.12 s、击退 40 px/s → 4.8 px）；方向背离 source。
func _apply_self_knockback(source: Node) -> void:
	_knockback_dir = 1
	if source is Node2D:
		var dx: float = global_position.x - (source as Node2D).global_position.x
		if absf(dx) > 0.001:
			_knockback_dir = 1 if dx > 0.0 else -1
	_knockback_remaining = stats.hurt_stun


## 死亡（M3-17 单入口）：停 AI、禁受击框（M3-18 复用）、清判定盒与计时；尸体本批不销毁。
func _on_died() -> void:
	_stagger_remaining = 0.0
	_knockback_remaining = 0.0
	_attack_elapsed = 0.0
	_windup_hits = 0
	_clear_hitboxes()
	if _hurtbox != null:
		_hurtbox.set_disabled(true)
	_enter_state(STATE_DEAD)
	print("[mossguard] ai event=dead")


## 出招门（M3 批 6 修，A1 契约）：0 血不回招（R1）、受击硬直期间不回招（hurt_stun）。
func _can_attack() -> bool:
	return (
		_health != null
		and stats != null
		and _health.current_hp() > 0
		and _stagger_remaining <= 0.0
	)


## ── 三招（M3 批 6，D6-2：spawn 即 active，前摇/后摇留 M4 AI）──────────────
## 每招只做：读 .tres → 生成一个被动 Hitbox（立刻 active）→ active_s 到点自动回收。
## 判定盒尺寸/偏移/伤害全部来自 data/enemies/mossguard_stats.tres（R1 脚本零硬编码）。

## 横扫（horizontal，可格挡可弹反）：collision_layer 16 = enemy_attack（layer 5）。
func sweep() -> HitboxRes:
	if not _can_attack():
		return null
	return _spawn_hitbox(
		"AttackHitboxSweep",
		16,
		stats.sweep_damage,
		stats.sweep_kind,
		stats.sweep_hitbox_size,
		stats.sweep_hitbox_offset,
		stats.sweep_active_s,
	)


## 锈足震波（vertical，不可格挡不可弹反）：collision_layer 16 = enemy_attack（layer 5）。
func shockwave() -> HitboxRes:
	if not _can_attack():
		return null
	return _spawn_hitbox(
		"AttackHitboxShockwave",
		16,
		stats.shockwave_damage,
		stats.shockwave_kind,
		stats.shockwave_hitbox_size,
		stats.shockwave_hitbox_offset,
		stats.shockwave_active_s,
	)


## 石弹（projectile，不可格挡不可弹反）：collision_layer 32 = projectile（layer 6）。
## M3 不模拟飞行，判定盒即弹体；M4 泣石像接入时改为挂到 Projectile 场景上。
func stone() -> HitboxRes:
	if not _can_attack():
		return null
	return _spawn_hitbox(
		"AttackHitboxStone",
		32,
		stats.stone_damage,
		stats.stone_kind,
		stats.stone_hitbox_size,
		stats.stone_hitbox_offset,
		stats.stone_active_s,
	)


## 弹反硬直（C12/C14，RK-028 消费者）：玩家 _resolve_parry 调本方法，时长由 .tres 传入。
## M4 批 1 起也用于前摇被打断与普通受击：取较大值不缩短更长硬直，并取消当前招式与在飞判定盒。
func stagger(duration: float) -> void:
	_stagger_remaining = maxf(_stagger_remaining, duration)
	_attack_elapsed = 0.0
	_windup_hits = 0
	_clear_hitboxes()
	_enter_state(STATE_STAGGER)
	print("[mossguard] combat event=stagger duration=%.2f" % duration)


## 招式阶段纯函数（M3 批 6，与 player.is_active_window 同层）：0=前摇 1=active 2=后摇 3=结束；
## 边界下沿含、上沿不含。M4 批 2 起实现在 scripts/shared/combat_consts.gd，这里保留一行转发，
## 既有调用点与 GUT 边界断言不变。
static func attack_phase(elapsed: float, windup_s: float, active_s: float, recover_s: float) -> int:
	return CombatConsts.attack_phase(elapsed, windup_s, active_s, recover_s)


## 生成一个被动攻击框（monitoring=false / monitorable=true），立刻 active 并登记回收。
## M3-27：knockback=0（stats.knockback 是自身受击击退，不挪用为招式击退玩家）；
## M4 批 1：判定盒按朝向镜像 offset.x（GDD:238 出锤方向偏移 13 px）。
func _spawn_hitbox(
	hitbox_name: String,
	layer: int,
	damage: int,
	kind: String,
	size: Vector2i,
	offset: Vector2i,
	active_s: float,
) -> HitboxRes:
	var hitbox: HitboxRes = HitboxRes.new()
	hitbox.name = hitbox_name
	hitbox.collision_layer = layer
	hitbox.collision_mask = 0  # 被动攻击框：由玩家 Hurtbox 检测，本框不扫任何层
	hitbox.damage = damage
	hitbox.kind = kind
	hitbox.knockback = 0.0
	hitbox.attacker_path = NodePath("..")
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(size)
	shape.shape = rect
	shape.position = Vector2(float(offset.x * _facing), float(offset.y))
	hitbox.add_child(shape)
	add_child(hitbox)
	_live_hitboxes.append({"node": hitbox, "elapsed": 0.0, "active_s": active_s})
	return hitbox


## ── AI（M4 批 1，RK-031）────────────────────────────────────────────────────

## 打开 AI：落点即巡逻原点；默认关，见文件头。
func activate_ai() -> void:
	_patrol_origin_x = global_position.x
	_patrol_dir = 1
	_cooldown_remaining = 0.0
	_alert_remaining = 0.0
	_attack_elapsed = 0.0
	_windup_hits = 0
	ai_enabled = true
	_enter_state(STATE_PATROL)
	_update_visual(0.0)


## 弹反/外部硬直后写入满额攻击冷却：与 STAGGER 冻结配合，硬直结束不得立刻起手。
## 时长只来自 .tres（stats.attack_cooldown），玩家侧不写 1.40。
func apply_attack_cooldown() -> void:
	if stats == null:
		return
	_cooldown_remaining = maxf(_cooldown_remaining, stats.attack_cooldown)


func _ai_tick(delta: float) -> void:
	_alert_remaining = maxf(_alert_remaining - delta, 0.0)
	_knockback_remaining = maxf(_knockback_remaining - delta, 0.0)
	if _state == STATE_DEAD:
		velocity = Vector2.ZERO
		return
	if _state == STATE_STAGGER:
		velocity = Vector2(float(_knockback_dir) * stats.knockback, 0.0) if _knockback_remaining > 0.0 else Vector2.ZERO
		if ai_enabled:
			move_and_slide()
		if _stagger_remaining <= 0.0 and ai_enabled:
			_enter_state(STATE_CHASE if _target() != null else STATE_PATROL)
		return
	if not ai_enabled:
		velocity = Vector2.ZERO
		return
	## 冷却只在非 STAGGER/DEAD 分支递减：弹反写入的满额 1.40 s 在 1.10 s 硬直内不缩水。
	_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
	var target: Node2D = _target()
	## 出招朝向锁定（8A-FIX）：只有 patrol/alert/chase 追向；windup 起手后不再转身。
	if _state == STATE_PATROL or _state == STATE_ALERT or _state == STATE_CHASE:
		_update_facing(target)
	match _state:
		STATE_PATROL:
			_tick_patrol(target)
		STATE_ALERT:
			velocity.x = 0.0
			if _alert_remaining <= 0.0:
				_enter_state(STATE_CHASE)
		STATE_CHASE:
			_tick_chase(target)
		STATE_WINDUP, STATE_ACTIVE, STATE_RECOVER:
			_tick_attack(delta)
	move_and_slide()


func _tick_patrol(target: Node2D) -> void:
	velocity.x = float(_patrol_dir) * stats.patrol_speed
	var offset: float = global_position.x - _patrol_origin_x
	if offset * float(_patrol_dir) >= stats.patrol_range:
		_patrol_dir = -_patrol_dir
		return
	if target != null and _can_detect(target):
		_alert_remaining = stats.alert_duration
		velocity.x = 0.0
		_enter_state(STATE_ALERT)


func _tick_chase(target: Node2D) -> void:
	if target == null or _lost(target):
		_enter_state(STATE_PATROL)
		return
	if _in_attack_range(target):
		## 已贴脸：冷却/硬直期间原地待机，不往玩家身体里走（站桩可读，GDD:209「慢重可读」）
		velocity.x = 0.0
		if _cooldown_remaining <= 0.0 and _stagger_remaining <= 0.0:
			_attack_elapsed = 0.0
			_windup_hits = 0
			_enter_state(STATE_WINDUP)
		return
	velocity.x = signf(target.global_position.x - global_position.x) * stats.chase_speed


func _tick_attack(delta: float) -> void:
	_attack_elapsed += delta
	velocity.x = 0.0
	var phase: int = attack_phase(_attack_elapsed, stats.sweep_windup, stats.sweep_active_s, stats.sweep_recover)
	if _state == STATE_WINDUP and phase == 1:
		_windup_hits = 0
		_enter_state(STATE_ACTIVE)
		sweep()
	elif _state == STATE_ACTIVE and phase == 2:
		_enter_state(STATE_RECOVER)
	elif phase >= 3:
		_cooldown_remaining = stats.attack_cooldown
		_attack_elapsed = 0.0
		_enter_state(STATE_CHASE)


func _enter_state(next: String) -> void:
	if next == _state:
		return
	var previous: String = _state
	_state = next
	## 纯字符串日志，不带数字 key（数字 key 会成为新 golden 指标）
	print("[mossguard] ai event=state from=%s to=%s" % [previous, next])
	_update_visual(0.0)


func _target() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _can_detect(target: Node2D) -> bool:
	var dx: float = absf(target.global_position.x - global_position.x)
	var dy: float = absf(target.global_position.y - global_position.y)
	return dx <= stats.detect_range and dy <= float(stats.attack_range.y)


## 关卡唤醒半径：取自身探测盒尺寸，避免 level 端按敌人类型分支。
func activation_extent() -> Vector2:
	if stats == null:
		return Vector2.ZERO
	return Vector2(stats.detect_range, stats.detect_range)


func _lost(target: Node2D) -> bool:
	return absf(target.global_position.x - global_position.x) > stats.lose_range


func _in_attack_range(target: Node2D) -> bool:
	var dx: float = absf(target.global_position.x - global_position.x)
	var dy: float = absf(target.global_position.y - global_position.y)
	return dx <= float(stats.attack_range.x) and dy <= float(stats.attack_range.y)


func _update_facing(target: Node2D) -> void:
	if target == null:
		return
	var dx: float = target.global_position.x - global_position.x
	if absf(dx) > 0.5:
		_facing = 1 if dx > 0.0 else -1


func _clear_hitboxes() -> void:
	var entries: Array[Dictionary] = _live_hitboxes.duplicate()
	_live_hitboxes.clear()
	for entry: Dictionary in entries:
		var node: Node = entry["node"]
		if is_instance_valid(node):
			node.queue_free()


## 出生点（RK-034）：关卡按 spawn_position().x 过滤「重生点左侧不复活」。
func spawn_position() -> Vector2:
	return _spawn_position


## 复位（RK-034 死亡重生）：满血、清计时/判定盒/击退、回出生点、重开 AI 循环（patrol）。
## 只在关卡死亡重生路径调用；M3 探针不调用，保持「死亡不复活」的旧契约。
func reset_full() -> void:
	if _health == null:
		return
	_health.revive_full(0.0)
	_stagger_remaining = 0.0
	_knockback_remaining = 0.0
	_attack_elapsed = 0.0
	_windup_hits = 0
	_cooldown_remaining = 0.0
	_alert_remaining = 0.0
	_clear_hitboxes()
	velocity = Vector2.ZERO
	global_position = _spawn_position
	_patrol_origin_x = _spawn_position.x
	_patrol_dir = 1
	_facing = 1
	if _hurtbox != null:
		_hurtbox.set_disabled(false)
	_enter_state(STATE_PATROL)
	_update_visual(0.0)
	print("[mossguard] ai event=reset")
