# M3 前置三件事交接稿（M3-PREP）

> 性质（2026-11-30 标注）：交接稿，一次性执行文档。执行方 = 新开的修复窗口；三件事落地（或触发 §10 停损并如实报告）后，由监管窗口把它移入 `docs/history/` 并在台账 §9 记一行「已退役」。
> 本文只服务这三件事，**不是策略真源**；与 `.github/copilot-instructions.md`、`docs/fix_strategy.md` 冲突时以它们为准。
> 监管窗口只写策略与台账，不写代码；执行中的衍生问题按 §9.2 上报，不要自行修改 `docs/fix_strategy.md` 或 `docs/supervision_ledger.md`。

## 0. 一句话任务

在**不动任何 gameplay 代码**的前提下，补齐 M3 开工前缺的三件事：A 装 GUT 并跑通 headless runner；B 让 CI 真正跑运行时探针与 GUT；C 裁决 `PROP_Z=-1` 的登记寿命。

依据：`docs/backlog.md` §3 的 RK-030 要求「gut 本机与 CI 均退出 0」，M3 退出标准要求「GUT 全绿」；台账 BUG-102 待裁决「CI 是否装 Godot」。

## 1. 三件事与硬判据

| 任务 | 产出 | 硬判据 | 预估 |
|---|---|---|---|
| A GUT | vendored GUT + runner 场景 + 1 条 smoke 用例 | 本机 headless runner 打出 pass 至少 1、fail 为 0，且 exit 0 | 0.5 天 |
| B CI Godot | workflow 两个新 step | CI 上 `--require-godot` 全绿、GUT exit 0；故意缺引擎时前者必红 | 0.5 天 |
| C PROP_Z | 一次窗口遮挡实测 + 台账寿命裁决 | 三个位置截图齐全 + §9 行改动 | 0.5 天 |

顺序：A 先于 B（B 要跑 A 产出的 GUT）；C 独立，可与 A 并行。

## 2. 写范围（超范围即违规）

| 允许写 | 约束 |
|---|---|
| addons/gut/（新增目录） | 原样 vendored，不改内部代码；版本与来源写进报告 |
| tests/gut/ 与 runner 两个新文件 | 只新增；既有 13 个测试一个字节都不动 |
| `.github/workflows/constitution.yml` | 只加 / 改 step，不移除既有六个自检 |
| `docs/bugs.md` | 只动：BUG-102 行、§3 该决策行、§9 新增两行、§2.1（仅当产生新 BUG） |
| `docs/tools.md` §4 | 只改 CI 一段 |
| `docs/derived_bugs.md` | 仅当产生衍生问题时加本批一行 |
| out/handoff/ | 报告与截图（未入库） |

| 禁止写 | 原因 |
|---|---|
| `docs/fix_strategy.md`、`docs/supervision_ledger.md` | 监管者专属（策略 §13.1 写范围隔离） |
| `scripts/`、`data/`、`assets/`、`art_source/` | 本批不碰 gameplay 与资产（红线 §5） |
| `project.godot` | GUT 的 headless 运行不需要编辑器插件；改它还要求先关编辑器 |
| `tests/golden/` 与既有场景 / 既有测试 | 本批不产生数值变化，动它们只会制造无关 diff |
| `tools/` 下新增脚本 | 会被门禁判「未登记」，且 run_checks 项数口径不能变 |

## 3. 开工前必读（8 项，全部读完再动）

1. `.github/copilot-instructions.md`：规则唯一权威（GDScript 全类型标注、日志 `[模块] 事件 key=value`、gameplay 数值只来自 `data/*.tres`、§7 工作流程、§8 禁止事项）。
2. `docs/fix_strategy.md` §3（单条 BUG 8 步）、§4（探针契约）、§13（监管协议与写出边界）。
3. `docs/bugs.md` §0（开工必读，含本机 Godot 可执行文件路径）、§2.1（未修表）、§3.9（修复纪律）、§5（红线）、§9（机制登记）。
4. `docs/backlog.md` §3：RK-024 至 RK-030 与 M3 退出标准。
5. `docs/tools.md` §2.4（护栏用法）、§4（CI 现状）。
6. `docs/audit_window_prompt.md` §1 与 §3：上一轮审计的视角清单，避免重复踩坑。
7. `docs/specs/player-combat.md`：C01 至 C16，M3 要实现的判据（本批不实现，但 GUT 用例第一批就按它写）。
8. `docs/derived_bugs.md` §1.2：七类根因 + 第 ⑧ 类，用来判断自己是否正在制造派生问题。

## 4. 基线复跑（先跑，后开工）

PowerShell 先修中文输出：

```powershell
$env:PYTHONIOENCODING='utf-8'; [Console]::OutputEncoding=[Text.Encoding]::UTF8
```

```bash
py -3.12 tools/check_doc_refs.py --quiet
py -3.12 tools/run_checks.py --quiet
py -3.12 tools/compare_golden.py --quiet
git status --porcelain -uall
```

判据（**按语义判，不按本文数字判**）：

- doc_refs：打印 PASS，篇数不少于此前基线。
- run_checks：打印全项通过；运行时探针显示「跳过 1 项」属正常，**不得把它改写成全量通过**。
- compare_golden：19 个场景全部一致；若打 `[stale]` 说明工作树有受监视改动，立刻停手查原因，不许 `--write` 掩盖。
- 工作树必须为空。不空则先弹窗问用户「先提交还是带脏树作业」，**禁止自行提交**。

## 5. 任务 A：GUT

### 5.1 安装口径

1. 取 GUT 9.x 系列的稳定版（Godot 4 版本），把**实际 tag 与 zip 的 sha256**写进报告；不要写「最新版」这种无法复现的口径。
2. 解压后的 addons/gut 整目录入库。不用 git submodule：CI 会多一层网络依赖，本仓从未用过 submodule。
3. **不**在 `project.godot` 里启用编辑器插件，**不**改 `project.godot`。GUT 的 headless 运行不依赖插件启用。
4. 安装后先跑一次 `git status --porcelain -uall`：Godot 可能给新增 .gd 生成 .uid，一并入库（与仓库既有 .uid 口径一致）；**不许手改 .import**。
5. addons/ 不在 `tools/check_constitution.py` 的扫描目录里（它只扫 scripts、scenes、data、tests、tools），所以 GUT 内部代码不会触发宪法检查；但**你新写的 runner 与用例在 tests/ 下，必须全类型标注**。

### 5.2 runner（本机唯一可用的入口）

本机不能用 shell 跑 Godot（沙箱拦 user:// 写入会 signal 11），而 `godot_run_headless` 只接受 scene / script / quit_after，**不转发** GUT 的 `-gdir` 与 `-gexit` 参数。所以需要一个场景入口：

```text
scenes/tests/gut_runner.tscn   ← 根节点挂 tests/gut_runner.gd，与既有测试场景同形态
```

runner 的职责（不要直接抄某版本的 API，先按 5.3 的 spike 确认）：

```gdscript
# 1) load("res://addons/gut/gut.gd").new()，add_child 到自己下面
# 2) add_directory("res://tests/gut")
# 3) 触发执行；若该版本 test_scripts() 是协程，await 它
# 4) 打印 [gut] pass=N fail=M；失败数大于 0 时 get_tree().quit(1)，否则 quit(0)
```

判据：退出码必须由**失败数**决定，不得无条件 quit(0)。

### 5.3 第一步是 spike

先只放 1 条 smoke 用例（`extends GutTest`，断言 `assert_eq(1 + 1, 2)` 之类），跑通再写正式用例。若 GUT 9.x 的编程接口与预期不符（类名、协程、失败数读取），可在 runner 里读 GUT 自己的汇总，但**不许自造测试框架**。

### 5.4 探针（先红后绿）

- 红：没有 addons/gut 时，runner 场景必然起不来（脚本加载失败，退出码非 0）——把这次输出留证。
- 绿：装好后同一条命令打出 pass 至少 1、fail 为 0、exit 0。
- 引用：若报告里写了任何 GUT 路径，路径必须真实存在（文档门禁会查反引号内的路径）。

### 5.5 不要做

- 不把 runner 加进 `tools/run_checks.py` 的 RUNTIME 场景列表：那会让每台机器跑 run_checks 都依赖 GUT，且项数口径会变。
- 不新增 `tools/` 脚本、不改 run_checks 项数。
- 不在本批写正式 M3 用例（除 smoke 外）：正式用例属于 RK-030 的实现批次，本批只证明通道可用。

### 5.6 停损

单条 spike 卡满 2 小时仍跑不出退出码，停手并报告「GUT 版本与 Godot 4.7.2 的编程接口不兼容」，附报错原文；不要改成「本地跳过、只接 CI」。

## 6. 任务 B：CI 接 Godot

### 6.1 目标

让运行时探针与 GUT 在 CI 真跑，关掉 BUG-102 的「CI 绿但探针没跑」缺口。

### 6.2 步骤

1. 在 ubuntu 上装与本机同 minor 的 Godot（本机版本见 `docs/bugs.md` §0；CI 用官方 linux x86_64 构建即可，项目是纯 GDScript，不需要 mono）。下载 URL、版本号、sha256 全部写死在 workflow 里，并加一条 `godot --version` 前缀断言，版本不符立即失败。
2. 用 actions/cache 以「版本 + sha256」为 key 缓存解压目录，避免每次下载。
3. 加两个 step：`python tools/run_checks.py --require-godot --quiet`（缺引擎即 FAIL）与 GUT 的 headless CLI（`-s addons/gut/gut_cmdln.gd` + `-gdir=res://tests/gut` + `-gexit`）。
4. **不跑** art_full：FPS 采样必须窗口 + 真实 GPU，headless 无意义，口径已在 `docs/tools.md` §2.4 写明。
5. 保留既有六个 `--self-test` step 不动。

### 6.3 本地预演

CI 改完前，先在本地用**同一组命令**手跑一遍（本地要能通过 godot 可执行文件路径找到引擎）。注意：**不要**在 shell 里设 `RK_GODOT` 后用 pwsh 跑 Godot（沙箱会把它打成 signal 11 假红，BUG-108 已记录）。

### 6.4 探针（先红后绿）

- 红：临时让 CI 找不到引擎（例如把安装 step 注释掉一次，或在本地用空 PATH 跑 `--require-godot`），必须 exit 1 且打出「未找到 Godot」。
- 绿：安装 step 恢复后全绿，run_checks 汇总不再出现「跳过 1 项」。
- GUT：CI 上 exit 0，且日志里有 pass / fail 计数。

### 6.5 回填

- `docs/bugs.md` BUG-102 行：改已修并写验收（CI 上探针真跑的输出摘一行）。
- 台账 §3 该决策行：改「已裁决：CI 装 Godot」。
- `docs/tools.md` §4：CI 步骤列表改成实际步骤，并删掉「CI 无 Godot」的旧口径。

### 6.6 停损

若下载源不可用或缺 sha256 导致无法固定版本，停手报告，**不许**用「latest」漂移版本接入 CI。

## 7. 任务 C：PROP_Z 寿命裁决

### 7.1 事实

`scripts/levels/graybox_level.gd` 的 `PROP_Z = -1` 有 8 处使用（坑视觉、道具、检查点柱、终点门），作用是让这些动态视觉永远压在玩家之下。台账 §9 登记寿命为「阶段:M3」，到期条件是「引入 y_sort_enabled 或换渲染方案」。项目当前既无 y_sort，也无其它 z 序体系。

### 7.2 实测（窗口跑，不看代码猜）

1. `godot_run_project` 打开 `scenes/levels/l1_graybox.tscn`（project_path 传绝对路径）。
2. `godot_command` 用 get_scene_tree 找到玩家与检查点柱 / 终点门节点，再用 eval 把玩家分别放到三个位置：柱正下方（脚底低于柱底）、柱正中（重叠）、柱正上方（头高于柱顶）。
3. 每个位置 `godot_screenshot`，存到 out/handoff/propz/ 下，文件名带位置。
4. 判据：三个位置玩家都**完整可见**（没有一根柱子或门盖住身体）。这就是 PROP_Z=-1 的设计意图。

### 7.3 裁决

| 实测结果 | 裁决 | 动作 |
|---|---|---|
| 三处都完整可见 | 现状符合设计意图，M3 不需要改渲染 | 把 §9 寿命从 `阶段:M3` 改成 `阶段:M4`，并注明「2026-11-30 实测三位置无遮挡；y-sort 整体切换放到 M4 关卡美术批；M3 新增敌人另立 z 规则」 |
| 任一处玩家被遮挡 | 属 PROP_Z 漏设 | 登记 BUG（候选号 CAND-M3PREP-n），本批**不修**，交监管窗口发号排期 |

### 7.4 台账改法

只替换 `docs/bugs.md` §9 的那一行（原文如下，改「寿命」列与「淘汰条件」列）：

```text
| `graybox_level.gd` 的 `PROP_Z=-1` | G 组 | 道具/检查点/终点门压在玩家之下 | 阶段:M3 | 引入 `y_sort_enabled` 或换渲染方案时淘汰 |
```

### 7.5 不要做

本批**不**改 graybox_level.gd、不引入 y_sort、不动任何场景文件。裁决动作只改一行登记 + 一张截图证据。

## 8. 每条任务的探针与断言（缺一不算完成）

按策略 §4 与 §11：

1. 正向：期望行为发生（runner 打出 pass / CI 全绿 / 三处无遮挡）。
2. 反向：不该发生的没发生（缺引擎时 `--require-godot` 必红；runner 在 fail 大于 0 时必须 exit 1；被遮挡场景必须能被判出来）。
3. 引用：旧串全仓 grep 为 0 命中（例如 BUG-102 里「CI 无 Godot」的旧句、`阶段:M3` 的 PROP_Z 行）。

收工证据四样：探针红原文、探针绿原文、grep 结果、`git diff --numstat`。

## 9. 报告与衍生上报

### 9.1 报告

写到 out/handoff/M3-PREP-report.md（未入库），必含八项：基线四行原文；每件事的探针红与绿；新增 / 修改文件与 numstat；三个任务各自的判据对照；新机制的寿命建议；未做项；衍生问题；提交信息草案（三段式）。

### 9.2 衍生问题上报单（八字段）

编号用候选号 CAND-M3PREP-1 起（当前台账最高 BUG-115，正式号由监管窗口发，**不要自行发号**）；其余七项：产生批次、触发动作、现象（命令 + 原文）、根因分类（策略 §1.2 的 ① 至 ⑧）、为什么策略没拦住（指向具体条款）、建议新增判据、影响面。

## 10. 停损与红线

- 不自行 git commit / push / reset；收工把提交信息草案交给用户。
- 不改 `assets/` 与 `art_source/`（红线 §5），不改任何 gameplay 数值与 `data/*.tres`。
- 不放宽任何既有判据让门禁变绿；不因为「CI 慢」删既有自检。
- 一轮改动超过 200 行 diff 即拆批；超过 3 轮修不过停手报告（策略 §9）。
- 发现工作树里有别人的未提交改动，立刻停手报告，不要覆盖、不要 stash。

## 11. 收工回填清单

1. `docs/bugs.md` §9 新增两行机制登记：GUT runner（永久，GUT 停用或换测试框架时复查）、CI 的 Godot step（永久，引擎版本变更时同步）。
2. `docs/bugs.md` BUG-102 行与 §3 决策行按 §6.5 回填。
3. `docs/tools.md` §4 改成实际 CI 步骤。
4. PROP_Z 行按 §7.3 / §7.4 裁决。
5. `docs/derived_bugs.md` 仅在有衍生时加行。
6. 三绿复跑并把原文贴进报告。

## 12. 第一条回复只给这些

1. 基线四行的原文（doc_refs / run_checks / compare_golden / git status）。
2. 三件事的准入门槛清单（逐条写「读完了 / 没读完」，不要写「准备开始」）。
3. 你打算先做 A 还是 C，以及 A 的 GUT 版本候选与来源。
4. 一句「等用户回执行」。

不要在第一轮就改任何文件。
