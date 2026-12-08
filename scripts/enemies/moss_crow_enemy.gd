extends CharacterBody2D
## 苔鸦敌人（RK-033，M4 批 3）：hover/telegraph/dive/climb/stagger/dead 六态（GDD §4.3:288-296）。
## 行为与数值只来自 data/enemies/moss_crow_stats.tres；脚本零硬编码（宪法 §5）。
## 飞行单位：GDD §2.6:136「碰撞盒=无（飞行单位）」，因此不建 Body 碰撞盒，位移直接写 global_position；
## 撞墙/落点边界由关卡摆放约束（批 3 开发文档 §11 B3/B8）。
## 节点原点 = 受击盒中心（GDD:136 锚点=中心）；关卡把苔鸦摆在「地面投影 + hover_height」高度，
## _ground_y 在 activate_ai() 时向下 raycast（层 1）取地面顶；无命中回退 _ready 缓存（单层，见 B3）。
## AI 默认关（ai_enabled=false）：探针/GUT 走「new()+stats+直接调用」确定性契约，自启会开始盘旋俯冲
## 污染既有探针；关卡/探针显式 activate_ai()。AI 关时不盘旋、不察觉、不位移。
## 死亡单入口（M3-17）：HealthComponent.died → _on_died；dead 只禁受击框并停 AI，不销毁节点。

const MossCrowStatsRes = preload("res://scripts/resources/moss_crow_stats.gd")
const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const HurtboxRes = preload("res://scripts/components/hurtbox.gd")
const HitboxRes = preload("res://scripts/components/hitbox.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const MossCrowBodyFrames = preload("res://data/sprite_frames/moss_crow_body_frames.tres")
## 向下 raycast 的工程探测上限（px）：不是 gameplay 数值，只为覆盖 L1 落差距；无命中不覆盖旧缓存。
const GROUND_PROBE_DISTANCE: float = 512.0

const STATE_HOVER: String = "hover"
const STATE_TELEGRAPH: String = "telegraph"
const STATE_DIVE: String = "dive"
const STATE_CLIMB: String = "climb"
const STATE_STAGGER: String = "stagger"
const STATE_DEAD: String = "dead"

## AI 开关（M4 批 3）：默认关；关卡/探针调 activate_ai() 打开。
var ai_enabled: bool = false

## 悬停/俯冲 AI 数值资源：data/enemies/moss_crow_stats.tres
@export var stats: MossCrowStatsRes

var _health: HealthComponentRes
## 受击框（dead 时 set_disabled(true)，M3-18 复用；敌人无重生路径，故无反向恢复）
var _hurtbox: Area2D
var _state: String = STATE_HOVER
## 当前状态已持续时长（s）：hover 的相位也用它，入态清零。
var _state_elapsed: float = 0.0
var _hurt_stun_remaining: float = 0.0
var _cooldown_remaining: float = 0.0
var _facing: int = 1
## 地面 y（单层）：activate_ai() 时缓存，hover/climb 目标高度与落点都由它派生。
var _ground_y: float = 0.0
var _ground_ready: bool = false
## 前摇入态锁定的落点 x（供落点虚影/探针查询，全程不再跟踪玩家）。
var _landing_x: float = 0.0
## 前摇入态的起始 y（下沉插值用）。
var _telegraph_start_y: float = 0.0
## 俯冲入态算死的速度分量与起点 x（位移上限判定用）。
var _dive_vx: float = 0.0
var _dive_vy: float = 0.0
var _dive_start_x: float = 0.0
## 拉升入态的起始 y（插值回 hover 中心）。
var _climb_start_y: float = 0.0
## 俯冲判定框（入态生成、出态回收；GDD §4.3:294 12×10）
var _dive_hitbox: Area2D = null
## 出生点（RK-034 死亡重生复位）：_ready 时记录，reset_full() 回到此处。
var _spawn_position: Vector2 = Vector2.ZERO
## 视觉层（M4 批 5A 方案 A）：运行时 AnimatedSprite2D，零场景改动。
var _visual_root: Node2D
var _body_sprite: AnimatedSprite2D
## 死亡下坠是否已落地：落地后播完 death 再隐藏精灵；reset_full 复位。
var _dead_landed: bool = false


func _ready() -> void:
	if stats == null:
		push_error("[moss_crow] stats_missing")
		return
	## 数据契约：20 个 @required 字段缺任一都不许静默退化（0 尺寸受击框/0 时长/0 速度）。
	var missing: PackedStringArray = stats.missing_fields()
	if missing.size() > 0:
		push_error("[moss_crow] stats_missing fields=%s" % str(missing))
		return
	collision_layer = 8  # enemy 层（layer 4）
	collision_mask = 1  # 只与 world 层碰撞（飞行单位无碰撞盒，掩码仅表达语义）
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
	## 单层地面：节点原点在受击盒中心，摆放高度 = 地面投影 - hover_height（开发文档 §4.2 / §11 B3）。
	_cache_ground()
	_build_visual()
	_update_visual(0.0)
	## RK-034：登记 enemies 组供关卡死亡重生复位；出生点即 _ready 时的摆放位置。
	_spawn_position = global_position
	add_to_group("enemy")


func _physics_process(delta: float) -> void:
	if stats == null:
		return
	_hurt_stun_remaining = maxf(_hurt_stun_remaining - delta, 0.0)
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
	match _state:
		STATE_HOVER:
			_tick_hover(delta)
		STATE_TELEGRAPH:
			_tick_telegraph(delta)
		STATE_DIVE:
			_tick_dive(delta)
		STATE_CLIMB:
			_tick_climb(delta)
		STATE_STAGGER:
			_tick_stagger(delta)
		STATE_DEAD:
			_tick_dead(delta)
	_update_visual(delta)


## 悬停：AI 关时原地静止（探针 MC_gate 依赖）；开时按 hover_s 周期做 ±amplitude 正弦盘旋，
## 任何时刻察觉到目标即进前摇（GDD §4.3:292 退出条件；冷却期间不察觉）。
func _tick_hover(delta: float) -> void:
	_state_elapsed += delta
	velocity = Vector2.ZERO
	if not ai_enabled:
		return
	if not _ground_ready:
		_cache_ground()
	var anchor_y: float = _ground_y - float(stats.hover_height)
	var phase: float = TAU * _state_elapsed / stats.hover_s
	global_position.y = anchor_y + float(stats.hover_amplitude) * sin(phase)
	if _cooldown_remaining > 0.0:
		return
	var target: Node2D = _target()
	if target != null and _in_detect_range(target):
		_lock_aim(target)
		_enter_state(STATE_TELEGRAPH)


## 前摇：0.40 s 下沉 telegraph_sink px、无判定盒；落点已在入态锁死。
func _tick_telegraph(delta: float) -> void:
	_state_elapsed += delta
	velocity = Vector2.ZERO
	var progress: float = clampf(_state_elapsed / stats.telegraph_s, 0.0, 1.0)
	global_position.y = _telegraph_start_y + float(stats.telegraph_sink) * progress
	if _state_elapsed >= stats.telegraph_s:
		_enter_state(STATE_DIVE)


## 俯冲：沿 45° 直线、速度由 .tres 派生；撞地/超距/超时三者先到即结束（GDD §4.3:294）。
func _tick_dive(delta: float) -> void:
	_state_elapsed += delta
	velocity = Vector2(_dive_vx, _dive_vy)
	global_position += velocity * delta
	var travelled: float = absf(global_position.x - _dive_start_x)
	if global_position.y >= _ground_y:
		global_position.y = _ground_y
	elif travelled >= float(stats.dive_max_distance) or _state_elapsed >= stats.dive_s:
		pass
	else:
		return
	_enter_state(STATE_CLIMB)


## 拉升：0.50 s 线性回到 hover 中心高度；此段受击框保持开启（GDD §4.3:295/RK-033 验收）。
func _tick_climb(delta: float) -> void:
	_state_elapsed += delta
	var anchor_y: float = _ground_y - float(stats.hover_height)
	var progress: float = clampf(_state_elapsed / stats.climb_s, 0.0, 1.0)
	global_position.y = lerpf(_climb_start_y, anchor_y, progress)
	velocity = Vector2(0.0, (anchor_y - _climb_start_y) / stats.climb_s)
	if _state_elapsed >= stats.climb_s:
		global_position.y = anchor_y
		_cooldown_remaining = stats.cooldown_s
		_enter_state(STATE_HOVER)


## 硬直：0.15 s 原地（入态已下沉 stagger_sink）；结束后强制 climb（GDD §4.3:296）。
func _tick_stagger(delta: float) -> void:
	_state_elapsed += delta
	velocity = Vector2.ZERO
	if _state_elapsed >= stats.hurt_stun:
		_climb_start_y = global_position.y
		_enter_state(STATE_CLIMB)


## 死亡下坠（8A-FIX）：以 hover_height / climb_s 为下坠速度落到地面投影，
## 落地后播完 death 动画（3f@10=0.30 s）再隐藏精灵；不改状态机/受击框。
func _tick_dead(delta: float) -> void:
	_state_elapsed += delta
	if _dead_landed:
		velocity = Vector2.ZERO
		if _body_sprite != null and _body_sprite.visible \
				and _state_elapsed >= _anim_duration(MossCrowBodyFrames, "death"):
			_body_sprite.visible = false
		return
	velocity = Vector2(0.0, float(stats.hover_height) / maxf(float(stats.climb_s), 0.001))
	var rest_y: float = _ground_y - float(stats.hurtbox_size.y) * 0.5
	if global_position.y < rest_y:
		global_position.y = minf(global_position.y + velocity.y * delta, rest_y)
	else:
		global_position.y = rest_y
		_dead_landed = true
		velocity = Vector2.ZERO


## 受击唯一入口：kind 白名单 → 无敌/0 血早退 → 扣血 → 日志 → 任意状态进 stagger（无霸体区间）。
func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> bool:
	if not CombatConsts.KINDS.has(kind):
		push_error("[moss_crow] invalid_kind kind=%s" % kind)
		return false
	if _health == null or _health.is_invulnerable():
		return false
	if _health.current_hp() <= 0:
		return false
	var applied: int = _health.apply_damage(damage)
	if applied <= 0:
		return false
	print("[moss_crow] combat event=hurt damage=%d hp=%d kind=%s" % [applied, _health.current_hp(), kind])
	## 致命伤在 apply_damage 内同步触发 died → _on_died（state=dead），不再做受击反应。
	if _state == STATE_DEAD:
		return true
	if _state != STATE_STAGGER:
		_hurt_stun_remaining = maxf(_hurt_stun_remaining, stats.hurt_stun)
		global_position.y += float(stats.stagger_sink)
		_enter_state(STATE_STAGGER)
	return true


## 死亡（M3-17 单入口）：回收判定盒、禁受击框（M3-18 复用）、进 dead；节点保留（不 queue_free）。
func _on_died() -> void:
	_clear_dive_hitbox()
	if _hurtbox != null:
		_hurtbox.set_disabled(true)
	## 死亡先以可见姿态开始下坠，落地后由 _tick_dead 隐藏；避免复活时残留隐藏。
	_dead_landed = false
	velocity = Vector2.ZERO
	if _body_sprite != null:
		_body_sprite.visible = true
	_enter_state(STATE_DEAD)
	print("[moss_crow] ai event=dead")


## 打开 AI：默认关，见文件头。dead 不可复活；重复激活幂等（不重置状态/冷却）。
func activate_ai() -> void:
	if _state == STATE_DEAD:
		return
	if ai_enabled:
		return
	ai_enabled = true
	_probe_ground()
	## 悬停相位从激活时刻起算（AI 关期间 _state_elapsed 仍在走，不重置会让首拍相位随机）。
	_state_elapsed = 0.0
	_enter_state(STATE_HOVER)
	_update_visual(0.0)


## 落点（前摇入态锁定，供落点虚影/探针查询；水平地面上的落点世界坐标）。
func get_dive_landing_point() -> Vector2:
	return Vector2(_landing_x, _ground_y)


func _cache_ground() -> void:
	_ground_y = global_position.y + float(stats.hover_height)
	_ground_ready = true


## 激活/复位时向下探测层 1（world）地面：命中点 y 作地面顶；无命中保留 _ready 缓存值。
## 只在激活/复位时调用，不进入每帧 _physics_process，避免每帧 raycast。
func _probe_ground() -> void:
	var from: Vector2 = global_position
	var to: Vector2 = from + Vector2(0.0, GROUND_PROBE_DISTANCE)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, 1)
	query.collide_with_areas = false
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var hit_position: Vector2 = hit["position"]
	_ground_y = hit_position.y
	_ground_ready = true


## 视觉接入（方案 A）：运行时建 Visual 容器 + Body 精灵，零场景改动。
## 苔鸦 center 锚点（GDD:136）：centered=true、offset=ZERO；帧高 32，不按脚底偏移。
func _build_visual() -> void:
	_visual_root = Node2D.new()
	_visual_root.name = "Visual"
	add_child(_visual_root)
	_body_sprite = AnimatedSprite2D.new()
	_body_sprite.name = "Body"
	_body_sprite.sprite_frames = MossCrowBodyFrames
	_body_sprite.centered = true
	_body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body_sprite.offset = Vector2.ZERO
	_visual_root.add_child(_body_sprite)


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


## 每帧同步 state→动画；只读写精灵属性，不改 _state/_state_elapsed/position/velocity。
## 无 stagger 条带：STAGGER 复用 telegraph 第 0 帧（收翅）暂停，不新增动画。
func _update_visual(_delta: float) -> void:
	if _body_sprite == null:
		return
	_body_sprite.flip_h = _facing < 0
	_body_sprite.modulate = Color.WHITE
	var body_anim: String = "hover"
	match _state:
		STATE_HOVER:
			body_anim = "hover"
		STATE_TELEGRAPH:
			body_anim = "telegraph"
		STATE_DIVE:
			body_anim = "dive"
		STATE_CLIMB:
			body_anim = "climb"
		STATE_STAGGER:
			body_anim = "telegraph"
		STATE_DEAD:
			body_anim = "death"
		_:
			body_anim = "hover"
	_ensure_anim(_body_sprite, body_anim)
	if _state == STATE_STAGGER:
		_hold_frame(_body_sprite, body_anim, 0)
	elif _state == STATE_TELEGRAPH and _state_elapsed >= _anim_duration(MossCrowBodyFrames, body_anim):
		_hold_last_frame(_body_sprite, body_anim)
	elif _state == STATE_DIVE and _state_elapsed >= _anim_duration(MossCrowBodyFrames, body_anim):
		_hold_last_frame(_body_sprite, body_anim)
	elif _state == STATE_CLIMB and _state_elapsed >= _anim_duration(MossCrowBodyFrames, body_anim):
		_hold_last_frame(_body_sprite, body_anim)


## 前摇入态锁定：朝向按水平差；45° 斜率求与地面的交点，按 dive_max_distance 截断。
func _lock_aim(target: Node2D) -> void:
	var dx: float = target.global_position.x - global_position.x
	if absf(dx) > 0.5:
		_facing = 1 if dx > 0.0 else -1
	var drop: float = absf(global_position.y - _ground_y)
	var travel: float = minf(drop, float(stats.dive_max_distance))
	_landing_x = global_position.x + float(_facing) * travel


func _in_detect_range(target: Node2D) -> bool:
	var delta: Vector2 = target.global_position - global_position
	return absf(delta.x) <= float(stats.detect_range.x) and absf(delta.y) <= float(stats.detect_range.y)


## 关卡唤醒半径：取自身探测盒尺寸，避免 level 端按敌人类型分支。
func activation_extent() -> Vector2:
	if stats == null:
		return Vector2.ZERO
	return Vector2(float(stats.detect_range.x), float(stats.detect_range.y))


func _enter_state(next: String) -> void:
	if next == _state:
		return
	var previous: String = _state
	_state = next
	_state_elapsed = 0.0
	## 纯字符串日志，不带数字 key（数字 key 会成为新 golden 指标）
	print("[moss_crow] ai event=state from=%s to=%s" % [previous, next])
	match next:
		STATE_TELEGRAPH:
			_telegraph_start_y = global_position.y
		STATE_DIVE:
			_begin_dive()
		STATE_STAGGER:
			## 硬直期间不允许残留俯冲判定盒（否则 0.15 s 内仍可命中玩家）；单一口径回收。
			_clear_dive_hitbox()
		STATE_CLIMB:
			_clear_dive_hitbox()
			_climb_start_y = global_position.y
		STATE_DEAD:
			velocity = Vector2.ZERO
	_update_visual(0.0)


## 俯冲入态：按 dive_angle_deg 分解速度（y 轴向下为正），生成 1 个判定盒。
func _begin_dive() -> void:
	var angle_rad: float = deg_to_rad(float(stats.dive_angle_deg))
	_dive_vx = float(_facing) * stats.dive_speed * cos(angle_rad)
	_dive_vy = stats.dive_speed * sin(angle_rad)
	_dive_start_x = global_position.x
	print("[moss_crow] ai event=dive")
	_spawn_dive_hitbox()


## 俯冲判定框（GDD §4.3:294 12×10 / vertical / 伤害 10 / 无击退）：
## 作为子节点跟随本体（俯冲全程贴合），layer 16 = enemy_attack（layer 5）。
func _spawn_dive_hitbox() -> void:
	_clear_dive_hitbox()
	var hitbox: HitboxRes = HitboxRes.new()
	hitbox.name = "DiveHitbox"
	hitbox.collision_layer = 16
	hitbox.collision_mask = 0  # 被动攻击框：由玩家 Hurtbox 检测
	hitbox.damage = stats.dive_damage
	hitbox.kind = stats.dive_kind
	hitbox.knockback = 0.0
	hitbox.attacker_path = NodePath("..")
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(stats.dive_hitbox_size)
	shape.shape = rect
	hitbox.add_child(shape)
	add_child(hitbox)
	_dive_hitbox = hitbox


func _clear_dive_hitbox() -> void:
	if _dive_hitbox != null and is_instance_valid(_dive_hitbox):
		_dive_hitbox.queue_free()
	_dive_hitbox = null


func _target() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


## 出生点（RK-034）：关卡按 spawn_position().x 过滤「重生点左侧不复活」。
func spawn_position() -> Vector2:
	return _spawn_position


## 复位（RK-034 死亡重生）：满血、清硬直/冷却/计时/判定盒、回出生点、重缓存地面、回 hover。
func reset_full() -> void:
	if _health == null:
		return
	_health.revive_full(0.0)
	_hurt_stun_remaining = 0.0
	_cooldown_remaining = 0.0
	_state_elapsed = 0.0
	_clear_dive_hitbox()
	velocity = Vector2.ZERO
	_dead_landed = false
	if _body_sprite != null:
		_body_sprite.visible = true
	global_position = _spawn_position
	_facing = 1
	_landing_x = 0.0
	_telegraph_start_y = 0.0
	_dive_vx = 0.0
	_dive_vy = 0.0
	_dive_start_x = 0.0
	_climb_start_y = 0.0
	if _hurtbox != null:
		_hurtbox.set_disabled(false)
	_probe_ground()
	_enter_state(STATE_HOVER)
	_update_visual(0.0)
	print("[moss_crow] ai event=reset")
