# BUG 已修总表档案（2026-11-28 批）

> 用途：承接 `docs/bugs.md` §2.2 的已修总表（24 行）。台账文件头规定正文 ≤320 非空行，2026-11-29 实测 338（超 18 行），按「超限先归档」把整表迁入，行序不变、内容不改。
> 迁入时点：HEAD `e055b3d`；触发 = 组 8 收尾复核（台账验收行见 `docs/supervision_ledger.md` §1 的 G8）。
> 本文件只追加、不改正文；表内「档案 §3.x」指 `docs/history/bugs-archive-2026-11-16.md`，「`docs/bugs.md` §3.x」指台账对应小节。
> 状态与编号的唯一权威仍是 `docs/bugs.md`（§2.1 未修 / §2.2 指针 / §3 详情）。
> **勘误（2026-11-29 加注）**：表内 `out/handoff/...`（C 批、F 批报告）是本机临时证据——`out/` 已 gitignore、不入库，新克隆上读不到；复跑以台账条目与提交哈希为准。行序与内容不改。

## 2.2 已修总表（2026-11-29 迁入；行序与迁入前一致）

| ID | 内容 | 提交 | 详情 |
|---|---|---|---|
| BUG-001..003, 005..013 | A 组门禁可信化（M2/M3 缺图即 FAIL、M10/M11 真判据、CI 全量、空集拦截、M5 按尺寸、`run_checks` 三态、生成器默认 dry-run、Q12 真分子、Q7 名单、日志格式、`SCAN_DIRS`、`tools.md` 口径） | `cbc522f` | 档案 §3.1 |
| BUG-031..036 | D 组文档对账（credits 已入库/未入库口径、`tools.md` 34 个全登记、audit 勘误 E1/E2、`verify_scene` 重写、backlog 58 项与 v1.20、GDD 行号 +10） | `c2110d5` | 档案 §3.6 |
| BUG-053..060 | A 组衍生（053/059 = 初判纠错；054 签核凭据、055 BLOCKED、056/057 勘误、058 版本、060 M12 证据路径） | `cbc522f` | 档案 §3.3 |
| BUG-072..075 | 门禁尾巴（backlog dry-run 两条命令、`--fast` 友好提示、constitution 9 项口令、`check_imports` 双向配对） | `cbc522f` | 档案 §3.3 |
| BUG-077..079, 086 | D 组衍生（3 处表格竖线转义、`§2.1`→`§2.4`、10 个 = 自动 8 + 护栏 2、字模字符集竖线） | `c2110d5` / `5c9ad69` | 档案 §3.6b |
| BUG-080..082, 084 | G 组（`PROP_Z=-1` 道具 z 序、通关即锁 + `Settlement` 结算 + 掉出界 `_keep_in_arena()`、`jump_meter` 注释、`[level] respawn`） | `5c9ad69` | 档案 §3.10 |
| BUG-004, 014..022, 085 | B 组数据契约（默认值清零 + `## @required` 契约 + 14 个 tuning 值/6+6 色/5 段/6 props 落盘 + 删快照 + Boss 16 条入 `anim_table` + `test_room` 读 layout 且坑改真坑 + 新增 `check_data_contract.py` 门禁） | `1b40afa` | `docs/bugs.md` §3.4 |
| BUG-097 | B 组补证 B-2a：`check_data_contract.py` 增 `--self-test`（7 例 `tempfile` fixture：S0 合法仓必绿、S1/S2/S3/S5 必红、S4 空目录 exit 2、S6 注释句里的 `@required` 不算标记）+ 台账命令块 + §9 寿命更新 | `8b533d5` | 档案 §3.15 |
| BUG-099 | B 组补证 B-2b：三个运行时探针固化成 `tests/data_contract_runtime_test.gd` + `scenes/tests/data_contract_runtime_test.tscn`（P1 检查点 light fps 守护 / P2 `test_room` 真坑 / P3 sprite_frames parity），12 项断言（BUG-100 后扩到 18）+ 三例反向注入 | `8b533d5` | 档案 §3.12 |
| BUG-098 | B 组补证 B-2c：档案 §3.11 原本只有「事实/修法/验收」，缺三类断言（正向/反向/引用）；`docs/fix_plan_all_bugs.md` §2 待修条数写 32（实测 24）、§3 对话 1 行未标 ✅ 与实际文件数 | `8b533d5` | 档案 §3.11 |
| BUG-100 | B 组衍生：坑是 `kind` 的一个值（`"pit"`），只有 `test_room` 认它，`graybox_level` 对所有 kind 无条件建碰撞 → 把 pit 写进任何 graybox 关卡就复刻 BUG-085；`debug_pit`/`debug_backdrop` 被门禁要求必填却只有 `test_room` 读 | `00f5d8d` | 档案 §3.13 |
| BUG-101 | 判据 B 用整行子串 `"@required" in 注释行` 判定必填标记 → 在注释里写「本字段不标 @required」就让 18 个段块报缺字段 `hole`（文档措辞能改坏门禁） | `d2c3a01` | 档案 §3.14 |
| BUG-042..052 | E 工具剩余：E1 `335c6ba` / `e6aa8f7` 收口门禁语义、生成器口径与仓库残留；E2 `09a0b21` 关闭 `recolor_tiles` 双槽（`ALLOWED_COLLAPSES` fail-closed、`--check` 改解码 RGBA 比较 `size`/`tobytes`）、`compose_bg_mid` 底板改 `build_bg_mid.build()` 现算 + `--check`、`hand_edits` 写前 `validate_ops`、`recover_ctex` 参数化 + `--self-test` | `335c6ba` / `e6aa8f7` / `09a0b21` | `docs/bugs.md` §3.7 |
| BUG-096, 102, 103, 108, 114, 115 | 组 7 六条：CI 注释改「8 项静态 + runtime_probes」并显式 `--skip-runtime`；`run_checks` 加 `--require-godot` 与 `user://` 写入失败的 `BLOCKED reason=user_write_denied`；`check_constitution` 删 `TUNING_SAVE` 白名单、改 snake_case 时间戳判据；golden 比对查未提交工作树（`--self-test` 21 例）；`sprite_frames` 写盘分支限域复测（8 个 `.tres`、`uid=` 52 行不变、SHA256 复原） | `e381ec0` | `docs/bugs.md` §3.7 |
| BUG-023..030, 083, 088, 089 | C 组运行时与 UI（检查点重生点初始化 / 面板空指针 / 武器层朝向 / 相机缺省改 0 / `zone_exited` 清零 / overlay 退场 / 检查点保序 / 测试数值改读 `data/` 且物理帧不 `free` / 相机先加抖动再取整 / 面板字段与布局 / 保存改写 `user://tuning/`） | `6dfdd0e` / `a7b72a2` | 提交 + `docs/bugs.md` §3.5（验收原文留档 `out/handoff/C-batch-report.md`，未入库） |
| BUG-104 | golden 基线绑定源版本并 fail-closed：`--write` 写 `captured_commit` / `captured_dirty` / `captured_at`，受监视路径脏即拒写；比对时 `captured_commit..HEAD` 出现受监视路径改动或缺字段 → `[stale]` exit 2（口径 2026-11-28 收窄为显式受监视路径，见 `docs/fix_strategy.md` §4 与 §12 第 11 条）；`--self-test` 13 例（含 `.uid` 必判过期；BUG-106 后扩到 16 例、E1 后 19 例、组 7 BUG-114 后 21 例）；重采 516 → 528 | `0b3c6c8` / `df0e0b4` / `b642406` | `docs/bugs.md` §3.8 |
| BUG-105 | `checkpoint_keep` 日志行加非数值判别键 `state=kept`，与 `goal_reached` 分属不同行标识 → 该行标识下的 `x`（goal 3150）恢复比对（改前它与 goal 撞标识、降级为 variable，断言静默失效） | `9b11c7a` | `docs/bugs.md` §3.8 |
| BUG-076, 087, 106, 107 | F 批测试判据与工具（FPS 双层阈值 / `feel_test` 坑底只画不建 / golden 行标识 allowlist + 消失成因 / 相机 ready 移到注入后）；golden 528 → 529 | `a8b3404` / `c3bc1de` | `docs/bugs.md` §3.8（验收原文 `out/handoff/F-batch-report.md`，未入库） |
| BUG-109 | 仓库卫生：`assets/sprites/boss/.gitkeep` 是旧路径空占位（0 B，Boss 素材实际在 `assets/sprites/enemies/boss/`）→ 用户授权后 `git rm` 该文件并删空目录；未改任何 PNG / `.import` / md5 | `b2bdcfb` | `docs/bugs.md` §3.7 |
| BUG-095 | 豁免表反向判据：`check_doc_refs.py` 删 `is_allowed()`，改 `match_allow()` 返回命中条目 + `used_allow` 逐条记账；遍历后 `allow - used_allow` 非空即指名红（exit 1），`--self-test` 4 → 5 例（新增「过期豁免必红」） | `e6aa8f7` | `docs/bugs.md` §3.7 + `docs/fix_strategy.md` §7.2.1 |
| BUG-110 | golden `--accept-disappeared` 场景粒度：支持场景限定键（`<scene>` + `<metric>=<cause>`，两者用竖线连接），同一指标可跨场景各记成因；旧 `<metric>=<cause>` 仅在「该指标只对应一个场景」时放行，多场景仍要求场景限定；`--self-test` 16 → 19 例（本条 +2，BUG-111 +1） | `e6aa8f7` | `docs/bugs.md` §3.7 + `tools/compare_golden.py` 用法行 |
| BUG-111 | 二次 `--write` 元数据：`capture_metadata(root, ignore=…)` 在算 `captured_dirty` 前排除基线目标路径；`--self-test` 增 `second_write_ignores_baseline`（两次写均 `captured_dirty=[]`） | `e6aa8f7` | `docs/bugs.md` §3.7 |
| BUG-112 | E1 衍生：FPS 允许集在运行时/合同测试仍有字面量副本。已把允许集下沉 `scripts/shared/anim_consts.gd:8`（唯一源），`scripts/player/player.gd:150` 改 `AnimConsts.FPS_ALLOWED.has(...)`，`tests/anim_contract_test.gd:90` 与 `tools/sprite_frames_builder.gd:94` 同源；`check_art_metrics.py` 增 `FPS_DEF_RE`/`FPS_LITERAL_RE`（换名复制也拦），`--self-test` 7/7 | `72dadea` | `docs/bugs.md` §3.7 |
| BUG-113 | E1 衍生：运行时武器条带宽缺整除判据。`scripts/player/player.gd:124-127` 在整数除法前判余数并 `push_error("[weapon] body_width_not_divisible …")`；`tests/anim_contract_test.gd:134` 加 `aud01_width_divisible` 合同断言；32/31 探针现出 3 条错误 | `72dadea` | `docs/bugs.md` §3.7 |

---

## 2.2b BUG-116（M3-PREP 收口，2026-12-01）

- 产生批次：M3-PREP（2026-11-30）。
- 现象：`tests/gut/` 下新增 GUT 用例后，`tools/compare_golden.py` 把 `tests/` 全部当受监视路径，默认比对报 `[stale]` exit 2；每加一个用例都要全量重采。
- 修法：`UNWATCHED_PREFIXES` 增 `tests/gut/`；`WATCHED_PREFIXES`、`UNWATCHED_SUFFIXES`、`source_problems()` 其余逻辑不动；`--self-test` 21→23。
- 验证：红 tests/gut/probe_tmp.gd（临时探针，验证后已删除）→ `[stale]` exit 2；绿同文件 → 19/539 PASS；负向 tests/other_tmp.gd（临时）仍 exit 2；`--self-test` 23/23。
- 代码提交：`ec30b3d`。
- 根因：④ 判据只覆盖一部分（`tests/` 整目录受监视，未区分不改变场景日志的 GUT 用例）。

## 2.2c BUG-117（M3-09 转正，2026-12-04）

- 产生批次：M3 批 2 修（2026-12-03）。
- 现象：hurt 期间落地时，`_post_move` 的落地沿仍按普通落地处理，`last_state` 从 hurt 被改写成 land，hurt 结束前状态被污染。
- 修法：`scripts/player/player.gd` 的 `_post_move` 落地沿增加 `_hurt_timer <= 0.0` 门；`take_hit()` 清 `_buffer_timer`，hurt 期间不消费缓冲、不设 `_land_timer`。
- 证据：批 2 修提交 `241e7ad`；处置与实跑记录见 `out/exec-m1m2-fix/M3-batch02-dev.md` §10.1/§10.3（该记录不在本条重跑）。
- 影响：批 4 迁移表仍须把 hurt/dead 的落地规则写死并加非法迁移用例。

## 2.2d BUG-118（M3-10 转正，2026-12-04）

- 产生批次：M3 批 2 衍生审计。
- 现象：HealthComponent.max_hp() 返回 _ready 缓存的 _max_hp；运行期替换 stats 后 max_hp 仍是旧值。
- 修法：新增 set_stats(new_stats: Resource) -> bool，抽 _apply_stats() 校验 max_hp/hurt_invuln；成功刷新 _max_hp/_invuln_time/_valid，hp 超新上限时 clamp，旧无敌超过新 hurt_invuln 时清零，max/hp 变化 emit health_changed；无效 stats 返回 false 并保留旧状态；直接赋值 stats 仍绕过缓存，注释已写明。
- 测试：GUT test_health_set_stats_clamps_and_preserves_on_invalid 覆盖 100→82、切 mossguard 后 max 40/hp clamp 40/旧无敌清零、无效 Resource 返回 false 且 max/hp 不变、切回 player max 100/hp 仍 40、heal 到 100。
- 提交：G2（本批）。
- 影响：M3 后换装/换配置须走 set_stats；GUT 之外暂无生产消费者。

## 2.2e BUG-119（M3-11 转正，2026-12-04）

- 产生批次：M3 批 2 衍生审计。
- 现象：Hurtbox 先 register_hit(target) 再 target.take_hit()；目标无敌/已死时该次挥击已记为命中，同一 active 窗口内无敌结束也不会再命中。
- 修法：Hitbox 新增 can_hit(target) 只读预检；Hurtbox 先 can_hit，take_hit 返回 true 后才 register_hit；Player.take_hit 改返回 bool，非法 kind/无敌/已死/0 伤害返回 false；hit_landed 只在真实命中后发一次。
- 测试：GUT test_hurtbox_retries_after_target_rejects 覆盖拒伤不记账、接受后重试记账、第三次 overlap 被 can_hit 挡住、hit_landed 只发一次；C04 探针 hp_chain=100,82,82,64 不变。
- 提交：G2（本批）。
- 影响：调用方若实现 take_hit 必须返回 bool；生产 Hitbox/Hurtbox 已一致，暂无其他调用点。


## 2.2f BUG-120（M3-14 转正，致命伤返回实际扣血，2026-12-05）

- 产生批次：M3 批 4 修复查（M3-14）。
- 现象：`HealthComponent.apply_damage()` 对致命伤返回完整 `actual`（如 1000）而非实际扣除量，调用方据此打伤害/击杀日志或做计数时数值失真（HP 5 被打 8 点伤显示 damage=8）。
- 处置（批 4）：返回实际扣血量 `min(actual, _hp)`，`damaged.amount` 同步为实际扣血。
- 证据：`tests/gut/test_combat_components.gd:80` `assert_eq(health.apply_damage(1000), 70, "致命伤返回实际扣血 70")`；`:81` 断言血量归零且不为负。
- 提交：`54a5501` fix(m3-batch04)。
- 影响：致死日志不再出现超额伤害数值。

## 2.2g BUG-121（M3-15 转正，死亡后 heal 拒回血，2026-12-05）

- 产生批次：M3 批 4 修复查（M3-15）。
- 现象：`HealthComponent.heal()` 在 `_hp == 0` 时仍可回血，死亡角色可被「治疗」复活，绕过死亡终态。
- 处置（批 4）：`heal()` 在 `_hp <= 0` 时拒绝；M4 重生走满血初始化，不复用 heal。
- 证据：`tests/gut/test_combat_components.gd:83-84` `health.heal(10)` 后 `current_hp() == 0`「死亡后不可治疗（M3-15）」。
- 提交：`54a5501` fix(m3-batch04)。
- 影响：死亡终态不可被治疗打穿。

## 2.2h BUG-122（M3-20 转正，2026-12-04）

- 产生批次：M3 批 4 修复查（2026-12-04，批 4 修第 3 轮审计）。
- 现象：致死时 `take_hit()` 与 `_resolve_block_hit()` 在打 hurt / block_hit 日志之前就 `return true`，死亡当次只剩 `[player] state event=enter state=dead` 与 `[player] combat event=dead` 两条纯字符串行——没有伤害数值与来源，试玩接入敌人后无法回溯"被什么打死、掉多少血"。
- 修法：`scripts/player/player.gd` 新增 `_print_lethal(damage, kind, source, guard)`；两条致死分支在 `_enter_dead()` 之前打印 `[player] combat event=lethal damage=… kind=… source=… guard=none 或 block`（guard=none 为裸伤、block 为格挡减伤后致死）；死亡主日志保持纯字符串，不新增指标。
- 测试：`out/scratch/batch4_regress.gd` 新增 R7 裸伤致死用例（换新玩家实例，因 reset_motion_state 不复活）；headless 实测 R5（格挡致命）输出 `damage=30 kind=horizontal guard=block`、R7 输出 `damage=8 kind=vertical guard=none`，14 例 `summary fails=0`；GUT 46 tests / 215 asserts 全绿；movement_test S10=0.067、L01/L02 PASS。
- 提交：批 4 修（本批）。
- 影响：golden 19 场景无命中，lethal 行不会被采集；未来 golden 若出现命中场景，此行为新指标，按 M3-13 走 `--accept-new`。

## 2.2i BUG-123（480/539 转正，2026-12-04）

- 产生批次：M3 批 1（ledger §3 双口径登记），批 5 出口前处置。
- 现象：台账同时记两套 golden 键数口径——CI 基线 480 键、本地 539 键、art_full 59 键只本地窗口采集；两套不相等，收口时无法判定哪套是权威。
- 处置（用户裁定转正，R2=A）：批 1 重采后旧口径已被取代。`py -3.12 tools/check_ci_baseline.py` 实跑 exit 0，输出「本地 559 键 / ci 500 键 / art_full 排除 59 键，ci ⊆ local 且 local−ci==art_full」，即 ci 是 local 的严格子集、差额恰为 art_full 59 键。台账 480/539 行改 closed（batch=BUG-123）。
- 编号说明：BUG-120/121 的回填段位原写作「§2.2g/§2.2h」，2026-12-05 批 9 收口按编号升序实际落在 §2.2f/§2.2g（BUG-120=§2.2f、BUG-121=§2.2g，原 §2.2f 即 BUG-122 改名 §2.2h），§2.2i 及以后不变；以本行为准。
- 提交：批 5（本批）。
- 影响：无 golden 改动；check_ci_baseline 为只读门禁，本次只改台账口径。

## 2.2j BUG-124（M3-24 转正，批5隐藏BUG，2026-12-04）

- 产生批次：M3 批 5（隐藏），批 6 内首次可触发并修复。
- 现象：玩家在 `area_entered` 回调栈内被击中时，`take_hit` → `_close_attack_hitbox()` 直接写 `_hitbox.monitorable` / `_hitbox_shape.disabled`，被引擎拒绝（ERROR「Function blocked during in/out signal」「Can't change this state while flushing queries」）→ 关刀被丢弃，被打断的挥击残留幽灵判定。combat_probe C04/C15/C16 共 4 次命中，实测 4 对 ERROR。
- 修法（批 6 第一步）：`scripts/player/player.gd` `_close_attack_hitbox()` 只置 `_hitbox_close_pending = true`；新增 `_apply_pending_hitbox_close()`（落盘 monitorable=false + shape.disabled=true）在 `_physics_process` 顶层调用（此时无 flush）；`_start_attack` 开头清 `_hitbox_close_pending = false` 取消残留排队。`tests/gut/test_combat_components.gd` 中断测试改为 `_apply_pending_hitbox_close()` 后断言。
- 测试：GUT 56 tests / 266 asserts / pass=266 fail=0；`scenes/tests/combat_probe.tscn` exit 0、`summary fails=0`、flush ERROR 清零；`out/scratch/b5_recheck_hitbox.gd` / `b5_round2.gd` 适配延迟关框语义后 PASS。
- 提交：批 6（本批）。
- 影响：关闭时机由「立即」变「下一物理帧顶」，幽灵窗口 ≤ 1 帧；`once_per_swing` 去重兜底同敌。无 golden 指标变化（关闭静默、无新日志；19 场景不触发打断路径）。

## 2.2k BUG-125（M3-23 转正，攻击判定跟随朝向，2026-12-04）

- 产生批次：M3 批 5（暴露），批 6 处置。
- 现象：`_handle_horizontal` 在攻击/弹反锁移动之前就更新 `_facing_left`，而攻击 Hitbox 的 offset 在 `_start_attack` 固化 → 挥击中途按反向键会把精灵翻过去、判定框仍留在原侧（「人朝左、刀朝右」）。
- 客户裁定（2026-12-04）：**攻击时判定跟随朝向**（不冻结朝向）。
- 修法：新增 `static func hitbox_offset_for(offset: Vector2i, facing_left: bool) -> Vector2`（朝左 x 取反、y 不变），`_start_attack` 与 `_update_attack_hitbox` 共用；后者每物理帧重算，翻向当帧起判定框镜像。
- 测试：GUT `test_attack_hitbox_offset_follows_facing`（偏移取 `data/weapon_rusted_blade.tres` 第 2 段，不在测试内复制几何）；combat_probe 新增 `C01F`（offset_x 9.0→-9.0、facing_left=true、仍处 attack）与 `C01L`（敌人置 −8，朝左三段 8/9/18）。
- 提交：批 6（本批）。
- 影响：无 golden 指标变化（判定几何不进日志）；攻击中反向键现在会改变命中侧，属裁定后的预期行为。

## 2.2l BUG-126（M3-25 转正，批 6 审计 R1，2026-12-04）

- 产生批次：M3 批 6（审计发现，批 6 修处置）。
- 现象：苔甲卫被打到 0 血后仍能出招。三招守卫只判 `_health == null or stats == null`，与血量无关；scratch 实测 mg_hp=0 后 `sweep()` 仍把玩家 100→82、并生成 2 个判定框。
- 可达性：M3 敌人桩无 AI、游戏内无自然致死源，实际不可达；但 C14 打完后敌人只剩 5 HP，边界随时会被下一步（M4 AI）踩到。
- 修法：抽出 `_can_attack() -> bool`（`_health != null and stats != null and _health.current_hp() > 0 and _stagger_remaining <= 0.0`），三招统一走该门；0 血返回 null，不生成判定框。
- 测试：新建 `tests/gut/test_mossguard_enemy.gd` —— 打死（40 点）后先 `_physics_process(0.2)` 清掉硬直，隔离「0 血」单条门，再断言三招均返回 null 且 `_live_hitboxes` 为空。
- 提交：批 6 修（本批）。
- 影响：无 golden 指标变化（`mossguard_enemy` 无任何 .tscn/黄金场景引用，仅探针与 GUT 用脚本实体）。

## 2.2m BUG-127（M3-26 转正，A1 受击硬直，2026-12-04）

- 产生批次：M3 批 6（审计发现，批 6 修处置；用户裁定「硬直走 M3」）。
- 现象：A1 契约五子项里的「普通受击硬直 0.12 s」有数据无行为——`data/enemies/mossguard_stats.tres` 的 `hurt_stun = 0.12` 没有任何消费者：`take_hit` 不写 `_stagger_remaining`，三招守卫也不看它（实测受击后 `_stagger_remaining = 0.000`）。
- 修法：`take_hit` 实际扣血后 `_stagger_remaining = maxf(_stagger_remaining, stats.hurt_stun)`（`maxf` 保证不缩短弹反的 1.10 s）；`_can_attack()` 增加 `_stagger_remaining <= 0.0`，硬直期间三招均返回 null。
- 测试：GUT 三段 —— 硬直内三招 null 且不生成判定框；`_physics_process(hurt_stun - 0.01)` 仍不出、再 `+0.02` 恢复；`stagger(1.10)` 后再受击仍是 1.10。
- 未做：击退 40 px/s 需要物理体，敌人当前是 `Node2D`，M3 只落数据，行为留 M4（open_items M3-27）。
- 提交：批 6 修（本批）。
- 影响：弹反用例不受影响（C12/C14 断言 `_stagger_remaining > 0.9` 仍成立）；C13 断言 `<= 0` 的场景玩家不攻击敌人，硬直为 0。

## 2.2n BUG-128（M3-31 转正，批 7 探针门禁/余量/终态，2026-12-05）

- 产生批次：M3 批 7（7 轮镜头审查发现，批 7 修处置）。
- 现象（五组）：① `tests/m3_probe.gd` 的弹反/格挡采样点裸写 0.10/0.16，实测命中当帧 `_block_elapsed` 为 0.1333/0.1833——距 0.15 窗界仅 1 帧，tuning 一改就假红；② 探针按帧计时却没有 `Engine.physics_ticks_per_second == 60` 断言；③ dead 终态只断 `_current_state/last_state/hp`，dead 期间输入与再次受击没有运行时断言；④ `tests/combat_probe.gd` 有同源裸值 0.10/0.16 与硬编码 97；⑤ 门禁只认退出码与 `[probe] summary fails=0`，stderr 里的 `state event=illegal_transition` 与 `SCRIPT ERROR` 不进判定（`out/scratch/gate_blind.tscn` 实测 exit 0 + 含 illegal_transition 仍判 PASS）。
- 修法：① m3_probe 采样点改为 `parry_window/3` 与 `parry_window + 3 帧`，命中后断言余量 ≥2 帧并断言 hp（弹反 max_hp / 格挡 reduce_damage 派生的 97）；② 新增 `ENV_tps` 用例；③ `_p_m_dead` 补「三帧 move_right/attack/jump 后 jump_count、vx、位置与 combat 态冻结 + 再次 `take_hit` 返回 false」；④ combat_probe 用同一公式派生（`_parry_sample/_block_sample/_block_damage_expected`），5 处 0.02 改 `2.0 * _dt`；⑤ `tools/run_checks.py` 新增 `PROBE_VIOLATION_MARKERS` 与 `probe_violations()`，只对探针场景判定，self-test 加命中/误判两例（9→11）。
- 未采纳：产品侧 state_violations 计数器；探针 helper 基类抽取登记 M3-32（M3 收口/M4 评估）。
- 测试：m3_probe 连跑 2 次 18/18、每次 19 行 `[probe]`、M_dead detail jumps=0→0 vx=0.00 frozen=true rejected=true；combat_probe 连跑 2 次 18/18（C06/C07/C13 entered=0.2167 margin=5.00，C12/C14 entered=0.0500 margin=5.00）；GUT 61 tests / 299 asserts；`run_checks --self-test` 11/11；`run_checks` 9 项 PASS（runtime_probes SKIP，Godot 经 godot_* 代跑）。
- 提交：批 7 修（本批）。
- 影响：无 golden 指标变化（两个探针都不在 golden，日志未改）；门禁口径变化——探针输出一旦出现非法状态迁移或 SCRIPT ERROR 将转红。
## 2.2o BUG-129（M3-33 转正，批 7 探针计数活口径，2026-12-05）

- 产生批次：M3 批 7 修（执行自审发现：我在执行 C/D/E 时「顺手」改了 3 处探针计数，违反 §7.7「发现缺陷先记录 / 经批准并入」与 §7.3「确需改动先说明」，且只改一半）。
- 现象：批 7 新增 `tests/m3_probe.gd`（run_checks 第 7 个探针）后，5 处文档「活口径」仍停在旧计数——`docs/bugs.md:36`（scenes/tests 19 个 / 6 个探针）、`:387`（流程步写「4 个 C 批探针」）、`:430`（采集清单注释同）、`:459`（6 个探针场景清单）、`docs/tools.md:138`（不采集清单缺 `m3_probe`）。
- 处置：先撤回 3 处违规顺手改（回到引入前状态）并在 `docs/open_items.md` 登记 M3-33；再经用户批准并入本批，一次核完 5 处（bugs.md:36 → 20 个 / 7 个探针，:387/:430/:459 → 7 个探针并列出 `m3_probe`，tools.md:138 补 `m3_probe`）。
- 未改：历史时点陈述按「历史记录不回改」保留（bugs.md:141/:170/:407、derived_bugs.md:203、fix_plan_all_bugs.md:73、supervision_ledger.md:44/:76/:84/:89）。
- 证据：`Get-ChildItem scenes/tests/*.tscn` = 20 个；run_checks 的 `scenes/tests/` 行 = 7 个探针 + 5 个回归；`check_open_items.py` J1–J9 PASS、J2 closed 行均为 BUG-NNN。
- 提交：批 7 修（本批）。
- 影响：纯 docs，无 golden 指标变化；不改变探针判定逻辑（判定口径变更在 BUG-128）。

## 2.2p BUG-130（M3-34 转正，体积红线并入 --exit，2026-12-05）

- 产生批次：M3 批 7 修（用户 m04382 三点遗留问题之一，批 7 修处置）。
- 现象：体积判据 ① 只在 `tools/batch_exit_check.py` 的 `check_batch()` 里执行（>600 → HALTED；400–600 需 overage 报备行），而 `--exit`（修窗口提交后必跑）只跑 ⓪ 插件托管 + G1/G2/G3 三绿，从不校验体积。结果：批 6 探针 `3a69d43` 428 行、批 7 修 `8cee342` 618 行均超 400 红线且无报备，门禁全程绿。
- 修法：抽 `volume_check(root, spec, manifest_path) -> (fails, halted, note)`（阈值 400/600、overage 读 manifest、git 无法判定时 fail-closed），`check_batch()` 改为调用它；`check_exit()` 增体积判据——默认 `HEAD~1..HEAD`，显式 `--base` 改查 `base..HEAD`（批出口整批）；`--manifest` 仅在显式给出时才读 overage（避免误读批 2 的 b2-t49 清单），batch 模式未给时仍回落到该历史默认；`main()` 让 `--exit` 接受 `--base`/`--manifest`；self-test 16→19（`--exit` 450 行无报备红 / 450 行有报备绿 / 650 行 HALTED）。
- 不追溯：本笔 `8cee342`（618 行）为门禁修复前已提交的历史超额，不拆笔、不回查；拆笔后 `tests/m3_probe.gd` 431 行仍需 overage，故登记既成事实。自门禁修复 commit 起，每笔提交后 `--exit` 都校验 `HEAD~1..HEAD`。
- 测试：`--self-test` 19/19；门禁修复 commit 提交后 `--exit`（`HEAD~1..HEAD` 约 50 行）绿；问题 2 的 docs commit 后 `--exit`（约 100 行）绿。
- 提交：批 7 修（本批，门禁修复 commit）。
- 影响：无 golden 指标变化；`--exit` 退出码新增体积维度——单笔 400–600 行须显式 `--manifest` 报备，>600 直接 HALTED。反馈发生在提交后（迟到），未 push 时超限可用 `git reset --soft` 拆笔。

## 2.2q BUG-131（M3-01 转正，传送/重生复位运动中间态，2026-12-05）

- 产生批次：M3 批 1（2026-12-03，排查见 `out/exec-m1m2-fix/M3-batch01-dev.md` §6.2）。
- 现象：传送/重生不清跳跃中间态（`_is_jumping`/`_jump_used`/`_land_timer` 残留）→ 重生点帧首按跳判 airborne（S11 首跑失败）；曾按裁定回档 `_was_on_floor` 一行补丁。
- 处置：统一走 `reset_motion_state()`（`scripts/player/player.gd:591-634`）——清速度、跳跃/空中/土狼/缓冲/落地计时、9 项战斗中间态、受击与闪烁计时、`_was_on_floor = true`、`_dropping` 时恢复碰撞层 8；`_dead` 提前返回（只清速度，不复活）。生产调用点 4 处：`scripts/levels/graybox_level.gd:147`、`:175`、`scripts/levels/feel_test.gd:69`、`scripts/levels/test_room.gd:54`；测试/探针另 4 处：`tests/jump_height_test.gd:110`、`tests/movement_test.gd:85`、`tests/m3_probe.gd:132`、`tests/gut/test_combat_components.gd:131`。
- 证据（本批只做代码核对，未重跑 GUT）：`grep reset_motion_state` 命中上述定义与调用点；函数体逐行读过。
- 提交：批 7 修（本批，仅台账转正；代码自批 1 与批 4 修起在树）。
- 影响：无代码变化；残余义务＝A8 收口复核。

## 2.2r BUG-132（M3-03 转正，land 断言与战斗中间态复位，2026-12-05）

- 产生批次：M3 批 1 复查 #1/#3/#4（`out/exec-m1m2-fix/M3-batch01-dev.md` §6.2）。
- 现象：① land 零断言；② `reset_motion_state` 不清战斗中间态；③ 落地帧攻击先于 land 使 `last_state` 与实际行为不一致。
- 处置：① `tests/movement_test.gd:343-370` L01（无缓冲落地进 land、land 内跳跃被拒、硬直后恢复）、`:373-402` L02（落地沿有缓冲时同帧起跳、不进 land）；② `scripts/player/player.gd:610-618` 清 9 项战斗中间态（含批 3/4 新增 `_block_elapsed`/`_parry_timer`/`_block_recover_timer`）；③ `scripts/player/player.gd:686` 落地沿改为 `elif _combat_state == "none" and _hurt_timer <= 0.0`（攻击/受击保持原态，不叠 land）。
- 证据：代码与用例文本核对；movement_test 在本批出口的 compare_golden 中 19 场景 559 指标一致（该用例每批重跑）。
- 提交：批 7 修（本批，仅台账转正）。
- 影响：无代码变化。

## 2.2s BUG-133（M3-04 转正，S10 观测值 0.080→0.067，2026-12-05）

- 产生批次：M3 批 1 复查 #2。
- 现象：spec S10 观测值写 `elapsed=0.080`，但 elapsed = `jump_buffer_time(0.10) − _buffer_timer`，每物理帧减 1/60≈0.01667，只可能是 1/60 网格值（0/0.017/0.033/0.050/0.067/0.083/0.100），0.080 不可达。
- 处置：`docs/specs/player-movement.md:124` 改 `elapsed=0.067` 并注明帧网格；`docs/backlog.md:49` RK-008 同步；`docs/GDD.md:196` 补缓冲路径跳过 land 的脚注。
- 证据：`out/logs/tests__movement_test.log` 的 `[player] jump_buffered elapsed=0.067` 与 S10 detail=elapsed=0.067（历史采集）。
- 提交：批 7 修（本批，仅台账转正）。
- 影响：纯文档。

## 2.2t BUG-134（M3-06 转正，插件预检 fail-closed，2026-12-05）

- 产生批次：M3 批 1 复查 #6。
- 现象：`tools/run_checks.py` 的 `preflight_plugin_managed` 与 `tools/batch_exit_check.py` 的 `plugin_managed_dirty` 在 git 缺失或裸 `git status` 退出码异常时放行（fail-open）——正是无法证明 `autoload/mcp_interaction_server.gd` 未被覆盖的场合。
- 处置：改 fail-closed——找不到 git 或退出码非 0 时直接判红并给出原因（`batch_exit_check.py:126-136`）。
- 证据：代码文本核对；`batch_exit_check.py --self-test` 19/19（含 fail-closed 用例）。
- 提交：批 7 修（本批，仅台账转正）。
- 影响：门禁口径收紧，无 golden 变化。

## 2.2u BUG-135（M3-07 转正，ci 快照 note 旧口径，2026-12-05）

- 产生批次：M3 批 1 复查 #7。
- 现象：`tests/golden/ci_scene_metrics.json` 的 note 仍写「批 5 收口重采后重导出」，实际是 M3 批 1 重采（500 键）后重导出。
- 处置：note 改为批 1 重采口径。
- 证据：`tools/check_ci_baseline.py` 实跑 PASS（本地 559 键 / ci 500 键 / art_full 排除 59 键，ci ⊆ local 且 local−ci==art_full）。
- 提交：批 7 修（本批，仅台账转正）。
- 影响：纯文档 + 基线说明。

## 2.2v BUG-136（M3-08 转正，战斗字段值断言，2026-12-05）

- 产生批次：M3 批 1 复查 #8。
- 现象：批 1 新增 10 个战斗字段中只有 `parry_window` 有值断言，其余字段改值不会被 GUT 抓到。
- 处置：`tests/gut/test_data_contract.gd` 补 `max_hp`/`hurt_invuln`/`hurt_stun`/`block_damage_mult`/`block_hitstun`/`block_knockback`/`parry_window`/`parry_recover`/`parry_stagger`/`land_duration` 全量值断言（对照 `data/player_tuning.tres`）。
- 证据：GUT 每批出口实跑；本批未重跑（`godot_*` 代跑记录见 `out/exec-m1m2-fix/M3-batch07-dev.md`）。
- 提交：批 7 修（本批，仅台账转正）。
- 影响：无产品代码变化；数据字段改动从此会被门禁抓到。

## 2.2w BUG-137（M3-35 转正，U 项超期判据误报，2026-12-05）

- 产生批次：M3 批 7 修衍生审计（用户 m04400 两点遗留问题之一，六角度复查当场发现）。
- 现象：`tools/check_open_items.py` J5 有两处误报——closed 行仍被判超期；deadline 不可解析但 audit_link 含「裁定」的行（U-01 随 RK-033、U-02「M3 出口前」、U-03「M6 计划落地前」）仍套 opened_at+7 天兜底，三行在 2026-12-09 集体转红，会卡 `docs/fix_strategy.md` 判据⑨「check_open_items exit 0」。
- 处置：closed 行不计；deadline 不可解析且有裁定 → 期限由裁定行定义，不判超期；纯日期过期仍红；7 天兜底只留给「未裁定且无日期」。self-test 22→24。
- 证据：`py -3.12 tools/check_open_items.py --self-test` 24/24；真仓当日 J1–J9 全 PASS；把 today 固定为 2026-12-09 的仿真 exit 0（修复前同一仿真 exit 1、3 条超期）。
- 提交：批 7 修（本批，门禁修复先行；签收转正另笔）。
- 影响：放宽仅覆盖「已裁定」「已关闭」两类，未放宽任何未终结未裁定行的 7 天兜底。

## 2.2x BUG-138（U-02 转正，M3 试玩签收，2026-12-05）

- 产生批次：M3 批 7 修衍生审计（用户 m04400 两点遗留问题之二）。性质是**签收记录，不是缺陷**，按台账 J2 机制转正成 BUG 号。
- 签收六项（**用户口述（未复核）**，我方未复跑该次试玩）：日期 2026-12-05；版本/HEAD 260ad5a；场景 `res://scenes/levels/l1_graybox.tscn`；试玩内容 完整通关（出生点→检查点 1、2→终点门→TEMPLE CLEARED 结算画面）；结论 通过、无阻塞问题；签字人 用户。
- 覆盖范围：移动（走/跳/缓冲跳/土狼时间）、单向平台上下穿、检查点触发与重生、坠落重生、终点门结算。**不在覆盖**：受击/死亡/战斗命中——`data/levels/l1_layout.tres` 不含任何敌人，这些路径在本场景不可达。
- 证据：用户口述 + 当时 HEAD 260ad5a（工作树 clean）；实际运行版本未由我方复核。
- 提交：批 7 修（本批，docs）。
- 影响：M3 退出标准「用户试玩签收一次」一项成立；批 9 A8 收口重采仍需显式授权，不由签收替代。

## 2.2y BUG-139（M3-19 转正，M3 脚本 .uid 边车补齐，2026-12-05）

- 产生批次：M3 批 6 衍生审计（M3-19）。
- 现象：M3 期间五个脚本缺 `.uid` 边车——`tests/m3_probe.gd`、`tests/gut/test_player_state_machine.gd`、`scripts/enemies/mossguard_enemy.gd`、`tests/combat_probe.gd`、`tests/gut/test_mossguard_enemy.gd`（headless 运行不生成，仅编辑器打开工程时生成）。
- 处置：不手搓 uid；由实跑/编辑器生成后按授权入库——`ac78ba0` 补 3 个（mossguard_enemy / combat_probe / m3_probe），`58e7a60` 补 2 个 GUT 脚本。
- 证据：2026-12-05 批 9 收口 `git ls-files` 五条全部命中。
- 提交：`ac78ba0`、`58e7a60`。
- 影响：脚本资源引用改为 uid 稳定；门禁无依赖。

## 2.2z BUG-140（M3-22 转正，档案 §2.2g/h 回填，2026-12-05）

- 产生批次：M3 批 4 登记（M3-22），批 9 收口回填。
- 现象：BUG-120/121 在 `docs/bugs.md` §2.2 有指针行、`docs/open_items.md` 有 closed 行与编号，但档案缺 §2.2g/§2.2h 详情段（现象/修法/证据只在批 4 报告与代码注释里）。
- 处置：按登记方案回填——BUG-120=§2.2f、BUG-121=§2.2g，原 §2.2f（BUG-122）改名 §2.2h 保持编号升序；§2.2i 的预留说明同步更新为「已回填」。
- 证据：档案小节与 BUG 编号逐条人工核对一一对应；`check_open_items` J1–J9 PASS。
- 提交：批 9（docs）。
- 影响：档案与台账双向可追溯，不再依赖批 4 报告。

## 2.2aa BUG-141（M3-28 转正，三项测试缺口，2026-12-05）

- 产生批次：M3 批 6 审计 R2/R6；批 6 修已补，批 9 收口复核。
- 现象：① 无敌时长全仓无断言（只测 1.0 s 后结束，0.5–0.9 s 的 bug 都能过）；② C04 只覆盖 0.167 s，与 RK-026「0.50 s 内不重复扣血」不符；③ 无「打断后重出刀仍命中」用例。
- 处置（批 6）：① 读 `.tres` `hurt_invuln` 分两步断言（`inv-0.01` 仍无敌、净 `inv+0.01` 出窗）；② C04 改为从 `.tres` 派生 55%/80% 窗内采样，先断言判定框生成再断言血量不变、出窗后扣到 64；③ 新增 `test_attack_hitbox_reopens_after_interrupt`（形状重开、`_hit_ids` 清零、`monitorable` 待 active 窗再开）。另 C02 窗口负例经核验不可达（attack_1 全长 0.30 s < 上界 0.34 s），已撤。
- 证据：`tests/gut/test_combat_components.gd:69-73`、`:195-221`；`tests/combat_probe.gd` `_p_c04`；2026-12-05 复跑 combat_probe 18/18 fails=0、GUT pass=299 fail=0。
- 提交：`048bbd0`、`3a69d43`（批 6）；批 9 复核无改动。
- 影响：无敌窗、C04 窗内不重复扣血、打断后重开刀三条路径被门禁覆盖。

## 2.2ab BUG-142（M3-30 转正，docs 行号引用失效与复扫，2026-12-05）

- 产生批次：M3 批 6 修衍生审计（M3-30）。
- 现象：批 6 在 `docs/bugs.md` §2.2 追加 BUG-126/127 指针行后行号漂移，`docs/supervision_ledger.md` 2026-12-01 U-01 行引用的 `bugs.md:331` 失效（该处已变成分隔线；M10 现位于 `docs/bugs.md` §1 附录 `:30/:34/:39`）。
- 处置：复扫 `docs/` 同类 `bugs.md:<行号>` 引用得 4 文件 18 处（口径 `bugs\.md[:：]\d+`：`docs/open_items.md` 8、本档案 6、`docs/supervision_ledger.md` 3、`docs/fix_plan_b_group.md` 1；按编号拆分 23 个；早前「14 处」「15 处」两数互斥，订正见 BUG-143），均为历史稿或台账行内说明、门禁不依赖；历史行按不改史保留，在 `supervision_ledger.md` §3 追加勘误行；后续引用一律用节锚点（如「§4 缺口」「§1 附录」）。
- 证据：`bugs\.md[:：]\d+` 全 `docs/` 扫描输出（4 文件 18 处、按编号 23 个；早前记「8 文件 15 处」为口径混算，已订正）；`check_open_items` J1–J9 PASS。
- 提交：批 9（docs）。
- 影响：行号漂移不再造成「引用了错误内容」的误读；新引用不带行号。

## 2.2ac BUG-143（M3-38 转正，复扫口径与计数统一，2026-12-05）

- 产生批次：S-12 v1 出口审计 F-3（low）；批 9 修处置。
- 现象：同一件事（docs/ 内 `bugs.md:<行号>` 引用的复扫结果）在四处文案里有三套数字——「4 文件 14 处」（分项 3+2+1+6=12，与总数自相矛盾）、本档案 §2.2ab 证据行「8 文件 15 处」、v1 报告「4 文件 18 处/23 编号」。另 v1 报告 §7 把逐 commit 相加（250＋428＋204=882）与区间净 diff（864）并列，易被读成同一口径。
- 处置：以 `bugs\.md[:：]\d+` 对 `docs/**/*.md` 机械扫描统一为 **4 文件 18 处**（open_items 8、本档案 6、supervision_ledger 3、fix_plan_b_group 1；按编号拆分 23 个）；同步更正出口记录 §4 F-3 行、supervision_ledger 勘误行、§2.2ab 处置行与证据行、open_items M3-30 行。v1 报告保持原样不改史（其 sha256 已入 supervision_ledger §3）；v2 复核报告记录订正口径。
- 证据：机械扫描输出 4 文件 18 处；`py -3.12 tools/check_open_items.py` J1–J9 PASS；`py -3.12 tools/check_doc_refs.py` exit 0。
- 提交：批 9 修（docs）。
- 影响：无代码与 golden 改动；台账与报告的同口径计数一致，后续新增行号引用须重扫。

## 2.2ad BUG-144（M3-39..M3-56 清账，15 条转正，2026-12-05）

- 产生批次：2026-12-05 收口批（M3 总体漏洞审查 M3-39..M3-56 复查单；清账落在批 9 收口）。
- 现象：复查单 18 条中，15 条其实已改动完成、只差台账手续；2 条（M3-39 解释器口径、M3-41 体积/盖章时点）只做了半截或台账写“已改”而文件未改全；3 条属 M4 承诺（M3-42 旧证据声明、M3-43 改值补 recover、M3-46 入口二选一），保持 open 带入 M4。
- 处置 A（真改，2 条）：
  - M3-39：`out/exec-m1m2-fix/M3-work-log.md` §10 十条命令由 `python tools/...` 改为 `py -3.12 tools/...`，复核后该串仅剩 2026-12-05 复改行内的引文。该文件位于 gitignored 的 out/，不进仓库，复制克隆上不可复核；tracked 权威口径见 `docs/tools.md` §1。
  - M3-41：`docs/m3_exit_record.md` §2 体积行括注改为“签收基线时点 b916feb”，stamp 行去掉“（=HEAD）”；并加注说明 §2 台账计数同为 b916feb 时点值、当前值以 check_open_items 实跑为准（用户裁定：§2 保持签收基线语义，不做时点快照刷新）。
- 处置 B（手续，13 条）：M3-40/44/45/47/48/49/50/51/52/53/54/55/56 逐条复核已改动成立，本次仅把台账由 open 改为 closed|BUG-144 并补证据句：M3-44 的 M4 入口复核并入 H-06 行观察口径；M3-45 记录用户本机 Git Bash 实跑 `sha256sum -c SHA256SUMS` 4/4 OK、rc=0（本窗口未复跑）；M3-47 记录旧值「480 键」残留 0（grep -c '480' = 0）、新值「500 键 = 559 − 59」2 处（tools.md:137、:235）；M3-48 记录 scan_scene_logs 命中 5 处且 check_doc_refs 通过。

**deadline 说明（2026-12-05 补记）**：15 条原 deadline 多为「M4 开工前」（M3-55 自身 deadline 亦为「M4 开工前」；其正文引用的 H-06 行才是「M3 出口前」）；`78fea4b` 统改为「批 9 收口（2026-12-05）」以反映实际关闭日。逾期事实保留在 `git show 78fea4b^:docs/open_items.md`，本注不抹除。

**分条证据表（2026-12-05 补记；15 条同挂 BUG-144，逐条可下钻）**：

| ID | 处置类型 | 证据（tracked；`out/` 为本地、不入库） | 复核方式（期望值为 2026-12-06 时点值） |
|---|---|---|---|
| M3-39 | 真改（本地）+ 口径入库 | `docs/tools.md` §1/§3.1（tracked 口径）；本地细目 `out/exec-m1m2-fix/M3-work-log.md:215,219-228` | `grep -c '^python tools/' docs/tools.md`（期望 0）+ `grep -c 'python tools/' out/exec-m1m2-fix/M3-work-log.md`（本地，期望 1） |
| M3-40 | 仅口径（键名已改） | `docs/m3_exit_record.md:13` | `grep -n 'new_scenes=0' docs/m3_exit_record.md`（期望 2：:13 E-04、:20 §2 表） |
| M3-41 | 时点表述 | `docs/m3_exit_record.md:21,28` | `py -3.12 tools/batch_exit_check.py --json --exit`（volume 取 HEAD~1..HEAD，必随提交变） |
| M3-44 | 并入观察（H-06） | `docs/open_items.md:113`；`docs/evidence/m3/h06-2026-12-02/README.md` | `grep -n '2026-12-02 原始' docs/open_items.md`（期望 2） |
| M3-45 | 真改（用户机实跑） | `docs/evidence/m3/h06-2026-12-05/README.md:29` | `cd docs/evidence/m3/h06-2026-12-05 && sha256sum -c SHA256SUMS`（Git Bash / WSL；DSH shell 无 `sh`） |
| M3-47 | 真改 | `docs/tools.md:137` | `grep -c '480' docs/tools.md`（期望 0）+ `grep -n '500 键' docs/tools.md`（:137、:235） |
| M3-48 | 真改 | `docs/tools.md:49`（§2.1 表）/`:137`（§4 CI 侧同步比对）/`:235`（§4 CI golden 快照步） | `grep -c scan_scene_logs docs/tools.md`（期望 5） |
| M3-49 | 真改 | `docs/backlog.md:242` | `grep -n 'M3 战斗.*已完成' docs/backlog.md`（:242） |
| M3-50 | 真改 | `docs/m3_exit_record.md:3,13,14` | `grep -c '未入库' docs/m3_exit_record.md`（期望 3） |
| M3-51 | 真改 | `docs/m3_exit_record.md:57` | `grep -n '带入 M4 的仅 3 条' docs/m3_exit_record.md`（:57） |
| M3-52 | 真改 | `docs/open_items.md:82` | `grep -n '225' docs/open_items.md`（期望 2：:82 本行、:106） |
| M3-53 | 真改（加时点注） | `docs/evidence/m3/h06-2026-12-02/README.md:25` | `grep -n '时点' docs/evidence/m3/h06-2026-12-02/README.md`（:25） |
| M3-54 | 真改（时点值已注） | `docs/m3_exit_record.md:23` | `grep -n 'closed 42 行' docs/m3_exit_record.md`（:23） |
| M3-55 | 真改 | `docs/open_items.md:113` | `grep -n 'M4 开工前（观察）' docs/open_items.md`（期望 2：:113 H-06 行、:109 M3-55 行） |
| M3-56 | 真改 | `docs/evidence/m3/h06-2026-12-02/README.md:10-11` | `grep -n '采样摘录' docs/evidence/m3/h06-2026-12-02/README.md`（:10-11） |

- 证据：预检脚本 out/scratch/verify_m3_39_56.py 17/17 PASS；check_open_items J1–J9 通过、closed 42 行、问题 0；check_doc_refs、check_constitution、run_checks 通过；M3-45 的 GNU 语义由用户实跑确认。
- 提交：`docs(ledger): M3-39..56 清账（15 条转正 BUG-144，3 条留 M4）`——docs/open_items.md、docs/bugs.md、docs/history/bugs-archive-2026-11-28.md、docs/m3_exit_record.md；同一窗口另有一笔 fix(docs) 承载 M3-39/M3-41 真改（含 out/ 工作日志与 exit_record 表述）。
- 影响：无代码、无数据、无 golden 变更；台账 15 行 closed、docs/bugs.md 增 15 条指针；仍 open 的 M3-42/43/46 见 `docs/m3_exit_record.md` §5。
- 未做：未重采 golden、未 push。

## 2.2ae BUG-145（O-2 转正，J4 判据合并扫 ID+risk，2026-12-06）

- 产生批次：S-12 批 4 第二轮审计 O-2（out/audit-2026-12-01/batch-4-audit.md §9）；M3 收口关闭。
- 现象：`tools/check_open_items.py` J4 只对 `risk` 列匹配 `\bP[01]\b`；P 级若写在 ID 列（如 `S12-P0`），未关行从判据里完全不可见，属 fail-open 缺口。
- 处置：J4 改为对 `f"{r['ID']} {r['risk']}"` 合并匹配，ID 与 risk 任一处写 P0/P1 都会标红；docstring 同步。自检 cases 新增「J4 P1 写 ID 列」（把 A1 行 ID 改为 `A1-P1`、risk 保持纯文本），断言 exit 1 且红判据为 J4。
- 证据：`py -3.12 tools/check_open_items.py --self-test` → 26/26 PASS（含本用例与 BUG-147 新增的断表用例；原有「J4 P0 未关」仍 PASS）；真仓 `py -3.12 tools/check_open_items.py` exit 0（J1–J9 全 PASS，J1 计 75 行、J2 closed 44 行）。
- 提交：M3 收口第一笔（tools + 台账 docs）。
- 影响：无 gameplay/数据/golden 变更；判据只增不减，历史台账不需改写。

## 2.2af BUG-146（O-3 转正，--write 同提交重写不自指，2026-12-06）

- 产生批次：S-12 批 4 第二轮审计 O-3（out/audit-2026-12-01/batch-4-audit.md §9）；M3 收口关闭。
- 现象：`tools/compare_golden.py --write` 无条件把 `previous_captured_commit` 写成旧基线的 `captured_commit`。同一提交上二次 `--write`（如补 `--accept-changed` 后重跑）时，旧基线 `captured_commit` 已等于新 HEAD，于是 previous 指向自身，历史链被抹成自指（t62 已手工改回并披露）。
- 处置：仅当旧基线 `captured_commit` 与新 `captured_commit` 不同（来源真的前移）时写 `previous_captured_commit = 旧 captured_commit`；同提交重写时沿用旧基线的 `previous_captured_commit`（没有则保持不写）。
- 证据：`py -3.12 tools/compare_golden.py --self-test` → 27/27 PASS；新增 `write_previous_not_self` 覆盖两分支（同提交重写保留 c1、来源前移 c8→c9 更新为 c8）；原有 `write_requires_changed_cause`（c8→c9 前移，previous==c8）与 `second_write_ignores_baseline` 仍 PASS。
- 提交：M3 收口第一笔（tools + 台账 docs）。
- 影响：无 gameplay/数据/golden 变更；本批 A8 重采将首次在实际 `--write` 中走前移分支（旧基线 captured_commit=11efe18 → 新 HEAD），previous 应记录 11efe18 而非自指。

## 2.2ag BUG-147（M3-57 转正，§4 断表后续块对 J1–J9 不可见，2026-12-06）

- 产生批次：M3 收口自查（关闭 O-2/O-3 时 J2 报「转自:O-2 指向非 closed 行」暴露）。
- 现象：`tools/check_open_items.py` 的 `read_rows` 只取 `section_tables(§4)` 的 `blocks[0]`，而 `section_tables` 一直切到文末。`docs/open_items.md` 自 b2ba923 起在 §4 主表中间（原 :112，CAND-1-01 与 H-06 之间）留了一个空行，markdown 表被拆成两块：第一块 62 行进判据，第二块 13 行（H-06、S2、G-03、N2、G-08b、D-14、C6、G-02、G-05、D-11、V-09、O-2、O-3）**从未参与 J1–J9**。属 fail-open（与 V-05「豁免过宽」同类）：把 P0/P1 或超期 U 项写在这一段，判据不会红。
- 处置：① `section_tables` 在下一个标题（`##/###/####`）处截止，只取本位小节；② `read_rows` 遍历全部表块，续块（空行打断）把被 `table_blocks` 当成表头的首行补回数据行，列数 <8 仍 raise；③ 删除 §4 主表中间的孤立空行，恢复单表；④ 自检新增「J2 断表后续块仍解析」（在 V-09 前插空行并把该行改成 closed，无 BUG 号 → 必须红 J2；旧实现下该行不可见会误绿）。
- 证据：`py -3.12 tools/check_open_items.py --self-test` → 26/26 PASS；真仓 `py -3.12 tools/check_open_items.py` exit 0，J1「共 75 行」（修复前 62 行，差 13 行即断表段）、J2「closed 44 行；问题 0 条」、J3「M3 行 9 条」。
- 提交：M3 收口第一笔（tools + 台账 docs）。
- 影响：无 gameplay/数据/golden 变更；判据覆盖面 +13 行，历史 closed 结论不受影响（44 行全部双向可达）。

## 2.2ah BUG-148（S2 转正，A8 收口重采与 B7 四条执行，2026-12-06）

- 产生批次：批 0/M3 收口登记（33 §5.7 S2）；M3 收口关闭。
- 现象：M3 玩法提交会让 `out/logs` 的 provenance 立即 stale（`collected_commit != HEAD`，`tools/compare_golden.py:46-47` fail-closed），必须有授权点重采并重建基线。S2 长期 open 表示「收口重采」未执行：基线 `tests/golden/scene_metrics.json` 的 captured_commit 仍是 `11efe18`（2026-12-03），期间所有提交只能靠「基线 commit 是 HEAD 祖先」通过。
- 处置：按 `docs/backlog.md` §3「golden 策略（B7 四条）」在干净树 HEAD `5a1cdb1` 执行 A8 重采——重采 19 场景日志（18 headless ＋ art_full 窗口）、stamp 到 `5a1cdb1`、全量比对、`--write` 重建基线、重导出 ci 基线 500 键。旧日志备份到 `out/logs.before-a8-2026-12-06/`（gitignored）。
- 证据：`py -3.12 tools/compare_golden.py --json` → checked=559、diffs=[]、new_metrics=0、new_scenes=0、stale=[]、exit 0；`--write` → captured_commit=`5a1cdb108dca23e7141941760be8977030c81d8e`、captured_dirty=0、previous_captured_commit=`11efe18d1911ad7150d931903d3678c696ccf750`；`py -3.12 tools/check_ci_baseline.py` → PASS 559/500/59。过程与边界见 `docs/m3_exit_record.md` §7。
- 提交：M3 收口第二笔 `fix(golden): A8 收口重采重建基线＋关闭 S2/N2/G-03（BUG-148/149/150）`——tests/golden/scene_metrics.json、tests/golden/ci_scene_metrics.json、docs/open_items.md、docs/bugs.md、docs/history/bugs-archive-2026-11-28.md、docs/m3_exit_record.md。
- 影响：基线 captured_commit `11efe18`→`5a1cdb1`，previous 指向 `11efe18`；指标集合与数值不变（559 键、0 diff）；无代码、无 data、无场景改动；CI 侧仍用 500 键 ci 基线（删 art_full 59 键）。

## 2.2ai BUG-149（N2 转正，RK-024/026/028 由探针覆盖，2026-12-06）

- 产生批次：33 §5.7 N 映射行（M3 计划）；M3 收口关闭。
- 现象：N2 把 RK-024/RK-026/RK-028 登记为「M3 工作本身，随 M3 计划」，但台账一直没有一条机械可复跑的证据行证明三项的验收标准已达；出口复核时只能凭批次汇报口述。
- 处置：以两探针＋GUT 的实跑结果为证据关闭：`scenes/tests/m3_probe.tscn` 覆盖 RK-024 的状态骨架与单向平台四态（S13_a..d），`scenes/tests/combat_probe.tscn` 覆盖 RK-026 受击链路与 RK-028 弹反（C01–C16），GUT 覆盖战斗数学与组件单测。
- 证据（2026-12-06，工作树 = `5a1cdb1`）：m3_probe exit 0、20 个 check 全 ok=true（ENV_tps + S13_a..d + 14 个 M_* 状态：idle/run/jump_rise/jump_fall/air_attack_rise/air_attack_fall/land/attack_1..3/block/parry/block_recover/hurt/dead）、summary fails=0；combat_probe exit 0、18 个 check 全 ok=true（C01/C01L/C01F/C02–C16）、summary fails=0；GUT `scenes/tests/gut_runner.tscn` exit 0、Tests 62 / Passing 62 / Asserts 304 / `[gut] pass=304 fail=0`。
- 提交：M3 收口第二笔（台账 docs；golden 基线与 ci 基线见 §2.2ah 同笔）。
- 影响：无代码/数据/golden 变更；N2 不再单独带入 M4——M4 相关残留另由 A1（敌人 AI 复用同一 .tres）与 `docs/backlog.md` RK-029 玩家侧 kind 承担。

## 2.2aj BUG-150（G-03 转正，FPS 范围声明入出口记录，2026-12-06）

- 产生批次：33 §6.3 G-03（60 FPS 只覆盖 L1）；M3 收口关闭。
- 现象：G-03 的 deadline 是「M3 出口前（范围声明）」——要求把 FPS 判据的覆盖范围明写进 M3 计划/出口记录；否则「M3 60FPS 通过」会被读成全关卡都达标（L2/Boss 无内容化压测，art_full 只跑 L1 全正式素材）。
- 处置：在 `docs/m3_exit_record.md` §5 写入范围声明——M3 的 60 FPS 判据只覆盖 L1 全正式素材窗口（art_full ＋ H-06，fps_min≥56、fps_avg≥59.5）；L2/Boss 等内容化关卡与全关卡 FPS 压测移到 M4 之后，判据仍按 H-06。
- 证据：`docs/m3_exit_record.md` §5 末段（G-03 声明）与 §1 E-03（H-06 两轮 art_full 实测，含 2026-12-05 归档日志）。
- 提交：M3 收口第二笔（台账 docs）。
- 影响：无代码/数据/golden 变更；G-03 的 M4 残留（L2/Boss 压测）随 §5 带入 M4 清单，不阻塞 M3 出口。

## 勘误（2026-11-29 审计窗口，只追加）

- **BUG-031..036 行「GDD 行号 +10」**：`c2110d5` 实际改的是 `data/anim_table.tres` 的 17 条 note 里引用的 GDD 行号（整体后移 10 行以对齐 `docs/GDD.md` §9.2 的 637–670），**`docs/GDD.md` 本身未被该提交触碰**。表内原文按「历史记录不改」保留，措辞以本行为准。
- **B-08 的「38 个 tracked .uid」**：2026-11-29 复核为 **37 个**（差额是 `junk.gd.uid` 已随 `95c362e` 删除）；已在 `docs/bugs.md` §2.3 B-08 修正。
- 本文件其余表行未复核，保持迁入时原样（2026-11-29 审计只做状态回填，不回改历史正文）。
