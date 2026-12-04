extends GutTest
## M3 批 6 修：苔甲卫敌人桩的出招门（M3-25 0 血不回招；M3-26 A1 受击硬直 0.12 s）。
## 数值从 data/enemies/mossguard_stats.tres 与 data/player_tuning.tres（弹反硬直）读，测试内不复制常量。

const MossguardEnemyScript = preload("res://scripts/enemies/mossguard_enemy.gd")
const MOSSGUARD_STATS: String = "res://data/enemies/mossguard_stats.tres"
const PLAYER_TUNING_DATA = preload("res://data/player_tuning.tres")

var _stats: Resource


func before_each() -> void:
	_stats = load(MOSSGUARD_STATS)


func _spawn() -> Node:
	var enemy: Node = MossguardEnemyScript.new()
	enemy.stats = _stats
	add_child_autofree(enemy)
	return enemy


func _live_count(enemy: Node) -> int:
	return (enemy.get("_live_hitboxes") as Array).size()


func _stagger(enemy: Node) -> float:
	return float(enemy.get("_stagger_remaining"))


func test_dead_enemy_cannot_attack() -> void:
	var enemy: Node = _spawn()
	var health: Node = enemy.get("_health")
	var lethal: int = int(_stats.get("max_hp"))
	assert_true(bool(enemy.call("take_hit", lethal, "horizontal")), "按 max_hp 打成 0 血")
	assert_eq(int(health.call("current_hp")), 0, "血量归零")
	## 先清掉受击硬直，把“0 血”这一条门单独隔离出来（否则两条门同时成立，测不出 R1）
	enemy.call("_physics_process", 0.2)
	assert_almost_eq(_stagger(enemy), 0.0, 0.0001, "硬直已走完")
	assert_null(enemy.call("sweep"), "0 血横扫不出")
	assert_null(enemy.call("shockwave"), "0 血震波不出")
	assert_null(enemy.call("stone"), "0 血石弹不出")
	assert_eq(_live_count(enemy), 0, "0 血不生成判定框")


func test_hurt_stun_blocks_attacks_until_elapsed() -> void:
	var enemy: Node = _spawn()
	var chip: int = int(_stats.get("sweep_damage"))
	assert_true(bool(enemy.call("take_hit", chip, "horizontal")), "非致命命中")
	var stun: float = float(_stats.get("hurt_stun"))
	assert_almost_eq(_stagger(enemy), stun, 0.0001, "硬直 = .tres hurt_stun")
	assert_null(enemy.call("sweep"), "硬直内横扫不出")
	assert_null(enemy.call("shockwave"), "硬直内震波不出")
	assert_null(enemy.call("stone"), "硬直内石弹不出")
	assert_eq(_live_count(enemy), 0, "硬直内不生成判定框")
	enemy.call("_physics_process", stun - 0.01)
	assert_null(enemy.call("sweep"), "差 0.01 s 仍不出招")
	enemy.call("_physics_process", 0.02)
	assert_not_null(enemy.call("sweep"), "硬直结束可出招")
	assert_eq(_live_count(enemy), 1, "出招生成一个判定框")


func test_hurt_stun_keeps_longer_parry_stagger() -> void:
	var enemy: Node = _spawn()
	var parry_stagger: float = float(PLAYER_TUNING_DATA.parry_stagger)
	var chip: int = int(_stats.get("sweep_damage"))
	enemy.call("stagger", parry_stagger)
	assert_true(bool(enemy.call("take_hit", chip, "horizontal")), "硬直内仍可扣血")
	assert_almost_eq(_stagger(enemy), parry_stagger, 0.0001, "取较长者，不被 hurt_stun 覆盖")
