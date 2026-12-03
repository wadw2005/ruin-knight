extends GutTest
## M3 批 2 修：三组件（HealthComponent / Hitbox / Hurtbox）生产路径 GUT。
## 数值从 data/player_tuning.tres 读，不在测试内复制常量。

const HealthComponent = preload("res://scripts/components/health_component.gd")
const Hitbox = preload("res://scripts/components/hitbox.gd")
const Hurtbox = preload("res://scripts/components/hurtbox.gd")
const PLAYER_TUNING: String = "res://data/player_tuning.tres"
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

class FakeTarget extends Node:
	var calls: Array = []

	func take_hit(damage: int, kind: String, source: Node = null, knockback: float = 0.0) -> void:
		calls.append([damage, kind, source, knockback])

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

	func register_hit(_target: Node) -> bool:
		return true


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
	assert_true(hitbox.register_hit(target), "首次命中记账")
	assert_false(hitbox.register_hit(target), "同一次挥击重复命中被拒")
	hitbox.reset_swing()
	assert_true(hitbox.register_hit(target), "reset_swing 后可再次命中")


func test_player_take_hit_clears_buffer_and_is_invulnerable() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var tuning: Resource = load(PLAYER_TUNING)
	var hurt_stun: float = float(tuning.get("hurt_stun"))
	player.set("_buffer_timer", 0.1)
	player.set("_land_timer", 0.08)
	player.call("take_hit", 18, "horizontal")
	assert_almost_eq(float(player.get("_buffer_timer")), 0.0, 0.0001, "受击清跳跃缓冲")
	assert_almost_eq(float(player.get("_land_timer")), 0.0, 0.0001, "受击打断 land")
	assert_almost_eq(float(player.get("_hurt_timer")), hurt_stun, 0.0001, "hurt 时长来自 .tres")
	var health: Node = player.get("_health")
	assert_eq(health.call("current_hp"), 82, "受击 100→82")
	player.call("take_hit", 18, "horizontal")
	assert_eq(health.call("current_hp"), 82, "无敌期第二次受击不扣血")


func test_player_take_hit_rejects_invalid_kind() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var health: Node = player.get("_health")
	player.call("take_hit", 18, "horizonal")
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
