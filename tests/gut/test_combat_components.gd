extends GutTest
## M3 批 2 修：三组件（HealthComponent / Hitbox / Hurtbox）生产路径 GUT。
## 数值从 data/player_tuning.tres 读，不在测试内复制常量。

const HealthComponent = preload("res://scripts/components/health_component.gd")
const Hitbox = preload("res://scripts/components/hitbox.gd")
const Hurtbox = preload("res://scripts/components/hurtbox.gd")
const PLAYER_TUNING: String = "res://data/player_tuning.tres"
## 读属性用 preload const（与 combat_probe.gd:9 同惯例）：路径字符串 load 出来的 Resource 无静态属性。
const PLAYER_TUNING_DATA = preload("res://data/player_tuning.tres")
const MOSSGUARD_STATS: String = "res://data/enemies/mossguard_stats.tres"
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const PLAYER_SCRIPT: Script = preload("res://scripts/player/player.gd")
## 静态纯函数直测（M3-23 裁定「攻击时判定跟随朝向」）：不实例化玩家。
const PlayerScript = preload("res://scripts/player/player.gd")

class FakeTarget extends Node:
	var calls: Array = []
	var accept_hit: bool = true

	func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> bool:
		calls.append([damage, kind, source, knockback])
		return accept_hit

class FakeHitbox extends Area2D:
	var damage: int = 18
	var kind: String = "horizontal"
	var knockback: float = 40.0

	func get_damage() -> int:
		return damage

	func get_kind() -> String:
		return kind

	func get_knockback() -> float:
		return knockback

	func can_hit(_target: Node) -> bool:
		return true

	func register_hit(_target: Node) -> bool:
		return true


class StaggerSource extends Node2D:
	var stagger_calls: Array[float] = []

	func stagger(seconds: float) -> void:
		stagger_calls.append(seconds)


func test_health_damage_invuln_and_heal() -> void:
	var health: HealthComponent = HealthComponent.new()
	health.stats = load(PLAYER_TUNING)
	add_child_autofree(health)
	var seen: Dictionary = {"damaged": 0, "died": 0}
	health.damaged.connect(func(_amount: int, _current: int) -> void: seen["damaged"] += 1)
	health.died.connect(func() -> void: seen["died"] += 1)
	assert_true(health.is_valid(), "有效 stats 通过校验")
	assert_eq(health.max_hp(), 100, "max_hp 来自 .tres")
	assert_eq(health.current_hp(), 100, "初始满血")
	assert_eq(health.apply_damage(18), 18, "首次扣 18")
	assert_eq(health.current_hp(), 82, "100→82")
	assert_eq(health.apply_damage(18), 0, "无敌期拒绝扣血")
	assert_eq(health.current_hp(), 82, "无敌期血量不变")
	assert_eq(seen["damaged"], 1, "只发一次 damaged")
	## 无敌时长按 .tres 精确钉住（M3 批 6 修 R2）：差 0.01 s 就必须换判定，不靠 1.0 s 粗判。
	var inv: float = PLAYER_TUNING_DATA.hurt_invuln
	health._physics_process(inv - 0.01)
	assert_true(health.is_invulnerable(), "窗内 inv-0.01 仍无敌")
	health._physics_process(0.02)
	assert_false(health.is_invulnerable(), "出窗 inv+0.01 无敌结束")
	assert_eq(health.apply_damage(18), 18, "无敌结束后再扣 18")
	assert_eq(health.current_hp(), 64, "82→64")
	health.heal(6)
	assert_eq(health.current_hp(), 70, "治疗 6")
	## 第二次命中会重新刷新 0.9 s 无敌，先等它结束再测致命伤
	health._physics_process(1.0)
	assert_eq(health.apply_damage(1000), 70, "致命伤返回实际扣血 70")
	assert_eq(health.current_hp(), 0, "致命伤后血量归零且不为负")
	assert_eq(seen["died"], 1, "血量归零发 died")
	health.heal(10)
	assert_eq(health.current_hp(), 0, "死亡后不可治疗（M3-15）")


func test_player_death_hides_weapon_and_freezes_input() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	add_child_autofree(source)
	var health: Node = player.get("_health")
	var body: AnimatedSprite2D = player.get("_body_sprite")
	var weapon: AnimatedSprite2D = player.get("_weapon_sprite")
	assert_true(player.call("take_hit", 200, "horizontal", source, 0.0), "致死伤被结算")
	assert_eq(health.call("current_hp"), 0, "hp 归零")
	assert_true(player.get("_dead"), "进入 dead")
	var hurtbox: Node = player.get("_hurtbox")
	assert_true(hurtbox != null and hurtbox.call("is_disabled"), "死亡即禁用玩家受击盒")
	assert_eq(player.get("last_state"), "dead", "last_state=dead")
	assert_eq(player.get("_current_state"), "dead", "_current_state=dead")
	player.call("_sync_animation")
	assert_eq(str(body.animation), "death", "身体播 death")
	assert_false(weapon.visible, "武器层显式隐藏")
	assert_false(player.call("take_hit", 18, "horizontal", source, 0.0), "死后不再受击")
	assert_eq(health.call("current_hp"), 0, "死后 hp 保持 0")
	## 批 7 修 D（单元层镜像）：dead 期间输入推进物理帧不得改跳跃计数、观测态或位置。
	var jumps_before: int = player.get("jump_count")
	var x_before: float = player.global_position.x
	Input.action_press("move_right")
	Input.action_press("jump")
	for _i: int in range(3):
		player.call("_physics_process", 0.016)
	Input.action_release("jump")
	Input.action_release("move_right")
	assert_eq(player.get("jump_count"), jumps_before, "dead 期间 jump 不生效")
	assert_eq(player.get("_current_state"), "dead", "dead 期间观测态冻结")
	assert_almost_eq(player.velocity.x, 0.0, 0.01, "dead 期间水平速度归零")
	assert_almost_eq(player.global_position.x, x_before, 0.01, "dead 期间位置不漂移")


func test_hurtbox_disabled_ignores_hits_and_restores() -> void:
	var target: FakeTarget = FakeTarget.new()
	add_child_autofree(target)
	var hurtbox: Area2D = Hurtbox.new()
	target.add_child(hurtbox)
	var hit: FakeHitbox = FakeHitbox.new()
	add_child_autofree(hit)
	hurtbox.set_disabled(true)
	hurtbox.call("_on_area_entered", hit)
	assert_eq(target.calls.size(), 0, "disabled 时不转发命中")
	await get_tree().process_frame
	assert_false(hurtbox.monitoring, "disabled 落盘后 monitoring=false")
	hurtbox.set_disabled(false)
	await get_tree().process_frame
	assert_true(hurtbox.monitoring, "恢复后 monitoring=true")
	hurtbox.call("_on_area_entered", hit)
	assert_eq(target.calls.size(), 1, "恢复后正常转发一次")


func test_player_dead_corpse_survives_reset_motion_state() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var health: Node = player.get("_health")
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	add_child_autofree(source)
	assert_true(player.call("take_hit", 200, "horizontal", source, 0.0), "致死伤被结算")
	assert_eq(player.velocity, Vector2.ZERO, "死亡当帧清落体/击退速度")
	player.velocity = Vector2(40.0, 120.0)
	player.call("reset_motion_state")
	assert_true(player.get("_dead"), "reset 不复活尸体")
	assert_eq(player.get("_current_state"), "dead", "观测态仍 dead")
	assert_eq(player.get("last_state"), "dead", "last_state 仍 dead")
	assert_eq(health.call("current_hp"), 0, "血量仍 0")
	assert_eq(player.velocity, Vector2.ZERO, "reset 清残余速度")


## 攻击判定框不得在打断路径残留（批 5 R9）：_hitbox 只在 _end_combat 与 active 窗口
## 更新时关闭，而 take_hit 打断 / 死亡 / reset_motion_state 都不走 _end_combat —— 漏关会让
## 判定框停在上一段伤害继续命中（实测把相邻新敌人 40 打到 32）。
func test_attack_hitbox_closes_on_interrupt_paths() -> void:
	var p1: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(p1)
	var h1: Area2D = p1.get("_hitbox")
	assert_not_null(h1, "攻击框已装配")
	p1.call("_start_attack", 0)
	h1.monitorable = true
	p1.call("take_hit", 10, "vertical")
	p1.call("_apply_pending_hitbox_close")  # M3-24：关闭改排队，落盘后再断言
	assert_false(h1.monitorable, "受击打断关判定框")

	var p2: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(p2)
	var h2: Area2D = p2.get("_hitbox")
	var s2: CollisionShape2D = p2.get("_hitbox_shape")
	p2.call("_start_attack", 0)
	h2.monitorable = true
	p2.call("_enter_dead")
	p2.call("_apply_pending_hitbox_close")  # M3-24：排队后落盘
	assert_false(h2.monitorable, "死亡关判定框")
	assert_true(s2.disabled, "关框同时禁用 shape")

	var p3: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(p3)
	var h3: Area2D = p3.get("_hitbox")
	p3.call("_start_attack", 0)
	h3.monitorable = true
	p3.call("reset_motion_state")
	p3.call("_apply_pending_hitbox_close")  # M3-24：排队后落盘
	assert_false(h3.monitorable, "传送/回拉 reset 关判定框")

	## 无敌期被扫不算打断：不能拆掉正在挥的攻击（否则本轮剩余 active 帧丢判）
	var p4: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(p4)
	var h4: Area2D = p4.get("_hitbox")
	var s4: CollisionShape2D = p4.get("_hitbox_shape")
	p4.call("_start_attack", 0)
	var hp4: Node = p4.get("_health")
	hp4.call("apply_damage", 5)
	assert_true(bool(hp4.call("is_invulnerable")), "已进入无敌")
	assert_false(bool(p4.call("take_hit", 10, "vertical")), "无敌期不结算受击")
	assert_false(s4.disabled, "无敌期不拆攻击框")

	## 0 伤害命中同样不算打断（apply_damage 返回 0，受击分支未进入）
	var p5: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(p5)
	var h5: Area2D = p5.get("_hitbox")
	var s5: CollisionShape2D = p5.get("_hitbox_shape")
	p5.call("_start_attack", 0)
	assert_false(bool(p5.call("take_hit", 0, "vertical")), "0 伤害不结算受击")
	assert_false(s5.disabled, "0 伤害不拆攻击框")


func test_attack_hitbox_reopens_after_interrupt() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var box: Area2D = player.get("_hitbox")
	var shape: CollisionShape2D = player.get("_hitbox_shape")
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	add_child_autofree(source)
	var dummy: Node2D = Node2D.new()
	add_child_autofree(dummy)
	player.call("_start_attack", 0)
	box.monitorable = true
	assert_true(box.register_hit(dummy), "本次挥击已记账")
	## 受击打断 → 排队关框 → 落盘（M3-24 路径）
	assert_true(bool(player.call("take_hit", 10, "vertical", source, 0.0)), "受击结算")
	player.call("_apply_pending_hitbox_close")
	assert_true(shape.disabled, "打断后关闭判定形状")
	assert_false(box.monitorable, "打断后 monitorable 关闭")
	## 硬直走完：生产路径是 _hurt_timer 归零后 _update_combat 先把观测态归位，
	## 直接 _start_attack 会撞非法迁移 guard（测试假象，非产品缺陷）
	player.set("_hurt_timer", 0.0)
	player.call("_update_combat", 0.016)
	assert_ne(player.get("_current_state"), "hurt", "硬直结束当帧归位派生态")
	## 重出刀（M3 批 6 修 R6a）：形状重开、命中记账清零、monitorable 等 active 窗再开
	player.call("_start_attack", 0)
	assert_false(shape.disabled, "重出刀后判定形状重开")
	assert_true(box._hit_ids.is_empty(), "reset_swing 清空本轮记账")
	assert_false(box.monitorable, "_start_attack 先关 monitorable，active 窗由 _update_attack_hitbox 打开")


func test_player_attack_entry_and_recover_derived_state() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.call("_start_attack", 0)
	assert_eq(player.get("_current_state"), "attack_1", "起手写入观测态")
	assert_eq(player.get("last_state"), "attack_1", "起手落 last_state")
	## 收招即回真实派生态：残留 attack_3 会让同帧再起手被判非法迁移
	player.set("_current_state", "attack_3")
	player.call("_end_combat", "attack_recover_end")
	var derived: String = player.get("_current_state")
	assert_ne(derived, "attack_3", "收招不再残留 attack_3")
	assert_true(PLAYER_SCRIPT.is_transition_allowed(derived, "attack_1"), "收招后可再起手")

func test_block_release_derives_state_before_attack() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.set("_combat_state", "block")
	player.set("_current_state", "block")
	## 松手与按攻击落在同一物理帧：block_exit 分支必须先归位派生态，否则起手被判非法迁移
	Input.action_release("block")
	player.call("_update_combat", 0.016)
	assert_eq(player.get("_combat_state"), "none", "松手退出 block")
	assert_ne(player.get("_current_state"), "block", "block_exit 不残留 block 观测态")
	player.call("_on_attack_pressed")
	assert_eq(player.get("_combat_state"), "attack", "同帧可起手")
	assert_eq(player.get("_current_state"), "attack_1", "起手写入观测态")


func test_land_expiry_frame_derives_state_before_attack() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.set("_current_state", "land")
	player.set("_land_timer", 0.0)
	## 硬直已到 0、_sync_animation 尚未跑：观测态仍停在 land，同帧起手必须仍合法
	player.call("_update_combat", 0.016)
	var derived: String = player.get("_current_state")
	assert_ne(derived, "land", "land 硬直结束当帧不残留 land")
	assert_true(PLAYER_SCRIPT.is_transition_allowed(derived, "attack_1"), "同帧可起手")


func test_player_block_death_enters_dead() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	source.global_position = Vector2(20.0, 0.0)
	add_child_autofree(source)
	var health: Node = player.get("_health")
	assert_eq(health.call("apply_damage", 97), 97, "先扣到 3 血")
	health.call("_physics_process", 1.0)
	player.set("_combat_state", "block")
	player.set("_current_state", "block")
	player.set("_block_elapsed", 0.16)
	assert_true(player.call("take_hit", 18, "horizontal", source, 0.0), "格挡致死被结算")
	assert_eq(health.call("current_hp"), 0, "格挡减伤后 hp 归零")
	assert_true(player.get("_dead"), "格挡致死进入 dead")
	assert_eq(player.get("_combat_state"), "none", "不残留 block_recover")


func test_health_invalid_stats_fail_closed() -> void:
	var health: HealthComponent = HealthComponent.new()
	health.stats = Resource.new()
	add_child_autofree(health)
	assert_false(health.is_valid(), "缺 max_hp 的 stats 判无效")
	assert_eq(health.apply_damage(10), 0, "无效组件不扣血")
	health.heal(10)
	assert_eq(health.current_hp(), 0, "无效组件不治疗")


func test_health_set_stats_clamps_and_preserves_on_invalid() -> void:
	var health: HealthComponent = HealthComponent.new()
	health.stats = load(PLAYER_TUNING)
	add_child_autofree(health)
	assert_eq(health.apply_damage(18), 18, "先扣到 82")
	assert_true(health.set_stats(load(MOSSGUARD_STATS)), "mossguard stats 可切换")
	assert_eq(health.max_hp(), 40, "max_hp 刷新为 40")
	assert_eq(health.current_hp(), 40, "82 被夹到新上限 40")
	assert_false(health.is_invulnerable(), "切到无 hurt_invuln 的 stats 清掉旧无敌")
	assert_false(health.set_stats(Resource.new()), "无效 stats 拒绝")
	assert_true(health.is_valid(), "无效 stats 不破坏有效状态")
	assert_eq(health.max_hp(), 40, "无效 stats 保留旧 max_hp")
	assert_eq(health.current_hp(), 40, "无效 stats 保留旧 hp")
	assert_true(health.set_stats(load(PLAYER_TUNING)), "切回玩家 stats")
	assert_eq(health.max_hp(), 100, "max_hp 回到 100")
	assert_eq(health.current_hp(), 40, "当前 hp 不回满")
	health.heal(60)
	assert_eq(health.current_hp(), 100, "治疗到 100")


func test_player_null_tuning_skips_combat_setup() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	player.set("tuning", null)
	add_child_autofree(player)
	assert_null(player.get("_health"), "null tuning 不装配 HealthComponent")
	assert_null(player.get_node_or_null("Hurtbox"), "null tuning 不装配 Hurtbox")


func test_hitbox_once_per_swing_and_knockback() -> void:
	var hitbox: Hitbox = Hitbox.new()
	hitbox.damage = 18
	hitbox.kind = "horizontal"
	hitbox.knockback = 40.0
	add_child_autofree(hitbox)
	var target: Node = Node.new()
	add_child_autofree(target)
	assert_eq(hitbox.get_knockback(), 40.0, "knockback 可读取")
	assert_true(hitbox.can_hit(target), "首次可命中")
	assert_true(hitbox.register_hit(target), "首次命中记账")
	assert_false(hitbox.can_hit(target), "同一挥击已记账后预检为假")
	assert_false(hitbox.register_hit(target), "同一次挥击重复命中被拒")
	hitbox.reset_swing()
	assert_true(hitbox.can_hit(target), "reset_swing 后预检恢复")
	assert_true(hitbox.register_hit(target), "reset_swing 后可再次命中")


func test_player_take_hit_clears_buffer_and_is_invulnerable() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var tuning: Resource = load(PLAYER_TUNING)
	var hurt_stun: float = float(tuning.get("hurt_stun"))
	player.set("_buffer_timer", 0.1)
	player.set("_land_timer", 0.08)
	assert_true(player.call("take_hit", 18, "horizontal"), "首次受击实际进入 hurt")
	assert_almost_eq(float(player.get("_buffer_timer")), 0.0, 0.0001, "受击清跳跃缓冲")
	assert_almost_eq(float(player.get("_land_timer")), 0.0, 0.0001, "受击打断 land")
	assert_almost_eq(float(player.get("_hurt_timer")), hurt_stun, 0.0001, "hurt 时长来自 .tres")
	var health: Node = player.get("_health")
	assert_eq(health.call("current_hp"), 82, "受击 100→82")
	assert_false(player.call("take_hit", 18, "horizontal"), "无敌期第二次受击返回 false")
	assert_eq(health.call("current_hp"), 82, "无敌期第二次受击不扣血")


func test_player_take_hit_rejects_invalid_kind() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var health: Node = player.get("_health")
	assert_false(player.call("take_hit", 18, "horizonal"), "非法 kind 返回 false")
	assert_eq(health.call("current_hp"), 100, "非法 kind 不扣血")
	assert_almost_eq(float(player.get("_hurt_timer")), 0.0, 0.0001, "非法 kind 不进入 hurt")


func test_hurtbox_forwards_damage_kind_source_knockback() -> void:
	var root: Node = Node.new()
	add_child_autofree(root)
	var target: FakeTarget = FakeTarget.new()
	target.name = "Target"
	root.add_child(target)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.target_path = NodePath("../Target")
	root.add_child(hurtbox)
	var hitbox: FakeHitbox = FakeHitbox.new()
	add_child_autofree(hitbox)
	hurtbox._on_area_entered(hitbox)
	assert_eq(target.calls.size(), 1, "命中目标一次")
	assert_eq(target.calls[0][0], 18, "伤害透传")
	assert_eq(target.calls[0][1], "horizontal", "kind 透传")
	assert_eq(target.calls[0][2], hitbox, "source 透传")
	assert_eq(target.calls[0][3], 40.0, "knockback 透传")


func test_hurtbox_retries_after_target_rejects() -> void:
	var root: Node = Node.new()
	add_child_autofree(root)
	var target: FakeTarget = FakeTarget.new()
	target.name = "Target"
	target.accept_hit = false
	root.add_child(target)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.target_path = NodePath("../Target")
	root.add_child(hurtbox)
	var hitbox: Hitbox = Hitbox.new()
	hitbox.damage = 18
	hitbox.kind = "horizontal"
	hitbox.knockback = 40.0
	add_child_autofree(hitbox)
	var landed: Array = []
	hitbox.hit_landed.connect(func(node: Node) -> void: landed.append(node))
	hurtbox._on_area_entered(hitbox)
	assert_eq(target.calls.size(), 1, "拒伤仍调用目标一次")
	assert_eq(hitbox._hit_ids.size(), 0, "拒伤不记账")
	assert_eq(landed.size(), 0, "拒伤不发 hit_landed")
	target.accept_hit = true
	hurtbox._on_area_entered(hitbox)
	assert_eq(target.calls.size(), 2, "目标接受后重试成功")
	assert_eq(hitbox._hit_ids.size(), 1, "接受后才记账")
	assert_eq(landed.size(), 1, "真实命中发一次 hit_landed")
	hurtbox._on_area_entered(hitbox)
	assert_eq(target.calls.size(), 2, "同挥击第三次 overlap 被 can_hit 挡住")
	assert_eq(landed.size(), 1, "hit_landed 仍只有一次")


func test_hurtbox_rejects_invalid_kind_before_bookkeeping() -> void:
	var root: Node = Node.new()
	add_child_autofree(root)
	var target: FakeTarget = FakeTarget.new()
	target.name = "Target"
	root.add_child(target)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.target_path = NodePath("../Target")
	root.add_child(hurtbox)
	var hitbox: Hitbox = Hitbox.new()
	hitbox.damage = 18
	hitbox.kind = "horizonal"
	add_child_autofree(hitbox)
	hurtbox._on_area_entered(hitbox)
	assert_eq(target.calls.size(), 0, "非法 kind 不透传")
	assert_eq(hitbox._hit_ids.size(), 0, "非法 kind 不记账")


func test_hitbox_get_attacker_prefers_attacker_path_then_parent() -> void:
	var holder: Node2D = Node2D.new()
	holder.name = "holder"
	add_child_autofree(holder)
	var hitbox: Hitbox = Hitbox.new()
	holder.add_child(hitbox)
	assert_eq(hitbox.get_attacker(), holder, "无 attacker_path 时回退父节点")
	var enemy: Node2D = Node2D.new()
	enemy.name = "mossguard"
	add_child_autofree(enemy)
	hitbox.attacker_path = hitbox.get_path_to(enemy)
	assert_eq(hitbox.get_attacker(), enemy, "attacker_path 优先于父节点")


func test_hurtbox_forwards_attacker_root_not_hitbox() -> void:
	var attacker: Node2D = Node2D.new()
	attacker.name = "mossguard"
	add_child_autofree(attacker)
	var hitbox: Hitbox = Hitbox.new()
	hitbox.damage = 18
	hitbox.kind = "horizontal"
	hitbox.knockback = 40.0
	attacker.add_child(hitbox)
	var root: Node = Node.new()
	add_child_autofree(root)
	var target: FakeTarget = FakeTarget.new()
	target.name = "Target"
	root.add_child(target)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.target_path = NodePath("../Target")
	root.add_child(hurtbox)
	hurtbox._on_area_entered(hitbox)
	assert_eq(target.calls.size(), 1, "命中一次")
	assert_eq(target.calls[0][2], attacker, "source 是攻击者根，不是 Hitbox")


func test_player_parry_uses_source_name_and_stagger() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	add_child_autofree(source)
	var health: Node = player.get("_health")
	player.set("_combat_state", "block")
	player.set("_current_state", "block")
	player.set("_block_elapsed", 0.10)
	assert_true(player.call("take_hit", 18, "horizontal", source, 0.0), "弹反把命中接住")
	assert_eq(health.call("current_hp"), 100, "弹反不吃伤害")
	assert_eq(player.get("_combat_state"), "parry", "进入 parry 收招")
	assert_eq(source.stagger_calls.size(), 1, "攻击者根收到一次 stagger")
	assert_almost_eq(source.stagger_calls[0], 1.10, 0.0001, "stagger 时长来自 .tres")


func test_player_block_hit_routes_to_recover_without_invuln() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	source.global_position = Vector2(20.0, 0.0)
	add_child_autofree(source)
	var health: Node = player.get("_health")
	player.set("_combat_state", "block")
	player.set("_current_state", "block")
	player.set("_block_elapsed", 0.16)
	assert_true(player.call("take_hit", 18, "horizontal", source, 0.0), "格挡后实际受击")
	assert_eq(health.call("current_hp"), 97, "18 点格挡后 100→97")
	assert_eq(player.get("_combat_state"), "block_recover", "进入 block_recover")
	assert_almost_eq(player.velocity.x, -60.0, 0.001, "向攻击源反方向击退 60")
	assert_almost_eq(float(player.get("_block_recover_timer")), 0.18, 0.0001, "block_recover 0.18 s")
	assert_false(health.call("is_invulnerable"), "格挡吃伤不得进受击无敌")


func test_player_vertical_ignores_block() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var source: StaggerSource = StaggerSource.new()
	source.name = "mossguard"
	add_child_autofree(source)
	var health: Node = player.get("_health")
	var tuning: Resource = load(PLAYER_TUNING)
	player.set("_combat_state", "block")
	player.set("_block_elapsed", 0.10)
	assert_true(player.call("take_hit", 20, "vertical", source, 0.0), "vertical 吃满伤害")
	assert_eq(health.call("current_hp"), 80, "20 点 vertical 穿透格挡")
	assert_eq(player.get("_combat_state"), "none", "vertical 不进 block_recover")
	assert_almost_eq(float(player.get("_hurt_timer")), float(tuning.get("hurt_stun")), 0.0001, "进 hurt 硬直")
	assert_eq(player.get("last_state"), "hurt", "last_state=hurt")


func test_player_block_recover_freezes_and_resets_animation() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var body: AnimatedSprite2D = player.get("_body_sprite")
	var weapon: AnimatedSprite2D = player.get("_weapon_sprite")
	assert_not_null(body, "身体层存在")
	assert_not_null(weapon, "武器层存在")
	player.set("_combat_state", "block_recover")
	player.call("_sync_animation")
	assert_almost_eq(body.speed_scale, 0.0, 0.0001, "身体层冻结")
	assert_eq(body.frame, 1, "身体层定格 block 第 2 帧")
	assert_almost_eq(weapon.speed_scale, 0.0, 0.0001, "武器层冻结")
	assert_eq(weapon.frame, 1, "武器层定格 block 第 2 帧")
	player.set("_combat_state", "none")
	player.call("_sync_animation")
	assert_almost_eq(body.speed_scale, 1.0, 0.0001, "切出 block_recover 后身体层复位")
	assert_almost_eq(weapon.speed_scale, 1.0, 0.0001, "切出 block_recover 后武器层复位")

## 判定偏移随朝向镜像（M3-23 裁定）：朝右不变、朝左 x 取反、y 恒不变。
## 数值取 weapon_rusted_blade.tres 第 2 段偏移，避免测试里复制几何。
func test_attack_hitbox_offset_follows_facing() -> void:
	var step: Resource = (load("res://data/weapon_rusted_blade.tres") as Resource).steps[1]
	var off: Vector2i = step.hitbox_offset
	assert_eq(PlayerScript.hitbox_offset_for(off, false), Vector2(off), "朝右偏移原样")
	assert_eq(PlayerScript.hitbox_offset_for(off, true), Vector2(-off.x, off.y), "朝左 x 镜像、y 不变")


## M4 批 4：revive_full 满血复活 + 无敌计时精确；死亡后 heal 仍拒绝（M3-15 语义不破）。
func test_health_revive_full_restores_and_applies_invuln() -> void:
	var health: HealthComponent = HealthComponent.new()
	health.stats = load(PLAYER_TUNING)
	add_child_autofree(health)
	assert_eq(health.apply_damage(1000), 100, "先打死（满血 100）")
	assert_eq(health.current_hp(), 0, "死亡 hp=0")
	health.revive_full(0.0)
	assert_eq(health.current_hp(), 100, "revive_full 回满血")
	health.heal(10)
	assert_eq(health.current_hp(), 100, "满血 heal 不多加")
	assert_eq(health.apply_damage(18), 18, "无 invuln 时复活后立即吃伤害")
	health.revive_full(1.0)
	assert_true(health.is_invulnerable(), "复活带 1.0 s 无敌")
	assert_eq(health.current_hp(), 100, "revive_full 再次回满")
	assert_eq(health.apply_damage(18), 0, "无敌期拒绝扣血")
	health._physics_process(0.99)
	assert_true(health.is_invulnerable(), "0.99 s 仍在窗内")
	health._physics_process(0.02)
	assert_false(health.is_invulnerable(), "1.01 s 出窗")
	var invalid: HealthComponent = HealthComponent.new()
	invalid.stats = Resource.new()
	add_child_autofree(invalid)
	invalid.revive_full(1.0)
	assert_eq(invalid.current_hp(), 0, "无效组件 revive_full 不生效")

