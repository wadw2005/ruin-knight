extends GutTest
## 批 5 GUT 数据契约断言（t72，33 §7.9②）：
## ①A1 敌人桩数值单一真源声明（data/enemies/mossguard_stats.tres，M3 交付前为合同级断言）
## ②玩家 tuning 关键值来自 data/player_tuning.tres（missing_fields + 值断言 + 弹反窗口合同声明）
## ①M4 批 3：苔鸦数据表 20 字段全部来自 data/enemies/moss_crow_stats.tres。
func test_moss_crow_stats_values_follow_data() -> void:
	assert_true(ResourceLoader.exists(MOSS_CROW_STATS), "moss_crow_stats.tres 已交付")
	var stats = load(MOSS_CROW_STATS)
	assert_not_null(stats, "moss_crow_stats 可加载")
	assert_eq(MossCrowStatsScript.FIELDS.size(), 20, "FIELDS 数量 = 20（数据 9 + kind 1 + 时序 6 + 几何 4）")
	assert_eq(stats.max_hp, 20, "max_hp 数据值 20（GDD:565）")
	assert_eq(stats.hurtbox_size, Vector2i(12, 10), "hurtbox_size = 12×10（GDD §2.6）")
	assert_eq(stats.hurtbox_offset, Vector2i(0, 0), "hurtbox_offset = (0,0)（锚点=中心）")
	assert_eq(stats.hover_height, 64, "hover_height 数据值 64 px（8A-FIX）")
	assert_eq(stats.hover_amplitude, 8, "hover_amplitude 数据值 8 px")
	assert_almost_eq(stats.hover_s, 1.60, 0.0001, "hover_s 数据值 1.60 s")
	assert_eq(stats.detect_range, Vector2i(120, 96), "detect_range = 120×96（y=96 覆盖悬停最低点 72 px）")
	assert_almost_eq(stats.telegraph_s, 0.40, 0.0001, "telegraph_s 数据值 0.40 s")
	assert_eq(stats.telegraph_sink, 4, "telegraph_sink 数据值 4 px")
	assert_almost_eq(stats.dive_speed, 180.0, 0.0001, "dive_speed 数据值 180 px/s")
	assert_eq(stats.dive_angle_deg, 45, "dive_angle_deg 数据值 45°")
	assert_almost_eq(stats.dive_s, 0.35, 0.0001, "dive_s 数据值 0.35 s")
	assert_eq(stats.dive_damage, 10, "dive_damage 数据值 10")
	assert_eq(stats.dive_kind, "vertical", "dive_kind = vertical（不可格挡/不可弹反）")
	assert_eq(stats.dive_hitbox_size, Vector2i(12, 10), "dive_hitbox_size = 12×10")
	assert_eq(stats.dive_max_distance, 96, "dive_max_distance 数据值 96 px")
	assert_almost_eq(stats.climb_s, 0.50, 0.0001, "climb_s 数据值 0.50 s")
	assert_almost_eq(stats.cooldown_s, 2.00, 0.0001, "cooldown_s 数据值 2.00 s")
	assert_almost_eq(stats.hurt_stun, 0.15, 0.0001, "hurt_stun 数据值 0.15 s")
	assert_eq(stats.stagger_sink, 6, "stagger_sink 数据值 6 px")
	assert_eq(stats.missing_fields().size(), 0, "20 字段全齐")


## ①M4 批 3：苔鸦 kind 白名单与零偏移语义（与另两敌同一判据）。
func test_moss_crow_kind_whitelist_and_zero_offset() -> void:
	var stats: MossCrowStatsScript = MossCrowStatsScript.new()
	stats.dive_kind = "verticall"
	assert_true(stats.missing_fields().has("dive_kind"), "拼写错误 verticall 被判缺")
	stats.dive_kind = "vertical"
	stats.hurtbox_offset = Vector2i.ZERO
	assert_false(stats.missing_fields().has("hurtbox_offset"), "合法 (0,0) 偏移不被判缺")
	stats.hurtbox_size = Vector2i.ZERO
	assert_true(stats.missing_fields().has("hurtbox_size"), "零尺寸受击框仍被判缺")


## ③anim_table 结构有效（条目数下限 + 全量坏条目扫描）
## ④golden 基线元数据（captured_commit/captured_at/scenes=19/art_full）
## ⑤gut_runner [gut] 计数行格式（fail>0 或 0 用例判退）。
## 断言必须跟随数据：本文件是合同守护者，期望值来自 tracked 文档声明；
## 游戏脚本（scripts/）零硬编码由 tools/check_data_contract.py 把关，不在本文件职责内。

const DOC_OPEN_ITEMS: String = "res://docs/open_items.md"
const DOC_BACKLOG: String = "res://docs/backlog.md"
const PLAYER_TUNING: String = "res://data/player_tuning.tres"
const ANIM_TABLE: String = "res://data/anim_table.tres"
const MOSSGUARD_STATS: String = "res://data/enemies/mossguard_stats.tres"
const WEEPING_IDOL_STATS: String = "res://data/enemies/weeping_idol_stats.tres"
const MOSS_CROW_STATS: String = "res://data/enemies/moss_crow_stats.tres"
const GOLDEN_JSON: String = "res://tests/golden/scene_metrics.json"
const GUT_RUNNER: String = "res://tests/gut_runner.gd"
## 字段清单唯一来源：断言文案用 FIELDS.size()，不在测试里复制字段数
const PlayerTuningScript = preload("res://scripts/resources/player_tuning.gd")
## 敌人桩字段清单唯一来源（M3 批 2 交付）：断言文案用 FIELDS.size()，不在测试里复制字段数
const MossguardStatsScript = preload("res://scripts/resources/mossguard_stats.gd")
## 泣石像字段清单唯一来源（M4 批 2 交付）：FIELDS=18，断言文案同样用 FIELDS.size()
const WeepingIdolStatsScript = preload("res://scripts/resources/weeping_idol_stats.gd")
## 苔鸦字段清单唯一来源（M4 批 3 交付）：FIELDS=20
const MossCrowStatsScript = preload("res://scripts/resources/moss_crow_stats.gd")
## 回血泉道具契约（M4 批 4）：heal 行为进白名单，used_modulate 由 .tres 提供。
const PropDefScript = preload("res://scripts/resources/prop_def.gd")
## 关卡段/布局字段清单（M4 批 8A）：崩台三字段默认必须是空值。
const LevelSegmentScript = preload("res://scripts/resources/level_segment.gd")
const LevelLayoutScript = preload("res://scripts/resources/level_layout.gd")
const L2_LAYOUT: String = "res://data/levels/l2_layout.tres"

## 在 tracked 文档里找含 marker 的表格行（begins_with("| ")）。
func _table_row_line(doc_path: String, marker: String) -> String:
	assert_true(FileAccess.file_exists(doc_path), "%s 存在" % doc_path)
	var text: String = FileAccess.get_file_as_string(doc_path)
	for line: String in text.split("\n"):
		if line.begins_with("| ") and marker in line:
			return line
	return ""

## ①A1 合同行声明敌人桩数据源路径与五个数值（测试即合同守护者，期望值=合同值）。
func test_mossguard_stats_contract_declared() -> void:
	var row: String = _table_row_line(DOC_OPEN_ITEMS, "A1")
	assert_ne(row, "", "open_items 存在 A1 行")
	assert_true("data/enemies/mossguard_stats.tres" in row, "A1 行声明敌人桩数值单一真源路径")
	var rx: RegEx = RegEx.create_from_string("([a-z_]+)=(\\d+(?:\\.\\d+)?)")
	var found: Dictionary = {}
	for m: RegExMatch in rx.search_all(row):
		found[m.get_string(1)] = float(m.get_string(2))
	assert_eq(found.get("max_hp"), 40.0, "max_hp 合同值 40")
	assert_eq(found.get("sweep_damage"), 18.0, "sweep_damage 合同值 18")
	assert_eq(found.get("sweep_windup"), 0.55, "sweep_windup 合同值 0.55")
	assert_eq(found.get("shockwave_damage"), 20.0, "shockwave_damage 合同值 20")
	assert_eq(found.get("stone_damage"), 12.0, "stone_damage 合同值 12")
	assert_eq(found.get("hurt_stun"), 0.12, "hurt_stun 合同值 0.12")
	assert_eq(found.get("knockback"), 40.0, "knockback 合同值 40")

## ①哨兵已交付（M3 批 2，批 6 扩到 21 字段）：tres 存在且字段与 A1 合同值等价（load 后断言，防只判存在）。
func test_mossguard_stats_values_follow_data() -> void:
	assert_true(ResourceLoader.exists(MOSSGUARD_STATS), "mossguard_stats.tres 已交付")
	var stats = load(MOSSGUARD_STATS)
	assert_not_null(stats, "mossguard_stats 可加载")
	assert_eq(MossguardStatsScript.FIELDS.size(), 33, "FIELDS 数量 = 33（15 数值 + 3 kind + 5 时序 + 10 几何）")
	assert_eq(stats.max_hp, 40, "max_hp 数据值 40")
	assert_eq(stats.sweep_damage, 18, "sweep_damage 数据值 18")
	assert_almost_eq(stats.sweep_windup, 0.55, 0.0001, "sweep_windup 数据值 0.55 s")
	assert_eq(stats.sweep_kind, "horizontal", "sweep_kind = horizontal（可格挡可弹反）")
	assert_eq(stats.shockwave_damage, 20, "shockwave_damage 数据值 20")
	assert_eq(stats.shockwave_kind, "vertical", "shockwave_kind = vertical（不可格挡/不可弹反）")
	assert_eq(stats.stone_damage, 12, "stone_damage 数据值 12")
	assert_eq(stats.stone_kind, "projectile", "stone_kind = projectile（不可格挡/不可弹反）")
	assert_almost_eq(stats.hurt_stun, 0.12, 0.0001, "hurt_stun 数据值 0.12 s")
	assert_almost_eq(stats.knockback, 40.0, 0.0001, "knockback 数据值 40 px/s")
	assert_eq(stats.hurtbox_size, Vector2i(16, 22), "hurtbox_size = 16×22（GDD §2.6）")
	assert_eq(stats.hurtbox_offset, Vector2i(0, -11), "hurtbox_offset = (0,-11)（GDD §2.6）")
	## 三招判定盒（M3 批 6 D6-1）：尺寸取自 GDD 注释，offset/active 为 M3 暂定值
	assert_eq(stats.sweep_hitbox_size, Vector2i(26, 20), "sweep_hitbox_size = 26×20")
	assert_eq(stats.sweep_hitbox_offset, Vector2i(13, -10), "sweep_hitbox_offset = (13,-10)（GDD:238 前向 13 px）")
	assert_almost_eq(stats.sweep_active_s, 0.12, 0.0001, "sweep_active_s = 0.12 s（GDD:225）")
	assert_between(stats.sweep_recover, 0.30, 0.40, "sweep_recover 0.30–0.40 s（8A-FIX 实玩调优）")
	assert_eq(stats.shockwave_hitbox_size, Vector2i(48, 24), "shockwave_hitbox_size = 48×24")
	assert_eq(stats.shockwave_hitbox_offset, Vector2i(0, -12), "shockwave_hitbox_offset = (0,-12)（M3 暂定）")
	assert_almost_eq(stats.shockwave_active_s, 0.15, 0.0001, "shockwave_active_s = 0.15 s（M3 暂定）")
	assert_eq(stats.stone_hitbox_size, Vector2i(6, 6), "stone_hitbox_size = 6×6")
	assert_eq(stats.stone_hitbox_offset, Vector2i(0, -8), "stone_hitbox_offset = (0,-8)（M3 暂定）")
	assert_almost_eq(stats.stone_active_s, 0.20, 0.0001, "stone_active_s = 0.20 s（M3 暂定）")
	## AI 状态机参数（M4 批 1）：全部来自 GDD §4.1 状态机/参数表，脚本零硬编码
	assert_between(stats.patrol_speed, 20.0, 36.0, "patrol_speed 20–36 px/s（8A-FIX 范围）")
	assert_almost_eq(stats.patrol_range, 64.0, 0.0001, "patrol_range = 64 px（GDD:221）")
	assert_almost_eq(stats.alert_duration, 0.30, 0.0001, "alert_duration = 0.30 s（GDD:222）")
	assert_between(stats.detect_range, 80.0, 120.0, "detect_range 80–120 px（8A-FIX 范围）")
	assert_almost_eq(stats.lose_range, 200.0, 0.0001, "lose_range = 200 px（GDD:235）")
	assert_almost_eq(stats.chase_speed, 46.0, 0.0001, "chase_speed = 46 px/s（GDD:223/234）")
	assert_eq(stats.attack_range, Vector2i(26, 16), "attack_range = 26×16 px（GDD:223/236）")
	assert_between(stats.attack_cooldown, 1.00, 2.00, "attack_cooldown 1.00–2.00 s（8A-FIX 范围）")
	assert_eq(stats.stagger_hits, 3, "stagger_hits = 3（GDD:227 三段以上）")
	assert_almost_eq(stats.stagger_duration, 0.40, 0.0001, "stagger_duration = 0.40 s（GDD:227）")
	assert_eq(stats.body_size, Vector2i(14, 20), "body_size = 14×20 px（GDD:134）")
	assert_eq(stats.missing_fields().size(), 0, "missing_fields 为空（33 字段全齐）")

## ②玩家 tuning 数据完整：tres 可加载且 missing_fields() 为空（FIELDS 全部非零）。
func test_player_tuning_loads_complete() -> void:
	assert_true(ResourceLoader.exists(PLAYER_TUNING), "player_tuning.tres 存在")
	var tuning = load(PLAYER_TUNING)
	assert_not_null(tuning, "player_tuning 可加载")
	var missing: PackedStringArray = tuning.missing_fields()
	assert_eq(missing.size(), 0, "%d 字段全非零，缺字段：" % PlayerTuningScript.FIELDS.size() + str(missing))

## ②玩家 tuning 关键值跟随数据（期望值=docs/specs/player-movement.md 规格值，脚本零硬编码）。
func test_player_tuning_values_follow_data() -> void:
	var tuning = load(PLAYER_TUNING)
	assert_not_null(tuning, "player_tuning 可加载")
	assert_eq(tuning.max_speed, 90.0, "max_speed 数据值 90 px/s")
	assert_eq(tuning.jump_height, 56.0, "jump_height 数据值 56 px")
	assert_eq(tuning.time_to_apex, 0.35, "time_to_apex 数据值 0.35 s")
	assert_eq(tuning.coyote_time, 0.1, "coyote_time 数据值 0.1 s")
	assert_almost_eq(tuning.get_jump_velocity(), 320.0, 0.001, "起跳初速度=2×56/0.35=320（推导自数据）")

## ②弹反窗口：合同行仍在，且 data 落点已存在（M3 唯一真源）。
func test_parry_window_contract_declared() -> void:
	var row: String = _table_row_line(DOC_BACKLOG, "RK-028")
	assert_ne(row, "", "backlog 存在 RK-028 行")
	assert_true("窗口 0.15" in row, "RK-028 声明弹反窗口 0.15 s")
	var tuning = load(PLAYER_TUNING)
	assert_not_null(tuning, "player_tuning 可加载")
	assert_almost_eq(tuning.parry_window, 0.15, 0.0001, "parry_window 数据值 0.15 s")

## ②玩家战斗字段值跟随数据（M3 批 1 新增 10 字段 + 批 2 修 2 个受击框字段，防止只断言 parry_window）。
func test_player_combat_values_follow_data() -> void:
	var tuning = load(PLAYER_TUNING)
	assert_not_null(tuning, "player_tuning 可加载")
	assert_eq(PlayerTuningScript.FIELDS.size(), 29, "FIELDS 数量 = 29（14 移动 + 12 战斗/受击 + 2 重生 + 1 死亡演出）")
	assert_eq(tuning.max_hp, 100, "max_hp 数据值 100")
	assert_almost_eq(tuning.hurt_invuln, 0.90, 0.0001, "hurt_invuln 数据值 0.90 s")
	assert_almost_eq(tuning.hurt_stun, 0.22, 0.0001, "hurt_stun 数据值 0.22 s")
	assert_almost_eq(tuning.block_damage_mult, 0.20, 0.0001, "block_damage_mult 数据值 0.20")
	assert_almost_eq(tuning.block_hitstun, 0.18, 0.0001, "block_hitstun 数据值 0.18 s")
	assert_almost_eq(tuning.block_knockback, 60.0, 0.001, "block_knockback 数据值 60 px/s")
	assert_almost_eq(tuning.parry_window, 0.15, 0.0001, "parry_window 数据值 0.15 s")
	assert_almost_eq(tuning.parry_recover, 0.10, 0.0001, "parry_recover 数据值 0.10 s")
	assert_almost_eq(tuning.parry_stagger, 1.10, 0.0001, "parry_stagger 数据值 1.10 s")
	assert_almost_eq(tuning.land_duration, 0.08, 0.0001, "land_duration 数据值 0.08 s")
	assert_eq(tuning.hurtbox_size, Vector2(10, 16), "hurtbox_size = 10×16（GDD §2.6）")
	assert_eq(tuning.hurtbox_offset, Vector2(0, -8), "hurtbox_offset = (0,-8)（GDD §2.6）")
	assert_almost_eq(tuning.respawn_delay, 1.2, 0.0001, "respawn_delay 数据值 1.2 s（M4 批 4）")
	assert_almost_eq(tuning.respawn_invuln, 1.0, 0.0001, "respawn_invuln 数据值 1.0 s（M4 批 4）")
	assert_almost_eq(tuning.death_fade_duration, 0.70, 0.0001, "death_fade_duration 数据值 0.70 s（M4 批 5B）")
	assert_almost_eq(tuning.respawn_delay - tuning.death_fade_duration, 0.50, 0.0001, "倒地 death 4f@8=0.50 s 后开始淡出")


## ①kind 白名单与 (0,0) 偏移：拼写错误必须判缺，合法零偏移不得误判。
func test_mossguard_kind_whitelist_and_zero_offset() -> void:
	var stats: MossguardStatsScript = MossguardStatsScript.new()
	stats.sweep_kind = "horizonal"
	assert_true(stats.missing_fields().has("sweep_kind"), "拼写错误 horizonal 被判缺")
	stats.hurtbox_offset = Vector2i.ZERO
	assert_false(stats.missing_fields().has("hurtbox_offset"), "合法 (0,0) 偏移不被判缺")


## ①M4 批 2：泣石像数据表 18 字段全部来自 data/enemies/weeping_idol_stats.tres。
func test_weeping_idol_stats_values_follow_data() -> void:
	assert_true(ResourceLoader.exists(WEEPING_IDOL_STATS), "weeping_idol_stats.tres 已交付")
	var stats = load(WEEPING_IDOL_STATS)
	assert_not_null(stats, "weeping_idol_stats 可加载")
	assert_eq(WeepingIdolStatsScript.FIELDS.size(), 18, "FIELDS 数量 = 18（数据 6 + kind 1 + 时序 6 + 几何 5）")
	assert_eq(stats.max_hp, 25, "max_hp 数据值 25")
	assert_eq(stats.hurtbox_size, Vector2i(14, 18), "hurtbox_size = 14×18（GDD §4.2）")
	assert_eq(stats.hurtbox_offset, Vector2i(0, -9), "hurtbox_offset = (0,-9)")
	assert_eq(stats.body_size, Vector2i(14, 18), "body_size = 14×18")
	assert_eq(stats.detect_range, Vector2i(140, 48), "detect_range = 140×48")
	assert_almost_eq(stats.charge_s, 0.70, 0.0001, "charge_s 数据值 0.70 s")
	assert_almost_eq(stats.fire_s, 0.10, 0.0001, "fire_s 数据值 0.10 s")
	assert_almost_eq(stats.recover_s, 0.35, 0.0001, "recover_s 数据值 0.35 s")
	assert_almost_eq(stats.cooldown_s, 1.60, 0.0001, "cooldown_s 数据值 1.60 s")
	assert_almost_eq(stats.shatter_s, 0.80, 0.0001, "shatter_s 数据值 0.80 s")
	assert_almost_eq(stats.hurt_stun, 0.12, 0.0001, "hurt_stun 数据值 0.12 s")
	assert_eq(stats.stone_damage, 12, "stone_damage 数据值 12")
	assert_eq(stats.stone_kind, "projectile", "stone_kind = projectile（不可格挡/不可弹反）")
	assert_eq(stats.stone_size, Vector2i(6, 6), "stone_size = 6×6")
	assert_almost_eq(stats.stone_speed, 150.0, 0.0001, "stone_speed 数据值 150 px/s")
	assert_almost_eq(stats.stone_flight_s, 0.90, 0.0001, "stone_flight_s 数据值 0.90 s")
	assert_almost_eq(stats.stone_arc_height, 24.0, 0.0001, "stone_arc_height 数据值 24 px")
	assert_eq(stats.stone_max, 2, "stone_max 数据值 2")
	assert_eq(stats.missing_fields().size(), 0, "18 字段全齐")


## ①M4 批 2：泣石像 kind 白名单与零偏移语义（与苔甲卫同一判据）。
func test_weeping_idol_kind_whitelist_and_zero_offset() -> void:
	var stats: WeepingIdolStatsScript = WeepingIdolStatsScript.new()
	stats.stone_kind = "projectle"
	assert_true(stats.missing_fields().has("stone_kind"), "拼写错误 projectle 被判缺")
	stats.stone_kind = "projectile"
	stats.hurtbox_offset = Vector2i.ZERO
	assert_false(stats.missing_fields().has("hurtbox_offset"), "合法 (0,0) 偏移不被判缺")


## ①M4 批 4：回血泉道具契约（behavior 白名单 + used_modulate 数据化）。
func test_heal_spring_prop_contract() -> void:
	assert_true(PropDefScript.BEHAVIORS.has("heal"), "prop_def BEHAVIORS 含 heal（M4 批 4 新增）")
	var def: PropDefScript = PropDefScript.new()
	def.behavior = "heal"
	assert_true(def.is_known_behavior(), "is_known_behavior() 认 heal")
	var prop = load("res://data/props/heal_fountain.tres")
	assert_not_null(prop, "heal_fountain.tres 可加载")
	assert_eq(prop.behavior, "heal", "behavior=heal")
	assert_eq(prop.used_modulate, Color(0.42, 0.42, 0.5, 1.0), "used_modulate 落数据（约 45% 亮度）")
	assert_eq(prop.missing_fields().size(), 0, "heal 分支缺字段为空")
	prop.used_modulate = Color(0, 0, 0, 0)
	assert_true(prop.missing_fields().has("used_modulate"), "used_modulate 全透明被判缺（heal 必填）")


## ③anim_table 结构有效：条目数下限（当前 57）+ 全量坏条目扫描（state 空/frames<1/fps<=0）。
func test_anim_table_structure_valid() -> void:
	assert_true(ResourceLoader.exists(ANIM_TABLE), "anim_table.tres 存在")
	var table = load(ANIM_TABLE)
	assert_not_null(table, "anim_table 可加载")
	var entries: Array = table.entries
	assert_true(entries.size() >= 50, "条目数下限 50（当前 %d）" % entries.size())
	var bad: int = 0
	for e in entries:
		if e.state.is_empty() or e.frames < 1 or e.fps <= 0.0:
			bad += 1
	assert_eq(bad, 0, "坏条目数（state 空/frames<1/fps<=0）为 0")

## ④golden 基线元数据（tests/golden/scene_metrics.json）。
func test_golden_baseline_metadata() -> void:
	assert_true(FileAccess.file_exists(GOLDEN_JSON), "scene_metrics.json 存在")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_JSON))
	assert_not_null(parsed, "golden json 可解析")
	assert_ne(str(parsed.get("captured_commit", "")), "", "captured_commit 非空")
	assert_ne(str(parsed.get("captured_at", "")), "", "captured_at 非空")
	var scenes: Dictionary = parsed.get("scenes", {})
	assert_eq(scenes.size(), 19, "golden 场景数 = 19")
	var art_full_hits: int = 0
	for key: String in scenes.keys():
		if key.ends_with("/art_full_test.tscn"):
			art_full_hits += 1
	assert_eq(art_full_hits, 1, "golden 含 art_full 窗口采集场景（art_full_test.tscn）")

## ⑤gut_runner [gut] 计数行格式与判退逻辑。
func test_gut_runner_count_line_format() -> void:
	assert_true(FileAccess.file_exists(GUT_RUNNER), "gut_runner.gd 存在")
	var text: String = FileAccess.get_file_as_string(GUT_RUNNER)
	assert_true("[gut] pass=%d fail=%d" in text, "runner 打印 [gut] pass/fail 计数行")
	assert_true("fail_count > 0" in text and "pass_count == 0" in text, "fail>0 或 0 用例 → exit 1")

## ①M4 批 8A：L2 布局/崩台数据契约（17 segments/10 zones/24 props + 三字段落数据）。
func test_l2_layout_and_collapse_contract() -> void:
	var seg: LevelSegmentScript = LevelSegmentScript.new()
	assert_false(seg.collapse, "LevelSegment.collapse 默认 false（普通段旧行为）")
	assert_almost_eq(seg.collapse_delay, 0.0, 0.0001, "collapse_delay 默认 0，不写死 0.60")
	assert_almost_eq(seg.collapse_reset_delay, 0.0, 0.0001, "collapse_reset_delay 默认 0，不写死 2.00")

	assert_true(ResourceLoader.exists(L2_LAYOUT), "l2_layout.tres 已交付")
	var layout: LevelLayoutScript = load(L2_LAYOUT)
	assert_not_null(layout, "l2_layout 可加载")
	assert_almost_eq(layout.level_width, 4208.0, 0.0001, "level_width = 4208（16 网格终点）")
	assert_eq(layout.segments.size(), 17, "segments = 17")
	assert_eq(layout.zones.size(), 10, "zones = 10")
	assert_eq(layout.props.size(), 24, "props = 24（7 非敌 + 17 敌）")

	var collapse_count: int = 0
	var grid_bad: int = 0
	for item: LevelSegmentScript in layout.segments:
		if item.collapse:
			collapse_count += 1
			assert_between(item.collapse_delay, 0.45, 0.75, "崩台 collapse_delay 0.45–0.75 s（8A-FIX 范围）")
			assert_between(item.collapse_reset_delay, 1.50, 2.50, "崩台 collapse_reset_delay 1.50–2.50 s（8A-FIX 范围）")
		var x: float = item.rect.position.x
		var y: float = item.rect.position.y - 4.0
		var w: float = item.rect.size.x
		var h: float = item.rect.size.y
		if absf(x - roundf(x / 16.0) * 16.0) > 0.01 \
				or absf(y - roundf(y / 16.0) * 16.0) > 0.01 \
				or absf(w - roundf(w / 16.0) * 16.0) > 0.01 \
				or absf(h - roundf(h / 16.0) * 16.0) > 0.01:
			grid_bad += 1
	assert_eq(collapse_count, 4, "4 块崩台")
	assert_eq(grid_bad, 0, "全部 segments 按 16 px 网格对齐（y 以 4 为原点）")
