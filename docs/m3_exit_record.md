# M3 出口记录（战斗第 09 课）— 2026-12-05

> 依据：`out/exec-m1m2-fix/M3-kickoff-prompt.md` §五 出口判据；批 9 开发文档 `out/exec-m1m2-fix/M3-batch09-dev.md`；S-12 非作者轨审计 `out/exec-m1m2-fix/reviews/s12-m3-exit-audit.md`。
> 代码基线：`58e7a60`（批 8 收口后 HEAD；本记录与批 9 台账改动在其后单独提交）。

## 1. 出口判据逐条实测

| # | 判据 | 本轮实测 | 结果 |
|---|---|---|---|
| E-01 | C01–C16 全过（战斗探针 100%） | `scenes/tests/combat_probe.tscn` headless 复跑：18/18 case ok、summary fails=0、无 SCRIPT ERROR / illegal_transition | 通过 |
| E-02 | H-03 用户试玩签收 | `docs/open_items.md` U-02 closed｜BUG-138（2026-12-05，用户签字，l1_graybox 完整通关；关卡无敌人，战斗项不在覆盖） | 通过 |
| E-03 | H-06 60FPS（fps_min≥56 且 fps_avg≥59.5） | 背靠背两轮 art_full 窗口实测（2026-12-05 03:12:54 / 03:13:37；HEAD 58e7a60；窗口 1280×720、viewport 320×180、vsync=1、run/max_fps=60、physics 60Hz）：两轮均 samples=33、fps_min=60、fps_max=60、fps_avg=60.0、wall_avg=60.2、frames=2108、goal=true、result=PASS；合计 66 个每秒采样点 ≈66s 采样墙钟，符合 `out/exec-m1m2-fix/h06-60fps.md:29` 的「背靠背两轮 ≥60s」口径。批 9 原记录为单轮 samples=33（≈35s、fps_min=58、fps_avg=59.9），阈值达标但采样时长不达口径，故本轮补跑第二轮 | 通过 |
| E-04 | M-01..M-08 保持全绿（重采＋ci 同步） | A8 收口重采 19 场景：compare_golden checked=559、diffs=[]、new_metrics=0、disappeared=0、stale=[]、exit 0（M-03）；check_ci_baseline PASS 559/500/59；check_open_items J1–J9、batch_exit --exit、四脚本 self-test 复跑通过（M-02/M-04/M-07/M-08）；M-01 以本地等价复跑（19 场景 headless exit 0＋run_checks 9 PASS）。**M-05（CI 10 步）已复核（2026-12-05）**：GitHub Actions workflow `checks` run 47495813621，head_sha=`414ff07`，completed/success；job `check` 全部 16 步 success（门禁相关 5 步：机械自检、GUT 单元测试、golden 快照校验（18 场景 headless 重采逐键比对）、文档引用、门禁脚本自检），M-01 的 CI 部分亦被覆盖；本记录此后的订正为纯文档变更，代码未动，push 后 CI 按同一 workflow 复跑 | 通过（M-01..M-08） |
| E-05 | S-12 类审计至少一轮非作者轨 | v1 非作者轨审计：门禁矩阵 10 项独立复跑全 exit 0，结论 PASS-with-findings，报告 `out/exec-m1m2-fix/reviews/s12-m3-exit-audit.md` sha256=03867BAA…2B3C9B35。**审计后快照被编辑取代（F-4 触发）**：v1 快照为 HEAD 58e7a60＋4 篇未提交 docs，其后 open_items／archive／ledger 三篇内容被改（v1 快照 hash 与现状 DIFF；工作树 insertions 69→85），故 2026-12-05 重跑「快照刷新复核 v2」，报告 `out/exec-m1m2-fix/reviews/s12-m3-exit-audit-r2.md`（快照 hash 见其 §2，逐项证据见 §3/§4），结论 PASS-with-findings，中级 5 项已在 v2 前修复、残留仅 low/很低。独立性边界：v2 由参与过批 1/2/6/7 实现的窗口执行，只算快照刷新复核；「非作者轨」仍以 v1 为准 | 通过（v1 非作者轨＋v2 快照刷新） |

## 2. 门禁矩阵（本轮实跑，全 exit 0）

| 项 | 实测 |
|---|---|
| `tools/compare_golden.py --json` | checked=559、diffs=[]、new_metrics=0、new_scenes=0、stale=[]、unreliable_result=false、change_scope=23 |
| `tools/batch_exit_check.py --json --exit` | ok=true、fails=[]；体积 notes=「numstat 合计 2（无 overage 报备）」 |
| `tools/run_checks.py --quiet` | 9 PASS + runtime_probes SKIP（无 Godot 于 PATH 的既有豁免） |
| `tools/check_open_items.py` | J1–J9 全 PASS（主表 44 行；closed 27 行；U 项 2 条、超期 0；CAND 11 vs 1；归档 15 行 sha 全过） |
| `tools/check_data_contract.py` | 11 脚本 @export 默认全空；20 .tres 键全命中 |
| `tools/check_doc_refs.py` | 30 篇、485 脚本引用、1453 路径、0 失效（allowlist 21） |
| `tools/check_constitution.py` / `check_ci_baseline.py` | PASS / PASS（559/500/59） |
| GUT | `[gut] pass=299 fail=0`（61 测试；批 9 未新增用例） |
| stamp | v2、19 日志；本次订正时重盖于 `414ff07`（collected_at 2026-12-05 15:23:10）、sha256=ae069f6f…b6605（独立复算一致）；提交后按流程重盖为当前 HEAD，日志内容与 sha 不变 |
| CI（GitHub Actions `checks`） | run 47495813621，head_sha=`414ff07`，completed/success；job `check` 全部 16 步 success（门禁相关 5 步：机械自检、GUT、golden 18 场景重采比对、doc_refs、门禁故障注入） |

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

M3-02（DSH 复验）、M3-16（空中攻击是否允许＋GDD 迁移表）、M3-17（died 信号 vs 直接触发二选一）、M3-18（死亡即禁用受击/攻击盒）、M3-27（敌人击退语义/实体化）、M3-29（苔甲卫 GDD 权威值 vs .tres）、M3-32（探针基类）、M3-36（F-1 历史体积超额的事后裁定/报备口径，M4 入口前复核）、A1（敌人 AI，2026-12-05 改期 M4 敌人 AI 开工前）、U-03（M6 前导出落地）、CAND-1-01（桥命令登记至 M6）。M3-21 为 wontfix（用户 2026-12-04 裁定），不属带入项。

## 6. 诚实边界

- 18 个 headless 场景未逐行目检 stdout，只核 exit_code 与全量指标比对。
- art_full 已补背靠背两轮（各 33 采样、合计 66 点 ≈66s）；未做多日/多次抖动统计。
- E-05 的 v2 复核由本窗口执行，本窗口参与过批 1/2/6/7 实现，不满足严格「非作者轨」，只能算快照刷新复核。
- F-3 的 v1 报告算术（§7 把 250＋428＋204 与区间净 864 并列）保持原样不改史，订正口径写在本记录 §4 与 v2 报告。
- 批 9 docs 改动已于 `414ff07` 提交并 push；E-04 的 M-05 复核、§2 CI 行与 ledger 同日行为 2026-12-05 push 后补记；此后若再改本记录，审计 F-4 的重跑条件照旧。
- M3 不覆盖：音效（G-05）、L2 可玩性（G-02）、敌人 AI 与重生（M4）、真机/导出包。
