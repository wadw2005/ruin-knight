extends GutTest
## C06 伤害截断（M3 批 2，D3）：actual = int(damage × block_damage_mult)，floor。
## 调 HealthComponent 生产函数，倍率从 data/player_tuning.tres 读，不在测试里复刻公式。

const HealthComponent = preload("res://scripts/components/health_component.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const PLAYER_TUNING: String = "res://data/player_tuning.tres"


## 弹反窗口帧边界（D3）：0.15s = 9 帧 @60fps。第 8/9 帧判弹反（含等号），第 10 帧判普通格挡。
func _frame(sec: float) -> float:
	return sec / 60.0


func _mult() -> float:
	var tuning = load(PLAYER_TUNING)
	assert_not_null(tuning, "player_tuning 可加载")
	return tuning.block_damage_mult


func test_block_damage_truncates_18_to_3() -> void:
	assert_eq(HealthComponent.reduce_damage(18, _mult()), 3, "18×0.20=3.6→3")


func test_block_damage_truncates_22_to_4() -> void:
	assert_eq(HealthComponent.reduce_damage(22, _mult()), 4, "22×0.20=4.4→4")


func test_block_damage_truncates_26_to_5() -> void:
	assert_eq(HealthComponent.reduce_damage(26, _mult()), 5, "26×0.20=5.2→5")


func test_parry_window_frame_8() -> void:
	assert_true(CombatConsts.parry_window_active(_frame(8.0), 0.15), "第 8 帧仍判弹反")


func test_parry_window_frame_9() -> void:
	assert_true(CombatConsts.parry_window_active(_frame(9.0), 0.15), "第 9 帧含等号仍判弹反")


func test_parry_window_frame_10() -> void:
	assert_false(CombatConsts.parry_window_active(_frame(10.0), 0.15), "第 10 帧出窗判格挡")
