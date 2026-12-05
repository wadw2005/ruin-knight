# 监管台账（supervision_ledger）

> **出具**：2026-11-17。角色：监管者（不写代码，只做准入、验收、复盘、改规则）。
> **规则来源**：`docs/fix_strategy.md` §13（准入六项 / 出口验收 / 衍生上报单 / 更新流程）。
> **边界**：BUG 状态以 `docs/bugs.md` §2 为准，批次范围以 `docs/fix_plan_all_bugs.md` §3 为准；
> 本文件只记「这一批是怎么被签收或退回的」以及上报单存档，**不复述**上面两个文件的内容。
> **写者**：只有队长（监管者）写。修复成员不得写本文件与 `docs/bugs.md` 的台账行，
> 也不得自取 BUG 编号；它们只把证据留在任务卡的 output 里，由队长回填（避免双写，见策略 §13.1 与 §13.8）。
> **2026-11-17 增**：本表按「任务卡」登记（策略 §13.7）——批次、卡 id、write scope 三者一一对应。
> **证据路径口径（2026-11-29 立）**：本表与后文出现的 `out/...`（报告、探针、日志、fixture）都是本机临时证据——`out/` 已 gitignore、不入库，新克隆上不存在；可入库的证据只有提交哈希与本文件正文。复查时重跑命令，不要指望读到别人的 `out/`；写新行引用 `out/` 时必须标注「未入库」。
> **性质**：监管活台账（现状文件，不是历史稿）；批次结论只在这里记一次，不复述 `docs/bugs.md` 的状态。

---

## 1. 批次验收表

一行一个批次。结论只用三种：**签收** / **退回**（附一句话原因）/ **作废**（整批 revert）。
write-scope 交叉核对只写两种：**通过**（与在飞批次的文件清单零重叠）/ **重叠:文件名**（重叠即退回或改成依赖边，见策略 §13.9）。
证据指针写卡 id 与我复跑的三行结论所在行，不写「见对话」——对话不可复核。
「范围」列对超过 H3 默认上限的批次，另记：机制名 + `git diff --numstat` 的新增+删除合计（上限数字只在策略 §2 的 H3 行，本表不复述）。

| 批次 | 范围（BUG 编号） | 任务卡 id | 责任人 | 准入 | 出口 | 结论 | 衍生条数 | write-scope 交叉核对 | 证据指针 |
|---|---|---|---|---|---|---|---|---|---|
| C-2026-11-27 | BUG-023..030, 083, 088, 089（11 条） | 未开卡（用户在自己的新窗口直接派发，走 §13.12 文件交接） | 修复窗口（C 批） | 未交准入包（缺逐条探针红绿与基线五项记录） | 交付时 golden 仍为 516 且 28 键已过期；台账未回填；两条衍生未编号；「8 项」口径已与脚本不符 | 退回 | 4（BUG-102 / 103 / 104 / 105） | 通过（与 F 批文件清单零重叠） | `out/handoff/C-batch-report.md`（149 行）+ 我在 `6dfdd0e` / `a7b72a2` 上复跑的三行结论；缺口与整改见下方「C 批退回说明」 |
| S-2026-11-28 | guard-2026-11-28：BUG-104 判据口径收窄（显式受监视路径） | 未开卡（用户裁定方案 A，监管窗口代执行） | 监管窗口（**写域例外**，见策略 §13.1 例外条） | 本对话实测：`6e5bd0c` 只改 `tools/check_doc_refs.py` 即判 `[stale]` exit 2 | 三绿；`--self-test` 10/10；`tools/compare_golden.py` 复跑 `PASS: golden 528` | 签收（待用户复核 diff） | 0 | 通过（`tools/compare_golden.py` 单文件代改，未与在飞批次重叠） | 本行 + 策略 §4 / §12 第 11 条；numstat 见收工汇报 |
| S-2026-11-28b | guard-2026-11-28b：受监视判据补扩展名维度（`UNWATCHED_SUFFIXES`） | 未开卡（监管窗口代执行，同 §13.1 例外条） | 监管窗口（**写域例外**） | 本对话实测：`b2bdcfb` 含 `assets/README.md` 与 `.gitkeep` 删除，提交后即判 `[stale]` exit 2 | 三绿；`--self-test` 12/12（`b642406` 修正 `.uid` 后 13/13）；`compare_golden` 复跑 `PASS: golden 528` | 签收（待用户复核 diff） | 0 | 通过（`tools/compare_golden.py` + 文档，单文件代改） | 本行 + 策略 §4 第 2 条 / §12 第 12、13 条 / 变更记录；numstat 见收工汇报 |
| F-2026-11-28 | BUG-076 / 087 / 104 / 105 / 106 / 107（F 批 6 条） | 未开卡（用户 2026-11-28 派发 F 批，修复窗口执行） | 修复窗口（F 批） | 104/105 已在 C 批整改中登记；076/087/106/107 的探针红绿、三类断言与三绿记在 `out/handoff/F-batch-report.md` | 三绿；`--self-test` 16/16；19 场景 / 529 指标；`git diff --check` 0 | 签收（代码 `a8b3404` + 基线 `c3bc1de`；E2 两行注释已由 `7c23c4e` 修完） | 2（BUG-110 / BUG-111，归 E1） | 通过（`follow_camera.gd` / `feel_test.gd` / `art_full_test.gd` / `compare_golden.py` + 基线，与在飞批次零重叠） | `out/handoff/F-batch-report.md`；本行 + §2.2.6 / §2.2.7 |
| E1-2026-11-28 | BUG-042..052 中「门禁语义 / 生成器口径 / 仓库残留」（实收 6 项）+ BUG-095 + BUG-110 / 111；衍生 112 / 113 发号 | 未开卡（用户 2026-11-28 派发 E1，修复窗口执行） | 修复窗口（E1） | 三条门禁脚本先红后绿；`--self-test` 5/19/6；基线绑定 `e6aa8f7` | 三绿；110/111 已修、095 移入已修；基线重绑 `49859ff`（529 指标不变）；112/113 已修 `72dadea`，基线 `e1e0385` 重采 | 签收（代码 `335c6ba` + `e6aa8f7` + `72dadea`，基线 `49859ff` + `e1e0385`；待用户复核 diff） | 2（BUG-112 / BUG-113） | 通过（`tools/` + 文档 + `data/` 采集，与在飞批次零重叠；112/113 后扩到 `scripts/` / `tests/`） | `out/handoff/E1-planA-report.md` / `E1-rework-2026-11-28-report.md` / `E1-BUG-112-113-report.md`；本行 + §2.2.8 / §2.2.9 |
| E2-2026-11-28 | E2 美术生成器安全：BUG-042..052 剩余四项（recolor 双槽 / 编码无关 `--check`、compose 幂等、`hand_edits` 写前断言、`recover_ctex` 参数化） | 未开卡（用户 2026-11-28 派发） | 修复窗口（E2） | 四条改前红原文见报告 | 三绿；四脚本 `--self-test` / `--check` 全 exit 0；`assets/` 零改动 | 签收（`09a0b21`，4 文件 +284/−33） | 0 | 通过（仅 `tools/` 四个生成器，与在飞批次零重叠） | `out/handoff/E2-report.md` |
| G7-2026-11-28 | 组 7：BUG-096 / 102 / 103 / 108 / 114 / 115（6 条） | 未开卡（用户 2026-11-28 派发） | 修复窗口（E1 续作） | 六条探针与 self-test 见报告 | 三绿；`compare_golden --self-test` 21/21；`run_checks --self-test` 5/5；重采 `77c2233` 后 19 场景 / 529 指标 | 签收（`e381ec0` 7 文件 +199/−30；基线 `77c2233`）；**批外遗留（2026-11-28 已完成）**：§2.3 编号对账（BUG-036 归 D 组，B-06..B-10 逐条结论）、bin 14 PNG 与 `junk.gd`/`.uid` 删除、`credits` 由 BUG-031 覆盖、`git archive` 冷启动 8 项静态 PASS + 冷色图集 OK（`out/handoff/E1-group7-leftovers-report.md`） | 0 | 通过（`tools/` + CI + 文档 + golden） | `out/handoff/E1-group7-report.md`、`out/handoff/E1-group7-leftovers-report.md` |
| G8-2026-11-29 | 组 8 收尾复核回填：缺口表 3 行（G-05 / G-08 / G-09）、计划 2 处（对话 8 范围、§7-2 举例）、§9 2 行（计划稿寿命到复查点、编号复用触发条件）、§2.2 整表归档 | 未开卡（用户 2026-11-29 把组 8 报告交监管窗口） | 修复窗口（组 8 只读复核）+ 监管窗口回填（写域例外） | 报告：HEAD `e055b3d`、工作区空、代码/docs/tests 零改动；监管侧逐条复跑取证：`AudioStreamPlayer` 全在 `autoload/mcp_interaction_server.gd`（gameplay 0 处）、`scripts/levels/feel_test.gd:16-23` 共 8 个 `COLOR_*`、golden 里 `level_data_check` 有 13 条 rect 键、`docs/backlog.md:225` M3 未开始、`docs/history/` 原只有 2026-11-16 两件 | 三绿：`PASS: doc_refs 24 篇` / `PASS: 8 项检查通过；跳过 1 项（runtime_probes）` / `PASS: 19 个场景 / 529 个指标`；台账非空行 338 → 313（≤320） | 签收（回填完成，待用户复核 diff） | 0 | 通过（只碰 `docs/`；`tools/`、`tests/`、`assets/`、`data/` 零命中） | 本行 + `docs/bugs.md` §4 缺口表 / §9 寿命表 / §2.2 指针 + `docs/history/bugs-archive-2026-11-28.md`；彻底收口（按组把 §3 明细也迁档案）未做——§3 现状已是指向 2026-11-16 档案的指针，不阻塞上限 |
| G9-2026-11-29 | 文档归属与归档收口：out/ 证据口径 3 篇、计划稿方案存档 banner、credits 退役交接稿勘误、编号复用表保留裁定、6 篇过程文档性质标记、审计模板 §2 去硬数字 | 未开卡（用户 2026-11-29 把审计窗口的「文档归属与处置清单」交监管窗口） | 监管窗口（**写域例外**，见策略 §13.1 例外条） | 清单逐条复跑取证：docs/handoff_rk017.md Test-Path 为假；`docs/audit-2026-11-12.md` 与 `docs/b_group_rerun_notes.md` 各有活引用（`docs/backlog.md` / `docs/derived_bugs.md` / 两份计划稿），移档即断链；默认 `tools/compare_golden.py` 的 12 处差异经查是本机 `out/logs` 早于 `a07ad9b` 的旧采集，同日新采集（`out/audit-2026-11-29/round8/logs`）实测 `PASS: 19 个场景 / 539 个指标` | 三绿：`PASS: 25 篇文档…全部成立（参数 0，豁免 24 条）` / `PASS: 8 项检查通过；跳过 1 项（runtime_probes），未验证 2 条已汇总` / `PASS: 19 个场景 / 539 个指标与基线一致`；台账非空行 316（上限 320） | 签收（回填完成，待用户复核 diff） | 0 | 通过（只碰 `docs/`；`tools/`、`tests/`、`data/`、`assets/`、`tests/golden` 零命中） | 本行 + `out/audit-2026-11-29/100-doc-ownership.md` §1/§2 + 策略 §13.6 的 2026-11-29 行 |
| CI-2026-11-29 | 门禁自检接入 CI：`check_data_contract` / `check_art_metrics` / `run_checks` / `check_constitution` 四条并入既有「门禁脚本自检」step（原只有 `check_doc_refs` + `compare_golden`） | 未开卡（用户 2026-11-29 回「现在接4个」） | 监管窗口（**写域例外**，只改 CI 文件） | 本对话实测六个 `--self-test` 全 rc=0（5 / 21 / 7 / 7 / 5 例 + constitution PASS）；四个新脚本均纯 Python、不依赖 Godot 与 out/logs | 判据一个没改，只加执行点；接入后六个自检复跑全绿，三绿不变 | 签收（待用户复核 diff） | 0 | 无（只动 `.github/workflows/constitution.yml`） | `.github/workflows/constitution.yml` 第 26-36 行（step 内 6 条命令） |
| M3-PREP-2026-11-30 | M3 前置三件事：GUT vendor + headless runner、CI 装 Godot 真跑探针与 GUT、PROP_Z 阶段裁决 | 未开卡（用户按原 M3 前置交接稿开窗口执行；该稿 2026-12-01 退役，索引见 `docs/history/handoff_retired_2026-11-16.md`；行数按策略 §13.2 报备并适用 vendored 例外） | 修复窗口（M3-PREP）+ 监管窗口回填（写域例外） | vendor 字节级一致（上游 259 / 入库 259、0 diff、2 545 856 B）；`run_checks` 缺引擎红 / 新克隆绿；GUT 假绿机理与双 grep 断言见 `docs/bugs.md` BUG-102 收口段 | 三绿：`PASS: doc_refs 26 篇`（2026-12-01 退役交接稿后 25 篇） / `PASS: 8 项检查通过；跳过 1 项（runtime_probes）`（本机 shell 无引擎）/ `PASS: 19 个场景 / 539 个指标`；`assets/`、`art_source/`、`scripts/`、`data/` 零命中，`project.godot` 0 diff | 签收（代码 `3604257` + `7855608` + `a0d65d0` + `fed66af`，基线 `ccd421b`；真实 Actions run 46422790091 success） | 0（首跑因版本断言误红属本批自身缺陷，同批 `fed66af` 修正，未另发号） | 通过（限 `addons/gut`、`tests/gut/`、`tests/gut_runner.gd`、CI 与 docs 指定行，不碰 gameplay） | `out/handoff/M3-PREP-report.md`、本节上两段、`docs/bugs.md` BUG-102 收口段 |

> **2026-11-30 写域/行数例外（M3-PREP，vendored 依赖）**：M3 前置批要把 GUT 以源码整目录入库（`addons/gut`），行数远超策略 §2 的 H3 上限，执行窗口按 §13.2 申请行数报备。监管窗口裁定：**只对第三方 vendored 依赖开逐目录例外，非常设豁免**，条件五条——上游 release 原样不改一行；单独一笔 `chore(vendor)` 并写明 tag + sha256 + 文件数 + 字节数 + 许可证位置；与 runner、CI、回填分笔且各自可 revert；门禁口径与项数不变；下一份 vendored 依赖重新申请。细则见策略 §2「H3 的 vendored 例外」与 §13.2。**本段不占批次行**——该批已交付并签收（见上表 M3-PREP 行）；本段只留例外裁定记录。

> **2026-11-30 M3-PREP 复验（监管窗口亲跑，基线 `e5914b5`，工作树未提交）**：vendor 字节级一致——解压上游 zip 后与工作树逐文件 sha256 比对，上游 259 / 入库 259、仅上游 0、仅入库 0、内容不同 0，共 2 545 856 B，`addons/gut/plugin.cfg` 记 9.7.1；zip sha256 与报告一致；`git ls-files -z --cached --others --exclude-standard` 计 881，与报告「新克隆 881 文件」一致。报告有一处断言必须纠正：**新增受监视文件提交后仍判 `[stale]`**——`tools/compare_golden.py:368-374` 用 `git diff {captured_commit}..HEAD` 判过期，把 `scenes/tests/gut_runner.tscn` 等 5 个新文件写进历史后，范围里照样出现受监视路径，只有全量重采才能签收第三绿。真实 GitHub Actions：首跑 [run 46419978401](https://github.com/wadw2005/ruin-knight/actions/runs/46419978401)（`30239f5`）在「安装 Godot」step 因版本断言误红（官方 linux 构建输出 `4.7.2.stable.official.ed1daf0fb`，不带 `Godot Engine v` 横幅），其后 import / 机械自检 / GUT 全 skipped；`fed66af` 把断言改成可选前缀并先回显实际值后，[run 46422790091](https://github.com/wadw2005/ruin-knight/actions/runs/46422790091) 结论为 success（10 个 run step 全 success）。**监管窗口未自行复核这两条 run**：本机 TLS 出网被拦（`curl` 报 `SEC_E_NO_CREDENTIALS`），结论来自执行窗口的 Actions API 摘录，与其提交信息、`docs/bugs.md` 与 `docs/tools.md` 三处自洽；首次真实首跑即抓出「文档写 `--version` 前缀、官方构建无横幅」这类只在真环境暴露的错误，本身也证明 CI 判据确实在跑而不是空转。**已提交落地**：`3604257`（vendor 259 文件）+ `7855608`（runner 与 smoke 5 文件）+ `a0d65d0`（CI 与台账回填 3 文件）+ `ccd421b`（基线重采，captured=a0d65d0）；重采确为实跑（18 场景 headless + `art_full_test` 窗口），逐指标 missing 0 / extra 0 / changed 0，`PASS: 19 个场景 / 539 个指标`。一处披露缺口备查：`docs/tools.md` 第 1 行的 UTF-8 BOM 删除随 `a0d65d0` 入库，但该笔提交信息未点名（一字节、对判据无影响，记此以免日后核对 diff 时误判为夹带格式化）。

> 组 8 报告里一处计数经监管复跑纠正：`AudioStreamPlayer` 实测 14 行（全在 `autoload/mcp_interaction_server.gd`），报告写 12；回填行因此不含命中数，只写落点（`docs/bugs.md` §9 的「引用行不写死行号与命中数」同理）。

> **2026-11-29 收口说明（G9）**：默认 `tools/compare_golden.py` 当时报 12 处差异，根因是本机 `out/logs` 还是 2026-11-28 的旧采集（早于 `a07ad9b` 的判据与关卡改动），审计窗口在 `out/audit-2026-11-29/100-doc-ownership.md` §1 记了同一现象。已把当天新采集同步进 `out/logs`（旧集备份 `out/logs_stale_2026-11-29`），默认比对恢复 PASS 539——`out/` 不入库，这次同步不产生仓库改动。

**C 批退回说明（2026-11-27，队长复核）**：11 条 BUG 的代码与 4 个探针场景已实修（证据在报告与 `6dfdd0e` / `a7b72a2` 两笔提交里），退回针对的是**交付物完整性**，不是代码质量——
1. 台账未回填：交付时 §2.1 仍把 11 条列成未修（队长本次已补 `docs/bugs.md` §2.2 一行，见该节）。
2. golden 过期：交付时那句 `PASS: 19 个场景 / 516 个指标` 是「上次采集的日志 vs 基线」，7 个场景的 28 个 `camera|room=3200x180` 键已随 BUG-026 失效 → 促成 BUG-104（已修 `0b3c6c8`）。
3. 衍生未编号 + `runtime_probes` 未进 `docs/bugs.md` §9 → 登记 BUG-102 / 103。
4. 「8 项」口径已与脚本不符（实际输出 9 行）→ 已随活文档回填。

> **2026-11-28 整改复验（监管窗口）**：上述 1–4 项均已闭合——①台账已回填 `docs/bugs.md` §2.2；②golden 已由 `0b3c6c8` 绑定源版本、`df0e0b4` 重采为 19 场景 / 528 指标（采集 HEAD `9b11c7a`；F 批后再到 529，见 F 行）；③衍生 102/103/104/105 已有正式编号，106/107 于 2026-11-28 登记、108/109 同日由监管窗口发号；④门禁统一为 9 行 = 8 项静态 + `runtime_probes`（无 Godot 时 SKIP；CI 恒 SKIP 仍是 BUG-102）。C 批代码证据：`6dfdd0e` / `a7b72a2`。
> 表内「结论」列保留 2026-11-27 的**退回**不改写（历史签收记录）；就代码与证据本身而言，整改后可视为**已闭合**，剩余 076/087/106/107 已于 2026-11-28 由 F 批修完，不由 C 批承担。

**F 批（BUG-076 / 087 / 104 / 105 / 106 / 107）2026-11-28 已交验收包并签收**：104 / 105 由 `0b3c6c8` / `9b11c7a` / `df0e0b4` 落地；076 / 087 / 106 / 107 由 `a8b3404` 修完，基线 `c3bc1de` 重采 528 → 529。E2（`tests/art_full_test.gd:7` / `:18` 两行注释精度）不影响判据与指标，已于 `7c23c4e` 修完（仅注释）；F-D01 / F-D02 已于 2026-11-28 发号 **BUG-110 / BUG-111**、归 E1，八字段见 §2.2.6 / §2.2.7，并已随 E1 `e6aa8f7` 修复。

---

## 2. 衍生 BUG 上报单存档

按策略 §13.4 的八字段逐条记录；本批没有衍生上报就写「本批无衍生上报」，不许留空行冒充。

### 2.1 上报单模板（复制后用）

| 字段 | 内容 |
|---|---|
| 编号 | （由队长分配，成员不许自取；从台账实测最高号顺延） |
| 产生批次 | （批次号 + 任务卡 id） |
| 触发动作 | |
| 现象（命令 + 原文） | |
| 根因分类 | |
| 为什么策略没拦住 | |
| 建议新增判据 | |
| 影响面 | |

### 2.2 已收上报单

> 2026-11-27 首次入档：C 批 4 条（102 / 103 / 104 / 105）。编号由队长分配，成员未自取。

#### 2.2.1 BUG-102 `runtime_probes` 在 CI 永不执行（SKIP 与 PASS 同色）

| 字段 | 内容 |
|---|---|
| 编号 | BUG-102（已登记 `docs/bugs.md` §2.1，组 7） |
| 产生批次 | C 批（未开卡，走 §13.12 文件交接） |
| 触发动作 | C 批把 4 个探针场景接进 `tools/run_checks.py` 的 `RUNTIME_PROBE_SCENES` 后，在 CI 复跑 run_checks |
| 现象（命令 + 原文） | `.github/workflows/constitution.yml` 只有 checkout / setup-python / pip / `run_checks.py` / `check_doc_refs.py`，**无 Godot、无 RK_GODOT**；本地无 Godot 时 `run_checks` 打 `PASS: 9 项检查全部通过，跳过 1 项（runtime_probes），未验证 2 条已汇总` 且 exit 0 |
| 根因分类 | ④（判据只覆盖一部分 / fail-open） |
| 为什么策略没拦住 | §4 只要求「探针先红后绿」，没要求「探针必须有执行者」；§13.3 出口验收只读退出码，SKIP 与 PASS 同色 |
| 建议新增判据 | 出口验收要求逐条列出「本批新增或依赖的探针场景 + 本轮实际执行而非 SKIP」；CI 侧要么装 Godot，要么把该行从 PASS 口径降级为显式「未验证」并要求出现在汇报里 |
| 影响面 | 门禁与汇报口径；不影响运行时。风险是 4 个探针场景长期无人跑却显示绿（2026-11-29 起 `runtime_probes` 为 5 探针 + 5 回归场景） |

#### 2.2.2 BUG-103 `tools/check_constitution.py` 仍白名单放行 tuning 快照

| 字段 | 内容 |
|---|---|
| 编号 | BUG-103（已登记 `docs/bugs.md` §2.1，组 3） |
| 产生批次 | C 批（BUG-089 整改的副作用） |
| 触发动作 | 按 BUG-089 的裁定「`player_tuning_<ts>.tres` 不入库」，只改了 `.gitignore` |
| 现象（命令 + 原文） | `tools/check_constitution.py:47-49` 的 `TUNING_SAVE` 注释仍写「允许保留在 data/ 下」，与 BUG-089 口径相反；该白名单在宪法扫描时继续放行这些文件 |
| 根因分类 | ③（注释与判据相反） |
| 为什么策略没拦住 | §3 步 4「改路径/删参/改默认值必全仓 grep」被当成「找引用」，没把「同一事实的第二处判据（白名单 / ignore / allow）」列进 grep 目标 |
| 建议新增判据 | 改任何「某类文件该不该入库」的规则时，同时 grep 白名单、`.gitignore`、allow 三处 |
| 影响面 | 门禁口径；无运行时影响 |

#### 2.2.3 BUG-104 golden 未绑定源版本（快照型 fail-open，已修）

| 字段 | 内容 |
|---|---|
| 编号 | BUG-104（已修 `0b3c6c8`，基线 `df0e0b4`；登记 `docs/bugs.md` §2.1 已移入 §2.2） |
| 产生批次 | C 批（队长验收时暴露） |
| 触发动作 | 把 `tools/compare_golden.py` 的 PASS 读成「HEAD 无数值回归」 |
| 现象（命令 + 原文） | BUG-026 把相机缺省改 0 后，7 个场景 28 个 camera 行里 room=3200x180 那组键失效，而 `compare_golden` 只比「上次采集的日志 vs 基线」、不重跑场景也不看 HEAD → 仍打 `PASS: 19 个场景 / 516 个指标与基线一致` |
| 根因分类 | ④c（派生快照未绑定源版本，见 §1.2 增补） |
| 为什么策略没拦住 | 旧 §4 只有四类探针，没有「快照型」；三绿里这一绿被当成「本 HEAD 的数值回归结论」引用 |
| 建议新增判据 | 快照自带 `captured_commit` / `captured_dirty` / `captured_at`；新鲜度窗口；缺字段或过期 return 2（已落 §4「快照型判据」五条 + 工具 `--self-test` 21 例：7 → 10 补扩展名 2 例、再补 `.uid` 1 例、BUG-106 后补 untagged / 消失成因 3 例、BUG-110/111 后补场景限定 2 例与二次 write 1 例、组 7 BUG-114 后补脏工作树 2 例（见 §4 与 `docs/fix_strategy.md` §12 第 12、13 条）） |
| 影响面 | 所有依赖 golden 的「绿」；不影响运行时 |

#### 2.2.4 BUG-105 日志行缺判别键，撞行标识（已修）

| 字段 | 内容 |
|---|---|
| 编号 | BUG-105（已修 `9b11c7a`；登记 `docs/bugs.md` §2.2） |
| 产生批次 | F 批（重采时出现 2 条 `level` 指标消失） |
| 触发动作 | 全量重采 19 场景后比对键集合 |
| 现象（命令 + 原文） | `scripts/levels/graybox_level.gd:554` 的 `print("[level] checkpoint_keep id=%d active_id=%d x=%.0f" …)` 整行没有非数值 key，`line_id` 退化为只有模块名的空标识，与 `[level] goal_reached x=3150` 撞同一标识；x 成为多值 → 归入 variable 而非 stable → goal 的 x 断言永久失效 |
| 根因分类 | ④（判据半覆盖）为主，兼 ①（加日志行时没查它会不会改已有行的判别键） |
| 为什么策略没拦住 | 日志门禁只在重采时暴露；§4 没有「日志行判别键必须唯一且含字符串键」的条款 |
| 建议新增判据 | 新增日志行时 grep 同模块已有行，确认第一个非噪声非数值 key 唯一；每行至少放一个字符串判别键（如 `state=kept`） |
| 影响面 | 只在 golden 采集时暴露；运行时无影响 |

#### 2.2.5 BUG-108 沙箱内设 `RK_GODOT` 时 `runtime_probes` 假红（2026-11-28 发号）

| 字段 | 内容 |
|---|---|
| 编号 | BUG-108（2026-11-28 已修 `e381ec0`；登记 `docs/bugs.md` §2.2 与 §3.7） |
| 产生批次 | C 批收口 / 2026-11-28 全仓审计 |
| 触发动作 | 在 DSH 文件沙箱内设 `RK_GODOT` 后跑 `py -3.12 tools/run_checks.py` |
| 现象（命令 + 原文） | `FAIL: runtime_probes`、`FAIL scenes/tests/c2a_probe.tscn exit=1 tail=[probe] check tag=089 ok=false … loadable=false`、`FAIL: 1 项未通过（runtime_probes）` RC=1；同一场景经 `godot_run_headless` 为 `ok=true` exit 0；py 子进程 stderr：`ERROR: Cannot save file 'user://tuning/player_tuning_2026-11-28-01-00-06.tres'`、`[tune] save … result=19` |
| 根因分类 | ④（判据只覆盖「找不到 Godot」与「跑完」，没有「找到但 `user://` 被拦」）+ ③（台账原文写「设 `RK_GODOT` 即 PASS」） |
| 为什么策略没拦住 | C 批验收一律走 `godot_*` 工具通道；BUG-102 的反向证据来自沙箱外且未附原文，也没把「宿主沙箱拦 `user://`」接到 `run_checks` 的 `RK_GODOT` 分支 |
| 建议新增判据 | `run_checks` 加 `user://` 预检或识别 `Cannot save file 'user://` 特征 → 打 `runtime_probes BLOCKED reason=user_write_denied` 计「未验证」，不把环境限制算成探针 FAIL；文档侧把复现句限定为「沙箱外 / 正常桌面环境」 |
| 影响面 | 任何在 DSH 内按台账复跑门禁的人都会得到假红；不涉及 gameplay、资产、`data/*.tres` |

#### 2.2.6 BUG-110（F-D01）`--accept-disappeared` 缺场景维度（工具债，归 E1，已修 `e6aa8f7`）

| 字段 | 内容 |
|---|---|
| 编号 | BUG-110（别名 F-D01；F 批验收衍生，2026-11-28 发号，归 E1） |
| 产生批次 | F 批（BUG-106 落地时暴露，2026-11-28） |
| 触发动作 | 用 `--accept-disappeared <key>=<cause>` 登记 28 个 `camera\|room=0x0\|*` 的消失 |
| 现象（命令 + 原文） | 同名指标出现在 7 个场景，accept 键不含 scene，只能对 4 个指标键各登记一条成因；输出里无法区分哪条成因对应哪个场景 |
| 根因分类 | ④（判据只覆盖一部分：只按指标键，不按场景） |
| 为什么策略没拦住 | BUG-106 的验收只要求「消失必须有成因」，没有要求成因与场景一一对应 |
| 建议新增判据 | accept 键改成场景限定（`<scene>` + `<metric>=<cause>`，竖线连接），旧写法仅单场景可用；`--self-test` 加跨场景用例。**已实现 `e6aa8f7`**，19/19。 |
| 影响面 | 只影响 `tools/compare_golden.py` 的审计粒度与文档；不影响运行时与基线数值 |

#### 2.2.7 BUG-111（F-D02）二次 `--write` 会把基线自身记入 `captured_dirty`（工具债，归 E1，已修 `e6aa8f7`）

| 字段 | 内容 |
|---|---|
| 编号 | BUG-111（别名 F-D02；F 批验收衍生，2026-11-28 发号，归 E1） |
| 产生批次 | F 批（基线 `c3bc1de` 采集时暴露，2026-11-28） |
| 触发动作 | 修改 `tests/golden/scene_metrics.json` 后直接再次运行 `--write` |
| 现象（命令 + 原文） | `--write` 先写基线再采集元数据，重跑时 `git status` 把基线文件本身算作脏路径，`captured_dirty` 记入 `tests/golden/scene_metrics.json`；本次已先 `git checkout` 回 HEAD 基线再单次 `--write` 规避，最终 `captured_dirty=[]` |
| 根因分类 | ①（改一处引用没跟：基线目标路径未从来源脏路径集合排除） |
| 为什么策略没拦住 | §4 只规定「来源路径脏即拒绝」，没规定基线自身算不算来源 |
| 建议新增判据 | `capture_metadata(root, ignore=…)` 排除 baseline 目标路径；`--self-test` 加「二次 write」用例。**已实现 `e6aa8f7`**（`second_write_ignores_baseline`，两次均 `captured_dirty=[]`）。 |
| 影响面 | 只影响 `--write` 的元数据与可重复性；不影响数值比对 |

#### 2.2.8 BUG-112（E1 衍生，2026-11-28 发号，已修 `72dadea`）：FPS 允许集曾有运行时/合同测试副本
- 证据：`out/handoff/derived/BUG-112.md`（八字段，含 git grep 原文）。
- 判定：②+④；P3；不涉及 golden 与像素资产。
- 处置：已落地（`72dadea`）——允许集下沉 `scripts/shared/anim_consts.gd:8`，`player.gd:150`、`tests/anim_contract_test.gd:90`、`builder:94` 同源；`check_art_metrics` 增换名复制判据，`--self-test` 7/7；报告 `out/handoff/E1-BUG-112-113-report.md`。

#### 2.2.9 BUG-113（E1 衍生，2026-11-28 发号，已修 `72dadea`）：运行时条带宽曾未校验整除
- 证据：`out/handoff/derived/BUG-113.md`（含探针 C：`PROBE_C bad=0`，当前数据不触发）。
- 判定：②+④；P3；潜伏。
- 处置：已落地（`72dadea`）——`player.gd:124-127` 在除法前判余数并 `push_error body_width_not_divisible`；`tests/anim_contract_test.gd:134` 加 `aud01_width_divisible`；32/31 探针现出 3 条错误。

#### 2.2.10 BUG-114（组 7，2026-11-28 发号，已修 `e381ec0`）：golden 不查未提交工作树

- 证据：`out/handoff/derived/BUG-0NN-待编号-golden-worktree.md`（含 E1 R1 的 `git status` 与 `PASS: 19 个场景 / 529 个指标` 原文）。
- 判定：④（判据只覆盖「已提交历史」，漏「采集后到提交前」）；P2；对「改代码先看 golden」的工作流是 fail-open。
- 处置：已落地（`e381ec0`）——`source_problems()` 加一次 `dirty_paths(root)` + `affects_output()` 过滤，`--self-test` 19 → 21；验收见 `docs/bugs.md` §3.7。
- 为什么策略没拦住：BUG-104 落地时 §4 只写「`captured_commit..HEAD` 不得有受监视路径」，按文字实现不算违约 → 属策略缺口，已回填 §4 第 6 条。

#### 2.2.11 BUG-115（组 7，2026-11-28 发号，已修 `e381ec0`）：`sprite_frames` 写盘分支重构后复测

- 证据：E1 `335c6ba` 对 `build()` 写盘循环的整体重排（`validate_table()` 先行、`counts` 改由它提供）；`tools/build_sprite_frames_runner.gd:8` 修复前自承「本场景的 `RK_BUILD_WRITE=1` 未单独实测」（`e381ec0` 已改为实测结论）；`out/handoff/E1-BUG-112-113-report.md` §8 第 6 项。
- 判定：④（判据只覆盖默认 dry-run 路径）；P4；风险集中在「重建 SpriteFrames」时半写或丢 uid。
- 处置：已落地（`e381ec0`）——用 `out/probe_frames/` 复测同一 `build()` 写盘路径：两次 `ok=true`、`files` 键 8、`uid=` 52 行不变、diff 只允许 `sub_resource`、恢复后 SHA256 复原、`git status` 的 `data/` 零命中；场景入口的 `RK_BUILD_WRITE=1` 分支随后也以 `OS.set_environment` 探针真跑（`ok=true files=8`，语义等价、uid 行不变），结论与升级条件写在 `docs/bugs.md` §3.7。
- 为什么不并入组 4（美术生成器）：该分支写的是 `data/*.tres`，与 E2 的「生成器写 assets/」不同写域；组 7 已有 `tools/` 判据口径的上下文，且本项不需要改运行时。

### 2.3 监管者自身失误登记（2026-11-27 增）

只记队长自己的失误（成员违规走 §2.2 上报单）。四列：日期 / 失误 / 后果 / 已加的防复发条款。

| 日期 | 失误 | 后果 | 已加的防复发条款 |
|---|---|---|---|
| 2026-11-27 | 批量编辑 `docs/bugs.md` §2.1 时，用位置参数调用自写包装，第 4 个参数「标签」被当成正文传进替换文本 | 三处表格行被替换成 `§2.1-del-...` 占位串，粘在相邻行首；三绿全绿、无任何门禁报红，靠 `read` 回看才发现 | 策略 §13.13 三条（具名参数 / 改后读回并扫草稿标记 / numstat 对账）+ 单条 DoD 第 7 条；机器判据：`tools/check_doc_refs.py` 判据 8 + `--self-test` 5 例（2026-11-28 增，见 `docs/bugs.md` §9） |
| 2026-11-27 | 把 `compare_golden` 的 PASS 当成「本 HEAD 无回归」 | 7 个场景 28 个键过期期间，三绿里的那一绿是假绿（BUG-104 的直接触发） | 策略 §4「快照型判据」五条 + §13.3 绿的语义标注 |
| 2026-11-29 | 组 8 回填时先照复核报告誊写 G-05「`AudioStreamPlayer` 全仓 12 命中」 | 若直接落盘会把错计数写进台账（实测 14 行），正是 §1.2 根因②的再犯 | 回填前逐条复跑取证（策略 §13.5 第 1 步）；该类句子改「只写落点不写命中数」（条款已见 `docs/bugs.md` §9） |
| 2026-11-29 | G9 回填时把 `check_doc_refs` 的「脚本 350 / 路径 1239」抄进台账批次行的三绿格 | 台账由此变成计数第二真源（§1.2 根因②），而且同一秒内删掉自己的行再复跑，数字已经变成 352 / 1245 —— 抄下来的那一刻就是假话 | 读回 diff 时删掉易变数字，只留「篇数不变 + 参数 0 + 豁免条数」；同批实测值（539 指标 / 316 非空行）保留，因为那是本批出口的判定依据 |
| 2026-11-29 | 汇报 G9 收尾「仍未做」时称「CI 里加两个 `--self-test` step 仍缺」 | 与仓库现状相反：`4f05c6f`（2026-11-28）已在 `.github/workflows/constitution.yml:26-31` 接入 `check_doc_refs.py --self-test` 与 `compare_golden.py --self-test`，本文件 §7.3 落地结果也早写「已完成」；我把「两个」误当成另一批待办 | 声称「某门禁没进 CI」前先读 CI 文件并 `git blame` 该行，不引策略稿里的旧描述；口径改为「CI 已接 2 个自检 / 未接 4 个核心脚本 + 3 个生成器工具」；同日用户裁定后那 4 个已接入（见 §1 CI-2026-11-29 行），3 个生成器工具仍不进 CI |

---

## 3. 待用户决策队列

需要改红线、放宽判据、跨批次调整顺序的，先列在这里，等用户裁决，监管者不自行推进。
可列入的典型事项：准入包缺项（补材料还是缩范围）、write-scope 重叠怎么串行、成员违反红线是否作废整批、
新增判据要不要进 CI。

| 日期 | 事项 | 为什么需要裁决 | 状态 |
|---|---|---|---|
| 2026-11-27 | CI 是否装 Godot 以真正执行 `runtime_probes`（BUG-102） | 要改 CI 与门禁口径，属红线级 | 已裁决（2026-11-30）：装 Godot 4.7.2 并真跑 `runtime_probes` 与 GUT；落地见 `docs/bugs.md` BUG-102 收口段与 `.github/workflows/constitution.yml`（M3-PREP 批，代码已提交 3604257 / 7855608 / a0d65d0 / fed66af，基线 ccd421b；真实 Actions 首跑已通过：https://github.com/wadw2005/ruin-knight/actions/runs/46422790091） |
| 2026-11-27 | C 批退回后是否重开卡复验（11 条代码已实修，缺口在台账与口径） | 是否再走一轮验收由用户定 | 已裁决（2026-11-28 整改复验四项已闭合，见 §1 C 行下说明） |
| 2026-11-28 | 删除 `assets/sprites/boss/.gitkeep`（BUG-109，旧路径空占位，Boss 实际在 `assets/sprites/enemies/boss/`） | 删除属 `assets/` 写域（`docs/bugs.md` §5 红线），需用户授权才能动 | 已裁决：用户 2026-11-28 回「109删除」，随同日文档提交执行；未动 PNG / `.import` |
| 2026-11-29 | 其余门禁自检是否接进 CI：`check_constitution.py`、`check_data_contract.py`（7 例）、`check_art_metrics.py`（7 例）、`run_checks.py`（5 例）；另有 3 个生成器工具（`tools/recolor_tiles.py`、`tools/bg_gen/hand_edits.py`、`tools/bg_gen/recover_ctex.py`）也有 `--self-test` 但非门禁 | 改 `.github/workflows/constitution.yml` 属 CI 基础设施；成本低（纯 Python，CI 已装 numpy / Pillow，不依赖 Godot，`run_checks --self-test` 只是自旋 python 子进程），但要用户定范围与顺序 | 已裁决：用户 2026-11-29 回「现在接4个」，四个核心脚本已并入同一 step（见 §1 CI 行）；3 个生成器工具自检仍不进 CI |
| 2026-11-30 | M3-PREP 的提交与签收顺序：已按「vendor → runner → CI 接入 → 全量重采全部场景 → 断言修正」五步落地 | 新受监视文件提交后 `compare_golden` 仍判 `[stale]`（判据看 `captured_commit..HEAD`），不重采无法签收第三绿；重采含 `art_full_test` 必须窗口跑，且提交权在用户 | 已裁决（2026-12-01）：五步已于 2026-11-30 落地——vendor 3604257 → runner 7855608 → CI 接入 a0d65d0（推送后首跑 30239f5 / run 46419978401 因版本断言误红）→ 基线 ccd421b（captured=a0d65d0）→ 断言修正 fed66af（run 46422790091 success）；当前 PASS: 19 个场景 / 539 个指标 |
| 2026-11-30 | 已收窄 `compare_golden` 的过期判据：新增 tests/gut/ 用例不再判 stale（原为每次新增都要重采全部场景） | 属放宽门禁判据，必须用户裁决；BUG-116（P3），已裁决改判据：UNWATCHED_PREFIXES 增 tests/gut/，--self-test 21→23；不再按重采处理 | 已裁决（2026-12-01）：采用方案 A——tools/compare_golden.py 的 UNWATCHED_PREFIXES 增 tests/gut/；代码 ec30b3d；--self-test 21→23；不重采（无指标变化） |
| 2026-12-01 | A0 终版主方案整体签字（`33_master_fix_plan_v2.md`＋`34_decision_and_risk_control.md`） | 执行授权需用户明确批准（34 §1 说明：A0 正式签字在批 0 启动时完成） | 已裁定（2026-12-01）：用户回「批准执行」——批 0 起按终版方案执行；A1–A6 同日生效 |
| 2026-12-01 | A1 F1 方案甲（最小敌人桩＋data/*.tres 数据驱动） | F1 敌人桩方案 A/B 待用户裁定（00_captain_decisions.md §1.5）；决定 M3 敌人桩形态与数值来源 | 已裁定（2026-12-01）：选甲——M3 做无 AI 最小敌人桩，数值全部来自 data/enemies/mossguard_stats.tres（当前建议路径，M3 首个实现批次交付）（max_hp=40、sweep_damage=18、sweep_windup=0.55、shockwave_damage=20、stone_damage=12、hurtbox 尺寸、parryable）；脚本不得硬编码这些数值；M4 苔甲卫 AI 复用同一 .tres；更正注：（0.31 系与 player-combat Q6 弹反下限混淆，笔误；以 GDD §5.2 mossguard_windup=0.55 为准，2026-12-02 更正） |
| 2026-12-01 | U-01 M10（G-06 苔鸦 telegraph 首帧多停 1 tick）是否阻塞 M3 | M10 现为 BLOCKED（bugs.md:331），是否纳入 M3 验收范围 | 已裁定（2026-12-01）：采纳默认路径=不阻塞 M3、随 RK-033（RK-022 二期）收口，M10 保持 BLOCKED 登记（与 bugs.md:331 一致）；期限 opened_at=2026-12-01、deadline=RK-033 收口时点（具体日期随 RK-033 计划落地）；M3 出口前复核一次 |
| 2026-12-01 | U-02 M3 退出标准是否补「用户试玩签收一次」 | 手感不只靠机器指标；签收流程与口径需用户确认 | 已裁定（2026-12-01）：采纳试玩签收——M3 退出标准补「用户试玩签收一次」；期限 opened_at=2026-12-01、deadline=M3 出口前；签收记录写日期、版本、HEAD、试玩内容、结论、签字人 |
| 2026-12-01 | U-03 M3 是否有导出需求 | M3 是否验导出包影响验收成本与范围 | 已裁定（2026-12-01）：M3 无导出需求，不验导出包；export 落地排到 M6 前（平台清单在 M6 计划写死）；期限 opened_at=2026-12-01、deadline=M6 计划落地前 |
| 2026-12-01 | 480/539 golden 双口径 | CI 无 GPU，art_full 59 指标无法在 CI 采集，CI 与本地键数不同 | 已裁定（2026-12-01）：接受双口径——CI 基线 480 键（去掉 art_full 59 个需 GPU 指标）、本地保留 539（art_full 59 只本地窗口采集）、差异清单入档；批 1 落地 CI 基线、批 5 完成 golden-lite 与 480 键相等 |
| 2026-12-05 | U-02 试玩签收（执行） | M3 出口标准需用户本人签收 | 用户口述：完整通关、无阻塞问题；签字人=用户；HEAD 260ad5a；记录见 `docs/bugs.md` BUG-138；战斗项不可达（关卡无敌人），不在本次覆盖 |
| 2026-12-05 | BUG-142 勘误：bugs.md 行号引用失效 | 2026-12-01 U-01 行引用的 `bugs.md:331` 已随 §2.2 指针扩容漂移（该处变为分隔线；M10 现位于 `docs/bugs.md` §1 附录 `:30/:34/:39`） | 历史行不改，本行即勘误；复扫 `docs/` 同类 `bugs.md:<行号>` 引用得 4 文件、18 处（口径 `bugs\.md[:：]\d+` 全 docs/ 扫描：open_items 8、archive 6、ledger 3、fix_plan_b_group 1；按编号拆分 23 个；早前「14 处」「15 处」两数互斥，订正见 M3-38/BUG-143），均为历史稿或台账行内说明、门禁不依赖；后续引用一律用节锚点（「§4 缺口」「§1 附录」）。证据见 out/exec-m1m2-fix/M3-batch09-dev.md |
| 2026-12-05 | S-12 M3 出口审计（非作者轨，一轮） | M3 出口判据「S-12 类审计至少一轮非作者轨」 | 结论 **PASS-with-findings**：门禁矩阵 10 项独立复跑全 exit 0（compare 559/0 diff、batch_exit ok、run_checks 9 PASS、self-test 11/11、J1–J9、ci_baseline 559/500/59）；stamp 脏树拒盖实证；双探针复跑 18/18 fails=0、H-06 fps_min=58/fps_avg=59.9 PASS。新发现：F-1 历史体积超额（登记 M3-36）、F-2 批 8 无开工文档（M3-37）、F-3 复扫口径差异（本轮已更正）、F-4 审计基准为 HEAD＋未提交 docs 快照（commit 后内容变动须重跑）。报告 out/exec-m1m2-fix/reviews/s12-m3-exit-audit.md，sha256=03867BAADEF2D2CCD2BEFA2353BBEBD39B0E7892A68824D1D685A6272B3C9B35；§1–§11 前缀 sha256=e1d842dece0f5c9c8469e763b696bbb24db39b02e50fd4a4484aaba4e28bd904 |
| 2026-12-05 | S-12 复核重跑（快照刷新 v2） | 批 9 审计快照在 v1 报告后被编辑取代（F-4 触发），M3 出口判据「至少一轮非作者轨」须与最终内容对齐 | 复核结论 **PASS-with-findings**（中级 5 项已修，残留仅 low/很低）；门禁矩阵按 v2 快照重跑全 exit 0、双探针 fails=0、H-06 背靠背两轮 66 采样 fps_min=60／fps_avg=60.0；独立性边界：本窗口参与过批 1/2/6/7 实现，属快照刷新复核，不等同严格非作者轨（严格非作者轨以 v1 为准）；报告 out/exec-m1m2-fix/reviews/s12-m3-exit-audit-r2.md，快照 hash 见其 §2 |
| 2026-12-05 | M-05 CI 复核（push 后） | M3 出口判据 E-04 的 M-05（CI 10 步）在 HEAD `414ff07` 上未验证（此前未 push） | 已复核：workflow `checks` run 47495813621（head_sha `414ff07`，2026-12-05 15:47+08）completed/success，job `check` 全部 16 步 success（含机械自检、GUT、golden 18 场景重采比对、doc_refs、门禁故障注入）；E-04 状态改为通过；本轮订正为纯文档变更 |
| 2026-12-05 | M-05 CI 收尾复核（dee9eb1 代码 / bc61696 文档） | push 后收尾提交的 CI 结论尚未入库 | 已复核：workflow `checks` run 47519048470（head_sha `dee9eb1`，2026-12-05T12:23:44Z 完成）completed/success，job `check` 16/16 步 success（含机械自检、GUT、golden 18 场景重采比对、doc_refs、门禁故障注入）；文档追记 `bc61696` 的 run 47519783754（2026-12-05T12:32:09Z 完成）亦 completed/success、16/16 步；此前 `414ff07` 的 run 47495813621 亦 success；E-04 与 §2 CI 行已刷新 |
| 2026-12-05 | M-05 CI 复核（E-04 补记 `4d1e777`，push 后） | E-04 追加 A8 授权句的纯文档提交 push 后，其 CI 结论未入库（上一轮汇报记为「CI 未复核」，原因是查询时 run 仍在执行） | 已复核：workflow `checks` run 47526259202（head_sha `4d1e777d6289b2fdecefa41f7b8ebe852d8ad153`，event push，run #12）completed/success，job `check` 16/16 步 success（机械自检、GUT、golden 18 场景重采比对、doc_refs、门禁故障注入）；按用户 2026-12-05 决定，E-04 行不追加该 run 号，CI 结论以本行为准 |
| 2026-12-01 | CAND-1-01 调试桥四选一 | 桥（autoload `mcp_interaction_server`、9090/eval）去留影响 M3 攻击面与门禁设计 | 已裁定（2026-12-01）：选默认=接受风险＋C3 登记义务＋V-05 豁免注释；导出包必须排除桥；M3 内新增桥命令必须登记；监听非 127.0.0.1 或导出包含桥即触发回滚 |

---

## 4. 退回与停损

- 准入六项交不齐：不进代码阶段，退回补材料（不算一次作废）。
- 出口任一条命令类不满足：退回，不做「部分签收」。
- 同一批次连续退回两次：暂停该批次，由监管者重估文件清单与判据，再决定是否拆分。
- 出现「改判据让它变绿」：立即作废该批，按策略 §4 与 §9 处理。

---

## 5. 候选台账（CAND）

> **11 号 tracked 附件清单（对账基准）**：CAND-1-01、CAND-1-02、CAND-1-03、CAND-1-04、CAND-1-05、CAND-2-01、CAND-2-02、CAND-2-03、CAND-2-04、CAND-3-01、CAND-4-01。
> 唯一号集合来源为 `out/audit-2026-11-29/70-findings.md`（未入库，新克隆读不到）；对账以本 tracked 清单为基准，不依赖 out/ 文件。

| 候选号 | 一句话 | 状态 | 处置与依据 | 出处 |
|---|---|---|---|---|
| CAND-1-01 | `autoload/mcp_interaction_server.gd`（4933 行，197 KB）自首个提交 dd36248 起常驻注册，游戏每次启动监听 127.0.0.1:9090 接受无 token 的 eval 命令，门禁 `check_autoload_registered()` 把它固化为合法项。 | 已闭合 | 四选一→**接受风险**（A6，2026-12-01，见 §3 CAND-1-01 行）：该桥是 godot_* 工具链的 in-game server，删除会使 godot_command/eval/screenshot 全失效；承接 C3 登记义务＋V-05 豁免注释，导出包必须排除桥，新增桥命令必须登记，监听非 127.0.0.1 或导出含桥即回滚。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-1-01 |
| CAND-1-02 | 台账 §2.2 的「GDD 行号 +10 修正」措辞容易被读成「改过 docs/GDD.md」，c2110d5 对 GDD 行号的修改只落在 data/anim_table.tres 的 note 引用（该提交共触碰 12 个文件，未触碰 docs/GDD.md）。 | 已闭合 | 已记录勘误：`docs/history/bugs-archive-2026-11-28.md` 末尾只增不改追加勘误（Q6=A）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-1-02 |
| CAND-1-03 | `tests/movement_test.gd` S01 把 dx=5.25 与 expect_dx=4.50 并排打印且容差 1.0（约 22%），日志易被误读为判据放过 0.75 偏差。 | 已修 | `tests/movement_test.gd:97/118-119` 期望值改离散逐帧积分 `_expected_run_dx(6)`，S01 容差改 0.5（随 a07ad9b）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-1-03 |
| CAND-1-04 | 70-findings 曾记 `docs/tools.md` 为唯一带 UTF-8 BOM 的 tracked 文本文件，复扫后判定误报。 | 已闭合 | 撤回（误报）：264 个文本文件逐字节复扫 BOM=0，无改动。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-1-04 |
| CAND-1-05 | `docs/fix_plan_all_bugs.md` §3 第 8 行「收尾复核」未标 ✅，而收尾实际已由 aeb314e 完成。 | 已修 | 该行标 ✅ 并回填 aeb314e 交付（fix_plan_all_bugs.md §3 收尾复核行，随 a07ad9b）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-1-05 |
| CAND-2-01 | `scripts/levels/graybox_level.gd` 对 prop `behavior` 只分支 checkpoint/goal/character，拼错（如 chekpoint）会静默降级为普通装饰且门禁不拦。 | 已修 | `scripts/resources/prop_def.gd:64-69` 增 BEHAVIORS 白名单与 `is_known_behavior()`；`tools/level_data_check.gd` 对未知 behavior 判红（behavior_unknown）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-2-01 |
| CAND-2-02 | 历史提交 ebc7cbc（2026-11-27）首行「更新fix文档」违反 AGENTS.md 存档备注规范。 | 记录不动作 | 历史提交不可回溯，按 Q6=A 不回改，只记录不动作。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-2-02 |
| CAND-2-03 | 2 号检查点激活后重生点 (2176,148) 埋在台阶段实体 Rect2(1840,116,360,32) 内部 32 px，实测 1.4 s 内 34 次「下坠→重生」无限循环。 | 已修 | 新增 `scripts/shared/level_geometry.gd`（can_stand＋resolve_respawn 沿 x 轴 8 px 步长左右交替找可站点，(2176,148)→(2208,148)）＋`tests/respawn_fallback_test.gd` 探针（随 a07ad9b）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-2-03 |
| CAND-2-04 | 129 个 §N 引用中 3 处悬空（§12.1/§12.2）指向已退役的 handoff_rk017.md（2026-11-16 退役；退役登记见 docs/history/handoff_retired_2026-11-16.md）。 | 已闭合 | credits.md:243 已追加勘误；原文按 Q6=A 不回改。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-2-04 |
| CAND-3-01 | 关卡几何数据零语义校验：`graybox_level._config_ok()` 只判正/非零，出生点/重生点/区域/实体无「可站立/在界内/不重叠」判据，任何落点错误都可能软锁而门禁全绿。 | 已修 | `tools/level_data_check.gd` 增几何语义校验（出生点/检查点重生点可站立、fall_limit 在房间下方、段与触发盒在房间内、终点落点可站立；判据来自 `scripts/shared/level_geometry.gd` 与运行时同一份）＋默认扫描 `res://data/levels/` 全部布局、不可加载 .tres 判红（fail-closed）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-3-01 |
| CAND-4-01 | `docs/bugs.md` §2.3 B-08 写「实测 38 个 tracked .uid」，当前 HEAD 实测 37 个（95c362e 删 junk.gd.uid）。 | 已修 | bugs.md §2.3 B-08 行改 37 个并注明差额（junk.gd.uid 已随 95c362e 删除）。 | `out/audit-2026-11-29/70-findings.md`（未入库）§CAND-4-01 |
> **批 0 风险登记首版指针（2026-12-01）**：`out/exec-m1m2-fix/risk_log.md`（未入库，gitignored）＝`out/team-m1m2-review/34_decision_and_risk_control.md` §4 风险表首版 15 行（R-01..R-15；字段 ID/风险/领先指标/触发阈值/Owner/期限/响应与回滚；执行时逐批更新），sha256=b1b382aed89374ce904169ca545e65e79c5e156d23a9147846b7514e9939eabb。
> **S-12 批 1.5 出口审计指针（2026-12-02）**：`out/audit-2026-12-01/batch-1-audit.md`（未入库，gitignored）＝S-12 非作者轨八类审计（A 未知默认红/B provenance 三断言/C --write 三清单/D stamp 脏树拒盖/E check_coverage 双断言/F V-11/G GUT CI/H 红绿对与计数）：A–F、H 七类 PASS；G 类 FAIL——P0（CI GUT :71 grep `[gut] fail=0` 永不匹配 runner 输出 `[gut] pass=1 fail=0`→CI 恒红）、P2a（CI :62 未挂 --require-verified）、P2b（run_checks.py:291 令牌子串匹配假绿）、P3（:73 注释陈旧归批 3）；P0/P2a/P2b 回批 1 修复（契约见报告 §9），批 1 出口本地证据成立、CI 证据因 P0 不成立。sha256=7099eca6cce95325577ebe19c4205d4645091e9213d8104dc86beaa049ea23b6。
audit-round 1（S-12 批 1.5 首演，非作者轨）覆盖：批 0 出口＋批 1 出口；证据：out/audit-2026-12-01/batch-1-audit.md sha256=7099eca6cce95325577ebe19c4205d4645091e9213d8104dc86beaa049ea23b6；问题数=0；新增发现=0；命令 报告 §1–§8 八类命令表逐条复跑；输出 复跑结论与报告一致 exit 0
audit-round 2（S-12 批 4 第二轮，非作者轨）覆盖：批 2 出口 e4cd970＋批 3 出口 54998a6＋收口重采 HEAD cd0dc70；证据：out/audit-2026-12-01/batch-4-audit.md sha256=2872586ae81791047da1a45874c8dabebc0ac52e5f93c65bd98df3df9a370be6；问题数=0；新增发现=0；命令 报告判据表逐条复跑；输出 exit 0
> **G-08b 归属裁定书指针（2026-12-02）**：`out/exec-m1m2-fix/g08b-decision.md`（未入库，gitignored）＝G-08b=feel_test 布局/表现常量数据化（N7）；本窗口只出归属裁定书（A9 默认选项 A，签字期=批 5/M4 开工前），不落地数据化；D-14 退役索引补时点=M4 开工前移植；sha256=8ead7d173fed1d773aba3b7d689a69107ec2173a123424bb78fd91ccc1c8fef2
> **批 5 体积口径裁定 A（2026-12-02，用户批准）**：33 第 9.3 节第 3 条「单批 diff>600 → HALTED」的体积口径裁定为：tests/golden/ 下机械生成的基线数据（ci_scene_metrics.json 与 scene_metrics.json 的增删行）不计入批次代码体积；批 5 实测代码 586 行、数据 651 行，代码 586<600 故不触发停损。原始 numstat 与裁定依据见 out/exec-m1m2-fix/batch-5-exit.md 第 7 节（未入库）；本条只记录口径，不改 33 判据原文。
