# M4 准入记录（开工日志）— 2026-12-06

> token 纪律：见 out/exec-m1m2-fix/token-discipline.md。

- 证据等级（宪法 §7.8）：已验证 = 可复跑命令 + 该次运行日志原文；否则标「静态判断」。
- 解释器一律 py -3.12；Godot 只走 godot_* 工具（godot_run_headless），禁止 pwsh 起 Godot。
- 本记录全部数字均为本窗口实跑值（HEAD 762f002），未抄 M3 数字；时点值见 §8。

## 1. 基线与仓库

| 项 | 命令 | 实测值 | 期望 | 结果 |
|---|---|---|---|---|
| HEAD | git rev-parse HEAD | 762f00275520486c8ea57f627cf2c239d4e584ba | 762f002… | 通过 |
| origin/main | git rev-parse origin/main | 762f00275520486c8ea57f627cf2c239d4e584ba | ==HEAD | 通过 |
| 工作树 | git status --porcelain | （空，0 行） | 空 | 通过 |
| 日志清单 | out/logs/_manifest.json | version=2；collected_commit=762f002…（==HEAD）；19 scenes 全 exit_code=0；sha256=8c333ba1… | version=2、19 scenes、8c333ba1… | 通过 |

manifest 关键字段原文（已验证，读 out/logs/_manifest.json）：

> "version": 2
> "collected_commit": "762f00275520486c8ea57f627cf2c239d4e584ba"
> "collected_at": "2026-12-06T14:03:15+08:00"
> "sha256": "8c333ba1e2ab64f144a41719ec496d77846e0e65fd3c941332918d31a2ae8fac"
> "scenes": 共 19 项，每项 exit_code=0

## 2. 机器判据表

10 条逐条实跑；除第 8–10 条走 godot_run_headless 外，其余均为 py -3.12 实跑并取 exit code。

| # | 判据 | 命令 | 实测值（日志原文节选） | exit | 结果 |
|---|---|---|---|---|---|
| 1 | golden 全口径 | py -3.12 tools/compare_golden.py --json | checked=559、diffs=[]、new_metrics=0、new_scenes=0、stale=[]、unreliable_result=false | 0 | 通过 |
| 2 | 批出口三绿+体积 | py -3.12 tools/batch_exit_check.py --json --exit | ok=true、halted=false、fails=[]、notes.volume="numstat 合计 2（无 overage 报备）" | 0 | 通过 |
| 3 | 静态门禁汇总 | py -3.12 tools/run_checks.py --quiet | 9 PASS + runtime_probes SKIP（见下原文） | 0 | 通过 |
| 4 | 台账判据 | py -3.12 tools/check_open_items.py | J1–J9 全 PASS | 0 | 通过 |
| 5 | 文档引用 | py -3.12 tools/check_doc_refs.py | PASS: 34 篇文档的脚本 526 / 参数 0 / 路径 1547 全部成立（豁免 21 条） | 0 | 通过 |
| 6 | 宪法检查 | py -3.12 tools/check_constitution.py | 9/9 PASS（扫描 108 个文件） | 0 | 通过 |
| 7 | CI 基线 | py -3.12 tools/check_ci_baseline.py | 本地 559 键 / ci 500 键 / art_full 排除 59 键，ci ⊆ local 且 local−ci==art_full | 0 | 通过 |
| 8 | GUT 单测 | godot_run_headless scenes/tests/gut_runner.tscn | [gut] pass=304 fail=0（Scripts 6 / Tests 62 / Passing 62 / Asserts 304） | 0 | 通过 |
| 9 | combat_probe | godot_run_headless scenes/tests/combat_probe.tscn | 18 个 check 全 ok=true；[probe] summary fails=0 | 0 | 通过 |
| 10 | m3_probe | godot_run_headless scenes/tests/m3_probe.tscn | 20 个 check 全 ok=true；[probe] summary fails=0 | 0 | 通过 |

关键日志原文（已验证）：

compare_golden --json 输出：

> { "checked": 559, "diffs": [], "new_metrics": 0, "new_scenes": 0, "stale": [], "change_scope": ["autoload/mcp_interaction_server.gd"], "unreliable_result": false }

batch_exit_check --json --exit 输出：

> { "script": "batch_exit_check", "mode": "exit", "ok": true, "halted": false, "fails": [], "notes": { "volume": "numstat 合计 2（无 overage 报备）" }, "exit_code": 0 }

run_checks --quiet 汇总行：

> PASS: 9 项检查通过；跳过 1 项（runtime_probes），未验证 2 条已汇总

run_checks 未验证 2 条：

> 未验证 1 条：M10（BLOCKED：本环境无法判定，退出码不受影响，但必须登记 docs/bugs.md）
> 未验证: runtime_probes（未找到 Godot：设 RK_GODOT 或把 godot 加入 PATH；本地沙箱请用 godot_* 工具跑同一批场景）

check_ci_baseline 输出：

> PASS: check_ci_baseline 本地 559 键 / ci 500 键 / art_full 排除 59 键，ci ⊆ local 且 local−ci==art_full

GUT 收尾行：

> Totals: Scripts 6 / Tests 62 / Passing Tests 62 / Asserts 304
> [gut] pass=304 fail=0

combat_probe 收尾行（18 个 check：C01、C01L、C01F、C02–C16，全 ok=true）：

> [probe] summary fails=0

m3_probe 收尾行（20 个 check：ENV_tps、S13_a–S13_d、M_idle/M_run/M_jump_rise/M_jump_fall/M_air_attack_rise/M_air_attack_fall/M_land/M_attack_1/M_attack_2/M_attack_3/M_block/M_parry/M_block_recover/M_hurt/M_dead，全 ok=true）：

> [probe] summary fails=0

## 3. CI

- 覆盖边界：HEAD 未前移（762f002 == origin/main），CI run #16 即当前 HEAD 的运行。
- 结论：run #16 于 762f002 completed / success（verified 结论，来源=GitHub 公开 API，见 §8）。

GitHub Actions API（api.github.com/repos/wadw2005/ruin-knight/actions/runs）返回 run #16 关键字段：

> "run_number": 16
> "name": "checks"
> "head_branch": "main"
> "head_sha": "762f00275520486c8ea57f627cf2c239d4e584ba"
> "event": "push"
> "status": "completed"
> "conclusion": "success"
> "display_title": "docs(open_items): M3-02 补重启后验收证据（窗口跑 status=project-fork）"
> "created_at": "2026-12-06T06:06:20Z"
> "updated_at": "2026-12-06T06:10:16Z"
> "html_url": "https://github.com/wadw2005/ruin-knight/actions/runs/47616244576"

## 4. open_items M4 期限行逐条处置表

「33 终版方案」指 out/team-m1m2-review/33_master_fix_plan_v2.md（open_items.md 头部口径）。以下行 deadline 均含「M4 开工前 / M4 敌人…前 / M4 计划落地前」（M3-02 为带入 M4 的持续义务行，deadline 为 DSH 升级后首个会话，按任务清单列入）。

| ID | deadline | 现状 | 本课处置 | 依据 |
|---|---|---|---|---|
| A1 | M4 敌人 AI 开工前（2026-12-05 收口改期） | 方案甲最小敌人桩 5 子项已随批 6 落地并通过 C01–C16（无 AI 状态机）；数值全部来自 data/enemies/mossguard_stats.tres（max_hp=40、sweep_damage=18、sweep_windup=0.55、shockwave_damage=20、stone_damage=12、sweep_kind=horizontal、hurtbox_size=16×22、hurt_stun=0.12、knockback=40）；完整 AI 状态机属 M4 | RK-031 苔甲卫 AI 复用同一 .tres，补三招 AI 状态机 | ledger §3 A1 裁定行 |
| M3-02 | DSH 升级或插件重装后首个会话（2026-12-06 改） | 本机缓解+硬门禁兜底已落地（tools/apply_plugin_autoload_patch.py + tools/patches/godot-bridge-0.2.1-keep-project-autoload.patch）；2026-12-06 重启后验收：godot_run_project 返回 autoload.status=project-fork，autoload/mcp_interaction_server.gd sha256 跑前跑后同为 cc8ae523f2262dc2、git diff 通过 | 持续义务：每次 DSH 升级/插件重装后先 --check，失效则重打补丁或 git restore（非本课代码动作） | 宪法 §7.7；docs/tools.md §2.5；docs/backlog.md:101 S0 |
| M3-16 | M4 计划落地前 | GDD §3.2 已补空中攻击两行（jump_rise/jump_fall → attack_1），m3_probe 已加 M_air_attack_rise/M_air_attack_fall 两用例；状态机不再改 | 只定稿空中攻击动画与表现 | scripts/player/player.gd STATE_TRANSITIONS；docs/GDD.md §3.2 |
| M3-17 | M4 敌人 AI 开工前 | HealthComponent.died 信号全仓无监听者（只有 GUT 计数），玩家死亡靠 take_hit 内 current_hp()<=0 直接触发 _enter_dead() | 接敌人 AI 时二者择一并写死（接 died 或统一返回值），消除两套死亡触发 | scripts/components/health_component.gd died 信号；scripts/player/player.gd _enter_dead |
| M3-18 | M4 敌人死亡开工前 | 2026-12-05 已在 M3 落地：hurtbox 新增 set_disabled/is_disabled，player 在 _enter_dead 调用；GUT 覆盖 | 敌人死亡直接复用该开关；玩家重生须显式 _hurtbox.set_disabled(false)（reset_motion_state 不负责重开） | scripts/components/hurtbox.gd；scripts/player/player.gd take_hit |
| M3-27 | M4 敌人 AI 开工前 | ① A1「击退 40 px/s」在 M3 物理上无法生效（敌人是 Node2D，无物理体、无位移代码）；② _spawn_hitbox 把 stats.knockback 当攻击击退施加给玩家，GDD 无「敌人招式击退玩家」数值 | 敌人实体化时一并定稿 knockback 语义；当前不新增字段（会打红 FIELDS==21 且 GDD 无数值依据） | scripts/enemies/mossguard_enemy.gd _spawn_hitbox |
| M3-29 | M4 敌人调优前 | 权威值不一致（2026-12-05 订正）：sweep_active_s 已存在且值 0.1（GDD:225 要求 0.12）；:238 判定盒偏移 13 px，.tres 用 (0,-10)；:237 后摇 0.55 s，.tres 无 recover 字段 | 调优时按 GDD 改值并补 recover；不要再新增 active 字段 | docs/GDD.md:225/:237/:238；data/enemies/mossguard_stats.tres:10-13 |
| M3-32 | M4 敌人 AI 开工前（2026-12-05 收口改期） | 两个探针复制约 50 行同名 helper（_build_floor/_reset_arena/_press/_wait_until/_block_and_wait）；收口期裁定不抽基类（无门禁收益） | M4 首个新敌人探针落地时一并评估抽公共基类 | tests/m3_probe.gd；tests/combat_probe.gd |
| M3-42 | M4 开工前 | 2026-12-05 19:21/19:22 已在 HEAD b916feb 重跑两轮 H-06 并归档 docs/evidence/m3/h06-2026-12-05/（run1.log/run2.log + SHA256SUMS + README）；本行 open 仅追踪「旧证据已丢失、不得回溯冒充」声明 | M4 入口复核：确认归档件在树、声明保留（无新重跑要求） | docs/evidence/m3/h06-2026-12-05/；docs/m3_exit_record.md E-03 行 |
| M3-43 | M4 敌人调优前 | M3-29 的订正来源：sweep_active_s 已存在值 0.1（GDD 0.12），mossguard_stats.gd FIELDS 21 项；2026-12-05 用户裁定 M4 按「改值 0.1→0.12 并补 recover」收，保留现有 active 字段 | 同 M3-29：调优时改值并补 recover | scripts/resources/mossguard_stats.gd；data/enemies/mossguard_stats.tres |
| M3-46 | M4 开工前 | H-06 重基线两轮在 HEAD b916feb、早于 H-08/H-09 改动；已在修复批次工作树复跑两轮（min59/avg60.0、PASS，证据 docs/evidence/m3/h06-2026-12-05-postfix/）；对应代码 aa5e272，其后 3484aa6/46a0611/dee9eb1 只改 CI 工具与文档（git diff aa5e272..dee9eb1 -- scripts tests 为空） | M4 入口复核：决定是否在最终交付 HEAD 重跑 H-06（或明写「证据对应修复前 b916feb」边界） | docs/evidence/m3/h06-2026-12-05-postfix/；docs/m3_exit_record.md E-03 行 |
| G-08b | M4 开工前 | feel_test.gd 布局/表现常量数据化落地（N7）；本窗口只出归属裁定书（t10 附录），不阻塞 M3 | 本课落地 feel_test 常量数据化（N7） | 33 终版方案 §6.4 G-08b 行、§5.7 N7 映射行、§9.2 A9 行；裁定书=out/exec-m1m2-fix/g08b-decision.md |
| D-14 | M4 开工前 | HUD 配方移植（未开工） | 本课落地 HUD 配方移植 | 33 终版方案 §6.4、§9.1 批 5 行 |

补充观察（任务清单未列、但 deadline 亦含 M4；2026-12-06 用户裁定 H-06/G-02 不并入本课 P0，并新增 RK031-VIS 视觉缺口登记——详 docs/open_items.md 同 ID 行）：

| ID | deadline | 承接批 | 现状 | 本课处置 | 不动原因 |
|---|---|---|---|---|---|
| H-06 | M4 出口前（判据） | M4 出口前（最终交付 HEAD 重跑两轮） | 60FPS 实测已达标（2026-12-02 原始两轮 + 2026-12-05 重跑两轮），E-03 通过 | 并入 M4 出口判据：窗口实测 fps_min≥56 且 fps_avg≥59.5，最终交付 HEAD 重跑两轮 | 用户 2026-12-06 裁定不并入本课 P0 |
| G-02 | M4/M5 计划落地前 | RK-035/036 或 M4 出口前 | L2 可玩性（M3 验收不得含） | 随 M4 计划落地处理 | 用户 2026-12-06 裁定不并入本课 P0 |
| RK031-VIS | 承接批=RK-035/036 L1 成品批或单立表现批 | RK-035/036 或单立表现批 | 本批 N/A：视觉未接入（前摇 0.55 s 变色 / 锤头橙色可弹反 / 3f@6+0.05 s 预警帧 hold / AnimatedSprite2D 挂点） | 承接批落地四项视觉 | 用户 2026-12-06 裁定方案 A：本批只交 AI 行为，视觉不接 AnimatedSprite2D；登记详见 docs/open_items.md RK031-VIS 行 |

## 5. 范围

- 课内 P0：RK-031..037。
- 课后 P1/P2：RK-038..040。
- 本课不做：M5（Boss / 菜单 / 音效 / 串关）与导出（U-03，排 M6）。

## 6. 出口判据

- L1 全程可通 + 2 检查点。
- 三种敌人 AI 单独验收。
- 死亡重生无残留。
- 血条 1 帧内掉格。
- M-01..08 全绿。
- H-06：fps_min≥56 且 fps_avg≥59.5。
- S-12 非作者轨。
- 四绿（doc_refs / constitution / run_checks / compare_golden）+ GUT + 双探针（combat_probe / m3_probe）。

## 7. 首批计划

- 批 1 = RK-031 苔甲卫 AI + 前置项（M3-17 / M3-27 / M3-29+M3-43 / M3-32 评估 / M3-46 边界）。

## 8. 诚实边界

1. 运行时探针本地 SKIP：run_checks --quiet 在本机因「未找到 Godot（PATH 无 godot）」将 runtime_probes 判 SKIP；本记录改用 godot_run_headless 实跑同一批三场景（GUT / combat_probe / m3_probe），三者 exit 0。CI 侧 run_checks --require-godot --require-verified 真跑 runtime_probes。
2. GUT stderr 含 5 条 ERROR 行，均来自负路径用例的故意 push_error（test_health_invalid_stats_fail_closed、test_health_set_stats_clamps_and_preserves_on_invalid、test_player_null_tuning_skips_combat_setup、test_player_take_hit_rejects_invalid_kind、test_hurtbox_rejects_invalid_kind_before_bookkeeping），GUT 仍 62/62 通过、[gut] pass=304 fail=0，非失败。
3. compare_golden 的 change_scope=["autoload/mcp_interaction_server.gd"] 为提示性字段（R-01：基线 captured_commit..HEAD 之间该受监视路径有改动，不判 stale，只提醒比对结果处于变更范围内）；19 场景日志在 HEAD 762f002 重采，559 键 0 diff、stale=[]。
4. CI run #16 结论来自 GitHub 公开 API（web_fetch api.github.com，未登录），未下载 job 日志逐条核对；本机无 gh CLI。
5. H-06（60FPS）未在本窗口 HEAD 762f002 重跑：属 M4 出口判据而非准入前置；现有证据为 M3 期 b916feb 与 postfix（aa5e272）两轮（见 §4 M3-42/M3-46/H-06），M4 出口前需在最终交付 HEAD 复核。
6. 时点值：HEAD=origin/main=762f00275520486c8ea57f627cf2c239d4e584ba；manifest collected_at=2026-12-06T14:03:15+08:00；本窗口=2026-12-06T14:39+08:00；CI run #16 created_at=2026-12-06T06:06:20Z。
7. 未覆盖：不实跑 CI（已在 GitHub 完成）；不重跑 H-06 fps；不评估 M5/Boss/菜单/音效/串关与导出（范围外）。

