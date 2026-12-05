# M3 出口记录（战斗第 09 课）— 2026-12-05（2026-12-06 补 §7：A8 收口重采＋S2/N2/G-03 关闭）

> 依据：`out/exec-m1m2-fix/M3-kickoff-prompt.md` §五 出口判据；批 9 开发文档 `out/exec-m1m2-fix/M3-batch09-dev.md`；S-12 非作者轨审计 `out/exec-m1m2-fix/reviews/s12-m3-exit-audit.md`。以上三件均在 gitignored 的 out/ 下，未入库（M3-50）。
> 代码基线：`58e7a60`（批 8 收口后 HEAD；本记录与批 9 台账改动在其后单独提交）。

## 1. 出口判据逐条实测

| # | 判据 | 本轮实测 | 结果 |
|---|---|---|---|
| E-01 | C01–C16 全过（战斗探针 100%） | `scenes/tests/combat_probe.tscn` headless 复跑：18/18 case ok、summary fails=0、无 SCRIPT ERROR / illegal_transition | 通过 |
| E-02 | H-03 用户试玩签收 | `docs/open_items.md` U-02 closed｜BUG-138（2026-12-05，用户签字，l1_graybox 完整通关；关卡无敌人，战斗项不在覆盖） | 通过 |
| E-03 | H-06 60FPS（fps_min≥56 且 fps_avg≥59.5） | 两轮 art_full 窗口实测（re-baselined：中间约 30s 准备；结束时间 2026-12-05 19:21:33 / 19:22:40；HEAD b916feb，相对代码基线 58e7a60 仅 docs 变更；工作树仅 docs/open_items.md 文档改动，运行期插件临时升级 autoload/mcp_interaction_server.gd、取证后 git checkout 还原；窗口 1280×720、viewport 320×180、vsync=1、run/max_fps=60、physics 60Hz）：run 1 samples=33、fps_min=58、fps_max=61、fps_avg=59.9、wall_avg=60.2、frames=2108、goal=true、PASS；run 2 samples=33、fps_min=60、fps_max=61、fps_avg=60.0、wall_avg=60.2、frames=2108、goal=true、PASS；合计 66 个每秒采样点、约 67s 墙钟（19:21:33→19:22:40；两轮间隔 30s），符合 `docs/evidence/m3/h06-2026-12-02/h06-60fps.md:29` 的「两轮合计 ≥60s」口径（该文写「背靠背」，实测两轮 end 间隔 30s）。原始日志归档 `docs/evidence/m3/h06-2026-12-05/`（run1.log / run2.log，SHA256SUMS 已核）；2026-12-02 原始批归档 `docs/evidence/m3/h06-2026-12-02/`。修复批次后又在该 b916feb + 未提交 H-08/H-09 等工作树上复跑两轮（结束 2026-12-05 19:36:48 / 19:37:50）：两轮 samples=33、fps_min=59、fps_max=60、fps_avg=60.0、frames=2108、goal=true、PASS；原始日志归档 `docs/evidence/m3/h06-2026-12-05-postfix/`。该批对应代码提交 aa5e272；其后 3484aa6/46a0611/dee9eb1 仅 CI 工具与文档，art_full 热路径未变（`git diff aa5e272..dee9eb1 -- scripts tests` 为空），M3-46 以该边界复核；本行仍保留 open 待 M4 入口复核。2026-12-05 03:12:54 / 03:13:37 旧两轮原始日志已被 godot.log 覆盖，未重建，也不以本批冒充旧证据（M3-42） | 通过 |
| E-04 | M-01..M-08 保持全绿（重采＋ci 同步） | A8 收口重采 19 场景（A8 授权：2026-12-05 批 9 窗口，用户一次性授权「完成任务」，重采与随批提交均在此授权内；授权原话记于批 9 开发文档，该件在 gitignored 的 out/ 下未入库）：compare_golden checked=559、diffs=[]、new_metrics=0、new_scenes=0、stale=[]、exit 0（M-03）；check_ci_baseline PASS 559/500/59；check_open_items J1–J9、batch_exit --exit、四脚本 self-test 复跑通过（M-02/M-04/M-07/M-08）；M-01 以本地等价复跑（19 场景 headless exit 0＋run_checks 9 PASS）。**M-05（CI 16 步）已复核（2026-12-05）**：GitHub Actions workflow `checks` 在 `414ff07` 上 run 47495813621 completed/success；代码收尾 `dee9eb1` 上 run 47519048470 completed/success（2026-12-05T12:23:44Z），job `check` 16/16 步 success（门禁相关 5 步：机械自检、GUT 单元测试、golden 快照校验（18 场景 headless 重采逐键比对）、文档引用、门禁脚本自检），M-01 的 CI 部分亦被覆盖；文档追记 `bc61696` 上 run 47519783754 completed/success（2026-12-05T12:32:09Z），job `check` 16/16 步 success；本记录此后的订正为纯文档变更，代码未动，push 后 CI 按同一 workflow 复跑；**2026-12-06 补**：本批 A8 的基线 `--write` 在 `5a1cdb1` 干净树完成（captured_commit 11efe18→5a1cdb1、previous=11efe18，见 §7） | 通过（M-01..M-08） |
| E-05 | S-12 类审计至少一轮非作者轨 | v1 非作者轨审计：门禁矩阵 10 项独立复跑全 exit 0，结论 PASS-with-findings，报告 `out/exec-m1m2-fix/reviews/s12-m3-exit-audit.md` sha256=03867BAA…2B3C9B35（报告在 out/，未入库；tracked 仅保留 sha256 前缀）。**审计后快照被编辑取代（F-4 触发）**：v1 快照为 HEAD 58e7a60＋4 篇未提交 docs，其后 open_items／archive／ledger 三篇内容被改（v1 快照 hash 与现状 DIFF；工作树 insertions 69→85），故 2026-12-05 重跑「快照刷新复核 v2」，报告 `out/exec-m1m2-fix/reviews/s12-m3-exit-audit-r2.md`（快照 hash 见其 §2，逐项证据见 §3/§4），结论 PASS-with-findings，中级 5 项已在 v2 前修复、残留仅 low/很低。独立性边界：v2 由参与过批 1/2/6/7 实现的窗口执行，只算快照刷新复核；「非作者轨」仍以 v1 为准 | 通过（v1 非作者轨＋v2 快照刷新） |

## 2. 门禁矩阵（签收基线 b916feb 实测，全 exit 0；当前工作树状态见本节末注）

| 项 | 实测 |
|---|---|
| `tools/compare_golden.py --json` | checked=559、diffs=[]、new_metrics=0、new_scenes=0、stale=[]、unreliable_result=false、change_scope=23 |
| `tools/batch_exit_check.py --json --exit` | ok=true、fails=[]；体积 notes=「numstat 合计 8（无 overage 报备）」（签收基线时点 b916feb；58e7a60 时点为 2，见 M3-41） |
| `tools/run_checks.py --quiet` | 9 PASS + runtime_probes SKIP（无 Godot 于 PATH 的既有豁免） |
| `tools/check_open_items.py` | J1–J9 全 PASS（主表 62 行；closed 27 行；U 项 2 条、超期 0；CAND 11 vs 1；归档 15 行 sha 全过）（以上为 b916feb 时点值；2026-12-05 收口批后实跑为 closed 42 行，现行以 `check_open_items.py` 输出为准） |
| `tools/check_data_contract.py` | 11 脚本 @export 默认全空；20 .tres 键全命中 |
| `tools/check_doc_refs.py` | 34 篇、492 引用、1464 路径、0 失效（allowlist 21）（b916feb 时点值；2026-12-05 补记后实跑为 504 引用 / 1499 路径，现行以 `check_doc_refs.py` 实跑为准） |
| `tools/check_constitution.py` / `check_ci_baseline.py` | PASS / PASS（559/500/59） |
| GUT | `[gut] pass=304 fail=0`（62 测试；含 H-08 新增 hurtbox 开关用例） |
| stamp | v2、19 日志；当前 `out/logs/_manifest.json` collected_commit=b916feb（签收基线时点）、collected_at=2026-12-05T16:25:02+08:00、sha256=ae069f6f…b6605（独立复算一致）；414ff07 时点重盖值见 M3-54 |
| CI（GitHub Actions `checks`） | 代码收尾 `dee9eb1`：run 47519048470，completed/success（2026-12-05T12:23:44Z），job `check` 16/16 步 success（门禁相关 5 步：机械自检、GUT、golden 18 场景重采比对、doc_refs、门禁故障注入）；文档追记 `bc61696`：run 47519783754，completed/success（2026-12-05T12:32:09Z），16/16 步；此前 `414ff07` 上 run 47495813621 亦 success |

> 上表是签收基线 b916feb 的实测数字；2026-12-05 收尾 4 笔提交（aa5e272/3484aa6/46a0611/dee9eb1）已 push，代码最终提交 dee9eb1。代码提交 aa5e272 之后 3484aa6/46a0611/dee9eb1 只改 CI 工具与文档（`git diff aa5e272..dee9eb1 -- scripts tests` 为空），art_full 热路径未变；最终 HEAD 的 18 场景 CI 重采比对、GUT 与探针均在 run 47519048470 中通过；文档追记 `bc61696` 的 run 47519783754 亦 16/16 success。§2 的 volume=8、stamp=b916feb 为签收基线口径；§2 的台账计数（主表 62 行、closed 27 行等）同为 b916feb 时点值，当前值以 `check_open_items` 实跑为准。

## 3. 收口复核（台账 8 行＋收口后修 1 行，批 9）

- closed｜BUG-139：M3-19（五个 .uid 全部 tracked，ac78ba0＋58e7a60）。
- closed｜BUG-140：M3-22（档案回填 BUG-120=§2.2f、BUG-121=§2.2g，原 §2.2f 改名 §2.2h）。
- closed｜BUG-141：M3-28（无敌窗分两步断言、C04 .tres 派生 55%/80%、打断后重开刀用例）。
- closed｜BUG-142：M3-30（复扫 docs/ 行号引用、ledger §3 勘误、后续用节锚点）。
- wontfix：M3-13（数字战斗日志未来进 golden 走 --accept-new，19 场景 0 命中）、M3-05（混提交不改史，规则已固化）。
- 保持 open 改期：M3-02（DSH 升级后首个会话复验插件覆盖）、M3-32（M4 敌人 AI 开工前评估探针基类）。
- 新增登记：M3-36（F-1 历史体积超额，只登记不追溯，M4 入口前复核）、M3-37（F-2 批 8 无开工文档）。
- 收口后修：M3-38｜BUG-143（F-3 复扫口径与计数统一为 4 文件 18 处）；A1 由「M3 出口前」改期「M4 敌人 AI 开工前」。

## 4. 审计发现处置

| 编号 | severity | 处置 |
|---|---|---|
| F-1 | medium | 批 6 整批 864 行、批 7 修 618 行超 600 且未被门禁判（体积判据 9948cbc 才并入）；按用户「只登记不追溯」登记 M3-36，机制已由 M3-34/BUG-130 修复 |
| F-2 | low | 批 8 无开工文档；不补写事后文档，登记 M3-37 并在批 9 文档记明 |
| F-3 | low | 复扫口径与计数不一致：v1 报告与本记录曾写「4 文件 14 处」（分项 3+2+1+6=12 自相矛盾），档案 §2.2ab 证据行又写「8 文件 15 处」，v1 报告另计 18 处/23 编号。本轮以 `bugs\.md[:：]\d+` 全 `docs/` 机械扫描统一为 **4 文件 18 处**（open_items 8、archive 6、ledger 3、fix_plan_b_group 1；按编号拆分 23 个），四处文案与档案证据行同步更正，登记 M3-38/BUG-143；v1 报告保持原样以保住其已入 ledger 的 sha256 |
| F-4 | info | 审计基准为 HEAD＋未提交 docs 快照；批 9 commit 后若 docs 内容再变动，须重跑审计 |

## 5. 带入 M4（不阻塞 M3 出口）

M3-02（DSH 复验）、M3-16（空中攻击已裁定允许；GDD 迁移表与 m3_probe 两用例已补，M4 只需定稿动画）、M3-17（died 信号 vs 直接触发二选一）、M3-18（M3 已加 Hurtbox set_disabled 并接玩家死亡；M4 敌人死亡复用该开关）、M3-27（敌人击退语义/实体化）、M3-29（苔甲卫 GDD 权威值 vs .tres）、M3-32（探针基类）、M3-36（F-1 历史体积超额的事后裁定/报备口径，M4 入口前复核）、A1（敌人 AI，2026-12-05 改期 M4 敌人 AI 开工前）、U-03（M6 前导出落地）、CAND-1-01（桥命令登记至 M6）。M3-21 为 wontfix（用户 2026-12-04 裁定），不属带入项。

2026-12-05 复查新增（M3-39..M3-56）：其中 M3-39/M3-40/M3-41/M3-44/M3-45/M3-47/M3-48/M3-49/M3-50/M3-51/M3-52/M3-53/M3-54/M3-55/M3-56 共 15 条已在收口批清账并转正关闭（BUG-144，证据见 docs/bugs.md 指针与档案 §2.2ad）。仍带入 M4 的仅 3 条：M3-42（旧证据缺失声明，只保留声明、不重建）、M3-43（M4 把 sweep_active_s 0.1→0.12 并补 recover，不新增 active 字段）、M3-46（M4 入口二选一：在最终 HEAD 重跑 H-06，或明写边界）。另裁定：H-07 敌人击退推迟 M4；H-09 空中攻击允许。

2026-12-06 补入 G-03 的 FPS 范围声明（关闭 G-03｜BUG-150）：M3 的 60FPS 判据只覆盖 **L1 全正式素材窗口**（art_full 场景＋H-06 两轮 33 采样：fps_min≥56、fps_avg≥59.5）；**L2/Boss 等内容化关卡与全关卡 FPS 压测移到 M4 之后**，判据仍按 H-06，不在 M3 出口结论内。

## 6. 诚实边界

- 18 个 headless 场景未逐行目检 stdout，只核 exit_code 与全量指标比对。
- art_full 已补两轮（各 33 采样、合计 66 点，run1 结束到 run2 结束约 67s；两轮间隔 30s，非连续采样）；未做多日/多次抖动统计。
- E-05 的 v2 复核由本窗口执行，本窗口参与过批 1/2/6/7 实现，不满足严格「非作者轨」，只能算快照刷新复核。
- F-3 的 v1 报告算术（§7 把 250＋428＋204 与区间净 864 并列）保持原样不改史，订正口径写在本记录 §4 与 v2 报告。
- 批 9 docs 改动已于 `414ff07` 提交并 push；E-04 的 M-05 复核、§2 CI 行与 ledger 同日行为 2026-12-05 push 后补记；此后若再改本记录，审计 F-4 的重跑条件照旧。
- 2026-12-05 收尾 4 笔提交（aa5e272 代码、3484aa6 门禁、46a0611 证据、dee9eb1 台账）已 push 到 `dee9eb1`；CI run 47519048470 16/16 success；文档追记 `bc61696` 的 CI run 47519783754 亦 16/16 success。
- A8 重采（2026-12-06）的 art_full 窗口跑了两次：第一次因读取插件输出的字段名写错（读 `output`，实为 `stdout`）丢了前段日志，整份弃用；入库的是第二次（autoload.status=ok、stdout 5542 B、stderr 0 B）。两次 `frames` 都是 2108，但第一次 `fps_min=58`、第二次 `fps_min=60`（fps 族不入指标，不影响比对）。
- A8 重采里 `tests__tile_palette_test.log` 与本批前日志不同：新增 4 条 `[level] zone_enter name=S0_start` 与重复的 `[level] zone_exit`，行数 83→87；都是纯字符串行（无数字键），compare_golden 判 `new_metrics=0`、`diffs=[]`。`hello.log` 的 `t_ms=` 与 levels/l1_traversal 的 `[debug] fps=` 抖动属被跳过族。
- M3 不覆盖：音效（G-05）、L2 可玩性（G-02）、敌人 AI 与重生（M4）、真机/导出包。

## 7. A8 收口重采（2026-12-06，关闭 S2｜BUG-148）

- 授权点：用户 2026-12-06 指令「1.完成收口（收口后复查是否有遗漏）」＝A8 重采授权；重采与本笔提交均在该授权内（B7-c 要求「重采」与「授权」同段记录，即本节）。
- 执行基线：干净树 HEAD `5a1cdb1`（收口第一笔：O-2/O-3 与 §4 断表修复）；旧日志整目录备份 `out/logs.before-a8-2026-12-06/`（20 文件，gitignored）。
- 采集：19 场景全部 exit 0——18 个 headless（`godot_run_headless`，不经插件 `ensureInteractionAutoload`，autoload 未被覆盖）＋ `scenes/tests/art_full_test.tscn` 窗口跑（`godot_run_project`，autoload.status=ok；stdout 5542 B、stderr 0 B；samples=33、fps_min=60、fps_avg=60.0、wall_avg=60.1、frames=2108、goal=true、result=PASS）。
- 比对：`py -3.12 tools/compare_golden.py --json` → checked=559、diffs=[]、new_metrics=0、new_scenes=0、stale=[]、exit 0（change_scope 23）。
- 重建基线：`py -3.12 tools/compare_golden.py --write`（干净树）→ captured_commit=`5a1cdb108dca23e7141941760be8977030c81d8e`、captured_dirty=0、previous_captured_commit=`11efe18d1911ad7150d931903d3678c696ccf750`（BUG-146 修复后的「来源前移」分支，不是自指）；`git diff` 只动 3 行头部（captured_at / captured_commit / previous_captured_commit），指标体未动。
- CI 基线：`py -3.12 out/exec-m1m2-fix/b5-t74-ci-export.py` → 18 场景 / 500 键（local 559 − art_full 59）；`py -3.12 tools/check_ci_baseline.py` → PASS 559/500/59。
- B7 四条对照：a) 期间容忍 stale；b) 未用 `--allow-stale`、也没有把其输出写进汇报；c) 收口重采走授权点并在本节同段记录；d) 重采后 `new_metrics=0` 复跑（上文）。
- 台账：S2 → closed｜BUG-148；同批关闭 N2 → BUG-149、G-03 → BUG-150（证据见 `docs/bugs.md` 指针与档案 §2.2ah/§2.2ai/§2.2aj）。
- 边界：日志与清单在 gitignored 的 `out/` 下，仓库内只留基线、ci 基线与本节记录；本次未重跑 H-06 的窗口两轮（沿用 2026-12-05 归档），art_full 本次的 fps 数据只用于本场景日志；本笔提交后需把 `out/logs` 重新 stamp 到新 HEAD 才能过 provenance 校验（日志内容不变，不改本节数字）。
