extends GutTest
## M3 批 2 修：三组件（HealthComponent / Hitbox / Hurtbox）生产路径 GUT。
## 数值从 data/player_tuning.tres 读，不在测试内复制常量。

const HealthComponent = preload("res://scripts/components/health_component.gd")
const Hitbox = preload("res://scripts/components/hitbox.gd")
const Hurtbox = preload("res://scripts/components/hurtbox.gd")
const PLAYER_TUNING: String = "res://data/player_tuning.tres"
const MOSSGUARD_STATS: String = "res://data/enemies/mossguard_stats.tres"
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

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
	health._physics_process(1.0)
	assert_false(health.is_invulnerable(), "1.0 s 后无敌结束")
	assert_eq(health.apply_damage(18), 18, "无敌结束后再扣 18")
	assert_eq(health.current_hp(), 64, "82→64")
	health.heal(6)
	assert_eq(health.current_hp(), 70, "治疗 6")
	## 第二次命中会重新刷新 0.9 s 无敌，先等它结束再测致命伤
	health._physics_process(1.0)
	health.apply_damage(1000)
	assert_eq(health.current_hp(), 0, "致命伤后血量归零且不为负")
	assert_eq(seen["died"], 1, "血量归零发 died")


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
