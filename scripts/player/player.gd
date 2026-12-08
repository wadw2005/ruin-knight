extends CharacterBody2D
## M1 灰盒玩家控制器：地面移动、跳跃曲线、土狼时间、跳跃缓冲、拐角修正。
## 观测位置统一使用碰撞盒底部中点（脚底），碰撞盒 8x14 位于节点上方。

## 手感参数资源（scripts/resources/player_tuning.gd）：数值全部来自该资源，本脚本不再保存。
const PlayerTuningRes = preload("res://scripts/resources/player_tuning.gd")

## 数值全部由 data/player_tuning.tres 提供（脚本默认全 0）；缺字段由 _validate_tuning() 报错。
@export var tuning: PlayerTuningRes

## 武器资源（scripts/resources/weapon_data.gd）：三段攻击的伤害、判定、击退、时长、帧率、
## 条带引用全部来自该资源，本脚本不保存任何攻击数值。默认指向唯一武器。
const WeaponDataRes = preload("res://scripts/resources/weapon_data.gd")

## 帧率允许集（BUG-112）：唯一来源 scripts/shared/anim_consts.gd，运行时不再保存字面量副本。
const AnimConsts = preload("res://scripts/shared/anim_consts.gd")

## 受击组件（M3 批 2，P3 裁定）：HealthComponent 管血量/无敌，Hurtbox 检测攻击框。
const HealthComponentRes = preload("res://scripts/components/health_component.gd")
const HurtboxRes = preload("res://scripts/components/hurtbox.gd")
const HitboxRes = preload("res://scripts/components/hitbox.gd")
## 血条 HUD（RK-037）：运行时装配到 Player 子树，不改 scenes/player.tscn。
const PlayerHpBarRes = preload("res://scripts/ui/player_hp_bar.gd")
## kind 允许集唯一来源：scripts/shared/combat_consts.gd
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
## 弹反火花（8A-FIX）：素材与 2 帧@12fps 表现常量，不进 gameplay 数据。
const ParryFxTexture: Texture2D = preload("res://assets/sprites/fx/fx_guard_parry_sheet_2f_48x32.png")
const PARRY_FX_FRAMES: int = 2
const PARRY_FX_FPS: float = 12.0

## 死亡广播（RK-034）：died 只由 _enter_dead 末尾 emit 一次，关卡据此延迟重生。
## 服务端（玩家）不监听自身；监听方为 graybox_level（唯一监听者）。
signal died

## 玩家唯一武器：data/weapon_rusted_blade.tres
@export var weapon: WeaponDataRes = preload("res://data/weapon_rusted_blade.tres")

## 灰盒开关（RK-022）：两个 Polygon2D 只作调试对照，默认隐藏、改用 AnimatedSprite2D。
@export var show_graybox: bool = false

## 动画层（RK-022）：帧数与帧率来自 data/anim_table.tres 生成的 SpriteFrames，
## 本脚本只决定"播哪个动画"，不保存任何帧数/帧率数值。
@onready var _body_sprite: AnimatedSprite2D = $Sprite
@onready var _weapon_sprite: AnimatedSprite2D = $WeaponSprite
@onready var _drop_probe: RayCast2D = $DropProbe

## 供自动化验收读取的最近一次观测值。
var last_jump_kind: String = ""
var last_apex_frames: int = 0
var last_apex_height: float = 0.0
var last_land_vy: float = 0.0
var last_land_dx: float = 0.0
var last_coyote_elapsed: float = 0.0
var last_buffered_elapsed: float = 0.0
var last_denied_reason: String = ""
## 最近一次进入的状态名（M3 RK-024 观测，由 _enter_state 写入）
var last_state: String = "idle"
## 13 态迁移 guard 的 from：由 _sync_animation 各分支 + _enter_state 静默更新，
## 不打印、不改 last_state 语义；idle/run/jump_* 不经 _enter_state，故需独立跟踪。
var _current_state: String = "idle"
var jump_count: int = 0

var _coyote_timer: float = 0.0
var _air_elapsed: float = 0.0
var _buffer_timer: float = 0.0
var _buffer_reason: String = ""
var _buffer_denial_logged: bool = false
var _jump_used: bool = false
var _is_jumping: bool = false
var _apex_logged: bool = false
var _jump_frames: int = 0
var _jump_start_x: float = 0.0
var _jump_start_y: float = 0.0
var _was_on_floor: bool = true
var _dropping: bool = false
var _sliding: bool = false
var _slide_start_x: float = 0.0
var _accel_logged: bool = false
## 落地硬直剩余时间（s）：>0 时拒绝跳/攻/防，动画保持 jump_fall 首帧
var _land_timer: float = 0.0

## ── 战斗动画层（灰盒换皮：键位 → 动画）──
## 只决定「哪个键播哪条动画 + 期间锁什么」，不含伤害判定/受击（M3 RK-024/025 接管）。
## 状态机取值：none / attack / block_pending / block / parry / block_recover
var _combat_state: String = "none"
var _attack_index: int = -1
var _attack_elapsed: float = 0.0
var _combo_buffered: bool = false
var _block_hold: float = 0.0
var _block_walk_logged: bool = false
## 弹反窗口计时（s）：进入 block 帧清零，之后每帧累加（player-combat.md §1.3）
var _block_elapsed: float = 0.0
## parry 收招 / block_recover 硬直计时（s）
var _parry_timer: float = 0.0
var _block_recover_timer: float = 0.0
## 朝向右为 false：攻击后摇里速度归零，不能再用 velocity.x 判断朝向
var _facing_left: bool = false
## 通关即锁（BUG-081）：true 后不再读任何输入，只吃摩擦与重力（结算期间站定）。
var _control_locked: bool = false

## ── 受击组件（M3 批 2）：血量/无敌由 HealthComponent 管，受击框 Hurtbox 检测攻击框 ──
var _health: HealthComponentRes
## 攻击判定框（M3 批 5，RK-025）：玩家三段攻击共用同一 Hitbox，按段重配尺寸/伤害/击退。
var _hitbox: Area2D
var _hurtbox: Area2D
var _hitbox_shape: CollisionShape2D
var _hitbox_close_pending: bool = false
var _hurt_timer: float = 0.0
## 无敌闪烁相位计时（s）：每 0.05 s 切一次身体层可见性
var _flash_timer: float = 0.0
## 死亡终态（M3 批 4，P2=A）：只交 dead 不接重生；true 后停输入、不可迁出
var _dead: bool = false
## 死亡淡出已推进时长（s）：入 dead 清零，仅表现层；时长来自 tuning.death_fade_duration。
var _death_fade_elapsed: float = 0.0
## 运行时 FX（8A-FIX）：刀光跟随攻击帧、弹反火花 2 帧后自隐；不挂场景、不产 golden 指标。
var _attack_fx: Sprite2D
var _parry_fx: Sprite2D
var _parry_fx_elapsed: float = 0.0


## ── 13 态迁移表（M3 批 4，GDD §3.2）──────────────────────────────
## from → 允许迁入的 to（hurt/dead 按 GDD:189/191 任意态可入，由 is_transition_allowed
## 特判，不入行）。idle/run/jump_* 为「派生态」，不经 _enter_state，但 _current_state 会静默更新。
## 空中攻击（jump_rise/jump_fall → attack_1）：GDD §3.2 表未列，M3 现状允许（spec 未禁止），
## 表内显式放行避免真实路径被判非法；是否禁止留 M4 定稿。
const STATE_TRANSITIONS: Dictionary = {
	"idle": ["run", "jump_rise", "attack_1", "block"],
	"run": ["idle", "jump_rise", "attack_1", "block"],
	"jump_rise": ["jump_fall", "attack_1"],
	"jump_fall": ["land", "attack_1"],
	"land": ["idle", "run"],
	"attack_1": ["attack_2", "idle", "run"],
	"attack_2": ["attack_3", "idle", "run"],
	"attack_3": ["idle", "run"],
	"block": ["idle", "parry", "block_recover"],
	"parry": ["idle"],
	"hurt": ["idle", "jump_fall"],
	"block_recover": ["idle"],
	"dead": [],
}

## 迁移合法性（纯函数，GUT 直测）：hurt/dead 任意态可入；同态幂等；未知 from 放行（只拦已知非法）。
static func is_transition_allowed(from: String, to: String) -> bool:
	## dead 是终态（GDD:191 不可打断）：除自身幂等外一律不许迁出
	## （放在 hurt/dead 特判之前，否则 dead→hurt 会被放行）
	if from == "dead":
		return to == "dead"
	if to == "hurt" or to == "dead":
		return true
	if from == to:
		return true
	if not STATE_TRANSITIONS.has(from):
		return true
	return (STATE_TRANSITIONS[from] as Array).has(to)


func _ready() -> void:
	add_to_group("player")
	_validate_tuning()
	_validate_weapon()
	_apply_graybox_visibility()
	_play_state("idle")
	_setup_combat_components()
	_setup_hud()


## 装配受击组件（M3 批 2）：HealthComponent 管血/无敌，Hurtbox 检测攻击框。
## 程序化装配，不改 golden 的 scenes/player.tscn；两个组件 _ready 全程静默（不产日志/指标）。
func _setup_combat_components() -> void:
	## 非法配置（tuning 为空）不在缺失资源上继续解引用；_validate_tuning 已报错
	if tuning == null:
		return
	_health = HealthComponentRes.new()
	_health.stats = tuning
	add_child(_health)
	_hurtbox = HurtboxRes.new()
	var hurtbox: Area2D = _hurtbox
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 2  # player 层：与物理身体同层，敌方攻击框按层识别
	## 只与敌方攻击框/弹体相交：enemy_attack=16 + projectile=32（8 层碰撞层）
	hurtbox.collision_mask = 48
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	## 受击盒尺寸/偏移来自 data/player_tuning.tres（GDD §2.6：10×16，上浮 2 px）
	rect.size = tuning.hurtbox_size
	shape.shape = rect
	shape.position = tuning.hurtbox_offset
	hurtbox.add_child(shape)
	add_child(hurtbox)
	## 攻击判定框（M3 批 5，RK-025）：程序化装配不改 golden scenes/player.tscn。
	## kind=horizontal 是 D4 裁定的语义常量（M4 出口给 attack_step 加 kind 后改按段读，见
	## out/exec-m1m2-fix/M4-kickoff.md），不落 .tres、不违 §5（类别标签非可调数值）。
	_hitbox = HitboxRes.new()
	_hitbox.name = "AttackHitbox"
	_hitbox.collision_layer = 4  # player_attack 层（layer 3）：供敌方 Hurtbox 按层识别
	_hitbox.collision_mask = 0  # 被动攻击框（monitoring=false），不检测任何层
	_hitbox.kind = CombatConsts.KIND_HORIZONTAL
	_hitbox.attacker_path = NodePath("..")
	_hitbox_shape = CollisionShape2D.new()
	var hit_rect: RectangleShape2D = RectangleShape2D.new()
	hit_rect.size = Vector2(1.0, 1.0)
	_hitbox_shape.shape = hit_rect
	_hitbox_shape.position = Vector2.ZERO
	_hitbox_shape.disabled = true
	_hitbox.add_child(_hitbox_shape)
	_hitbox.hit_landed.connect(_on_hit_landed)
	add_child(_hitbox)
	## add_child 触发 _ready 把 monitorable 置 true；此处再关，active 窗口才开（R6）
	_hitbox.monitorable = false
	_build_fx_layers()


## 运行时 FX 层（8A-FIX）：刀光与弹反火花都程序化建在 Player 子树，不改 scenes/player.tscn。
## offset 由素材/段帧高派生，不写死 -16；不参与判定，不打印日志。
func _build_fx_layers() -> void:
	_attack_fx = Sprite2D.new()
	_attack_fx.name = "AttackFx"
	_attack_fx.centered = true
	_attack_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_attack_fx.z_index = 1
	_attack_fx.visible = false
	add_child(_attack_fx)
	_parry_fx = Sprite2D.new()
	_parry_fx.name = "ParryFx"
	_parry_fx.texture = ParryFxTexture
	_parry_fx.hframes = PARRY_FX_FRAMES
	_parry_fx.vframes = 1
	_parry_fx.centered = true
	_parry_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_parry_fx.z_index = 2
	_parry_fx.offset = Vector2(0.0, -float(ParryFxTexture.get_height()) * 0.5)
	_parry_fx.visible = false
	add_child(_parry_fx)


## 每帧推进弹反火花：0.1667 s（2/12）后隐藏；不改战斗状态与判定。
func _update_parry_fx(delta: float) -> void:
	if _parry_fx == null or not _parry_fx.visible:
		return
	_parry_fx_elapsed += delta
	var total: float = float(PARRY_FX_FRAMES) / PARRY_FX_FPS
	if _parry_fx_elapsed >= total:
		_hide_parry_fx()
		return
	_parry_fx.frame = clampi(int(_parry_fx_elapsed * PARRY_FX_FPS), 0, PARRY_FX_FRAMES - 1)
	_parry_fx.flip_h = _facing_left


func _show_parry_fx() -> void:
	if _parry_fx == null:
		return
	_parry_fx_elapsed = 0.0
	_parry_fx.frame = 0
	_parry_fx.flip_h = _facing_left
	_parry_fx.visible = true


func _hide_parry_fx() -> void:
	if _parry_fx != null:
		_parry_fx.visible = false
	_parry_fx_elapsed = 0.0


## 刀光按段条带播放：帧号 = 攻击 elapsed × 该段 body_fps（与武器层同帧序），
## 到本段结束由 _end_combat 隐藏；offset 由段帧高派生，不写死 -16。
func _show_attack_fx(step: Resource) -> void:
	if _attack_fx == null:
		return
	if step.fx_strip == null or step.fx_frames <= 0:
		_attack_fx.visible = false
		return
	_attack_fx.texture = step.fx_strip
	_attack_fx.hframes = maxi(step.fx_frames, 1)
	_attack_fx.vframes = 1
	_attack_fx.frame = 0
	_attack_fx.offset = Vector2(0.0, -float(step.frame_size.y) * 0.5)
	_attack_fx.flip_h = _facing_left
	_attack_fx.visible = true


func _update_attack_fx() -> void:
	if _attack_fx == null or not _attack_fx.visible:
		return
	if _combat_state != "attack" or _attack_index < 0 or _attack_index >= weapon.steps.size():
		_attack_fx.visible = false
		return
	var step: Resource = weapon.steps[_attack_index]
	if step.fx_strip == null or step.fx_frames <= 0:
		_attack_fx.visible = false
		return
	_attack_fx.frame = clampi(int(_attack_elapsed * step.body_fps), 0, step.fx_frames - 1)
	_attack_fx.flip_h = _facing_left


func _hide_attack_fx() -> void:
	if _attack_fx != null:
		_attack_fx.visible = false


## 血条 HUD（RK-037）：只在 Player 子树内建 CanvasLayer；graybox_dump 的 SKIP_NAMES
## 含 "Player"（tools/graybox_dump.gd:25），整棵子树不入 dump，故不新增 golden 指标。
## _health 为空（tuning 缺失）时静默跳过，不产生半初始化 HUD。
func _setup_hud() -> void:
	if _health == null:
		return
	var hud: PlayerHpBarRes = PlayerHpBarRes.new()
	hud.name = "PlayerHpBar"
	add_child(hud)
	hud.setup(_health)


## 灰盒可见性：默认关（看精灵），调试时把 show_graybox 打开做位置对照。
func _apply_graybox_visibility() -> void:
	var body: Polygon2D = get_node_or_null("Body") as Polygon2D
	var head: Polygon2D = get_node_or_null("Head") as Polygon2D
	if body != null:
		body.visible = show_graybox
	if head != null:
		head.visible = show_graybox


## 手感参数自检（BUG-014）：默认值全为 0，数值只来自 data/player_tuning.tres；
## 漏连资源或漏写字段立刻 push_error，不让 0 值静默进入物理计算。
func _validate_tuning() -> void:
	if tuning == null:
		push_error("[player] tuning_missing")
		return
	var missing: PackedStringArray = tuning.missing_fields()
	if not missing.is_empty():
		push_error("[player] tuning_fields_missing fields=%s" % ",".join(missing))


## 武器资源自检：条带宽度/高度、帧数、帧率表、刀光同帧序、判定盒合法性。
## 资源写错时立刻 push_error，不让错值静默进入战斗。
func _validate_weapon() -> void:
	if weapon == null:
		push_error("[weapon] missing")
		return
	var count: int = weapon.steps.size()
	if count != 3:
		push_error("[weapon] step_count expect=3 got=%d" % count)
	for i in count:
		var step: Resource = weapon.steps[i]
		var step_name: String = step.state_name
		print("[weapon] step i=%d state=%s damage=%d hitbox=%s knockback=%.0f total_s=%.2f" % [
			i, step_name, step.damage, step.hitbox_size,
			step.knockback, step.windup_s + step.active_s + step.recover_s,
		])
		if step.hitbox_size.x <= 0 or step.hitbox_size.y <= 0:
			push_error("[weapon] hitbox_invalid step=%s size=%s" % [step_name, step.hitbox_size])
		if step.body_strip == null:
			push_error("[weapon] body_missing step=%s" % step_name)
			continue
		if step.frame_size.x <= 0 or step.frame_size.y <= 0:
			push_error("[weapon] frame_size_invalid step=%s size=%s" % [step_name, step.frame_size])
			continue
		if step.body_strip.get_width() % step.frame_size.x != 0:
			push_error("[weapon] body_width_not_divisible step=%s strip=%d frame=%d" % [
				step_name, step.body_strip.get_width(), step.frame_size.x,
			])
		var strip_frames: int = step.body_strip.get_width() / step.frame_size.x
		if strip_frames != step.body_frames:
			push_error("[weapon] body_frames_mismatch step=%s strip=%d field=%d" % [
				step_name, strip_frames, step.body_frames,
			])
		if step.body_strip.get_height() != step.frame_size.y:
			push_error("[weapon] body_height_mismatch step=%s strip=%d field=%d" % [
				step_name, step.body_strip.get_height(), step.frame_size.y,
			])
		if not _is_fps_allowed(step.body_fps):
			push_error("[weapon] fps_not_allowed step=%s fps=%s" % [step_name, step.body_fps])
		if step.fx_strip != null and step.fx_frames != step.body_frames:
			push_error("[weapon] fx_frames_mismatch step=%s fx=%d body=%d" % [
				step_name, step.fx_frames, step.body_frames,
			])
	print("[weapon] loaded name=%s steps=%d combo_window=%.2f attack_buffer=%.2f" % [
		weapon.display_name, count, weapon.combo_window, weapon.attack_buffer,
	])


## 帧率表（style-bible §6.1）：唯一来源 scripts/shared/anim_consts.gd。
func _is_fps_allowed(fps: float) -> bool:
	return AnimConsts.FPS_ALLOWED.has(snappedf(fps, 0.001))


func _physics_process(delta: float) -> void:
	## 非法配置：tuning 为空时不再进入重力/移动，避免在缺失资源上反复报错
	if tuning == null:
		return
	## 弹反火花先推进：dead/锁定态也要走完 2 帧，不依赖 _update_combat。
	_update_parry_fx(delta)
	## 把上一帧信号栈内排队的关框在此落盘（M3-24）：此刻无物理 flush，改 monitorable/disabled 安全
	_apply_pending_hitbox_close()
	## 落地硬直计时先推进（哪怕通关锁定），否则 land 永冻
	_land_timer = maxf(_land_timer - delta, 0.0)
	## 受击硬直计时同步推进（M3 批 2）
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	## P1=A：起跳帧仍站在地上，不能算 grounded（否则 _jump_used 被清 → 一帧二段跳）
	var grounded: bool = is_on_floor() and not _is_jumping
	if grounded:
		_coyote_timer = tuning.coyote_time
		_air_elapsed = 0.0
		_jump_used = false
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
		_air_elapsed += delta

	_update_buffer(delta)
	if _dead:
		_physics_locked(delta, grounded)
		return
	if _control_locked:
		_physics_locked(delta, grounded)
		return
	_update_combat(delta)
	_handle_horizontal(delta, grounded)
	_handle_jump_input(grounded)

	## 半步重力（速度 Verlet）：帧内先累积半帧重力再位移，位移后补另半帧，抵消离散误差。
	_apply_gravity(delta * 0.5, grounded)
	## 位移起点的竖直速度：落地帧用它作接触速度，比帧首速度少算半帧重力。
	var pre_move_vy: float = velocity.y
	move_and_slide()
	_correct_ceiling()
	_apply_gravity(delta * 0.5, is_on_floor())
	_post_move(pre_move_vy)
	_sync_animation()
	_update_flash(delta)


## 通关即锁（BUG-081）：停输入、停战斗态、清跳跃缓冲，之后只由 _physics_locked() 推进。
## 关卡脚本在终点门触发后调用一次，本函数可重复调用（幂等）。
func lock_control() -> void:
	if _control_locked:
		return
	_control_locked = true
	_combat_state = "none"
	_combo_buffered = false
	_buffer_timer = 0.0
	velocity.x = 0.0
	_hide_attack_fx()
	print("[player] control event=locked")


## 锁定态物理：只保留摩擦与重力，让玩家在终点安稳落地；不读输入、不播战斗动画。
func _physics_locked(delta: float, grounded: bool) -> void:
	var decel: float = tuning.friction if grounded else tuning.air_acceleration
	velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	_apply_gravity(delta * 0.5, grounded)
	var pre_move_vy: float = velocity.y
	move_and_slide()
	_apply_gravity(delta * 0.5, is_on_floor())
	_post_move(pre_move_vy)
	_sync_animation()
	## 通关锁定期间仍推进无敌闪烁，避免无敌尾巴永久停在半透明/隐身
	_update_flash(delta)
	if _dead:
		_update_death_fade(delta)


## 动画选择（RK-022 最小接线）：空中按升降分两帧，地面按速度分 idle/run。
## 攻击/受击/死亡等状态动画由 M3 状态机（RK-024/025）接管，本脚本不越界。
func _sync_animation() -> void:
	if _body_sprite == null:
		return
	## 默认不冻结；仅 block_recover 定格 block 首帧（P5）。
	## 放顶部复位，覆盖 hurt 打断 / 传送 / 状态切出等一切离开 block_recover 的路径。
	_body_sprite.speed_scale = 1.0
	if _weapon_sprite != null:
		_weapon_sprite.speed_scale = 1.0
	## dead 判定最前（m00390 §6）：身体播 death、武器层显式隐藏（不藏=停在上个姿态）
	if _dead:
		_current_state = "dead"
		_play_state("death")
		if _weapon_sprite != null:
			_weapon_sprite.visible = false
		return
	## 受击硬直优先（M3 批 2）：hurt 打断攻击/格挡/落地表现
	if _hurt_timer > 0.0:
		_current_state = "hurt"
		_play_state("hurt")
		return
	if _combat_state == "attack" and _attack_index >= 0 and _attack_index < weapon.steps.size():
		_current_state = str(weapon.steps[_attack_index].state_name)
		_play_state(weapon.steps[_attack_index].state_name)
		return
	if _combat_state == "block":
		_current_state = "block"
		_play_state("block")
		return
	if _combat_state == "parry":
		_current_state = "parry"
		_play_state("parry")
		return
	if _combat_state == "block_recover":
		## P5：block_recover 复用 block 第 2 帧（frame=1，不新增帧）；speed_scale=0 冻结
		_current_state = "block_recover"
		_play_state("block")
		_body_sprite.speed_scale = 0.0
		_body_sprite.frame = 1
		if _weapon_sprite != null and _weapon_sprite.sprite_frames != null:
			_weapon_sprite.speed_scale = 0.0
			_weapon_sprite.frame = 1
		return
	## P5：land 复用 jump_fall 首帧（该动画仅 1 帧），不加新帧
	if _land_timer > 0.0:
		_current_state = "land"
		_play_state("jump_fall")
		return
	_current_state = _movement_state()
	_play_state(_current_state)


## 派生态（idle/run/jump_*）：按地面/跳跃/速度即时推导，不经迁移表。
## _sync_animation 与 _end_combat 共用，保证收招/落地沿的观测态都是真实派生态。
func _movement_state() -> String:
	if not is_on_floor() or _is_jumping:
		return "jump_rise" if velocity.y < 0.0 else "jump_fall"
	if absf(velocity.x) > 5.0:
		return "run"
	return "idle"


## 受击无敌闪烁（M3 批 2）：无敌期间每 0.05 s 切身体层可见性，结束即恢复。
## 只切 _body_sprite.visible，不动动画/武器层，也不打任何日志（不产指标）。
func _update_flash(delta: float) -> void:
	if _body_sprite == null:
		return
	if _dead:
		if not _body_sprite.visible:
			_body_sprite.visible = true
		return
	if _health != null and _health.is_invulnerable():
		_flash_timer += delta
		if _flash_timer >= 0.05:
			_flash_timer = 0.0
			_body_sprite.visible = not _body_sprite.visible
	elif not _body_sprite.visible:
		_body_sprite.visible = true


## 死亡淡出（RK-034-VIS）：0.50 s 倒地（death 4f@8）后线性 alpha 1→0，1.20 s 重生时复位。
## 时长/起点只来自 tuning，不在脚本写死；只改 body.modulate，不碰判定/状态/重生时点。
func _update_death_fade(delta: float) -> void:
	if _body_sprite == null or tuning == null:
		return
	_death_fade_elapsed += delta
	var fade_start: float = maxf(tuning.respawn_delay - tuning.death_fade_duration, 0.0)
	var progress: float = clampf((_death_fade_elapsed - fade_start) / maxf(tuning.death_fade_duration, 0.001), 0.0, 1.0)
	_body_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0 - progress)


## 播放指定状态；身体与武器层同帧序（style-bible §6.7），朝向用 flip_h（§1.22）。
func _play_state(state: String) -> void:
	if _body_sprite == null or _body_sprite.sprite_frames == null:
		return
	if _body_sprite.sprite_frames.has_animation(state) and _body_sprite.animation != StringName(state):
		_body_sprite.play(state)
	if _weapon_sprite != null and _weapon_sprite.sprite_frames != null:
		if _weapon_sprite.sprite_frames.has_animation(state):
			if _weapon_sprite.animation != StringName(state):
				_weapon_sprite.play(state)
	## BUG-025：朝向是身体动画的属性，与武器层是否有资源无关；
	## 武器层缺 sprite_frames 时也照样翻转，否则人物「背对移动方向」。
	_body_sprite.flip_h = _facing_left
	if _weapon_sprite != null:
		_weapon_sprite.flip_h = _facing_left


## 统一状态观测（M3 RK-024）：只打印 enter 并记录 last_state，不改任何状态行为。
## 覆盖 land / hurt / dead / attack_1..3 / block / block_recover / parry；idle/run/jump_* 由既有
## jump_start / apex / land 等日志观测，不在此重复打点。
func _enter_state(state_name: String) -> void:
	if not is_transition_allowed(_current_state, state_name):
		push_error("[player] state event=illegal_transition from=%s to=%s" % [_current_state, state_name])
	_current_state = state_name
	last_state = state_name
	print("[player] state event=enter state=%s" % state_name)


func _update_buffer(delta: float) -> void:
	if _buffer_timer <= 0.0:
		return
	_buffer_timer = maxf(_buffer_timer - delta, 0.0)
	if _buffer_timer == 0.0 and not _buffer_denial_logged:
		last_denied_reason = _buffer_reason
		print("[player] jump_denied reason=%s" % _buffer_reason)
		_buffer_denial_logged = true


func _handle_horizontal(delta: float, grounded: bool) -> void:
	## 受击硬直：锁水平输入（地面吃摩擦、空中保持惯性），同攻击锁模式（M3 批 2）
	if _hurt_timer > 0.0:
		if grounded:
			velocity.x = move_toward(velocity.x, 0.0, tuning.friction * delta)
		_sliding = velocity.x != 0.0
		return
	var dir: float = Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		_facing_left = dir < 0.0
	if _combat_state == "attack" or _combat_state == "parry":
		## 攻击/弹反收招锁水平输入（C03 后摇不可取消），地面只吃摩擦，空中保持惯性
		if grounded:
			velocity.x = move_toward(velocity.x, 0.0, tuning.friction * delta)
		_sliding = velocity.x != 0.0
		return
	if _combat_state == "block_recover":
		## 格挡被击退（C07）：硬直期间保 velocity.x=60 不叠外力（Q3），不吃摩擦/输入
		_sliding = velocity.x != 0.0
		return
	if _combat_state == "block":
		## 格挡中可慢走（§1.3 C11）：目标速度 = max_speed × block_move_mult
		var block_target: float = dir * tuning.max_speed * tuning.block_move_mult
		velocity.x = move_toward(velocity.x, block_target, tuning.acceleration * delta)
		if dir == 0.0:
			_block_walk_logged = false
		elif not _block_walk_logged and is_equal_approx(absf(velocity.x), absf(block_target)):
			_block_walk_logged = true
			print("[player] block event=walk speed=%.1f" % absf(velocity.x))
		return
	if dir != 0.0:
		var accel: float = tuning.acceleration if grounded else tuning.air_acceleration
		velocity.x = move_toward(velocity.x, dir * tuning.max_speed, accel * delta)
		_sliding = false
		if grounded and absf(velocity.x) >= tuning.max_speed - 0.001 and not _accel_logged:
			_accel_logged = true
			print("[player] accel_to_max speed=%.1f" % absf(velocity.x))
	elif grounded:
		_accel_logged = false
		if velocity.x != 0.0:
			if not _sliding:
				_sliding = true
				_slide_start_x = global_position.x
			velocity.x = move_toward(velocity.x, 0.0, tuning.friction * delta)
			if velocity.x == 0.0:
				print("[player] stop slide=%.2f speed=0.0" % absf(global_position.x - _slide_start_x))
				_sliding = false


func _apply_gravity(delta: float, grounded: bool) -> void:
	if grounded and not _jump_used:
		if velocity.y > 0.0:
			velocity.y = 0.0
		return
	var gravity: float = tuning.get_jump_gravity() if velocity.y < 0.0 else tuning.get_fall_gravity()
	velocity.y = minf(velocity.y + gravity * delta, tuning.max_fall_speed)


func _handle_jump_input(grounded: bool) -> void:
	## 受击硬直不可取消（M3 批 2）：跳跃键直接丢弃
	if _hurt_timer > 0.0:
		if Input.is_action_just_pressed("jump"):
			print("[player] state event=locked state=hurt")
		return
	## land 硬直不可取消（GDD:196 必须等满 0.08 s），按键直接丢弃
	if _land_timer > 0.0:
		if Input.is_action_just_pressed("jump"):
			print("[player] state event=locked state=land")
		return
	## 攻击/格挡期间不能起跳（docs/specs/player-combat.md C03、C09）
	if _combat_state != "none":
		if Input.is_action_just_pressed("jump"):
			print("[player] state event=locked state=%s" % _combat_state)
		return
	if grounded and Input.is_action_just_pressed("jump") and Input.is_action_pressed("move_down") and _drop_probe.is_colliding():
		_start_drop()
		return
	if Input.is_action_just_pressed("jump"):
		if _jump_used and not grounded:
			last_denied_reason = "airborne"
			print("[player] jump_denied reason=airborne")
			_buffer_timer = tuning.jump_buffer_time
			_buffer_reason = "airborne"
			_buffer_denial_logged = true
		else:
			_buffer_timer = tuning.jump_buffer_time
			_buffer_denial_logged = false
			if _air_elapsed < tuning.coyote_time + tuning.denial_reason_grace:
				_buffer_reason = "coyote_expired"
			else:
				_buffer_reason = "buffer_expired"
			if grounded:
				_do_jump("ground")
				_buffer_timer = 0.0
			elif _coyote_timer > 0.0:
				_do_jump("coyote")
				_buffer_timer = 0.0

	if _buffer_timer > 0.0 and grounded and not _jump_used:
		var elapsed: float = tuning.jump_buffer_time - _buffer_timer
		_do_jump("buffered")
		last_buffered_elapsed = elapsed
		print("[player] jump_buffered elapsed=%.3f" % elapsed)
		_buffer_timer = 0.0


## 下 + 跳：从单向平台穿下。清 one_way 碰撞位（layer 8），落地后由 _post_move 恢复。
func _start_drop() -> void:
	set_collision_mask_value(8, false)
	_dropping = true
	print("[player] drop_through state=start")


func _do_jump(kind: String) -> void:
	velocity.y = -tuning.get_jump_velocity()
	_jump_used = true
	_is_jumping = true
	_apex_logged = false
	_jump_frames = 0
	_jump_start_x = global_position.x
	_jump_start_y = global_position.y
	last_jump_kind = kind
	last_apex_frames = 0
	last_apex_height = 0.0
	jump_count += 1
	print("[player] jump_start v0=%.1f kind=%s" % [tuning.get_jump_velocity(), kind])
	if kind == "coyote":
		last_coyote_elapsed = _air_elapsed
		print("[player] jump_coyote elapsed=%.3f" % _air_elapsed)


## 传送 / 重生后复位运动与跳跃中间态。位置由调用方设置，速度在此清零。
## 传送点视为「已着地」：否则传送后的首次接触会被当成落地沿，凭空进入 land 硬直并吞输入。
## 必须清速度与空中计时：否则传送后沿旧速度继续上升，空中时间/弹跳判定全被污染。
## 战斗中间态一并清空：传送后不应保留攻击/格挡的计时与索引。
func reset_motion_state() -> void:
	## 传送/回拉先关攻击判定（批 5 R9）：本函数清 _combat_state 但不走 _end_combat，
	## 不关会让攻击框停在上一段伤害、在落点旁误伤（实测 40→32）。
	_close_attack_hitbox()
	_hide_attack_fx()
	_hide_parry_fx()
	## dead 是终态（GDD:191）：尸体不复活。位置仍由调用方设置（掉出边界会回拉），
	## 但不清 _dead/血量/动画，避免 0 血僵尸站起来走动。
	if _dead:
		velocity = Vector2.ZERO
		return
	velocity = Vector2.ZERO
	_is_jumping = false
	_jump_used = false
	_apex_logged = false
	_jump_frames = 0
	_air_elapsed = 0.0
	_coyote_timer = 0.0
	_buffer_timer = 0.0
	_buffer_denial_logged = false
	_land_timer = 0.0
	_combat_state = "none"
	_attack_index = -1
	_attack_elapsed = 0.0
	_combo_buffered = false
	_block_hold = 0.0
	_block_walk_logged = false
	_block_elapsed = 0.0
	_parry_timer = 0.0
	_block_recover_timer = 0.0
	_was_on_floor = true
	## 受击/闪烁复位（R8：血量归 HealthComponent，传送不重置血量）
	_hurt_timer = 0.0
	_flash_timer = 0.0
	## dead 不在此复位（本函数已对 _dead 提前返回）；M4 重生须显式清状态。
	_current_state = "idle"
	if _body_sprite != null:
		_body_sprite.visible = true
		_body_sprite.speed_scale = 1.0
		_body_sprite.modulate = Color.WHITE
	if _weapon_sprite != null:
		_weapon_sprite.speed_scale = 1.0
		_weapon_sprite.visible = true
	if _dropping:
		set_collision_mask_value(8, true)
		_dropping = false
	print("[player] reset_motion_state")


func _correct_ceiling() -> void:
	if not is_on_ceiling():
		return
	var steps: int = int(roundf(tuning.corner_correction))
	for step: int in range(1, steps + 1):
		for direction: float in [1.0, -1.0]:
			var offset: float = float(step) * direction
			var shifted: Transform2D = global_transform.translated(Vector2(offset, 0.0))
			if not test_move(shifted, Vector2(0.0, -2.0)):
				global_position.x += offset
				print("[player] ceiling_correct offset=%.1f" % offset)
				return


func _post_move(pre_move_vy: float) -> void:
	if _dead:
		return
	if _is_jumping and not _apex_logged:
		_jump_frames += 1
		if velocity.y >= -0.001:
			_apex_logged = true
			last_apex_frames = _jump_frames
			last_apex_height = _jump_start_y - global_position.y
			print("[player] apex frames=%d height=%.1f" % [last_apex_frames, last_apex_height])

	var grounded_now: bool = is_on_floor()
	if _dropping and grounded_now:
		set_collision_mask_value(8, true)
		_dropping = false
		print("[player] drop_through state=end")
	if grounded_now and not _was_on_floor:
		last_land_vy = absf(pre_move_vy)
		last_land_dx = global_position.x - _jump_start_x
		if _is_jumping:
			var apex_text: String = ("%.2f" % last_apex_height) if _apex_logged else "unknown"
			print("[player] land vy=%.1f dx=%.1f apex=%s" % [last_land_vy, last_land_dx, apex_text])
		_is_jumping = false
		_jump_used = false
		velocity.y = 0.0
		## P1=A：落地沿优先消费跳跃缓冲（同帧起跳，不进入 land）；无缓冲才进 land 硬直。
		## hurt 期间两者都跳过：受击硬直不可取消，落地不消费缓冲、也不把 last_state 改写成 land。
		if _buffer_timer > 0.0 and _hurt_timer <= 0.0:
			var buffered_elapsed: float = tuning.jump_buffer_time - _buffer_timer
			_do_jump("buffered")
			last_buffered_elapsed = buffered_elapsed
			print("[player] jump_buffered elapsed=%.3f" % buffered_elapsed)
			_buffer_timer = 0.0
		## 落地帧攻击已在 _update_combat 里先起手；此时保持攻击态、不叠 land，
		## 否则 last_state=land 而实际行为是 attack，观测自相矛盾。
		elif _combat_state == "none" and _hurt_timer <= 0.0:
			_land_timer = tuning.land_duration
			## 落地前一帧的派生态必为 jump_fall；hurt 刚结束同帧落地时 _current_state
			## 仍残留 hurt，先归位再进 land，避免假式 illegal_transition。
			_current_state = "jump_fall"
			_enter_state("land")
	_was_on_floor = grounded_now


## ── 战斗动画层：键位 → 动画（灰盒换皮）──────────────────────────────
## 参数来源：三段时长/连段窗口/预输入全取 data/weapon_rusted_blade.tres；
## 格挡进入延迟/慢走倍率取 data/player_tuning.tres。脚本内不写死任何数值。
## 只做表现与状态锁定，伤害/判定/受击/弹反由 M3（RK-024/025）接管。

## 每帧推进攻击计时与格挡入口，并读取 attack / block 两个键位。
func _update_combat(delta: float) -> void:
	## 受击硬直：不读攻击/格挡输入（M3 批 2）
	if _hurt_timer > 0.0:
		return
	## 硬直刚结束的这一帧：观测态仍停在 hurt / land（_sync_animation 尚未跑），
	## 先归位到真实派生态，避免同帧起手被判非法迁移（hurt 由上面的早退保证计时已归零）。
	if _current_state == "hurt" or (_current_state == "land" and _land_timer <= 0.0):
		_current_state = _movement_state()
	if _combat_state == "attack":
		_attack_elapsed += delta
		_update_attack_hitbox()
		_update_attack_fx()
		if _attack_elapsed >= _attack_step_total(_attack_index):
			if _combo_buffered and _attack_index + 1 < weapon.steps.size():
				_start_attack(_attack_index + 1)
			else:
				_end_combat("attack_recover_end")
	elif _combat_state == "block_pending":
		_block_hold += delta
		if not Input.is_action_pressed("block") or not is_on_floor():
			_combat_state = "none"
			_block_hold = 0.0
		elif _block_hold >= tuning.block_enter_delay:
			_combat_state = "block"
			_block_elapsed = 0.0
			_enter_state("block")
			print("[player] state event=block_enter delay=%.2f" % tuning.block_enter_delay)
	elif _combat_state == "block":
		_block_elapsed += delta
		if not Input.is_action_pressed("block") or not is_on_floor():
			_combat_state = "none"
			_block_elapsed = 0.0
			_block_walk_logged = false
			## 归位派生态：否则同帧接着按攻击会从残留的 block 起手，被判非法迁移
			_current_state = _movement_state()
			print("[player] state event=block_exit")
	elif _combat_state == "parry":
		## 弹反收招（C12）：0.10s 后回 movement，动画由 _sync_animation 接管
		_parry_timer -= delta
		if _parry_timer <= 0.0:
			_end_combat("parry_end")
	elif _combat_state == "block_recover":
		## 格挡硬直（C07）：0.18s 后回 movement；speed_scale 已由 _sync_animation 顶部每帧复位
		_block_recover_timer -= delta
		if _block_recover_timer <= 0.0:
			_end_combat("block_recover_end")

	if Input.is_action_just_pressed("attack"):
		## land 硬直不可取消（GDD:196），攻击键直接丢弃
		if _land_timer > 0.0:
			print("[player] state event=locked state=land")
		else:
			_on_attack_pressed()
	## 空中不能格挡（C10）：只认落地后新按下的 block，不含延迟期间松手
	if _combat_state == "none" and is_on_floor() and _land_timer <= 0.0 and Input.is_action_just_pressed("block"):
		_combat_state = "block_pending"
		_block_hold = 0.0
		print("[player] state event=block_hold")


## 攻击键：起始、连段缓冲、或明确拒绝（后摇内过早按下）。
func _on_attack_pressed() -> void:
	if _combat_state == "attack":
		## 连段容错（批 8A-FIX t76）：除最后一段外，攻击动画整个持续时间内按下攻击都缓存下一段。
		## 旧实现只认 active+combo_window 与末段 attack_buffer 前输入，前摇早段会直接丢弃（用户「只打出第一段」）。
		if _attack_index + 1 < weapon.steps.size():
			_combo_buffered = true
			print("[player] combat event=combo_buffer index=%d elapsed=%.2f" % [
				_attack_index + 2, _attack_elapsed,
			])
		else:
			print("[player] state event=locked state=%s elapsed=%.2f" % [
				weapon.steps[_attack_index].state_name, _attack_elapsed,
			])
	elif _combat_state == "block" or _combat_state == "block_pending":
		print("[player] state event=locked state=block")
	elif _combat_state == "parry" or _combat_state == "block_recover":
		## 弹反收招 / 格挡硬直期间不能攻击（C07）
		print("[player] state event=locked state=%s" % _combat_state)
	else:
		_start_attack(0)


## 进入第 index 段（0 起）并立刻切动画；时长为该段的 windup+active+recover。
func _start_attack(index: int) -> void:
	if index < 0 or index >= weapon.steps.size():
		return
	var step: Resource = weapon.steps[index]
	_combat_state = "attack"
	_attack_index = index
	_attack_elapsed = 0.0
	_combo_buffered = false
	## 新挥击取消上一轮残留的关框排队（M3-24）：否则刚出刀就被下帧延迟关框误关
	_hitbox_close_pending = false
	## 按段重配攻击判定框（M3 批 5，RK-025）：伤害/击退/尺寸/偏移全来自 weapon .tres。
	if _hitbox != null:
		_hitbox.damage = step.damage
		_hitbox.knockback = step.knockback
		if _hitbox_shape != null:
			var hit_rect: RectangleShape2D = _hitbox_shape.shape as RectangleShape2D
			hit_rect.size = Vector2(step.hitbox_size)
			_hitbox_shape.position = hitbox_offset_for(step.hitbox_offset, _facing_left)
			_hitbox_shape.disabled = false
		_hitbox.reset_swing()
		_hitbox.monitorable = false
	print("[player] combat event=combo_index index=%d state=%s total_s=%.2f" % [
		index + 1, step.state_name, _attack_step_total(index),
	])
	_enter_state(String(step.state_name))
	_play_state(step.state_name)
	_show_attack_fx(step)


## 收招/取消：回到 movement 状态，动画由 _sync_animation 下一帧接管。
func _end_combat(reason: String) -> void:
	_combat_state = "none"
	_attack_index = -1
	_attack_elapsed = 0.0
	_combo_buffered = false
	_block_hold = 0.0
	_close_attack_hitbox()
	_hide_attack_fx()
	## 收招即回到真实派生态：否则 _current_state 残留 attack_N，同帧再起手会被判非法迁移。
	_current_state = _movement_state()
	print("[player] combat event=%s" % reason)


## 关攻击判定框（幂等、静默、无 golden 日志）：monitorable + shape 双关，避免残留 1×1 或
## 上一段尺寸的判定。凡是「离开 attack 而不走 _end_combat」的路径都必须调它（批 5 R9）：
## take_hit 打断、_enter_dead、reset_motion_state。漏掉任一条，判定框会停在上一段伤害继续
## 命中（实测：被打断/死亡/传送后把相邻新敌人 40 打到 32）。
func _close_attack_hitbox() -> void:
	## 不能在此直接改 monitorable / shape.disabled：take_hit 可能经 Hurtbox.area_entered
	## 在物理 flush 栈内调用，直接赋值会被引擎拒绝并丢弃（M3-24 幽灵判定）。只置标记，
	## 由 _apply_pending_hitbox_close() 在 _physics_process 顶层安全落盘。
	_hitbox_close_pending = true


func _apply_pending_hitbox_close() -> void:
	if not _hitbox_close_pending:
		return
	_hitbox_close_pending = false
	if _hitbox == null:
		return
	_hitbox.monitorable = false
	if _hitbox_shape != null:
		_hitbox_shape.disabled = true


## 受击唯一入口（M3 批 2，player-combat.md §3）：由敌人 Hurtbox 转交，敌人不判断玩家状态。
## 无敌/已死时忽略；扣血在 HealthComponent.apply_damage（数值读 .tres），本函数负责
## 打断战斗态 → hurt/parry/block_recover 结算 → 打日志。格挡减伤（C06/C07/C12）走
## _resolve_parry / _resolve_block_hit；返回 true 表示实际结算，非法 kind/无敌/已死/0 伤害返回 false。
func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> bool:
	## kind 白名单：空串/拼写错误（如 horizonal）直接拒绝，不让无效种类进入受击结算
	if not CombatConsts.KINDS.has(kind):
		push_error("[player] invalid_kind kind=%s" % kind)
		return false
	if _dead or _health == null or _health.is_invulnerable():
		return false
	## 格挡中的 horizontal 命中走格挡/弹反结算（C06/C07/C12/C13），不进受击硬直
	if _combat_state == "block" and kind == CombatConsts.KIND_HORIZONTAL:
		if CombatConsts.parry_window_active(_block_elapsed, tuning.parry_window):
			return _resolve_parry(source)
		return _resolve_block_hit(damage, source)
	var actual: int = _health.apply_damage(damage, 1.0)
	if actual <= 0:
		return false
	if _health.current_hp() <= 0:
		_print_lethal(actual, kind, source, "none")
		_enter_dead()  # 内部已关攻击判定框
		return true
	## 受击打断攻击（批 5 R9）：hurt 分支直接改写 _combat_state，不走 _end_combat。
	## 只在本支路关框——无敌/已死/0 伤害都不算打断，不能拆掉正在挥的这段攻击
	## （否则 shape 停用，本段剩余 active 帧不再命中）。
	_close_attack_hitbox()
	_hide_attack_fx()
	_hurt_timer = tuning.hurt_stun
	_land_timer = 0.0
	## 受击打断空中缓冲：否则 hurt 结束时残留的缓冲会在落地沿起跳（M3-09 同源问题）
	_buffer_timer = 0.0
	_buffer_denial_logged = false
	_combat_state = "none"
	_attack_index = -1
	_attack_elapsed = 0.0
	_combo_buffered = false
	_block_hold = 0.0
	## 重新起闪：上一次无敌尾段可能停在不可见，受击时必须先恢复可见
	_flash_timer = 0.0
	if _body_sprite != null:
		_body_sprite.visible = true
	## 击退方向取攻击源相对位置；源缺失/同 x 时退回朝向反方向
	if source is Node2D and knockback > 0.0:
		var source_pos: Vector2 = (source as Node2D).global_position
		var dir: float = signf(global_position.x - source_pos.x)
		if dir == 0.0:
			dir = -1.0 if _facing_left else 1.0
		velocity.x = dir * knockback
	_enter_state("hurt")
	print("[player] combat event=hurt damage=%d hp=%d kind=%s" % [actual, _health.current_hp(), kind])
	return true


## 日志用：source 为空统一 none，避免 str(source) 带类名/实例 ID。
func _source_name(source: Node) -> String:
	return str(source.name) if source != null else "none"


## 致死支路日志（M3-20）：致死时在 hurt/block_hit 日志之前就 return，死亡当次只剩
## state/combat event=dead 两条纯字符串行，试玩无法回溯伤害值与来源。这里补一条带数字的
## lethal 行（guard=none 为裸伤、block 为格挡后致死）；死亡主日志仍保持纯字符串。
func _print_lethal(damage: int, kind: String, source: Node, guard: String) -> void:
	print("[player] combat event=lethal damage=%d kind=%s source=%s guard=%s" % [
		damage, kind, _source_name(source), guard,
	])


## 弹反成功（C12）：不吃伤害、进 0.10s parry 收招，敌人进入 stagger（源须有 stagger 方法，
## 批 3 只落钩子，苔甲卫硬直实现留批 6）。不调 apply_damage，天然不触发受击无敌。
func _resolve_parry(source: Node) -> bool:
	_combat_state = "parry"
	_parry_timer = tuning.parry_recover
	_block_elapsed = 0.0
	_block_hold = 0.0
	_block_walk_logged = false
	_show_parry_fx()
	var stagger_suffix: String = ""
	if source != null and source.has_method("stagger"):
		source.stagger(tuning.parry_stagger)
		stagger_suffix = " stagger=%.2f" % tuning.parry_stagger
	## 弹反后写入满额冷却（8A-FIX）：硬直期间冻结，结束不得立刻起手；只对支持该方法的敌人。
	if source != null and source.has_method("apply_attack_cooldown"):
		source.apply_attack_cooldown()
	_enter_state("parry")
	print("[player] combat event=parry target=%s%s" % [
		_source_name(source), stagger_suffix,
	])
	return true


## 格挡减伤（C06/C07）：吃 int(damage × block_damage_mult) 后进 block_recover 硬直并击退。
## apply_invuln=false：格挡吃伤后不得进 0.90s 受击无敌（见 health_component 注释）。
func _resolve_block_hit(damage: int, source: Node) -> bool:
	var actual: int = _health.apply_damage(damage, tuning.block_damage_mult, false)
	if actual <= 0:
		return false
	if _health.current_hp() <= 0:
		_print_lethal(actual, CombatConsts.KIND_HORIZONTAL, source, "block")
		_enter_dead()
		return true
	_combat_state = "block_recover"
	_block_recover_timer = tuning.block_hitstun
	_block_elapsed = 0.0
	_block_hold = 0.0
	_block_walk_logged = false
	## 击退方向取攻击源相对位置；源缺失/同 x 时退回朝向反方向
	var dir: float = 1.0
	if source is Node2D:
		dir = signf(global_position.x - (source as Node2D).global_position.x)
		if dir == 0.0:
			dir = -1.0 if _facing_left else 1.0
	else:
		dir = -1.0 if _facing_left else 1.0
	velocity.x = dir * tuning.block_knockback
	_enter_state("block_recover")
	print("[player] combat event=block_hit damage=%d source=%s" % [
		actual, _source_name(source),
	])
	return true


## 死亡终态（M3 批 4，P2=A）：HP≤0 立即进入，停输入、不可迁出；身体播 death（非循环自动停末帧），
## 武器层显式隐藏。日志纯字符串，避免未来 golden 重采时新增指标。
func _enter_dead() -> void:
	## 尸体不得保留活判定（批 5 R9）：死亡路径不走 _end_combat
	_close_attack_hitbox()
	_hide_attack_fx()
	_hide_parry_fx()
	## 死亡即禁用受击盒（M3-18 的 M3 范围）：回调栈内只置标志，monitoring 由 set_deferred 落盘
	if _hurtbox != null:
		_hurtbox.set_disabled(true)
	_dead = true
	## 清掉落体余速：死亡当帧的击退/下落惯性不再带动尸体滑走（空中仍靠重力下坠）
	velocity = Vector2.ZERO
	_combat_state = "none"
	_attack_index = -1
	_attack_elapsed = 0.0
	_combo_buffered = false
	_block_hold = 0.0
	_block_elapsed = 0.0
	_parry_timer = 0.0
	_block_recover_timer = 0.0
	_hurt_timer = 0.0
	_land_timer = 0.0
	_buffer_timer = 0.0
	_flash_timer = 0.0
	if _body_sprite != null:
		_body_sprite.visible = true
		_body_sprite.modulate = Color.WHITE
	_death_fade_elapsed = 0.0
	if _weapon_sprite != null:
		_weapon_sprite.visible = false
	_enter_state("dead")
	print("[player] combat event=dead")
	died.emit()


## 重生延迟（RK-034）：数值只来自 player_tuning.respawn_delay（data/player_tuning.tres）。
## 关卡不直接读 tuning，经本方法取，避免跨层持有资源。
func respawn_delay() -> float:
	if tuning == null:
		return 0.0
	return tuning.respawn_delay


## 回满血（RK-034 回血泉）：返回是否真的回了血。满血 / 已死 / 无组件 → false。
## 回复量 = HealthComponent.max_hp()（源自 player_tuning.max_hp），不新增 heal_amount 字段。
func heal_full() -> bool:
	if _dead or _health == null:
		return false
	var before: int = _health.current_hp()
	_health.heal(_health.max_hp())
	return _health.current_hp() > before


## 重生（RK-034）：仅 dead 终态可入；顺序见开发文档 §5.3（位置→清死→满血+无敌→开受击框→复位→播 idle）。
## dead 是终态且 STATE_TRANSITIONS["dead"] 为空，故恢复动画用 _play_state("idle")，
## 不走 _enter_state("idle")（会打印 illegal_transition 并触碰状态机合同）。
func resurrect(at: Vector2) -> void:
	if not _dead:
		return
	global_position = at
	_dead = false
	_death_fade_elapsed = 0.0
	if _body_sprite != null:
		_body_sprite.modulate = Color.WHITE
	if _health != null:
		_health.revive_full(tuning.respawn_invuln if tuning != null else 0.0)
	if _hurtbox != null:
		_hurtbox.set_disabled(false)
	reset_motion_state()
	_play_state("idle")
	print("[player] respawn event=done")


func _attack_step_total(index: int) -> float:
	var step: Resource = weapon.steps[index]
	return step.windup_s + step.active_s + step.recover_s


## 攻击判定框 active 窗口开关（M3 批 5，RK-025）：前摇结束到判定结束之间 monitorable，
## 其余（windup/recover）关闭。R6：active 结束帧即关，不留尾判定。
func _update_attack_hitbox() -> void:
	if _hitbox == null:
		return
	var step: Resource = weapon.steps[_attack_index]
	## 判定跟着当前朝向（M3-23 裁定）：挥击中途反向键会翻精灵，判定框同帧跟随，不留错位判定。
	if _hitbox_shape != null:
		_hitbox_shape.position = hitbox_offset_for(step.hitbox_offset, _facing_left)
	_hitbox.monitorable = is_active_window(_attack_elapsed, step.windup_s, step.active_s)


## 命中日志（M3 批 5，RK-025）：伤害结算在 target.take_hit（Hurtbox 转交），此处仅记录。
## 用 _hitbox.damage（命中当帧当前段伤害），不查 _attack_index（链段后索引已变）。
func _on_hit_landed(target: Node) -> void:
	print("[player] combat event=hit damage=%d" % _hitbox.damage)


## 连段窗口纯函数（M3 批 5）：elapsed 落在 [active_end, active_end+combo_window]（含等号）
## 即判定可接下一段。抽成静态纯函数供 GUT 直测边界，不实例化玩家、不依赖输入帧。
static func in_combo_window(elapsed: float, active_end: float, combo_window: float) -> bool:
	return elapsed >= active_end and elapsed <= active_end + combo_window


## 判定框偏移随朝向镜像的纯函数（M3-23 裁定「攻击时判定跟随朝向」）：
## 朝左时 x 取反、y 不变。_start_attack 与 _update_attack_hitbox 共用，GUT 直测两条分支。
static func hitbox_offset_for(offset: Vector2i, facing_left: bool) -> Vector2:
	return Vector2(-float(offset.x) if facing_left else float(offset.x), float(offset.y))


## active 判定窗口纯函数（M3 批 5 R8）：[windup_s, windup_s+active_s) —— 下沿含等号、
## 上沿不含（R6：active 结束帧即关，不留尾判定）。生产侧 _update_attack_hitbox 调它，
## GUT 用 .tres 真值直测四条边界，窗口语义不再只藏在物理帧里。
static func is_active_window(elapsed: float, windup_s: float, active_s: float) -> bool:
	return elapsed >= windup_s and elapsed < windup_s + active_s
