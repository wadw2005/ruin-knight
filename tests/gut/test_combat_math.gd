extends GutTest
## C06 伤害截断（M3 批 2，D3）：actual = int(damage × block_damage_mult)，floor。
## 调 HealthComponent 生产函数，倍率从 data/player_tuning.tres 读，不在测试里复刻公式。

const HealthComponent = preload("res://scripts/components/health_component.gd")
const CombatConsts = preload("res://scripts/shared/combat_consts.gd")
const PLAYER_TUNING: String = "res://data/player_tuning.tres"

## 连段窗口纯函数（M3 批 5，D3）：PlayerScript.in_combo_window 的 [active_end,
## active_end+combo_window] 含等号判定。不实例化玩家，直测 static 纯函数。
const PlayerScript = preload("res://scripts/player/player.gd")

## 连段/判定窗口数值一律从 data/weapon_rusted_blade.tres 读（M3 批 5 R1）：
## 只改 .tres 时断言自动跟随，不在测试里复刻 windup_s/active_s/combo_window。
const WEAPON: String = "res://data/weapon_rusted_blade.tres"

## 敌人招式时序纯函数（M3 批 6，A 方案）：MossguardEnemyScript.attack_phase 的
## 0=前摇 / 1=active / 2=后摇 / 3=结束 分段。时长从 data/enemies/mossguard_stats.tres 读。
const MossguardEnemyScript = preload("res://scripts/enemies/mossguard_enemy.gd")
const MOSSGUARD_STATS: String = "res://data/enemies/mossguard_stats.tres"


func _weapon() -> Resource:
	var w: Resource = load(WEAPON)
	assert_not_null(w, "weapon_rusted_blade 可加载")
	return w


func _step0() -> Resource:
	return _weapon().steps[0]


func _active_end() -> float:
	var step: Resource = _step0()
	return step.windup_s + step.active_s


func _combo_window() -> float:
	return _weapon().combo_window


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


func test_combo_window_inside_late() -> void:
	## 判定结束后 0.19 s（窗口内）可接下一段
	assert_true(PlayerScript.in_combo_window(_active_end() + 0.19, _active_end(), _combo_window()))


func test_combo_window_outside() -> void:
	## 判定结束后 0.21 s（超窗口）断连
	assert_false(PlayerScript.in_combo_window(_active_end() + 0.21, _active_end(), _combo_window()))


func test_combo_window_boundary_equal() -> void:
	## 窗口末帧（含等号）仍可接
	assert_true(PlayerScript.in_combo_window(_active_end() + _combo_window(), _active_end(), _combo_window()))


func test_combo_window_before_active_end() -> void:
	## active 结束前（前摇/判定期）不可接
	assert_false(PlayerScript.in_combo_window(_active_end() - 0.01, _active_end(), _combo_window()))


## active 判定窗口（M3 批 5 R8）：[windup, windup+active)，下沿含等号、上沿不含。
func test_active_window_before_windup() -> void:
	var step: Resource = _step0()
	assert_false(PlayerScript.is_active_window(step.windup_s - 0.01, step.windup_s, step.active_s), "前摇中不判")


func test_active_window_lower_edge() -> void:
	var step: Resource = _step0()
	assert_true(PlayerScript.is_active_window(step.windup_s, step.windup_s, step.active_s), "前摇结束当刻开判")


func test_active_window_inside() -> void:
	var step: Resource = _step0()
	assert_true(PlayerScript.is_active_window(step.windup_s + step.active_s * 0.5, step.windup_s, step.active_s), "窗内")


func test_active_window_upper_edge() -> void:
	var step: Resource = _step0()
	assert_false(PlayerScript.is_active_window(step.windup_s + step.active_s, step.windup_s, step.active_s), "active 结束帧即关（R6）")

## 敌人招式时序分段（M3 批 6）：下沿含等号进 active，active 结束当刻进后摇。
func test_mossguard_attack_phase_boundaries() -> void:
	var stats: Resource = load(MOSSGUARD_STATS)
	assert_not_null(stats, "mossguard_stats 可加载")
	if stats == null:
		return
	var windup: float = stats.sweep_windup
	var active: float = stats.sweep_active_s
	var recover: float = 0.10
	assert_eq(MossguardEnemyScript.attack_phase(0.0, windup, active, recover), 0, "起始 = 前摇")
	assert_eq(MossguardEnemyScript.attack_phase(windup - 0.01, windup, active, recover), 0, "前摇末仍 0")
	assert_eq(MossguardEnemyScript.attack_phase(windup, windup, active, recover), 1, "前摇结束当刻进 active")
	assert_eq(MossguardEnemyScript.attack_phase(windup + active * 0.5, windup, active, recover), 1, "active 中")
	assert_eq(MossguardEnemyScript.attack_phase(windup + active, windup, active, recover), 2, "active 结束当刻进后摇")
	assert_eq(MossguardEnemyScript.attack_phase(windup + active + recover, windup, active, recover), 3, "后摇结束 = 招式完")
