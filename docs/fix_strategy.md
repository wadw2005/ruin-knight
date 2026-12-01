# 修 BUG 作业手册（fix_strategy）

> **出具**：2026-11-16；基线 HEAD `1b40afa`（B 组已提交，三绿实测通过）。
> **修订**：2026-11-17 因 BUG-100（共享契约语义分叉）新增 H5 与 §11；2026-11-16 及以前的条款只加不改，
> 当日新增的条款在同日自审中收紧过表述（清单与理由见 §11.10、§12 第 5 条）。
> **修订（2026-11-27）**：C 批验收暴露「一绿说假话」——`tools/compare_golden.py` 比的是上次采集的日志，
> 不是 HEAD；据此新增根因 ④c、§4「快照型判据」与 §13.3 的引用标注（见 §12 第 9 条）。
> 同日二次修订：原「三条硬要求」有两条按字面不可执行，已扩为五条并补采集入口裁定（见 §12 第 10 条）。
> **证据路径口径（2026-11-29 立）**：§7 / §13 里出现的 `out/...`（报告、探针、日志、fixture）都是本机临时证据——`out/` 已 gitignore、不入库，新克隆上不存在；可入库的证据是提交哈希与正文条款。复查一律重跑命令；在条款里引用 `out/` 时必须标注「未入库」。
> **用途**：回答「BUG 越修越多，接下来该怎么修」——把「怎么改」升级成「怎么证明改对了」，
> 并把证明过程沉淀成可复跑的判据，而不是靠记性。
> **边界**：本文件写**规则、协议、探针、验收判定、失败处理**；不写「修到哪了」（状态见 `docs/bugs.md` §2），
> 也不写批次进度（清单见 `docs/fix_plan_all_bugs.md` §3）。

---

## 0. 真源分工与冲突裁决

先立规矩：同一个事实只许有一个家。写错地方比写错内容更容易制造下一批派生 BUG。

| 文件 | 管什么 | 不许在这里写什么 |
|---|---|---|
| `.github/copilot-instructions.md` | 项目宪法：目录、GDScript、日志、数据来源、工作流、禁止事项 | 具体 BUG 状态、施工细节 |
| `docs/bugs.md` | **状态与编号唯一权威**（§2.1 未修 / §2.2 已修）+ §5 裁定与红线 + §6 顺序 + §9 机制寿命 | 长篇复盘（放档案）、派生教训（放派生总账） |
| `docs/fix_plan_all_bugs.md` | 批次清单：8 个对话的范围、文件数、前置、交付判定 | 已修条目的详情、复制会过期的计数 |
| `docs/derived_bugs.md` | 派生 / 暴露 / 误判总账：事实 + 根因 + 预防 + 密度 | 未修条目的状态（以台账为准） |
| `docs/tools.md` | 工具清单与用法、护栏采集流程 | 门禁项数口径（以脚本为准） |
| 本文件 | 作业协议、探针契约、数字纪律、失败处理、完成判据 | 任何会随进度变化的计数与状态 |

**冲突裁决顺序**：宪法 > `docs/bugs.md` §5 裁定 > 本文件 > 各类计划稿；
**数值冲突**：一律以工具输出为准（见 §5），文档里的数字只是快照，必须带日期。

---

## 1. 诊断：为什么会越修越多

### 1.1 可复核的事实

- 2026-11-15 起四个批次（截至 2026-11-16）共产生 **33 条**派生 / 暴露 / 误判，**运行时回归 0 次**：当时 19 个采集场景与 golden 每次都绿。
  现行总账见 `docs/derived_bugs.md`（截至 2026-11-28 为 47 条，含 C/F 收口的 102/103/106/107 与监管发号的 108/109；2026-12-01 M3-PREP 收口后 48 条，新增 BUG-116）；本段只陈述那四个批次的历史实测，不复述现行数字。
- 问题全部集中在「文档、注释、计数、判据口径」这一层，不在游戏逻辑。
- 密度（条 / 100 行 diff）：A 组 ≈0.5 → D 组 ≈1.6 → G 组 ≈2.2 → B 组两轮 ≈1.4。
  密度没降，但**严重级总体在降**：最早是 P2「门禁说假话」，D/G 之后多为 P3/P4「注释、表格、面板显示」；
  C 批收口时的 BUG-102（P2，运行时探针在 CI 永不执行）与 BUG-106（golden 行标识撞车）分别随组 7 `e381ec0` 与 F 批 `a8b3404` 修完；2026-11-28 后在库 P2 清零，但仍不能据此写成「整段历史只剩 P3/P4」。
- 最危险的不是数量，而是两类**放大器**：
  1. **门禁自身 fail-open**：判据只覆盖一部分（静默跳过失效引用、只查单向、写死白名单），
     于是「绿」不再等于「对」，后面所有验收都失效。
  2. **探针只用一次**：修的时候写了个能复现的命令，修完就扔，下一批同类问题换个入口再来一遍
     （BUG-068 复发成 BUG-087，BUG-020 复发成 BUG-089，都是「只删残留没关生成源」「只修一半」）。

### 1.2 根因分类与现有挡板（七类主表 + ⑧ 类增补）

| 根因 | 条数 | 典型 | 现有挡板 | 挡板够不够 |
|---|---|---|---|---|
| ① 改一处、引用没跟（改名 / 删参 / 移目录 / 改默认行为） | 12 | 改注释、删参数、换目录后旧串仍在 | `tools/check_doc_refs.py` + 纪律「改路径 / 删参 / 改默认值必全仓 grep」 | 覆盖脚本 / 参数 / 路径，**不覆盖注释语义** |
| ② 同一事实写多处（计数 / 行号 / 版本） | 6 | 台账、计划、工具文档各写一遍数字 | `docs/bugs.md` §9 单点登记 + 「数字只抄工具输出」 | **靠人**，没有计数对账脚本 |
| ③ 注释 / 文档与判据相反 | 5 | 注释写「缺省 warm」，判据要求必填 | 纪律「加 `## @required` 前先读注释」 | **靠人** |
| ④ 判据只覆盖一部分（单向 / 半覆盖 / 写死） | 4 | 悬空脚本静默 `continue`、白名单只增不验 | 空集 exit 2、双向配对、白名单老化反向判据 | 新增判据必须自带反向检查 |
| ⑤ 台账 / 文档只增不归档 | 2 | 台账超行、旧交接稿越堆越多 | `docs/history/` 档案 + 非空行上限 | 已够用 |
| ⑥ 写入噪声（CRLF / 缺末尾换行 / 生成器随机 uid） | 2 | 生成器每次改 uid | 生成器默认 dry-run、保留 uid | 已够用 |
| ⑦ 判断错误未先取证 | 2 | 把「已入库」判成「未入库」 | 「入库状态只认 `git ls-files` / `git log`」 | 已够用 |

> 2026-11-17 增补：BUG-100（新增 / 改名共享值只改一个消费者）属第 **⑧** 类，不在上表 33 条内
> （上表是 B 组落地前的快照，不改条数以免变成第二处真源），处置方式见 §11。
>
> 2026-11-27 增补第 ④ 类的第三个子类 **④c「派生快照未绑定源版本」**：判据验的是派生数据（golden 日志、指标表、截图度量），
> 而「该派生数据由当前 HEAD 生成」这一步没有断言。它和 ④ 的另外两个子类不同：单向 / 半覆盖是**判据在不该通过时通过**，
> ④c 是**判据通过、但它所指的对象已经过期**——两者都会让绿失去含义，修法却相反（④c 不能去改比对算法）。
> 2026-11-27 实测：C 批修完相机缺省后，7 个场景的 `[camera] ready … room` 由 `3200x180` 变 `0x0`，
> 而 `tests/golden/scene_metrics.json` 未重采，`tools/compare_golden.py` 对旧日志仍报 PASS。
> 处置：§4「快照型判据」五条硬要求（同日二次修订，原三条 → 五条）+ §13.3 引用标注 + §10 两条 DoD。

### 1.3 结论

前四类（12+6+5+4 = 27 / 33）的共同点是：**纪律写在文档里，判据没写进脚本**。
所以修 BUG 的正确姿势不是「更小心」，而是三条：

1. **每条 BUG 必须有三类断言**（正向 / 反向 / 引用），缺一不算修完——尤其「反向」，专门堵「只修一半」；
2. **探针必须沉淀**（进 CI、进 `--self-test`、或进台账命令块），一次性探针视为未修完；
3. **一批一个存档点、一批行数不超过 H3 上限**（不可拆的单一机制按 H3 例外事前报备），出问题整批 revert，不带病继续。

---

## 2. 五条硬规矩（违反任何一条，本批作废重来）

| # | 规矩 | 为什么 | 怎么验 |
|---|---|---|---|
| H1 | 每条 BUG 三类断言齐全：正向 + 反向 + 引用 | 当时 33 条（截至 2026-11-16）里 4 条是「只修一半」复发 | 汇报里逐条贴三类断言的原文输出 |
| H2 | 探针必须沉淀：CI 步骤 / `--self-test` / 台账命令块，三选一 | 一次性探针 = 下次换个入口再犯 | 收工时问「下个人怎么复跑这条探针」，答不上就是没沉淀 |
| H3 | 一批一主题、一批一提交；一批 diff ≤400 行（`git diff --numstat` 的新增+删除合计）。**不可拆的单一机制**在准入包里报备后可放宽到 600 行，超过 600 必须拆批。出问题整批 `git revert` | 混批后无法定位是哪批带进来的；行数只是为保住「整批 revert 能干净回退」，不是主题凭证 | `git diff --numstat` 数值；报备项（机制名 / 行数 / 为何不能拆 / 拆后哪一笔会失去断言）随准入包提交并记 `docs/supervision_ledger.md` §1；`git revert <sha>` 能干净回退 |
| H4 | 同一时间只有一个对话持有这个工作区 | B 组曾被并行修复线的 `git reset --hard` 整体回档 | 提交前看 `git status` 是否只有本批文件 |
| H5 | 共享值 / 共享字段的**新增、删除、改名**先填开工卡（§11.2）与登记表（§11.3）：**本批要动的值**若还有消费者空着，不许开工 | BUG-100：枚举加第 5 个值，只有 `test_room` 按新语义实现；另一个建造器的三处 `kind` 分叉里两处没跟（建碰撞、贴图），全仓遍历与三绿都没拦住 | 本批值在登记表里每个消费者 decision 非空；新值有交叉断言（§11.5）；建档前的存量空格登记成缺口排期，不阻塞无关批次 |

> **H3 的 vendored 例外（2026-11-30 增；逐目录审批，不是常设豁免）**：第三方依赖以源码形式整目录入库（例：测试框架 `addons/gut`）时**不计入 H3 行数**，但必须同时满足五条：
> 1. 只含上游发布物——与上游 release 包逐文件一致，仓库内不改一行；不夹带自写代码、示例工程、上游的 `.git` 目录；
> 2. 单独一笔提交，类型用 `chore`、scope 写 `vendor`；提交信息写明上游版本 tag、release 包 sha256、目录、文件数、字节数、许可证文件位置；
> 3. 与自写改动分笔：vendor 一笔 / runner 一笔 / CI 与回填一笔，每笔各自可 `git revert`，自写代码不许塞进 vendor 笔；
> 4. 门禁口径不变：不新增 `tools/run_checks.py` 的检查项、不改任何判据；若新目录可能落进某个扫描集，先给出「扫描集未变」的实测结论；
> 5. 准入包报备，并由队长在 `docs/supervision_ledger.md` §1 记一行「写域/行数例外：vendored」；**下一份 vendored 依赖要重新申请**。

> 验收时监管者核对的是「上游原样 + 版本 sha256 + 文件数」，不逐行读 vendor diff——H3 要保的是「可定位、可整批 revert」，vendored 目录分笔提交后同样满足。

> **禁止 `git reset --hard` 清理自己的实验**：只允许 `git checkout -- <单个文件>` 或 `git revert <提交>`。
> 回档会作废别人的工作，也会让编号含义分叉（`docs/derived_bugs.md` §5.1 就是那次回档的产物）。

---

## 3. 单条 BUG 作业协议（8 步）

每一步都有「不许进入下一步」的条件；跳过任何一步，这条 BUG 不算修完。

### 步 0 开工前（每个对话只做一次）

```powershell
$env:PYTHONIOENCODING='utf-8'; [Console]::OutputEncoding=[Text.Encoding]::UTF8
git log --oneline -1
git status --porcelain -uall
py -3.12 tools/run_checks.py
py -3.12 tools/check_doc_refs.py --quiet
py -3.12 tools/compare_golden.py
```

- 记录五项：HEAD、未提交文件数、`run_checks` 项数与 PASS 数、文档自检篇数、golden 结论行。
- 备份：`git diff > out/<对话名>_before.patch`；要改 `.tres` 的先复制到 `out/<对话名>_data/`。
- **不许**在三绿不成立时动手；`exit 2`（环境 / 空集）不是「通过」，先修环境。
- 环境事实：解释器固定 `py -3.12`；引擎是 Godot 4.7.2 mono；Godot 一律经 `godot_*` 工具启动（`project_path` 传绝对路径），
  不要在 shell 里直接跑引擎——文件沙箱会拦 `user://` 写入，进程以段错误结束。

### 步 1 登记（先登记，再动手）

- 新问题写进 `docs/bugs.md` §2.1：编号 + 级 + 一句话事实（带 `文件:行`）+ 组 + 复现命令。
- 取号规则：**台账实测最高号 + 1**；090..094 在 `docs/derived_bugs.md` §5.1 有历史含义，
  引用它们必须带阶段（例「B 组第二轮 BUG-091」），**不得复活已丢弃的编号**。
- 登记完先判「要不要插队」，不插队就并入当前批，**不许边发现边顺手改**。
- **若改动新增 / 删除 / 改名了共享值或共享字段**（`@export_enum` 成员、Resource 字段、跨文件常量表、信号负载键、autoload 公共方法签名，五类见 §11.2）：
  先填 §11.2 的七问卡与 §11.3 的登记表；消费者清单必须用**访问器**检索（字段名 / 函数名），不许凭记忆。
- 删除与改名同等对待：改名 = 删除 + 新增，两者都要走卡；旧值 / 旧名的消失由「引用类」探针（旧串 `git grep` 0 命中）兜底。

### 步 2 判是否阻断

- 会挡住当前批次验收的才插队；否则记进下一批。
- 无法判定时按 `Q4=A`：记 **BLOCKED**（exit 0、CI 绿），但汇总首行必须打印「未验证 N 项」并登记台账，
  不许用 PASS 掩盖「没量过」。

### 步 3 写探针（改前必须红）

- 探针形态按 §4 选；**红的标准是可观察的**：命令 exit 非 0，或输出里缺期望行 / 出现禁止行。
- 探针先跑一次并把原文粘贴到汇报；跑不红的探针说明你没复现，回去补事实。
- 探针不许落进 `out/logs`（会被 golden 采集误读）；实验目录一律 `out/` 下另建。
- 探针里的期望字面量按 §4「期望值来源」取：从实跑输出原样复制，不按文档或惯例推断；只有本机无法证明的断言才留给远端，并在 DoD 单列「待远端首跑确认」。

### 步 4 改（一次一条）

- 只改这一条 BUG 相关的行；看到别的 BUG 只登记，不改（宪法 §8「不过度设计」+ 纪律第 7 条）。
- 改**默认值 / 路径 / 参数名 / 日志标签**，立刻全仓 grep 旧串：

```powershell
git grep -n "<旧串>"
```

- grep 只证明「存在」，证不了「缺席」：新增值、不存在的分支、否定断言三类它都失效。
  改共享值时，逐个列出「哪些消费者的默认分支会把新值静默当成旧值」（§11.2 问 4），并改成显式报错。
- 改 gameplay 数值只动 `data/*.tres`，不在脚本里写魔数（宪法 §5）。
- 改完一条立刻跑相关场景，不攒到一批结束。

### 步 5 绿（同一探针）

- 同一探针必须从红变绿；换了探针等于没验。
- 再跑相关场景 + 三绿（`run_checks` / `check_doc_refs` / 重采后的 `compare_golden`）。
- golden 差异**逐条解释**；出现预期外的第二条差异 → 停手查原因，不许 `--write` 掩盖。

### 步 6 三类断言收口（缺一不算修完）

- **正向**：期望行为发生（日志行出现、数值达标、场景走到终点）。
- **反向**：不该发生的没发生（死分支现在不可达、生成源不再产出文件、普通路径不再打印该行）。
- **引用**：旧串 / 旧路径 / 旧参数全仓 0 命中（历史稿按 `Q6=A` 只加勘误、不改正文）。
- 三类各贴一条原文输出；「我检查过了」不算。

### 步 7 回填

| 位置 | 写什么 |
|---|---|
| `docs/bugs.md` §2.1 | 删掉这一行 |
| `docs/bugs.md` §2.2 | 加一行：ID / 内容 / 提交（未提交写「待提交」）/ 详情位置 |
| `docs/bugs.md` §3.x | 事实 + 修法 + 验收（三类断言各一句） |
| `docs/bugs.md` §9 | 新机制登记：引入阶段 / 用途 / 寿命（永久 / 阶段:组名 / 临时:条件）/ 复查条件 |
| `docs/derived_bugs.md` §0 | 本批若有派生，加一行（阶段 / 条数 / 在库 / 已丢弃 / 派生暴露误判 / 运行时回归） |
| `docs/fix_plan_all_bugs.md` §3 | 该对话行标 ✅，并写**实际**文件数与偏差原因 |

寿命只有三种取值；寿命耗尽或到复查点不复查，按新 BUG 登记（§9 开头已写死）。

### 步 8 停手汇报（等用户提交）

四段 + 一条 commit message，缺一段不收工：

1. **做了什么**：一句话 + 涉及条目；
2. **改了哪些**：文件分组 + 关键数值（帧数 / 尺寸 / 阈值 / 行号）；
3. **自检日志原文**：探针红、探针绿、旧串 0 命中、三绿输出（四项各贴原文）；
4. **需用户验证 / 明确未做**：实机项、M3 依赖项、遗留风险。

commit message 规则见 `AGENTS.md`：首行「类型: 结论」，中间按文件组列改动，末行写自检与未做项。
**不自行 commit / push / reset**，除非用户明确要求（宪法 §7.6）。

---

## 4. 探针契约（防止探针自己 fail-open）

| 类型 | 适用 | 红的标准 | 绿的标准 | 沉淀形态 |
|---|---|---|---|---|
| 代码类 | 运行时行为、崩溃、死分支 | 实跑输出缺少期望行 / 多出禁止行 / 崩溃 | 同一命令输出出现期望行且不出现禁止行 | 场景断言或 `--self-test` |
| 文档类 | 注释、口径、计数 | `git grep` 旧串命中 > 0 | 旧串 0 命中（历史稿按 `Q6=A` 豁免） | CI 里的 `check_doc_refs` / grep 命令块 |
| 引用类 | 路径、参数、脚本名 | 旧引用仍存在 | 旧引用 0 命中 + 新引用能被工具解析 | `--self-test` + allow 表 |
| 数值类 | golden 指标、门禁阈值 | 出现预期外差异 | 差异恰为预期条数，且新增指标数可解释 | `compare_golden` + 基线文件 |
| 共享值 | 枚举值 / 共享字段的新增与改名 | 把新值喂给另一个消费者：出现副作用（碰撞、贴图、数值变化）或静默回落 | 该消费者副作用为 0，或命中显式错误文本 | 运行时断言 + `--self-test`（§11.4–§11.5） |
| 快照型 | golden 基线、派生指标表、截图度量 | 用当前 HEAD 重采一次：出现预期之外的差异；或快照未记录源版本 | 重采差异恰为预期条数，且按「受监视路径」判据未过期（见本节末第 4 条） | 基线自带源字段 + 采集入口唯一（见本节末） |

**三条防自欺（实测踩过）**：

1. **0 匹配不算通过**：正则写错时「没找到」和「没问题」长得一样——探针必须先在**已知有问题**的样本上跑红；
2. **空集不算通过**：`exit 2` 是「没对象可判」，不是 PASS（所有门禁脚本的空集都返回 2）；
3. **fixture 隔离**：自检用 `tempfile.mkdtemp()`，不要放 `out/`（`out` 在检查器的跳过目录里，
   `--root` 指过去会直接 exit 2）；需要白名单的检查，fixture 里必须把白名单文件一起复制。

**期望值来源（2026-11-30 新增；M3-PREP 首跑误红驱动）**

事故：CI 安装步骤的版本断言按「编辑器启动横幅」的习惯写法写成 `^Godot Engine v4\.7\.2\.stable`；
官方 Linux 构建实际只输出 `4.7.2.stable.official.ed1daf0fb`，没有该横幅 → 首跑 `46419978401` 在安装 step 即误红、后续 step 全 skipped。
本机六套门禁（`run_checks` / `check_doc_refs` / `compare_golden` / 三个 `--self-test`）当时全绿，
因为它们的期望值都来自本机实跑，只有这一条来自推断。

五条硬要求（缺一条，该断言不得作为签收证据）：

1. **期望字面量从实跑输出原样复制**：含前后缀、大小写、空白。汇报里贴那一行原文，不写「期望类似 `...`」。
   实跑环境与本机不同（CI runner / 平台 / GPU）时，先让脚本把**实际值打印出来**再断言，误红时日志里能直接看到差异。
2. **文档只是参考，不是依据**：不许用「文档这么写」「以前见过」「通常是这个格式」推期望值。
   文档与实跑冲突时以实跑为准，并同批回填文档（§0 真源分工同理）。
3. **只有「硬性要求」才允许与文档绑定**：外部协议或格式 schema、上游依赖的公开契约（如 GUT 的 `end_run` 信号名）、
   `data/*.tres` 的字段契约、GDD 或用户裁定的验收数值。这类断言须写明依据（哪个文件的哪一行），该处变更时同批更新。
4. **远端才能证明的断言单列**：CI runner 行为、GPU 帧率、平台差异，在 DoD（§10）记为「待远端首跑确认」；
   首跑绿之前不计入签收，首跑红按正常缺陷处理——修实现或修断言，**不许把断言放宽成能过**。
5. **反向自检**：写死的期望值要能被「刻意改坏实际值」抓红（临时把版本串改成 4.7.1、或让 GUT 失败一条，各跑一次必须 FAIL）。
   跑不红的断言等于没有断言——与本节「三条防自欺」同源。

**沉淀优先级**：CI 步骤 > 脚本 `--self-test` > 台账命令块。只写进对话记录的探针 = 没沉淀。

**快照型判据（2026-11-27 新增；C 批验收驱动）**

先定性，避免修错地方：这类事故**不是**比对逻辑写错，而是判据与结论之间少了一个前提——
判据为真（「日志 A 与基线 B 一致」），结论却是「HEAD 无回归」，而「A 由 HEAD 生成」从未被验证。
fail-open 是判据在不该通过时通过；这一种是判据通过、**所指的对象过期**。所以补的不是算法，是源版本。

**五条硬要求**（缺一条，该快照不得用于签收）。
第 2、3、4 条是 2026-11-27 二次修订的结果：初稿写「采集时工作区为空」+「HEAD 等于 `captured_commit`」，
按字面**无法执行**——基线本身就是仓库内的跟踪文件，写它必然让工作区非空，提交它又让 HEAD 前进一个提交；
严格执行等于「任何入库基线都不合格」。

1. **快照自带源**：采集时写入 `captured_commit`（`git rev-parse HEAD`）、`captured_dirty`（按第 2 条口径算出的脏路径，
   空列表 = 干净）、`captured_at`。缺任一项按「未验证」处理，不得当证据。
2. **采集前置（脏路径口径）**：采集时 `git status --porcelain -uall` 的脏路径只许落在**非受监视路径**上；
   凡受监视路径有未提交改动 → 不许采集。判据是「会不会改变日志内容」：`docs/**` 不产生日志，
   `tests/golden/**` 是被写对象本身，`tools/**/*.py` 是 Python 门禁（Godot 不加载），`out/` 已 gitignore（不计入）；**扩展名层面**同理——Godot 不加载 `.md` / `.txt` / `.py` / `.gitkeep`，故 `assets/README.md`、目录占位 `.gitkeep` 这类改动即使落在受监视目录下也不算来源（2026-11-28 收窄，见 §12 第 12 条）。反过来，`.uid` 虽是旁文件却**算受监视**（`tests/gut/` 随目录豁免）：`scenes/` 与 `data/` 里存在 `uid://` 引用，单独改一个 `.uid` 可能改变解析结果（同日三次修订，见 §12 第 13 条）。
   **受监视路径**（2026-11-28 收窄，见 §12 第 11 条）= `scripts/`、`scenes/`、`data/`、`tests/`（`tests/golden/`、`tests/gut/` 除外）、
   `autoload/`、`assets/`、`project.godot`，以及 `tools/` 下的 `.gd`（有场景 preload：`graybox_dump` /
   `level_data_check` / `build_sprite_frames_runner` / `sprite_frames_builder`）。唯一实现真源是
   `tools/compare_golden.py` 的 `WATCHED_PREFIXES` / `UNWATCHED_PREFIXES` / `UNWATCHED_SUFFIXES` / `WATCHED_FILES`，
   本节只解释口径、不复述清单——两处清单必然走偏（根因 ②）。
3. **提交顺序**：基线必须**在代码提交之后单独成一次提交**（可与 `docs/**` 同批），不得与「会影响采集内容的改动」
   放在同一提交。否则 `captured_commit..HEAD` 必然含源码 diff，按第 4 条会永远判过期。
4. **新鲜度判据（替代「HEAD 相等」）**：`git diff --name-only captured_commit..HEAD` 中出现任何**受监视路径**
   （按第 2 条口径）即「快照过期」；**当前工作树**里有受监视路径的未提交改动，同样判过期
   （2026-11-28 补，BUG-114：只查已提交历史会漏掉「采集后、提交前」这段时间窗）。
   `captured_commit` 无法解析、或不是 `HEAD` 的祖先，直接判「未验证」。
   等价说法：**自采集以来没有能改变日志的改动，且工作树不含受监视改动**。
   `[stale]` 行必须写出触发的具体路径，便于判断是真回归还是口径噪音。
5. **比对 fail-closed**：字段缺失或判定过期时，`tools/compare_golden.py` 必须打显式过期行并返回 2（不是 0）；
   只有显式加 `--allow-stale`（仅用于排查历史差异）时才继续比对，且此时输出**不得**作为签收证据。
   字段与判据必须同批落地：只加第 5 条不补字段，仓库会立刻变红；只补字段不加第 5 条，等于没有判据。

**过渡期条款（第 5 条落地前有效）**：现行基线没有 `captured_commit`，按第 5 条它的 PASS 只能是「未验证」；
在补字段之前，`tools/compare_golden.py` 的 PASS 不得当作「HEAD 无回归」写进汇报。

**采集入口与中断语义（2026-11-27 二次修订；缺口的裁定 = 方案 A）**：

- 唯一入口 = `docs/tools.md` §2.4 的人工采集流程：`godot_run_headless` 逐场景 + 固定日志形状 + `_manifest.json`；
  `art_full_test` 是唯一例外，必须窗口跑（`godot_run_project` + 取输出），因为 headless 无 GPU、帧率没有意义。
- 执行者 = 当批持有 `out/logs` 的 owner（§13.9）。在该窗口之外运行 `--write` 产出的基线一律作废。
- **不新增采集脚本**：本机 Godot 只能经 `godot_*` 工具启动，shell 直启会被沙箱拦住 `user://` 写入并崩溃
  （signal 11，见 `docs/bugs.md` §0）；脚本在沙箱里跑不起来，新增它只会多一个「登记了但没人能执行」的机制。
- 中断可续跑：已完成的 log 与 manifest 条目保留；但 `--write` 只接受齐全批次——manifest 覆盖全部登记场景、
  每条有对应 log、每个 log 同时含 `### stdout` 与 `### stderr` 两个分隔符。不齐全的半成品只留在 `out/`，不许 `--write`。

2026-11-27 实测（本条依据）：`tests/golden/scene_metrics.json` 顶层只有 `note` 一个说明字段，不含源版本；
C 批把相机缺省改成 0 后，7 个场景的相机就绪行由 `3200x180` 变 `0x0`，用新日志比对会出 28 个键的
「指标消失」，而 `tools/compare_golden.py` 对旧日志仍报 PASS。→ 现行基线**不满足第 1 条**，
在补上源字段之前，它的 PASS 只能当「与上次采集一致」。

---

## 5. 数字与口径纪律（根因②的唯一解）

| 要的数字 | 唯一取法 | 唯一落点 |
|---|---|---|
| `run_checks` 项数 | 读 `tools/run_checks.py` 的 `CHECKS` 长度 / PASS 行 | 脚本自身；文档只说「以脚本为准」 |
| golden 场景数 / 指标数 | `py -3.12 tools/compare_golden.py` 的 PASS 行 | `tests/golden/scene_metrics.json` |
| 文档篇数 / 豁免条数 | `py -3.12 tools/check_doc_refs.py --quiet` 的 PASS 行 / allow 文件行数 | 工具输出 |
| 未修条数 | 数 `docs/bugs.md` §2.1 表格行 | 台账 |
| 台账非空行 | 下方「非空行统计」命令 | `docs/bugs.md` 文件头「本文的写法」 |
| `.tres` 资源块 / `@export` 数 | `py -3.12 tools/check_data_contract.py` 的两行报告 | 工具输出 |

规则：

1. **数字只从工具输出粘贴**，不手抄、不心算；贴的时候连命令一起贴。
2. 改了任何一个计数，先 `git grep` 这个数字，把**活文档**落点一次改完（历史稿按 `Q6=A` 不动）；
   活文档落点至少包括：`docs/bugs.md` §3.9 第 5 条与 §9 对应行、`docs/tools.md` 守卫表、`docs/fix_plan_all_bugs.md` §1。
3. 文档里出现数字必须带「快照日期 + 来源命令」；与输出不一致时**改文档**，不许改输出。
4. 豁免只能写进 `tools/doc_refs_allow.txt`，一行一条并注明理由（历史稿 / 阶段未建 / 故障注入示例）；
   **不许为了变绿而改检查逻辑**，也不许放宽阈值（尤其 FPS 与 golden）。

非空行统计（上限与口径的唯一真源 = `docs/bugs.md` 文件头「本文的写法」；输出「总行数 非空行数」，标题行与表头计入非空）：

```bash
py -3.12 -c "import pathlib;L=pathlib.Path('docs/bugs.md').read_text(encoding='utf-8').splitlines();print(len(L), sum(1 for x in L if x.strip()))"
```

---

## 6. 批次切分与执行顺序

清单真源是 `docs/fix_plan_all_bugs.md` §3；这里只固化**依赖关系**与**归属裁定**，避免开工时重新讨论。

### 6.1 依赖禁令

| 禁令 | 原因 |
|---|---|
| B 组必须先落地 | 它已经把门禁项数定型（新增数据契约），之后各对话按同一项数记基线 |
| golden 采集不许并行 | `out/logs` 是单目录，两个会话同时重采会互相覆盖 |
| E 组必须在 B 组之后 | E 组改门禁脚本；B 未接进 `run_checks` 时改 CHECKS 会返工 |
| C 组（运行时）必须在 2–4 之后 | 运行时最易碰 golden，放后面才有稳定判据定位回归 |
| 仓库卫生对话独立且靠后 | 只动口径 / 编号 / 残留文件，与代码无耦合；但编号对账要在它开头完成 |

### 6.2 四条归属裁定（2026-11-16 定；2026-11-17 增 BUG-100，勿重开）

| 条目 | 归属 | 理由 |
|---|---|---|
| BUG-087（`feel_test` 坑底实心 → 重生分支不可达） | 对话 2（F 组） | 与 BUG-076 同批只动测试场景，且 golden 不受影响；BUG-085 只修了 `test_room` 一半 |
| BUG-088（F1 面板缺 3 个字段 + 320×180 裁切） | 对话 6（C2） | 与 BUG-024 同改 `scripts/ui/tuning_panel.gd`，同一文件不许拆两批 |
| BUG-089（「保存」仍写带时间戳 `.tres`） | 对话 6（C2） | 同上；且**修法不是改行为**——编辑器写 `res://data` 是有意设计，正确做法是让快照不入库并补注释口径 |
| BUG-100（共享值 `pit` 只有 `test_room` 一个消费者实现；`debug_pit` / `debug_backdrop` 在 L1 数据里永不渲染却全局必填） | 对话 2（F 组） | 与 076 / 087 同属测试与数据契约层；**开工前先按 §11 重估文件清单**（预计 +4：`scripts/levels/graybox_level.gd`、`scripts/resources/level_layout.gd`、`data/levels/l1_layout.tres`、`tests/data_contract_runtime_test.gd`），并更新计划稿的对话 2 行 |

### 6.3 单文件不拆两批

同一条 BUG 的验收依赖另一个对话的改动时，合并到后者批次（例：087 依赖 076 建立的新 golden 判定）。
拆开会让中间态门禁红，违反「一批停在可提交的全绿状态」。

---

## 7. 三个待执行细案（开工直接照做）

### 7.1 对话 2：F 组（BUG-076 + BUG-087 + BUG-104 + BUG-105 + BUG-106 + BUG-107）——全部已修

**开工前提（2026-11-17 增，依据 §6.2 与 §11）**：本批另含 BUG-100（共享值 `pit` 只有 `test_room` 一个消费者实现了语义，另一个建造器的三处分叉里两处没跟）。
开工先填 §11.2 的七问卡与 §11.3 的登记表，按 §11.7 决定「新增 kind 值」还是「拆 `solid` 字段」，再动手；
文件清单从 8 个重估（预计 12 个，+4 见 §6.2），重估结果同步写进本节标题与计划稿。

**2026-11-27 范围更新（C 批验收后）**：BUG-100 实际已在 B 组修完（§12 第 6 条勘误），本批另含
**BUG-104（golden 未绑定源版本）**。
**执行结果（2026-11-28 收口）**：104 与 105 已落地（`0b3c6c8` / `9b11c7a` / `df0e0b4`），基线 516 → 528。2026-11-28 全仓审计又登记两条 F 项：**BUG-106**（`line_id()` 对无字符串键的行退化为 `模块|-`，同模块两行撞车；`--write` 不比对旧基线、指标消失无成因）与 **BUG-107**（`follow_camera.gd:38` 的 `_ready()` 在关卡注入 room 之前打印 `room=0x0`）；四条（076/087/106/107）已于同日 `a8b3404` 修完，基线 `c3bc1de` 重采 528 → 529。因此 §7.1.1 里「只替换 `art_full` 一条日志」的最小流程**不适用**——
C 批的相机改动已让 7 个场景（2026-11-27 实测 28 个键）的日志过期，本批必须按 §7.1.4 全量重采。
文件清单（四条）：076 `tests/art_full_test.gd`、087 `scripts/levels/feel_test.gd`、106 `tools/compare_golden.py`、107 `scripts/camera/follow_camera.gd`；106 与 107 都会改 golden 的指标名，必须与 076 同一次重采。提交顺序：①代码（076 / 087 / 104 / 106 / 107 的判据）②基线 + 文档；
这个顺序由 §4 第 3 条强制，调换会让基线一入库就判「过期」。**实际执行**：代码 `a8b3404`（`follow_camera.gd` / `feel_test.gd` / `art_full_test.gd` / `compare_golden.py`），基线 `c3bc1de`。

**先 076（动 golden），再 087（验证 golden 不受影响）。**

#### 7.1.1 BUG-076：60 FPS 判据抗抖动（已修 `a8b3404`）

**落地状态（2026-11-28）**：`MIN_FPS=56` + `MIN_AVG_FPS=59.5`，`ok = fps_min >= 56 and fps_avg >= 59.5 and goal`，结果行补 `avg_target`；5 次 headless 全 `fps_min=60`，84 ms 注入 PASS（旧判据 FAIL），`Engine.max_fps=59` → avg 59.0 FAIL（旧判据 PASS），50 fps 两者 FAIL。

事实（`tests/art_full_test.gd`）：

- `:8` docstring 记「取最小采样值 fps_min >= MIN_FPS(58)」；
- `:12` `MAX_FRAMES=4200`；`:13` `WARMUP_USEC=2_000_000`；`:14` `SAMPLE_USEC=1_000_000`；`:15` `MIN_FPS=58`；
- `:57` 预热后每秒采样一次 `Engine.get_frames_per_second()`；`:88` summary 行；
- `:90` `var ok: bool = fps_min >= MIN_FPS and goal`；`:91` result 行；`:92` `quit(0 if ok else 1)`；
- 台账实测：同一提交三次 headless 得 56 / 59 / 60（采样抖动，不是性能回归）。

修法（**只改这三处 + docstring**，不换 p90、不动其他行**）：

1. `:15` 改 `const MIN_FPS: int = 56`，注释写「单次采样容错下限（只容忍一次调度抖动）」；
2. 新增 `const MIN_AVG_FPS: float = 59.5`，注释写「稳态下限：持续掉到 58 必须红」；
3. `:90` 改 `var ok: bool = fps_min >= MIN_FPS and fps_avg >= MIN_AVG_FPS and goal`；
4. `:91` 结果行追加一个键：`avg_target=%.1f`，参数补 `MIN_AVG_FPS`——**必须复用旧键 `target` 表示新阈值**，
   否则 golden 会新增两个键（旧键消失 + 新键出现），预期差异就不再是「恰 1 条」；
5. `:8` docstring 补采样窗口与两个阈值，并写明**为什么不是放宽**：
   旧判据对「持续掉帧」反而宽松（稳态 58 也 PASS），新组合只容忍单次抖动（稳态 58 → `fps_avg` 58 → FAIL）；
   GDD 的「监视器读数 ≥ 58」由 `avg >= 59.5` 满足。

探针（改前必红 / 改后必绿）：

| # | 注入 | 旧判据 | 新判据 | 证明什么 |
|---|---|---|---|---|
| P1 | 无（连跑 5 次 headless，记录 `fps_min` 分布） | 抖动样本红 / 稳样本绿 | 全绿 | 抖动确实存在且新判据容得住 |
| P2 | 单帧 84 ms 停顿（`OS.delay_msec` 一次；66 ms 实测只到 58，不足以验证下限） | FAIL（`fps_min` = 56） | PASS（avg 59.9） | 只容忍一次调度抖动 |
| P3 | `Engine.max_fps = 59`（稳态 59） | **PASS**（59 >= 58） | **FAIL**（avg 59.0 < 59.5） | **不是放宽**：持续掉帧反而被抓 |
| P4 | `Engine.max_fps = 50` | FAIL | FAIL | 真回归仍必红（没被新判据放过） |

P2–P4 用 `out/` 下的临时副本跑，**不得写入 `out/logs`**。

golden 重采流程（顺序不可换）：

1. 窗口跑真实场景采集：`godot_run_project` 起 `scenes/tests/art_full_test.tscn`，用 `godot_get_debug_output` 取日志
   （headless 无 GPU，帧率无意义）；日志需含 `### stdout` / `### stderr` 分隔与 `[perf]` 行
   （本步只说明 `art_full` 的采集通道；本批含 104，整批重采按 §7.1.4）；
2. 备份 `out/logs` 到 `out/logs_f_all/`，只替换 `tests__art_full_test.log` 与 `_manifest.json` 里对应条目
   （字段 `scene` / `exit_code` / `timed_out` / `log`）；
3. 比对：`py -3.12 tools/compare_golden.py --logs out/logs_f_all`，期望**恰好**一条差异
   `perf|result=PASS|target 58 -> 56`，且 `--json` 的 `new_metrics` **恰为 1**（新增 `avg_target`）；
4. 有多余差异（典型：`perf|goal=true|frames` 也变了）→ **停手**，先查是不是采集通道/场景改动引起，不许当预期差异；
5. 重建基线：`py -3.12 tools/compare_golden.py --logs out/logs_f_all --write`；
6. 把 `out/logs_f_all/` 同步回 `out/logs`，默认 `py -3.12 tools/compare_golden.py` 必须 PASS；
7. 重建后指标总数应比重建前**多 1**（以两条 PASS 行的数字为准，不手抄）。

文档联动（同一笔提交）：

- `docs/bugs.md`：§2.1 行 → §2.2（提交写「待提交」）；§3.8 标已修 + 三类断言；
  §6 第 4 条把错误指名 `docs/verify_scene.md` 改为 `tests/art_full_test.gd` 的 docstring 与审计稿 §7；
  §7 的 60 FPS 期望行改成两行（summary + result，含 `target=56` 与 `avg_target=59.5`），删掉「重跑一次即可确认」；
  §3.9 第 5 条与 §9 里 golden 的指标总数同步（只改数字，不改句式）；
- `docs/rk023_audit.md` §7 勘误表追加 E6（四列格式照 E1..E5）：原陈述「MIN_FPS=58 / fps_min=60 target>=58」，
  现况写新两阈值与「判据改抗抖动」；正文不动（`Q6=A`）；
- `docs/tools.md`：守卫表 golden 行的指标总数同步；§2.4 采集流程补一句「`art_full` 必须窗口跑，其余场景 headless」；
- `docs/fix_plan_all_bugs.md`：§1 状态行与 §3 对话 2 行标 ✅、写实际文件数，并删掉 `docs/verify_scene.md` 错指名；
- `docs/derived_bugs.md` §0 加本批行（若 076 本身不算派生，只记「F 组落地」）。

收工断言（精确到串，避免误伤）：`git grep -n "target=58"` 在活文档 0 命中；`git grep -n "MIN_FPS: int = 58"` 全仓 0 命中
（`MIN_FPS` 这个**常量名**保留，只有值改，所以不许 grep 裸名）；`docs/rk023_audit.md` §7 勘误表的「原陈述」列
与 `docs/bugs.md` §3.8 的事实段按 `Q6=A` 允许保留 `58`，不算命中。三绿 exit 0；工作区无 `assets/` 改动。

#### 7.1.2 BUG-087：`feel_test` 坑底实心块 → 重生分支不可达（已修 `a8b3404`）

事实（`scripts/levels/feel_test.gd`）：

- `:48-50` 对每个坑调用 `_build_block(pit.x, pit.y, GROUND_TOP + TILE, 24.0, COLOR_PIT)`，
  即从 y=176 到 y=200 的**实心**块；
- `:66-70` 的判定是 `_player.global_position.y > layout.fall_limit`；
- `data/levels/l1_layout.tres:177` `room_height = 180.0`、`:179` `fall_limit = 260.0`；
- 玩家站在这块坑底时 y≈176 < 260 → `[level] respawn reason=fell` 分支**永远不可达**。

修法：

1. 新增只画不建的函数（名字自定，建议 `_build_pit_visual(x0: float, x1: float)`）：
   只创建 `Polygon2D`，颜色 `COLOR_PIT`，`z_index = -1`，纵向从 `GROUND_TOP` 画到 `layout.room_height`；
   **不创建 `StaticBody2D` / `CollisionShape2D`**；
2. `:49` 改为调用该函数（坑标签 `:50` 保留）；
3. `:66-70` 的重生分支一行不改（行为现在才真正可达）；
4. 不动 `GROUND_SPANS` / `PITS` 几何，不动 `test_room`（已修），不动相机注入。

探针（窗口 + eval，改前必红）：

1. 红：起 `scenes/tests/feel_test.tscn`，用 `godot_command` 的 `eval` 把玩家放到 2 格坑里
   （x=864，y 低于 176）→ 改前玩家停在 y≈176（实心坑底）且输出 **0 行** `[level] respawn reason=fell`；
   再用 `get_property` 读 `global_position.y` 取证，不要只看截图；
2. 绿：同样放置 → 输出**恰 1 行** `[level] respawn reason=fell x=24.0`，玩家回到 `SPAWN`（24,160）；
3. 反向：普通 headless 跑 `feel_test`（加 `--quit-after 120`）→ 日志里仍有 **0 行**该日志（玩家从出生点跑到终点，不掉坑）；
4. 反向（碰撞取证）：`eval` 查坑中心处的碰撞体数量为 0（只有视觉节点）；
5. 引用：`git grep -n "pit.x, pit.y, GROUND_TOP + TILE"` → 0 命中。

golden：`feel_test` 改后重采应与基线一致（普通跑不掉坑，指标里没有 respawn 键）；
若出现 `[level] respawn` 相关新指标 → 说明采集路径不同，停手核对，不许直接 `--write`。

文档联动：`docs/bugs.md` §2.1 行 → §2.2；§3.10 补修法 + 验收；
`docs/derived_bugs.md` §3 的 BUG-087 现状由「在库未修（B→F）」改「已修」；
`docs/fix_plan_all_bugs.md` §3 对话 2 行补 087。

#### 7.1.3 BUG-105：`checkpoint_keep` 与 `goal_reached` 撞行标识（2026-11-27 增；F 批验收发现，已修 `9b11c7a`）

**事实**：`scripts/levels/graybox_level.gd:554` 的整行没有「非数值的 key=value」——`checkpoint_keep id=… active_id=… x=…`
三个键的值全是数字，于是比对器的 `line_id()` 退化成模块标签 `level|-`，与 `[level] goal_reached x=3150`、
`[level] goal_settled respawns=0` 共用一个行标识；实测 `level|-|x` 被判为 variable（`['2200','3150']`），
**goal 的 x=3150 断言从此静默失效**——变量键不进比对，谁也不再检查通关位置。

**修法**：给该行加一个非数值判别键（`state=kept`），使 `line_id` 变成 `level|state=kept`；不动日志语义、不动其它行。

**探针**：红 = 改前重采后 `level|-|x` 出现在 `--json` 的 variable 里（或新增键里出现 `level|-|x` 的两个值）；
绿 = 改后 `level|-|x` 仍是稳定指标且值为 3150（`art_full_test` 与 `l1_traversal_test` 两处）；
反向 = 人为把 `goal_reached` 的 x 改成 3300 → 重采后必须报 `level|-|x 3150 -> 3300`（证明该键真的在比对）。

**教训（进 §11.5 的同类风险）**：日志行的**判别键必须是字符串**；`line_id` 只认「第一个非噪声且非数值」的键，
新增数值键不会拆行，只会沉默地合并断言。

#### 7.1.4 BUG-104：基线绑定源版本（2026-11-27 增；C 批验收驱动；已修 `0b3c6c8`）

为什么合成一条：C 批留下的「基线过期」是数据面实例，「基线不带源信息」是机制面缺口；两者都只碰
`tests/golden/scene_metrics.json` 与 `tools/compare_golden.py`，拆两批违反 §6.3。

四件事，代码与字段同一笔提交，基线另一笔：

1. `--write` 在基线顶层写 `captured_commit`（`git rev-parse HEAD`）、`captured_dirty`（按 §4 第 2 条口径算的脏路径，
   空列表 = 干净）、`captured_at`（ISO 时间）。采集时来源路径脏（按 §4 第 2 条）→ `--write` 必须拒绝并 exit 2，
   不许「先写进去再说」。兼容性已确认：现行比对只读 `["scenes"]`，多出的顶层键不影响旧基线。
2. 比对时执行 §4 第 4 条：`git diff --name-only captured_commit..HEAD` 不得出现受监视路径（§4 第 2 条口径）；
   字段缺失、提交对不上、或出现来源路径 diff → 打一行 `[stale] …` 并 **return 2**。
   排查历史差异的开关按 §4 第 5 条叫 `--allow-stale`，默认关闭；用它的输出不得进汇报。
3. 故障注入（改前必红，三条，落成 `--self-test`）：把 `captured_commit` 改成上一个提交 → 必须 `[stale]` exit 2；
   删掉该字段 → 必须 exit 2；让它指向不存在的对象 → 必须 exit 2。fixture 用 `tempfile.mkdtemp()`，
   不许放 `out/`（`out/` 在采集器排除目录里，§4 防自欺第 3 条）。
4. 全量重采（**已于 2026-11-27 执行**：`df0e0b4`，`captured_commit=9b11c7a`）：`godot_run_headless` 逐场景
   （`art_full` 窗口跑），日志形状与 manifest 按 §4「入口与中断语义」齐全。当时的实际差异是
   **28 条**（全部为「指标消失 `camera|room=3200x180|*`」，7 场景 × 4 键），新增键 **40 个** =
   28 个 `camera|room=0x0|*` + 6 个 `level|state=kept|*`（105 修好后 `checkpoint_keep` 才有独立行标识，
   `art_full_test` 与 `l1_traversal_test` 各 3 键）+ 6 个 `movement_test` 的 `expect_*`（首次判为稳定）；
   516 − 28 + 40 = **528**，与 `--write` 打印一致。**`level|-|x`（goal 3150）重采后必须仍在**——这是 105 去死的判据。
5. **2026-11-28 最终重采（已执行，基线 `c3bc1de`）**：105 的 `state=kept` 与 107 的相机 ready 移到注入后，
   叠加 076 的 `MIN_FPS=56` + `MIN_AVG_FPS=59.5`，实际 **29 条差异**（28 条 `camera|room=0x0|*` 消失 + 1 条
   `perf|result=PASS|target 58 -> 56`）、**29 个新增键**（28 条实际房间尺寸键：20 条 `camera|room=3200x180|*` +
   4 条 `camera|room=640x180|*` + 4 条 `camera|room=1456x180|*`，另 1 条 `avg_target`）→
   528 + 1 = **529**；与这 2 类无关的差异已按停手规则核对，确认无真回归。

收工必须给两句原文：`--write` 打印的「场景数 / 指标数」，以及随后一次默认比对（不带额外参数）的输出行
（基线入库后 HEAD 前进，按 §4 第 4 条仍应判「当前」；判成过期就说明第 3 条写错了）。

### 7.2 对话 3：E1 补漏（BUG-042..052 的门禁部分 + BUG-095 + BUG-110/111）——已落地 `335c6ba` + `e6aa8f7`（基线 `49859ff`）

> 2026-11-28 收口：D1–D4 五文件 `335c6ba`（5 files +202/−41），计划 A 四条门禁 `e6aa8f7`（4 files +178/−58）；
> golden 指标数不变，重采仅把 `captured_commit` 绑定到 `e6aa8f7`（`49859ff`）。本节保留原计划文字，落地差异见 §7.2.4。

#### 7.2.1 BUG-095：豁免表没有反向判据（fail-open）

事实（`tools/check_doc_refs.py`）：

- `read_allow()`（`:72-81`）只把非 `#` 行收进集合；
- `is_allowed()` 当时只做成员判断，**没有「豁免必须命中」的反向检查**（现已删除，改 `match_allow()` 返回命中条目 + `used_allow` 记账）；
- 后果：一条豁免过期（指向已恢复的路径 / 已存在的脚本）后永远没人发现，白名单只增不减；
- 同仓已有正例：`tools/check_data_contract.py:292-293` 的 `allow - hit_allow` 反向判据；
- 2026-11-16 实测：真实仓全部豁免都命中（加反向判据零红），所以这条是「补判据」不是「救火」。

修法（已按 A 案落地 `e6aa8f7`）：

1. `is_allowed()` 删除；`match_allow(token)` 返回命中的条目、`used_allow` 逐条记账（脚本 / 参数 / 路径三处调用点各自传集合）；
2. 遍历结束后 `for token in sorted(allow - used_allow): report(f"豁免条目 {token} 未命中任何引用（白名单不许烂）")`；真实仓 23 篇 PASS（2026-11-29 复核为 25 篇）；
3. 计数口径已改为每次识别到参数就 `checked_flags += 1`（真实参数引用数），输出文案不变；
4. 不新增 `run_checks` 项（项数口径不动）。

探针（实交 5 例，落成 `--self-test`；判据 8 与豁免反向判据共用同一套 fixture）：

| # | fixture | 改前 | 改后 |
|---|---|---|---|
| S1 | 正文草稿标记（`-del-` / `BUG-0N…`） | 未检 | exit 1 |
| S2 | 反引号 span 内引述上述词 | 未检 | exit 0（不算） |
| S3 | fenced 块内引述上述词 | 未检 | exit 0（不算） |
| S4 | 过期豁免（allow 里写一条指向不存在引用的条目） | **exit 0（假绿）** | exit 1 且消息指名该条 |
| S5 | 真实仓 `--root .` | exit 0 | exit 0（反向判据零红，23 篇 PASS；2026-11-29 复核为 25 篇） |

fixture 必须 `tempfile.mkdtemp()`；`out/` 在 `SKIP_DIRS` 里，`--root` 指过去会 exit 2。
S2 的「改前红」用**副本**跑现行脚本取证，不许为了造红改真实仓。

#### 7.2.2 BUG-042..052 里的门禁项（E1 范围，逐条探针先红后绿）

| 条目 | 事实入口 | 探针（红） | 验收（绿） |
|---|---|---|---|
| `max_white_block` 语义 | `tools/check_art_metrics.py` 的 **M6** 判据（`count <= 4`，不是 M9） | 5×5 块现行就 FAIL；2×2 块 + 1×3 条旧报 `(side 2, count 4)`，真最长边是 3 | `side` = 全图最长边、`count` = 最大面积块分开累计；2×2+1×3 → `(3, 4)`；阈值不动，5×5 仍 FAIL |
| `FPS_ALLOWED` 写死 | 同上，帧率允许值硬编码（`[4.0,6.0,8.0,10.0,12.0]` 全仓 4 处副本） | grep 到字面量；改 builder const 后 M10 不跟 | `tools/` 两处收口为 builder `const FPS_ALLOWED` 唯一源，`check_art_metrics.py` 解析它（失败 fail-closed）；`tests/` / `scripts/` 两处副本另立 BUG-112（已修 `72dadea`：下沉 `scripts/shared/anim_consts.gd:8`，`player.gd:150` / `tests:90` / `builder:94` 同源） |
| runner 与 build 口径矛盾 | `tools/build_sprite_frames.gd` 与其 runner | 两边对「帧数是否整除」判据不一致 | 抽出 `validate_table()` 同一函数，两入口同调；坏表两入口同报 `width_not_divisible`；`--script` 在 4.7 实测 3/3 exit 0（不卡，但会真写盘） |
| `__pycache__` 残留 | `tools/` 下未跟踪 pyc | 判据只针对**无源** pyc；清理后余 14 个均有源且被 `.gitignore` | 清理完成；无源 pyc 复发仍红，有源 pyc 不算 |
| `level_data_check` docstring 过期 | `tools/level_data_check.gd` 头部 | 注释自称「与权威表逐行比对」但实现只 load + 报类型 | 注释改为实际行为；`[data] done count=7 failed=0` exit 0 |
| `graybox_dump` 默认写 `out/` | `tools/graybox_dump.gd` | 默认参数直接写 24 KB `out/graybox_tres/dump.txt` | 默认 dry-run（`out=- ok=true mode=dry_run`）；显式 `write=true` 才落盘，字节一致 |

条数口径（2026-11-28 已收口）：本表 6 行；`docs/fix_plan_all_bugs.md` §3 对话 3 行已改为「6 项」，与本节一致，不再有「约 5 条」的旧计数。

#### 7.2.3 对话 3 的边界

- **不动** `.github/workflows/constitution.yml`（BUG-096 归对话 7）；
- 每个门禁脚本改完都要重跑 `py -3.12 tools/run_checks.py`，项数不变、PASS 不变；
- 新参数（`--self-test`）必须先在脚本里存在，再写进文档与 CI，否则 `check_doc_refs` 会反过来判文档说谎。

#### 7.2.4 落地结果（2026-11-28）

- 提交：`335c6ba`（D1–D4 五文件：`build_sprite_frames.gd` / `build_sprite_frames_runner.gd` / `check_art_metrics.py` / `graybox_dump.gd` / `sprite_frames_builder.gd`，+202/−41）；`e6aa8f7`（计划 A 四条门禁：`check_doc_refs.py` / `compare_golden.py` / `doc_refs_allow.txt` / `level_data_check.gd`，+178/−58）；`49859ff`（golden 重采绑定 `e6aa8f7`，指标数不变）。
- 验收原文：`check_doc_refs --self-test` 5/5；`compare_golden --self-test` 19/19；`check_art_metrics --self-test` 7/7（BUG-112 后）；`run_checks` 9 行（8 PASS + `runtime_probes` SKIP）exit 0；`check_doc_refs --quiet` 23 篇 exit 0；`compare_golden` 19 场景 / 529 指标 exit 0（2026-11-29 复核：`compare_golden --self-test` 21 例、`check_doc_refs --quiet` 25 篇、golden 539 指标；本行保留为当日验收原文）。
- D 组语义：`max_white_block` 的 `side` / `count` 分开累计（5×5 现行即 FAIL，2×2+1×3 新报 `(3,4)`）；`FPS_ALLOWED` 收口为 builder 单一源；`validate_table()` 统一两入口；graybox 默认 dry-run；`--script` 实测不卡但会写盘。
- 已于 2026-11-28 收口（见 §7.2.5）：`recolor_tiles` 双槽与编码无关 `--check`、`bg_gen` 幂等/断言、`recover_ctex` 参数化由 E2 `09a0b21` 修完；F 批两行注释由 `7c23c4e` 修完。BUG-112/113 于 2026-11-28 晚由 `72dadea` 修复（基线重采 `e1e0385`）：FPS 允许集下沉 `scripts/shared/anim_consts.gd:8`、`player.gd:150` 与 `tests/anim_contract_test.gd:90` 同源；`player.gd:124-127` 判条带宽余数、`tests:134` 加 `aud01_width_divisible`；证据 `out/handoff/E1-BUG-112-113-report.md`，基线已重采 `e1e0385`。

#### 7.2.5 E2 落地结果（2026-11-28）

- 提交：`09a0b21`（4 文件 +284/−33）：`tools/recolor_tiles.py`、`tools/bg_gen/compose_bg_mid.py`、`tools/bg_gen/hand_edits.py`、`tools/bg_gen/recover_ctex.py`。BUG-042..052 剩余四项至此全部收口。
- 验收原文（`out/handoff/E2-report.md`）：recolor 旧 `--check` 对同像素重存报 DRIFT、新 `--check` PASS；compose 被污染的源旧 `corner=洋红 diff=4`、新 `corner=透明 diff=0`；`hand_edits` 的 `validate_ops` 拒绝 `y=-1` / `x1=99` / `x0>x1` / `#zzzzzz`；`recover_ctex --self-test` PASS、缺目录 exit 2。
- 不改 `assets/`：四个生成器只改脚本，`git status` 的 `assets/` 零命中。

### 7.3 对话 7：仓库卫生、口径对账与两项工具复测（BUG-096 / 102 / 103 / 108 / 114 / 115；2026-11-28 六条已落地 `e381ec0`）


1. **BUG-096**：`.github/workflows/constitution.yml:22` 的注释仍写「run_checks 的 7 项口径 … 不算第 8 项」，
   与脚本 `CHECKS` 的实际项数矛盾 → 改为实际项数，并说明 `check_doc_refs` 是 CI 第二步、不计入项数；
   探针：`git grep -n "7 项" .github` → 0 命中；
2. **自检进 CI**：两个 `--self-test` 各加一个 step（放在全量自检之后）；
   注意顺序：先有脚本参数，再有 CI 调用，最后才是文档提及；
3. **编号对账**：`docs/fix_plan_all_bugs.md` §2 的「共 32 条」与表列合计不一致（B 组已修条目被重复计入），
   §2.1 实际行数、087-089、095-096 都要在同一笔里对齐；BUG-036 被 §2.3 初版 B-06 与 D 组 031..036 双占，
   按「初版映射只作历史」处理并写清；
4. 其余：`bin/`、`junk.gd`、`.uid` 残留、`docs/credits.md` 口径、冷启动实测，各出一句结论；
5. **BUG-114（golden 工作树盲区，P2；2026-11-28 增补）**：`tools/compare_golden.py` 的 `source_problems()`
   在历史 diff 检查之外再查 `dirty_paths()` + `affects_output()`，命中受监视未提交改动即 `[stale]` exit 2；
   `--self-test` 19 → 21（脏工作树必 stale / 只脏 docs 不算）。探针：改一个受监视 `.gd` 不提交 → 必红；
   反向：只改 `docs/` → 仍 PASS。细则 `docs/bugs.md` §3.7；这条未修时本批「先看 golden 再提交」的工作流曾是 fail-open，`e381ec0` 已修。
6. **BUG-115（写盘分支复测，P4；2026-11-28 增补）**：只写 `out/probe_frames/`，不碰 `data/`——
   复制 8 个 `.tres` → 两次 `build(..., write=true)` → 断言 `ok=true`、`files` 键数 8、`uid=` 行数仍 52、
   两次 diff 只允许 `sub_resource` 随机 id、`git status` 的 `data/` 零命中。场景入口的 `RK_BUILD_WRITE=1`
   分支当时判为不复测（差量只有一行 env 读取与两行日志，真跑要改受监视 `data/*.tres` 并触发重采）；
   2026-11-28 用户授权后已用 `OS.set_environment` 探针在 `out/probe_frames/` 真跑（`ok=true files=8`），升级条件（uid 行数变 / 出现其它 diff → P2 停手）写在 `docs/bugs.md` §3.7。
7. 收工时台账 §2.1 行数 = 计划计数，差一行就说明还有一条没归属；**2026-11-28 收口后 §2.1 应为 0 行**。

**落地结果（2026-11-28，`e381ec0`）**：六条全部修完且各有探针或 self-test——096 CI 注释改「8 项静态 + runtime_probes」；102 CI 改 `--skip-runtime` 并打印「跳过 1 项」（有引擎时 `--require-godot`）；103 删 `TUNING_SAVE` 白名单、改 snake_case 时间戳判据；108 `user://` 不可写记 `BLOCKED reason=user_write_denied`；114 golden 比对查工作树（`--self-test` 21/21）；115 写盘分支在 `out/probe_frames/` 限域复测（两次 `ok=true`、`uid=` 52 行不变）。基线随之重采 `77c2233`（19 场景 / 529 指标），C 批遗留的两行注释由 `7c23c4e` 修完。**批外遗留（2026-11-28 已完成）**：第 2 条两个 `--self-test` 已进 CI（`constitution.yml` 新步骤；2026-11-29 扩到全部门禁自检，见台账 §1 CI 行）；第 3 条 §2.3 已对账（BUG-036 归 D 组，B-06..B-10 逐条结论）；第 4 条 bin 14 PNG、`junk.gd`/`.uid` 已删，`credits` 由 BUG-031 覆盖，`git archive` 冷启动 8 项静态 PASS + 冷色图集 OK。

---

## 8. 红线（抄自 `docs/bugs.md` §5，不重新讨论）

- 不改 `assets/` 像素与 md5；发现不合规先列清单等用户裁定；
- 不改 `docs/style-bible.md` 的阈值与 12 问正文（可补注释）；
- gameplay 数值只来自 `data/*.tres`，脚本不写魔数；
- 不手改 `.import`；新增 PNG 用 `py -3.12 tools/mkimport.py` 生成配对；
- 不 `git commit` / `push` / `reset`，除非用户明确要求；
- 带日期的历史稿（审计稿、已入库 prompts）只加勘误节，正文不动（`Q6=A`）；
- `docs/credits.md` §3 历史裁定表不得整段删除或重排；
- 检查点重生点 `(x - trigger_offset.x, floor_y)`（左偏 24px）是有意设计，不是 BUG；
- 缺口 G-01..G-08 是功能缺口，不是 BUG，不进修复队列；
- BUG-083（相机抖动非整数像素）已随 C 批 `6dfdd0e` 修好（先加抖动再取整），不再等 M3；M3 接入抖动后只需复核取整顺序。

---

## 9. 失败处理与停损

| 症状 | 处理 |
|---|---|
| 同一条 BUG 自己修 3 轮仍红 | 停手，写清「已试过什么 / 每轮输出 / 卡在哪」，交用户裁定；不许继续瞎改 |
| 修一条冒出两条新问题 | 先登记新编号，再判阻断；不许把新问题塞进同一笔提交 |
| golden 出现预期外差异 | 停手查采集通道与场景改动；不许 `--write` 掩盖 |
| 门禁 exit 2 | 当环境错误处理（空集 / 缺依赖 / 缺日志），不是 FAIL 也不是 PASS |
| 控制台中文乱码 | 先设 `$env:PYTHONIOENCODING='utf-8'` 与 UTF-8 输出编码，再判断内容 |
| Godot 起不来 / 段错误 | 只走 `godot_*` 工具启动，**不要**在 shell 里直接跑引擎（沙箱会拦 `user://` 写入） |
| 实验污染工作区 | 用 `git checkout -- <文件>` 单文件还原；**禁止** `git reset --hard` |
| 共享契约的消费者填不全（登记表有空格） | 不许猜、也不许只改已知的那个消费者：先把空格登记成缺口，按 §11.7 判断是否该拆字段，再动手 |
| 发现前面批次有错 | 单独登记为 BUG，按顺序修；不许在当前批顺手改（纪律第 7 条） |

**停损线**：某一批连续 2 次三绿失败，或 diff 超过 H3 上限仍未收敛 → 拆批，先提交已完成且全绿的部分。

---

## 10. 完成判据（DoD）

单条 BUG：

1. 台账 §2.1 已删、§2.2 已有行、§3.x 有三类断言；
2. 探针在**改前红 / 改后绿**的原文都在汇报里；
3. 旧串全仓 0 命中（历史稿豁免）；
4. 相关场景与三绿通过；golden 差异恰为预期；
5. 若涉及共享值 / 共享字段：登记表已更新、每个消费者 decision 非空、交叉断言有红绿原文（§11.5）；
6. 若本批改过会影响日志的代码（默认值、日志字段、场景结构、判定阈值）：golden 已按当前 HEAD 重采并写入基线，
   且新基线带 `captured_commit` / `captured_at`、按 §4 第 4 条判定未过期；未重采的批次必须在汇报首段写
   「本轮 golden 未证」，不许把旧 PASS 当本批证据（§4 快照型判据）。

单个对话：

1. 该对话所有条目都满足单条 DoD；
2. 三绿 exit 0，工作区只含本批文件（`git status` 自证，`assets/` 零改动）；
3. 计划 §3 对应行标 ✅ 并写实际文件数；
4. 汇报四段 + commit message，**停下等用户提交**；
5. 收工问句已答（§11.8）：「本批是否新增 / 删改共享值或共享字段？」是 → 贴登记表 diff + 交叉断言红绿原文，否 → 写一句「本批无共享契约变更」；
6. 三绿已按 §13.3 标注「验的是什么」；快照型绿未绑源版本时，汇报里不得出现「无回归 / 数值未变」这类结论。

全阶段收尾：

1. §2.1 为空（或只剩 M3 依赖项并注明条件）；
2. §9 逐条核寿命，到期的标「已到期」并决定保留/删除；
3. 已修条目归档进 `docs/history/`，台账非空行回到上限内；
4. 最终三绿 + 全部场景 + golden 的日志原文；
5. 一条总结 commit message（不自行提交）。

---

## 11. 共享契约（2026-11-17 新增；BUG-100 驱动）

先说清对象：**共享契约 = 一个「值」或「字段」被一个以上地方解释 / 实现，而它的语义不只写在定义处。**
本项目的现成例子：`level_segment.kind` 的枚举值、`level_layout` 的必填色字段、跨文件常量表、信号负载键、autoload 公共方法。

### 11.1 案例解剖：为什么「全仓遍历 + 三绿」都没拦住

| 失效机制 | BUG-100 的实证 | 结论 |
|---|---|---|
| 审查单元错配 | 我审的是「文档 / 引用 / 计数是否自洽」，三者全对；缺陷是「一个值被两个建造器多处解释，只有其中一处按新语义实现，其余靠默认分支」 | 审查对象必须是**值 × 消费者**，不是文件 × 文档 |
| 缺席不可检索 | 按值检索 `"pit"` 只命中 7 个代码 / 数据位置（2026-11-17 实测，命令 `git grep -n '"pit"'`；`scripts/levels/test_room.gd:4`、`:30`、`:92`、`scripts/resources/level_layout.gd:82`、`scripts/resources/level_segment.gd:10`、`data/levels/test_room_layout.tres:14`、`tests/data_contract_runtime_test.gd:94`），**每一处都正确**；出错的那处一个字都没提 pit（它走的是 4 个旧值共用的默认路径） | grep 只能证明存在；缺席没有检索词 |
| 零信息量的绿 | 两个建造器确实在同一条测试里跑（`tests/data_contract_runtime_test.gd` 的 P1 用 L1、P2 用 test_room），但**没有任何一条断言、也没有任何一份 layout** 把同一个 `kind` 送进两个建造器 → 交叉覆盖率为 0，绿得再多次也不会变 | 绿只证明「跑过的输入没错」，不证明「没跑的输入」 |
| 无主不变量 | 断言按 BUG 认领；BUG-085 关闭即释放，「pit 在另一个建造器也必须无碰撞」不属于任何一条 BUG 的验收 | 跨消费者的不变量必须有独立归属，见 11.3 的登记表 |
| 隐式前提反转 | 前 4 个 kind 全是实心，「不判断 kind」曾经是**正确**实现；加第 5 个值时前提反转，而反转点不在被改的文件里 | 加值即改契约：所有消费者的旧默认都要重新审 |

### 11.2 开工卡：共享契约变更（七问：六问 + 删除 / 改名，缺一项不许开工）

适用范围（任一即触发）：`@export_enum` 成员增删改名、Resource 字段增删改名或改必填、跨文件常量表、信号负载键、autoload 公共方法签名。

1. **定义处与值集合**：定义在哪一行？现有完整值集合是什么（从定义行抄，不凭记忆）？
2. **消费者清单**：用访问器检索得出（字段名 / 函数名），**不许按值检索**。
   按值检索会漏掉「从未提过这个值」的消费者，而那正是 BUG-100 出错的位置。
3. **每个消费者的预期行为**：三选一并写一句——`handles`（处理它，写清期望）/ `rejects`（显式报错，写清错误文本）/ `irrelevant`（不经过它，写清为什么）。
4. **静默回落点**：哪些消费者的默认分支会把新值当成旧值？逐个列出来，并把静默改成显式报错。
5. **交叉断言**：把新值喂给「不该处理它」的消费者，期望什么（副作用为 0，或命中错误文本）？
6. **必填粒度**：这个字段是全局必填还是按实例？谁读它？见 11.6。
7. **删除 / 改名**：改名 = 删除 + 新增，两者都要走本卡；旧值 / 旧名消失由「引用类」探针兜底
   （旧串 `git grep` 0 命中），登记表机器形态的判据 1（值集合不符）与判据 3（消费者老化）会同时报红（见 11.3）。

检索命令（访问器口径，示例）：

```powershell
git grep -n "\bkind\b"                                    # 字段名口径：参数名、局部变量一起抓
git grep -n "func _add_segment\|_segment_visual\|_skin_top_texture\|debug_color_for"   # 函数名口径
git grep -n "_add_segment("                                # 调用点（只看谁把 kind 递进去）
```

反例（2026-11-17 实测，命令同上）：`git grep -n "\.kind\b"` 在 `.gd` 里只有 4 处命中——`scripts/levels/graybox_level.gd:172` 的调用点 +
`scripts/levels/test_room.gd:30` / `:82` 两个读取点 + `tools/level_data_check.gd:54`；
**完全漏掉** `scripts/levels/graybox_level.gd` 把 `kind` 当参数接收后分叉的 `:176` / `:231` / `:261`。
「带点的字段写法」看起来最精确，却正好漏掉 BUG-100 的漏点（不加路径过滤时全文 9 处，多出的 5 处都在文档与白名单里，仍不含 graybox 那三处）。

### 11.3 建档与登记表（人工 + 机器）

**人工形态**（写进本批开工卡的答复与本批台账条目，四列；下表只是格式示例）：

| 值 / 字段 | 消费者（`文件:函数`） | 决定与行为 | 验法 |
|---|---|---|---|
| `kind="pit"` | `scripts/levels/test_room.gd:30` | handles：只画不建碰撞 | 已有 P2 |
| `kind="pit"` | `scripts/levels/graybox_level.gd:176` | 空 = BUG（无条件建碰撞体） | 缺 → 11.5 的 P4 |
| `kind="pit"` | `scripts/levels/graybox_level.gd:231` | 空 = BUG（`_:` 静默回落天花板贴图） | 缺 |
| `kind="pit"` | `scripts/resources/level_layout.gd:82` | handles：配色返回 `debug_pit` | 已正确；P4 可顺带取色 |
| `kind="pit"` | `scripts/levels/graybox_level.gd:261` | irrelevant：地基行只对 `ground` | 无需 |

**空格就是 BUG 本身**——这张表的价值不在已填的行，在于让空格可见。

同一个文件可以占多行：`scripts/levels/graybox_level.gd` 里对 `kind` 做决定的地方有三处（`:176` 建碰撞、`:231` 贴图、`:261` 地基行），
另有 `:202` 经访问器取色；逐行登记才能看出「三处里两处没跟上」。

「读者清单」（11.6 第 2 条）不另开列，写进「决定与行为」格：`handles：无碰撞竖井；读者：test_room.gd:_build_pit`。

**机器形态**（规划中，尚未入库）：`shared_contracts.json` 放 tools 目录，配 `check_shared_contracts.py`。
字段：`id` / `kind` / `defined_at` / `values` / `accessors` / `consumers[]`（`file` / `decision` / `behavior` / `probe`）。
`kind` 取 `enum` / `field` / `constant` / `signal` / `method`——后两类（信号负载键、autoload 方法签名）没有成员集合，
`values` 改为「定义行文本」，判据 1 相应变成「定义行文本 hash 变化即 FAIL（改了定义必须同步登记）」，判据 2 不变。
四条 fail-closed 判据：

1. `values` 必须等于定义行解析出的成员集合（**新增值未登记 → FAIL**；`kind` 为 `signal` / `method` 时改判「定义行文本 hash 未变」）；
2. 所有 `accessors` 全仓命中的文件集合必须 ⊆ `consumers[].file`（**发现未登记消费者 → FAIL**）；
3. `consumers[].file` 若不再命中任何 accessor（消费者被删或改名）→ FAIL（老化检测，与豁免表同型）；
4. `decision` 为 `handles` 时必须给 `probe` 且该名字能在 tests 目录检索到；为 `rejects` 时必须给错误文本
   （`irrelevant` 免 probe，但仍要写清「为什么不经过它」，见 11.2 第 3 问）。

运行位置：**不进 `run_checks`**，作为 CI 的独立一步（与 `check_doc_refs` 同型），避免门禁项数口径的连锁改动。
落地归**对话 7**（§7.3 仓库卫生与口径对账，那里本来就排了两个 `--self-test` 进 CI），顺序固定：
先在脚本里把参数做实 → 再接 CI → 最后才在 `docs/bugs.md` §9 补寿命行与盲区（11.9）、在 `docs/tools.md` 守卫表加行。
顺序颠倒会被 `tools/check_doc_refs.py` 判成文档说谎（它校验参数与脚本是否真实存在）。
同理，脚本入库前不要写带 `tools/` 前缀的全名（本文档现在只写裸名 `check_shared_contracts.py`），否则文档自检直接红。

**建档（一次性）**：对 `@export_enum`、`## @required`、跨文件常量表各做一次全仓清点，把现存共享契约一次填进表；之后每次变更只改表。没有初始档案，判据 1 与 2 无从比较。

### 11.4 探针第五类：共享值

已并入 §4 的表（末行「共享值」）。三条使用规则：

1. 每个 `handles` 值至少一条正向断言（该消费者行为正确）；
2. 每个 `rejects` 值一条错误文本断言（报错文本命中）；
3. 反向一律选「另一个消费者」：把值塞进去，断言副作用为 0 或报错——只测目标消费者等于没测契约。

### 11.5 交叉断言（可执行形态）

落点 `tests/data_contract_runtime_test.gd`——该文件已有 `_probe_checkpoint_light` / `_probe_test_room_pit` / `_probe_sprite_frames`
占掉 P1–P3，断言入口是 `_check(check_name: String, ok: bool, detail: String)`，加 P4 成本极低。
命名 `P<槽位>_<值>_<消费者>_<断言>`，形如（辅助函数要随 P4 一起加，该文件目前没有）：

```gdscript
# 辅助：递归数 StaticBody2D（P4 随附）
func _static_body_count(node: Node) -> int:
	var n: int = 0
	for child: Node in node.get_children():
		if child is StaticBody2D:
			n += 1
		n += _static_body_count(child)
	return n

# P4：共享值 pit 在 graybox 建造器里必须不产生碰撞体（BUG-100）
var body_before: int = _static_body_count(level)
level.call("_add_segment", Vector2(1600.0, 148.0), Vector2(48.0, 32.0), "pit")
await get_tree().physics_frame
var body_delta: int = _static_body_count(level) - body_before
_check("P4_pit_graybox_is_hole", body_delta == 0, "body_delta=%d" % body_delta)
```

要求：断言名进登记表；**反向必须真红**（临时删掉 graybox 的 pit 处理 → 该断言 FAIL，证明它确实在看这件事）。
注意：BUG-100 未修时这条断言是**红的**（`_add_segment` 无条件建碰撞体），修完才转绿——正是「先红后绿」；BUG-100 已于 2026-11-17 由 `00f5d8d` 修完，现在它应是绿的，这段只用来演示判据形状，不再是当前红。
`_add_segment` 是私有方法，测试里经 `call()` 调用属于既有做法（P1 也直接读 `_checkpoint_count`），但要确保 L1 已 `add_child` 并等过 `physics_frame`。

### 11.6 必填粒度（`## @required` 的真实含义）

1. `## @required` 只允许用于「所有实例都会用」的字段；单消费者字段改用实例级条件（例如 `supports_pit`）或在消费者里给缺省。
2. 写之前必须在登记表填「读者清单」：**代码读者**（访问器命中）+ **本批数据里是否真出现这个值**。代码读者非空但任何一份数据里都不出现该值 → 只是潜在读者，仍然只许做实例级字段，不许全局必填（见第 3 条的 `debug_pit`）。
3. 反例（BUG-100 第二面）：`debug_pit` / `debug_backdrop` 全局必填 → `data/levels/l1_layout.tres` 被迫写两个永不渲染的颜色，
   门禁因此生产噪声（根因②的变体：为了过门禁而写假数据）。
   注意口径：这两个字段**不是「代码里只有一个读者」**——`debug_pit` 经 `scripts/resources/level_layout.gd:83` 的访问器被
   `scripts/levels/graybox_level.gd:202` 读到，真正只有单读者的是 `debug_backdrop`（`scripts/levels/test_room.gd:58`）。
   它们是死数据的理由是**数据侧**：`data/levels/l1_layout.tres` 的 13 段里只有 ground / step / platform / ceiling，没有 pit
   （2026-11-17 实测：该文件按 `kind = ` 统计恰 13 段，分布 5 / 4 / 3 / 1），
   graybox 也从不读 backdrop。所以判据是「本批数据里有没有这个值」，不是「代码里有没有第二个读者」。

### 11.7 决策树：先改契约，再谈流程

1. 新值是否与已有值**正交**？例：`kind` 的 ground / step / platform / ceiling 是「形状 / 材质」，`pit` 是「物理性（无碰撞）」——两者正交，正确做法是拆成 `kind` + 显式物理字段（`solid: bool`），**不新增 kind 值**；这样「洞」变成每个建造器都必须读的布尔，语义单一，不靠记性。
   旁证（定义处自相矛盾，根因③）：`scripts/resources/level_segment.gd:8` 注释写「材质：只影响视觉（瓦片 / 配色），不影响碰撞」，
   紧接着 `:9` 写 `## @required pit = 可坠落竖井（无碰撞，深色）`——同一个字段的注释与取值语义互相打架，
   说明「有没有碰撞」根本不该藏在材质枚举里。
2. 不正交，但只有一个消费者 → 考虑该消费者本地 `@export`，并在数据契约判据里声明覆盖边界。
3. 确实共享 → 走 11.2 的卡 + 11.3 的表 + 11.4 / 11.5 的断言。
4. 注意：**拆字段本身也是共享契约变更**（新字段 × 所有消费者），同样要填卡。
5. 拆字段的迁移顺序（每步三绿，不许一次性改完）：
   ① 先加新字段 `solid`，默认值 = 旧行为（所有段实心），老代码不读它 → 三绿；
   ② 逐消费者切到读 `solid`（`scripts/levels/graybox_level.gd` 建碰撞、`scripts/levels/test_room.gd` 画坑），每个消费者一步 → 各自三绿；
   ③ 最后才动数据与旧值：`.tres` 补 `solid`（无 pit 的段全 `true`），删 `pit` 值或降级为纯视觉，并重采 golden（段数 / 指标若变，按 §5 纪律停手核对）。

### 11.8 批次收工问句（进 §10 DoD）

每批收工问一句：「本批是否新增 / 删除 / 改名了任何共享值或共享字段？」
是 → 贴登记表 diff + 交叉断言的红绿原文；否 → 汇报里写一句「本批无共享契约变更」。
这一问是本案例的直接产物：BUG-100 引入时，批次报告里没有任何一格记录「加了一个枚举值」。

### 11.9 门禁盲区必须自述（进 `docs/bugs.md` §9 机制行）

新门禁在台账 `docs/bugs.md` §9 登记寿命时，同时写「我不覆盖什么」。以 11.3 的判据 2 为例：
「只核消费者文件被访问器命中，不核该消费者对值的行为是否正确」——行为正确性由 11.5 的运行时断言负责。
盲区不写，下一个人会把「绿」当成「对」。

### 11.10 与前文的修订关系

**新增（只加不删）**：

| 前文 | 修订 |
|---|---|
| §2 的 H1–H4 | 保留不动；新增 H5（共享值变更先填卡） |
| §3 步 1 / 步 4 | 各加一条指向本节的执行项 |
| §4 的四类探针 | 增第五类「共享值」，其余四类不变 |
| §6.2 归属裁定 | 增 BUG-100 行（对话 2，开工前重估文件清单） |
| §9 失败处理 | 增「消费者填不全」一行 |
| §10 DoD | 单条与单对话各增一条 |

**同日自审的更正（改的是 2026-11-17 当天新增或计数有误的句子，改前都先取证）**：

| 位置 | 原写法 | 更正为 | 为什么 |
|---|---|---|---|
| §2 H5 | 有空格的消费者一律不许开工 | 只约束**本批要动的值**，存量空格登记成缺口 | 一次性建档必然有存量空格，否则 H5 会阻断所有无关批次 |
| §6.2 标题 | 「三条归属裁定」 | 「四条」（087 / 088 / 089 / 100） | 表已 4 行，标题没跟（根因②） |
| §6.2 BUG-100 行 | `debug_pit` / `debug_backdrop` 单消费者却全局必填 | 在 L1 数据里永不渲染却全局必填 | `debug_pit` 经 `scripts/resources/level_layout.gd:83` 的访问器有读者，错的是数据侧（见 11.6 第 3 条） |
| §1.2 | 标题「七类根因」 | 「七类主表 + ⑧ 类增补」 | 表下已加 ⑧ 类注，标题不跟就是新的自相矛盾 |
| §11.1 / 11.5 | 按值命中 6 处；「P1 / P2 已存在」 | 7 处；P1–P3 已占位 | 逐条实测后更正 |
| §2 H5「为什么」列 | 「3 个消费者只改了 1 个」 | 「只有 `test_room` 按新语义实现；graybox 三处分叉两处没跟」 | 同一错误也在 §11.1 首行出现过：graybox 一个文件就有三处 `kind` 分叉，按「文件数」数消费者必错 |
| §11.1 首行 | 「一个值在 3 个消费者里只被 1 个实现」 | 不带数字：「被两个建造器多处解释，只有其中一处按新语义实现」 | graybox 内部就有 3 个 `kind` 分叉点，「3 个消费者」既错又成第二处计数（见 11.3 表下说明） |

---

## 12. 本文件的维护规则

1. 本文件不写会随进度变化的计数；必须写时带「快照日期 + 来源命令」，例：
   「2026-11-16 实测：golden 结论行 `PASS: N 个场景 / M 个指标`（命令见 §5）」。
2. 规则变更只加「勘误」小节，正文不动（同 `Q6=A` 口径）；改规则要在勘误里写**为什么**。
3. 本文件与 `docs/bugs.md` §3.9 的分工：§3.9 是「必须遵守的纪律清单」（短、稳定），
   本文件是「怎么执行 + 怎么自证 + 失败了怎么办」（长、可操作）。两者冲突时以 §3.9 为准并回填本文件。
4. 新增本文件没有覆盖的作业类型（例如资产返工、多人协作）时，先在本文件加一节，再开工。
5. **修订记录**：2026-11-17 因 BUG-100 新增 H5 与 §11，并在 §3 步 1 / 步 4、§4、§6.2、§9、§10 各加一条指向 §11 的行；2026-11-16 及以前的条款一字未删。
   同日自审更正过若干处（H5 收窄、§6.2 标题计数、§6.2 的 BUG-100 口径、§1.2 标题、§11.1 首行与 11.5 的实测数字），
   逐条理由与条数以 §11.10 第二张表为准（此处不再复述条数，避免又多一处计数）；
   更正对象都是当天新增或计数本就写错的句子，不涉及规则含义变化。
6. **勘误（2026-11-17）**：§6.2 把 `BUG-100` 判给「对话 2」，实际在同日的 B 组对话（对话 1）修完，见 `docs/history/bugs-archive-2026-11-16.md` §3.13；§6.2 原文保留作当时的判断记录，归属以本勘误为准。
7. **修订（2026-11-17，监管者角色）**：新增 §13 监管协议。依据本章第 4 条（遇到本文件没覆盖的作业类型，先加一节再开工）——「一个对话修 BUG、另一个对话只做准入验收」是本文件此前没有的作业类型。

8. **修订（2026-11-17，队长制）**：用户裁定本对话改任队长，用跨对话团队的**依赖边**强制修复顺序。新增 §13.7–§13.11；
   同时修订 §13.1 的写范围表（台账回填与 BUG 编号分配收归队长）。依据同样是本章第 4 条：
   「多成员并行、靠任务依赖排序」是 §13 只按「一个修复对话」写时没覆盖的作业类型。
   既有条款除 §13.1 一张表外未改；§13.1 的改动理由写在该节末尾，不删原文。

9. **修订（2026-11-27，C 批验收复盘）**：新增根因 ④c（§1.2 增补段）、§4「快照型判据」与硬要求
   （当日二次修订由三条扩为五条，见第 10 条）、
   §13.3 的绿的语义标注、§10 两条 DoD、§13.6 一行变更记录。
   触发事实：C 批修完后 `tools/compare_golden.py` 仍报 PASS，而按当前 HEAD 重采会出 28 个键的差异
   （相机就绪行的 `room` 由 `3200x180` 变 `0x0`）——绿本身没说谎，是被引用成了「HEAD 无回归」。
   既有条款一字未删；本条同时说明：**重采只能把过期推后，消除机制要靠源版本断言**（§4）。

10. **修订（2026-11-27 二次，C 批复核反馈）**：§4「快照型判据」由三条扩为五条，并补「采集入口与中断语义」。
    原因：按初稿字面执行，任何入库基线都不可能合格（基线文件自身让工作区变脏；提交基线后 HEAD 必然领先
    `captured_commit`）。替代口径 = 脏路径白名单（第 2 条）+ 基线单独成一次提交（第 3 条）+ 来源路径判据（第 4 条）。
    采集入口裁定为方案 A（沿用 `docs/tools.md` §2.4 人工流程，不新增采集脚本），理由见该节：本机 Godot 只能经
    `godot_*` 工具启动，脚本在沙箱内不可执行，新增它只是多一条登记了却无人能跑的机制。

11. **修订（2026-11-28，实测触发）**：§4「快照型判据」第 2、4 条的路径口径由「除 `docs/**` 与
    `tests/golden/**` 之外一律算来源」收窄为显式**受监视路径**（§4 第 2 条列全，唯一真源是
    `tools/compare_golden.py` 的三个常量）。触发事实：`6e5bd0c` 只改了 Python 门禁
    `tools/check_doc_refs.py`，基线即被判 `[stale]` exit 2——而该文件不被 Godot 加载，不可能改变任何指标。
    若照原口径，每动一次门禁就得全量重采 19 场景，实际后果是有人用 `--allow-stale` 或直接忽略这一绿，
    反而丢掉这条判据（与 §1.2 根因 ④c 的教训同型：判据的**噪音成本**也是判据寿命的一部分）。
    同批实测：`scenes/tests/graybox_dump.tscn:3`、`level_data_check.tscn:3`、`sprite_frames_build.tscn:3`、
    `tests/data_contract_runtime_test.gd:19` 加载 `tools/*.gd`，而**无任何场景加载 `tools/*.py`**，
    故 `tools/` 只监视 `.gd`。`--self-test` 由 7 例扩到 10 例（新增「`tools/*.py` 改动不算过期」
    「`tools/*.gd` 改动算过期」「只有 `docs/**` 脏时允许 `--write`」）。

12. **修订（2026-11-28 二次，实测触发）**：受监视判据再补一维**扩展名**（`UNWATCHED_SUFFIXES` = `.md` / `.txt` / `.py` / `.gitkeep`；当时还列了 `.uid`，同日三次修订移出，见第 13 条）。触发事实：上一笔文档提交（含审计带进来的 `assets/README.md` 与 BUG-109 删除的 `assets/sprites/boss/.gitkeep`）都落在 `assets/` 前缀下，提交后 golden 立刻判 `[stale]` exit 2，而这两者都不可能改变任何指标。教训与第 11 条同型：**判据的范围要按「能不能被加载」定义，不能按目录名定义**——按目录名定义时，目录里一旦混进说明文件，判据就退化成「每改一次说明就重采全部场景」。同批 `--self-test` 10 → 12 例（新增「`assets/README.md` + `.gitkeep` 改动不算过期」，以及反向的「`assets/sprites/*.png` 改动算过期」，防止收窄过头）。
13. **修订（2026-11-28 三次，用户指出）**：`.uid` 从「不加载」移出，改按**受监视**处理。原判据把它当前缀里的噪音文件，但本仓 `scenes/`（2 个文件、6 处）与 `data/`（8 个文件、63 处）以及 `assets/`（2 个文件、6 处）确实存在 `uid://` 引用——`.uid` 是引擎的 UID 旁文件，单独改它就足以改变资源解析，正属「会改变日志内容」的定义。`--self-test` 12 → 13 例（新增「只改某个资产的 `.uid` 旁文件也必须判过期」），与第 12 条的反向断言配对：**该放行的放行、该监视的监视，两边都要有反向用例**。不重采基线：`9b11c7a..HEAD` 无 `.uid` 改动，按新口径仍新鲜。

14. **修订（2026-11-28 四次，E1 收口后复盘）**：§4 第 4 条补「当前工作树」维度——只查
    `captured_commit..HEAD` 会漏掉「采集干净后、提交前」改受监视文件仍 PASS（发号 **BUG-114**，P2，归组 7）；
    同批发号 **BUG-115**（`sprite_frames` 写盘分支在 E1 重构后未复测，只写 `out/`）。触发事实：E1 R1 工作树
    有 4 个受监视 `.gd` 的未提交改动，`tools/compare_golden.py` 仍输出 `PASS: 19 个场景 / 529 个指标`。
    编号与细则见 `docs/bugs.md` §3.7，组 7 范围见 §7.3。

15. **修订（2026-11-28 五次，回填触发）**：§7.2.5 与 §7.3 的「落地结果」改为完成态——E2 `09a0b21` 关闭 BUG-042..052 剩余四项
    （recolor 双槽/编码、compose 幂等、`hand_edits` 断言、`recover_ctex` 参数化），组 7 `e381ec0` 关闭 096/102/103/108/114/115，
    F 批两行注释 `7c23c4e`；同时把 §1.3 的「C 批收口仍有 BUG-102 一条 P2」改成历史时态并注明已修。
    触发事实：这些提交早已落地，而本文件仍写「未修 / 留待下一批」——正是 §1.2 根因 ① 的文档侧同型（改完代码，引用它的文档没跟）。
    既有条款一字未删。

16. **修订（2026-11-30，M3 前置批报备触发）**：给 H3 开一个**只限第三方 vendored 依赖**的逐目录例外（§2 的「H3 的 vendored 例外」五条 + §13.2 vendored 报备条 + §13.3 行数口径）。
    触发事实：M3 前置批要把 GUT 整目录入库（`addons/gut`），行数远超 H3 的 600 行例外上限，执行窗口按 §13.2 报备时发现「vendored 目录算不算行数」没有条款可依。
    为什么不是把 H3 上限整体抬高：H3 保的是「一批可整批 revert、可定位」，vendored 目录原样入库后逐行审阅没有信息量，真正要审计的是「版本与来源」——所以用「原样 + sha256 + 文件数 + 单独一笔 + 门禁口径不变」换行数豁免，而不是放宽所有批次。
    该例外逐目录审批，下一份 vendored 依赖须重新申请。

17. **修订（2026-11-30 二次，用户批准）**：§4 新增「期望值来源」五条，§3 步 3 加一条指向。
    触发事实：M3-PREP 首跑 `46419978401` 在「安装 Godot」step 误红——断言 `^Godot Engine v4\.7\.2\.stable` 按横幅的习惯写法，
    官方 Linux 构建实际输出 `4.7.2.stable.official.ed1daf0fb`；`fed66af` 改为先回显 `--version` 再
    `^(Godot Engine )?v?4\.7\.2\.stable(\.|$)`，run `46422790091` 全绿。
    本机六套门禁当时全绿却漏掉它：它们的期望值都来自本机实跑，只有这一条来自推断——属根因 ②（同一事实两处口径）叠加 ⑦（未取证就写死）。
    用户裁定「期望值应来源于实际数据，文档可作为参考，除非特定硬性要求必须和文档一致」，故第 2、3 条按此措辞；既有条款一字未删。

---

## 13. 监管协议（2026-11-17 新增；本对话角色 = 监管者）

> 背景：修复工作由独立对话（子进程）执行，本对话不写代码，只做**准入、验收、复盘、改规则**。
> 本章引用的根因分类见 §1.2（①–⑧），探针契约见 §4，共享契约见 §11，不重复定义。

### 13.1 写范围隔离（双写本身就是新的根因）

| 角色 | 可以写 | 不许碰 |
|---|---|---|
| 修复成员 | 代码、数据、断言、`docs/derived_bugs.md` 本批行、计划稿本批行 | 本文件、`docs/supervision_ledger.md`、`docs/bugs.md` 的台账行 |
| 队长（本对话） | 本文件、`docs/supervision_ledger.md`、`docs/bugs.md` 台账回填、BUG 编号分配 | 代码、数据、断言、计划稿 |

理由：H4 只管「同一时间只有一个对话改代码」，管不住「两个人各改一半文档」。
文档分叉之后再合并，就是根因②（同一事实写多处）的生产线。

**2026-11-17 修订（队长制）**：台账回填与 BUG 编号分配从修复侧收归队长，理由见 §13.8——
每批都要回填同一文件，若由成员各写一次，`docs/bugs.md` 就是全局唯一写点，所有批次被迫串行；
收归一个人后成员之间才可能并行，也才有唯一的编号发放入口（BUG-036 双占的复发点）。

**2026-11-28 例外（判据自身的缺陷，且无修复窗口在飞）**：当缺口的对象是**护栏/门禁脚本自己的判据**
（例：`tools/compare_golden.py` 的受监视路径口径太粗），队长可以代改，但四条同时满足：
① 只碰 `tools/` 下的护栏脚本与其说明文档，不碰 gameplay 代码、`data/`、`assets/`；
② 在 `docs/supervision_ledger.md` §1 记「写域例外」，写明代改文件与 `git diff --numstat`；
③ 该批 diff 必须交用户复核——队长不能同时是唯一审查者（自定判据 + 自审 = 没有审查）；
④ 必须给该判据加 `--self-test` 用例，否则按 H2「探针未沉淀」处理。
理由：判据缺陷通常只能由判据作者发现，而判据作者就是队长；不许代改会让这类缺口永久悬空，
但放开又不设篱笆，就等于把「自己改判据让自己过」制度化。

### 13.2 准入：六项交不齐，不许动第一行代码

1. 批次号 + `docs/fix_plan_all_bugs.md` §3 的对应行；
2. 文件清单（逐个真实路径）+ 每个文件属于哪一类（代码 / 数据 / 断言 / 文档）；
3. 三绿基线原文（`tools/run_checks.py`、`tools/check_doc_refs.py`、`tools/compare_golden.py` 各一行结论 + 退出码），
   外加 `git status --porcelain -uall` 为空；
4. 探针计划：每条 BUG 的「改前必须红」命令与预期输出、「改后必须绿」的预期；
5. 七问卡（§11.2）——本批若动枚举、共享字段、常量或信号；
6. 停损点：允许报废几轮、什么条件下停手找监管者。

> **行数报备（2026-11-27 增，H3 例外）**：本批 diff 超过 H3 默认上限时，准入包另须附四项——机制名、`git diff --numstat` 的新增+删除合计、为什么不能拆（含「拆后哪一笔会失去断言」）、拆批后的中间态会不会红。
> 报备由队长记入 `docs/supervision_ledger.md` §1 的「范围」列：**只写在对话里的报备不算凭证**。
>
> **vendored 依赖（2026-11-30 增）**：整目录入库的第三方依赖，准入包的「文件清单」只报目录 + 上游 tag + release 包 sha256 + 文件数 + 字节数，不逐个列文件；行数不计入 H3（规则见 §2 的「H3 的 vendored 例外」），但仍须单独一笔 vendor 提交。

### 13.3 出口验收：一条不满足即不签收，退回重做

命令类（要求贴原文，不接受转述）：

- `tools/run_checks.py` 全 PASS（项数以脚本的检查清单为准，文档里不写数字）；
- `tools/check_doc_refs.py` 全 PASS，且文档篇数不少于基线；
- `tools/compare_golden.py` 与基线一致；有差异则须按 §5 逐条解释并留下重采记录；
- 三绿各自「验的是什么」必须写明，不写不计入签收：`tools/run_checks.py` 的静态项与 `tools/check_doc_refs.py`
  验的是当前工作区；`tools/compare_golden.py` 验的是 `out/logs` 里的快照，**不是 HEAD**——
  除非按 §4「快照型判据」第 4 条判定未过期（自 `captured_commit` 起来源路径无改动），否则这句绿只能写「与上次采集一致」，
  不得写成「无回归 / 数值未变」；
- `git status --porcelain -uall` 中资产目录与 `art_source` 零命中；
- `git diff --stat` 本批行数在 H3 上限内，超限须事前报备并记入准入包（未报备的超限一律退回）；vendored 目录按 §2 的 H3 例外单独计，不并入自写代码行数；
- 行数与计数一律以 `git diff --numstat` 或工具输出为准：中文 Windows 控制台的 `Get-Content` 会因解码吞换行而少读行数（2026-11-17 我据此把行数写错过一次，当场用提交修订改掉）；
- 三类断言原文：正向（期望行为发生）、反向（不该发生的没发生）、引用（旧串全仓 0 命中）。

人工核对（监管者读 diff，不看汇报措辞）：

- 判据是否被放宽（放宽一律退回，见 §4）；
- 是否夹带无关重构或格式化（夹带退回）；
- 台账回填是否只动本批行。

窗口关闭补充判据（2026-12-01 批 0 增，MF-03；与 33 §10.4 第 1、5 条同口径，P-01/S-10 落地）：

- ⑨ **关闭 = open_items 无 P0/P1 待处置**：docs/open_items.md 无「待分诊」行、无 P0/P1 未关闭行（check_open_items exit 0，对账基准=tracked 台账附件，不依赖 out/）；F1/U-01/U-02/U-03/480-539/CAND-1-01 全部有裁定记录。
- ⑩ **连续两轮零新发现且至少一轮非作者轨**：两轮审计间隔 ≥1 完整批周期、至少一轮非作者轨，open_items 与缺口矩阵无新增行；新条目 P≥3 带 owner＋期限可带入（准入不阻塞），P≤2 准入顺延。
- ⑪ **发现速率软指标不作 blocker**：发现速率只作观察指标，不因速率高低直接判定窗口开闭。

### 13.4 衍生 BUG 上报单（子进程照填，缺字段退回）

| 字段 | 填写要求 |
|---|---|
| 编号 | 从台账实测最高号顺延，先登记再动手（§3 步 1） |
| 产生批次 | 哪个批次 / 哪次提交引入 |
| 触发动作 | 做了哪一步改动才让它出现 |
| 现象 | 命令 + 原文输出，禁止「似乎 / 好像 / 应该」 |
| 根因分类 | ①–⑧，见 §1.2 |
| 为什么策略没拦住 | 指向具体条款：§3 步 4 漏了什么 / §4 探针漏了哪一类 / §11 表哪一格是空格 |
| 建议新增判据 | 可复跑的断言，不接受「下次注意」 |
| 影响面 | 还有哪些文件、文档引用同一个事实 |

### 13.5 监管者拿到上报单后的四步

1. 自己复跑命令取证，不采信转述；
2. 定性：**策略缺口**（改本文件）还是**执行违规**（退回重做并记入台账）；
3. 定级落盘：P0 立即把判据补进 §4 或 §11，P1 加条款，P2 记进 §13.6 的待办；
4. 向用户汇报改动点：改了哪几处、为什么、对应哪张上报单。

### 13.6 变更记录（每次改本文件追加一行，不覆盖旧行）

| 日期 | 触发 | 改了什么 | 依据 |
|---|---|---|---|
| 2026-11-17 | 角色转为监管者（用户指令） | 新增本章：写范围隔离、准入、验收、上报单、更新流程 | 本对话任务书 |
| 2026-11-17 | 用户裁定队长制（agent-teams 跨对话） | 新增 §13.7–§13.11：团队形态与角色登记、任务板与台账分工、独占资源与依赖边、两套退回语义、队长交接卡；同批把台账回填与编号分配从成员收归队长（§13.1 表同步改） | 用户指令「B」「一类 BUG 只有一个修复成员」「从机制上强制新的顺序」 |
| 2026-11-27 | C 批验收：`tools/compare_golden.py` 的 PASS 被当成「HEAD 无回归」，实测 7 个场景 / 28 个键已过期 | §1.2 增 ④c；§4 增「快照型判据」三条；§13.3 增绿的语义标注；§10 增两条 DoD；§12 第 9 条 | 本对话验收 C 批时的实测 |
| 2026-11-27 | C 批复核反馈：初稿「采集时工作区为空」+「HEAD 等于 `captured_commit`」按字面不可执行（基线自身让工作区变脏，提交基线又让 HEAD 前进）；本机 Godot 只能经 `godot_*` 启动 | §4「快照型判据」三条 → 五条（脏路径口径、提交顺序、来源路径判据、fail-closed 比对）+ 新增「采集入口与中断语义」并裁定方案 A（沿用人工流程，不新增采集脚本）；§7.1 补 BUG-104 范围与 §7.1.4；§12 第 10 条 | C 批复核单（缺口一 / 缺口二） |
| 2026-11-27 | F 批报备：BUG-104 单机制 367 行（`tools/compare_golden.py` 333+34），撞 H3 原 200 行上限；拆两笔后 A 笔仍 215 行且失去 self-test 断言 | H3 上限 200 → 400 行（numstat 新增+删除合计），不可拆的单一机制报备后 ≤600、>600 必须拆；数字只写在 H3 行，§1.3 / §3 停损线 / §13.3 / §13.11 改为指向「H3 上限」；报备四项随准入包并记 `docs/supervision_ledger.md` §1 | F 批报备单（`git diff --numstat` 实测 333/34）+ §7.1.4「代码与字段同笔」 |
| 2026-11-27 | 队长自己把草稿标签写进台账 §2.1（三处表格行被替换成占位串），而三绿全绿——门禁不覆盖「文档里出现草稿标记」 | 新增 §13.12 文件交接（同时修掉 §13.7 里指向不存在小节的悬空引用）与 §13.13 编辑协议（具名参数、改后读回并扫草稿标记、numstat 对账）；台账新增「监管者自身失误登记」 | 本对话失误复盘（m01453 第 3 条） |
| 2026-11-28 | 只改 `tools/check_doc_refs.py`（Python 门禁）就让 golden 判 `[stale]`：原口径「除 docs 与 tests/golden 外一律算来源」把门禁脚本也算进来 | §4 第 2、4 条改为显式受监视路径（含 `tools/**/*.gd`、不含 `tools/**/*.py`），唯一真源指向 `tools/compare_golden.py` 常量；`tools/compare_golden.py` 判据与 `--self-test`（7 → 10 例）同批落地；§12 第 11 条 | 用户裁定方案 A + 本对话实测（`6e5bd0c` 后 `[stale]`） |
| 2026-11-28 | 编辑事故当时只有流程约束、没有机器判据（用户要求「登记后添加」） | `tools/check_doc_refs.py` 增判据 8（正文草稿标记）+ `--self-test` 4 例（BUG-095 后扩到 5 例，含「过期豁免必红」）；台账 §9 加寿命行、`docs/tools.md` 同步、§13.13 第 2 条改为「机器兜底 + read 回看」 | 用户 m01519 + §9「新机制必须登记寿命」 |
| 2026-11-28 | 一笔文档提交（含审计带入的 `assets/README.md` 与 BUG-109 删除的 `.gitkeep`）落在 `assets/` 前缀下 → golden 判 `[stale]` exit 2：按目录名的口径把说明文件也当来源 | §4 第 2 条补扩展名维度；`tools/compare_golden.py` 增 `UNWATCHED_SUFFIXES` 并补 2 例反向 self-test（10 → 12）；§12 第 12 条；`docs/tools.md` 同步 | 本对话实测（`b2bdcfb` 后 `[stale]`），与 §12 第 11 条同型的第二次收窄 |
| 2026-11-28 | 扩展名收窄把 `.uid` 也划成噪音，而本仓 `scenes/`（2 个文件 / 6 处）与 `data/`（8 个文件 / 63 处）确有 `uid://` 引用：改旁文件会改解析 | `.uid` 移出 `UNWATCHED_SUFFIXES`，按受监视处理；`--self-test` 12 → 13（新增「只改某个资产的 `.uid` 旁文件也必须判过期」）；§4 第 2 条与 §12 第 13 条、`docs/tools.md` 同步 | 用户 2026-11-28 指出；不重采（`9b11c7a..HEAD` 无 `.uid` 改动） |
| 2026-11-28 | E1 R1 发现 `tools/compare_golden.py` 不查工作树：采集干净后、提交前改受监视 `.gd` 仍 PASS；另 E1 自查记录 runner 写盘分支重构后未复测（当时无号） | §4 第 4 条补「当前工作树」维度；发号 BUG-114 / BUG-115 归组 7（`docs/bugs.md` §2.1 + §3.7、台账 §2.2.10 / §2.2.11）；§7.3 范围 +2；§12 第 14 条 | 用户 2026-11-28 指出两条无号挂账；`out/handoff/E1-BUG-112-113-report.md` §8 第 6 项 |
| 2026-11-28 | 回填发现 E2 与组 7 代码已落地（`09a0b21` / `e381ec0` / `7c23c4e`），但 §1.3、§7.2.4、§7.3 仍写「未修 / 留待下一批」 | §1.3 改历史时态并注明已修；§7.2.4 未收口段改指 §7.2.5；新增 §7.2.5（E2 落地结果）；§7.3 标题与第 7 条改完成态并如实补「仍未做」清单；§12 第 15 条 | 提交 `09a0b21` / `e381ec0` / `7c23c4e` / `77c2233` + `out/handoff/E2-report.md` / `E1-group7-report.md` |
| 2026-11-29 | 组 8 收尾复核交出 7 处文字/口径问题（缺口表 G-05/G-08/G-09、计划对话 8 范围与 §7-2 举例、§9 计划稿寿命到期未登记、台账正文 338 > 320 非空行） | 监管窗口按其报告逐条复跑取证后回填：缺口表 3 行改写、计划 2 处改写、§9 2 行改写、§2.2 整表迁入 `docs/history/bugs-archive-2026-11-28.md`（338 → 313 行）；新档登记 §2.3 失误一条（照抄报告计数） | 用户 2026-11-29 转来的组 8 报告 + 本对话实测（三绿：doc_refs 24 篇 / run_checks 8 PASS+SKIP / golden 529） |
| 2026-11-29 | 用户转来审计窗口的「未归档文档」清单：「out/ 未入库」断链 20+ 处、8 篇过程文档无性质标记、编号复用对照表删留未决、`docs/credits.md` 指向已退役的交接稿 | 逐条复跑取证后裁定：三篇活文档（`docs/supervision_ledger.md` / `docs/bugs.md` / 本文件）头部各加「证据路径口径」；6 篇过程文档加性质或状态标记；`docs/derived_bugs.md` §5.1 保留并标历史存档；`docs/credits.md` 只加勘误块；`docs/fix_plan_all_bugs.md` 加方案存档 banner；审计模板 §2 去硬数字改语义期望 | 用户 2026-11-29 转来的清单 + 本对话实测（`git status`、Test-Path、活引用 grep） |
| 2026-11-29 | 修复窗口指出监管汇报把「CI 两个 `--self-test`」当成未做项 | 复跑核对：`4f05c6f` 已在 `.github/workflows/constitution.yml` 接入 `check_doc_refs` 与 `compare_golden` 的自检；真正未接 CI 的是 `check_constitution` / `check_data_contract` / `check_art_metrics` / `run_checks` 四个核心脚本和三个生成器工具；误判登记在 `docs/supervision_ledger.md` §2.3，范围裁决排在其 §3 | `git blame -L 26,32 .github/workflows/constitution.yml`（全部指向 `4f05c6f`）+ 六个 `--self-test` 实跑原文；2026-11-29 用户裁定「现在接 4 个」，四个脚本已并入 `.github/workflows/constitution.yml` 同一 step（台账 §1 CI 行） |
| 2026-11-30 | M3 前置批报备：vendored `addons/gut` 整目录入库，行数远超 H3（400 / 600 例外上限） | 新增 §2「H3 的 vendored 例外」（五条 + 验收口径）、§13.2 vendored 报备条、§13.3 行数单独计；§12 第 16 条；台账 §1 记一行写域/行数例外 | 执行窗口 2026-11-30 报备（该批已签收，见 `docs/supervision_ledger.md` §1 的 M3-PREP 行） |
| 2026-11-30 | M3-PREP CI 首跑 `46419978401` 误红：版本断言按「编辑器横幅」的习惯写法，官方 Linux 构建实际输出 `4.7.2.stable.official.ed1daf0fb` | §4 新增「期望值来源」五条（实跑原样复制 / 文档只作参考 / 硬性要求才绑文档 / 远端断言单列待首跑 / 反向自检）；§3 步 3 加指向；§12 第 17 条 | 用户 2026-11-30 裁定「期望值来源于实际数据，文档只作参考」 |
| 2026-12-01 | 新增 GUT 用例后 golden 仍判 stale（BUG-116） | `tools/compare_golden.py` 的 `UNWATCHED_PREFIXES` 增 `tests/gut/`；`--self-test` 21→23；不重采 | 红：tests/gut/probe_tmp.gd（临时探针，已删除）→ `[stale]` exit 2；绿：同文件 PASS；负向：tests/other_tmp.gd（临时）仍 exit 2；`compare_golden` 19/539 |
| 2026-12-01 | 批 0/T0-4 MF-03 | §13.3 尾部增 ⑨⑩⑪ 窗口关闭补充判据 | 33 §7.3/§10.4＋handoff t4 任务书 |

### 13.7 团队形态与角色登记（2026-11-17 增；用户裁定「一类 BUG 一个修复成员」）

> 本节把 §13.1 的「两个角色」扩到 N 个成员。登记单位是**任务卡**，不是对话：
> 没卡的成员不许动代码；卡上没有归属的任务进不了准入。

**成员只能是插件 spawn 的会话（2026-11-17 实测）**：用户自己新开的对话窗口**不是**团队成员——
它在自己的窗口里跑 agent_teams_status 只会得到「you do not lead or belong to any active team yet」，
既不是 captain 也不是 member，因此 claim / update / send_message 全部不可用；它能从磁盘读到
`.agent-teams/<team>/team.json`，但那只是快照，没有 ack 语义，也不构成派发。要"另开一个对话当修复者"就用 §13.12 的文件交接，
不要假装它是团队成员（两个进程改同一仓库就是 H4 的越界）。

**任务卡的字段现实（2026-11-17 实测）**：本项目的任务板只接受 `id / subject / assignee / dependencies`，
kind 固定为 work，**卡上没有 objective / acceptance / scope 字段，amend 也会被拒（"no contract to amend"）**。
所以卡上的契约写在两处：subject 里写「本卡只许动哪几类文件」，完整契约用 §13.11 交接卡 + 派发消息发给成员，
签收时把「卡 id + 我给它的 scope 声明 + 我复跑的结果」抄进台账的证据指针列。不要写「卡里写了」这种不存在的依据。

| 项 | 要求 |
|---|---|
| 批次 ↔ 卡 ↔ scope | 三者一一对应；一个成员可持多张卡，但同一时间只允许一张在进行 |
| 成员职责 | **一类 BUG 只有一个修复成员**（用户 2026-11-17 裁定）；出现衍生 BUG 先按 §13.4 上报，不许顺手修 |
| 队长职责 | 排卡与依赖边、分配 BUG 编号、回填台账、准入与验收；**不写代码** |
| 成员名 | 用批次号命名（如 f-batch、e1-batch），不用人名，避免「谁是谁」的口径分叉 |
| 变更 | 加人、换 owner、改 scope 只能一次原子改计划，不许口头约定 |

### 13.8 任务板与台账的分工（证据存哪儿、谁写什么）

- **一等证据 = 任务卡的 output / acceptanceResults / commandsRun**：系统时间戳、事后不可编辑；命令与原文进卡，不进对话。
- **台账只写指针**：卡 id、结论、我复跑的结果三者并列；不复述成员的汇报措辞（复述即根因②：同一事实第二处写）。
- **双写禁令（2026-11-17 修订 §13.1）**：`docs/bugs.md` 台账回填与 BUG 编号分配从「修复对话可写」收归队长。理由：每批都要回填，等于每个成员都写同一个文件，那是全局唯一写点，会把所有批次逼成串行；收归一个人之后成员之间才可能并行。
- **一致性判据**：签收时我复跑三行原文；与卡里不一致时以我的为准，并把差异记成 §13.4 上报单（专抓「卡里写 PASS、实际 FAIL」）。

### 13.9 独占资源与依赖边（顺序只能这样强制）

write scope 是提示不是锁，所以顺序靠**依赖边**：前置未完成，卡不可启动。

| 独占资源 | 同时用的后果 | 图上的做法 |
|---|---|---|
| `out/logs` 单目录 | 两批同时重采互相覆盖 | golden 采集卡单 owner，需要复跑的批次依赖它；采集窗口内其他卡不许跑场景 |
| Godot 9090 单实例 | 两个并行 run 互相 adopt 并抢端口 | 实机确认卡串行；只有该卡 owner 允许启动 Godot |
| 同一文件 | 双写即根因② | 共享可写文件要么收归队长（台账、编号），要么加依赖边 |

边的来源：`docs/bugs.md` §6 的修复顺序与 `docs/fix_plan_all_bugs.md` §5 的并行禁令；DAG 是这两段的机器形态，两处口径冲突时以本表为准并回填勘误。

**能力边界（不夸大）**：依赖只强制「不重叠启动」，不强制「范围」。成员手伸过界靠 §13.3 读 diff 拦，越界按台账 §4 作废该批。

### 13.10 两套「退回」语义（混用会丢追溯链）

| 动作 | 谁做 | 对卡的影响 | 允许使用的条件 |
|---|---|---|---|
| 不签收退回 | 队长 | 卡留在原 owner 名下重做，所有权不变 | 出口任一条不满足（§13.3） |
| return plan | 用户 | 计划回到队长手上改 | 用户审计划时 |
| reassign | 队长 | 换 owner，旧 attempt 失效 | 成员失联，或越过红线（改判据变绿 / 动 `assets/` / 自行 commit），且必须记 reason |
| interrupt / cancel | 队长 | 停止成员当前工作 | 同 reassign 的条件；不许为「催进度」而用 |
| halted | 用户 | 全队停止 | 只有用户能 resume，且必须带 reason |

### 13.11 队长交接卡（成员入场时原样发过去，不口头交代）

```text
【身份】你是本批唯一的修复成员（一类 BUG 只有一个 owner）。本项目规则真源是
.github/copilot-instructions.md；修复纪律真源是 docs/fix_strategy.md §3 / §4 / §11 / §13。
队长是另一个对话：它排卡、分配 BUG 编号、回填 docs/bugs.md 台账、做准入与验收，
不写代码。你不得修改 docs/fix_strategy.md、docs/supervision_ledger.md 与
docs/bugs.md 的台账行——这三处写了就是越界，该批作废。

【开工前交我的准入包，缺一项不放行】
1) 批次号 + docs/fix_plan_all_bugs.md §3 对应行
2) 逐文件真实路径清单 + 每个文件属于 代码 / 数据 / 断言 / 文档 哪一类
3) 三绿基线原文 + git status --porcelain -uall 为空
4) 每条 BUG 的探针：改前必须红的命令与预期、改后必须绿的预期
5) 七问卡（§11.2），本批若动枚举 / 共享字段 / 常量 / 信号则必填
6) 停损点：允许报废几轮、什么条件下停手找队长

【交回来的验收物，命令贴原文，不接受转述】
- run_checks.py / check_doc_refs.py / compare_golden.py 三行结论 + 退出码
- 三类断言原文：正向（期望行为发生）、反向（不该发生的没发生）、引用（旧串全仓 0 命中）
- git diff --numstat（行数以它为准；中文 Windows 用 Get-Content 数行会少读）

【硬禁止】
- 不改 assets/ 像素与 md5、不改 docs/style-bible.md 阈值、不手改 .import
- 不放宽任何判据让自己变绿；判据不合理就上报，不许自行改
- 不自行 commit / push / reset；一批一主题、行数不超过 H3 上限，一批一个提交点
- 不写别人的文件；golden 采集独占 out/logs，同一时间只允许一个 Godot 实例

【出了衍生 BUG】按 §13.4 八字段填单交给队长再动手：编号（由队长分配，不许自取）/
产生批次 / 触发动作 / 现象（命令 + 原文）/ 根因分类 ①–⑧ / 为什么策略没拦住 /
建议新增判据 / 影响面。缺字段退回重填。
```

### 13.12 文件交接（跨窗口修复者，2026-11-27 增）

> §13.7 已实测：用户自己另开的新窗口**不是**团队成员（claim / update 全不可用），
> 所以「另开一个对话当修复者」只能走磁盘交接，不能假装它是卡上的成员。

- **队长 → 窗口**：把 §13.11 的交接卡与 §7 里该批的细案**原文**贴进那个窗口，不口头交代、不复述数字。
- **窗口 → 队长**：证据写 `out/handoff/<批次号>-report.md`（C 批先例：`out/handoff/C-batch-report.md`）。
  `out/` 已 gitignore，不进提交、也不被文档门禁扫描。
- **报告为什么不能写 `docs/`**：`tools/check_doc_refs.py` 会把 `docs/` 下每篇 .md 当正文校验，
  成员随手写的报告会让全仓门禁变红，还会混进版本库冒充正文。
- **窗口的义务**：不写 `docs/`、不自取 BUG 编号、不改判据、不 commit；报告必须含命令与原文（§13.4 八字段）。
- **队长收报告后**：按 §13.3 逐条复跑，签收或退回记进 `docs/supervision_ledger.md` §1；
  台账行、编号、基线写入仍归队长（§13.8 双写禁令）。

### 13.13 编辑协议（2026-11-27 增；因队长自己把草稿标签写进台账）

**事故**：批量编辑 `docs/bugs.md` §2.1 时，编辑脚本 `ed(file, old, new, 标签)` 只传了 3 个位置参数，
标签落进 `new_string` → 三处表格行被替换成 `§2.1-del-...` 这类占位串，粘在相邻行首。
`read` 回看才发现并逐条修回。

**根因两条**：
1. 用**位置参数**包装编辑工具 —— 少传一个参数就把「标签」当正文，而工具不校验语义；
2. 编辑工具只要求 `old` 存在、`new` 不同，**草稿标记与正文同形**；三道门禁（`tools/check_doc_refs.py` /
   `tools/run_checks.py` / `tools/compare_golden.py`）没有一条会因此报红（BUG-104 同型：绿得很干净，因为验的不是这件事）。

**三条硬规矩**：
1. **具名参数**：一律具名调用编辑工具，不写位置参数包装层；确需包装时，函数签名禁止出现「标签 / 备注 / tag」
   这类可被误当正文的参数（标记只许走日志）。
2. **改后读回 + 扫草稿标记**：每批编辑结束必须按行号 `read` 回被改区段。`docs/` 内的草稿标记已由
   `tools/check_doc_refs.py` **判据 8** 机器兜底（2026-11-28 增：`-del-` / `-tmp-` / `-wip-` / `BUG-0N…` /
   `TODO` / `FIXME` / `TBD` / `XXX`；fenced 块与反引号内的引述不计；`--self-test` 5 例，含「过期豁免必红」）。
   `docs/` 之外的文件（`tools/`、`tests/`、`scripts/`、`data/`）仍只能靠 read 回看——没有门禁扫它们。
3. **numstat 对账**：`git diff --numstat` 与预期改动条数 / 行数不符即停手（改少了通常就是参数错位）。

**追加 DoD（单条第 7 条，本节专用）**：被改区段已读回，且新增行无草稿标记——汇报里贴那条扫描命令的原文与 0 命中结果。


