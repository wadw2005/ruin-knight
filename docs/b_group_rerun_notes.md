# B 组重做须知（两轮衍生 BUG 与避免规则）

> 用途：回档到 B 组之前（`137fb1a`）重做「数据契约」时先读本文。本文只记录**已经实际发生过**的派生问题与对应的避免动作，不含推测。
> 立档 2026-11-16 21:5x。**已入库**（2026-11-16 `1b40afa` 起随 B 组批次提交）：`git reset --hard` 与 `git clean` 都不会删已跟踪文件；立档时「未跟踪、回档别带 `git clean -fdx`」的口径已过期（2026-11-29 勘误）。
> 依据：用户 2026-11-16 指令「这两轮衍生 BUG 写进修复文档，重做时要避免」；用户同日立规「严禁伪造数据，未完成如实汇报」。

> **勘误（2026-11-27）**：文中「≤260 非空行」「≤15 行」等数字**已作废**，一律以 `docs/bugs.md` 文件头「本文的写法」为准（2026-11-27 放宽）；本文为当日复盘记录，正文不回溯修改。
> **性质（2026-11-29 标注）**：过程记录（2026-11-16 两轮复盘）；正文不回溯修改，状态以 `docs/bugs.md` §2 为准。**不迁 `docs/history/`**——`docs/derived_bugs.md` 与两份计划稿有 6 处活引用，移档即断链。

## 0. 结论（两轮共 12 条派生问题）

- 第一轮（回档前的 B 组尝试，代码已丢弃）：5 条，全部在判据实现层。
- 第二轮（本次批2 实施）：7 条，其中 6 条是文档/注释/数字漂移，1 条是台账超自定行数上限。
- **两轮都没有运行时回归**：本次复查实测 19 个场景 exit 0、golden 19 场景 516 指标一致、19 份新日志无新告警、脚本 diff 只有注释与 `loop` 显式化。
- 派生原因只有四类：判据只覆盖一部分对象、同一个数字写多处、注释与判据相反、台账只增不归档（外加一类写入噪声：Python 在 Windows 改换行）。

## 1. 回档现场（重做前确认）

- 回档目标提交：`137fb1a`（B 组之前最后一个提交；B 组改动全部未提交）。
- 将被丢弃的改动：29 个 tracked 文件（`git diff --shortstat` 实测 29 files changed, 744 insertions(+), 144 deletions(-)）+ 2 个未跟踪文件 `tools/check_data_contract.py`、`tools/data_contract_allow.txt`；另有一个删除项（早先的调参快照 `.tres`，零引用）。
- 备份（可选；`out/` 被 gitignore，reset 不删）：`git diff > out/backup_batch2.patch`，未跟踪文件另拷到 `out/`。
- 重做前读 §3 检查单；§4 是用户立的纪律，重做同样适用。

## 2. 两轮衍生问题逐条

### 2.1 第一轮（回档前，编号为当时登记）

| 编号 | 事实 | 为什么会派生 | 重做时怎么避免 |
|---|---|---|---|
| BUG-067 | 判据 A 只查「默认值是否为空」，新增字段不标 `## @required` 不会红 | 判据写成了「查默认值」，漏了「字段是否声明为必填」 | 新增 `@export` 时同一行上方必须写 `## @required`；判据 A 额外打印「有默认值但没有 `## @required`」的字段清单 |
| BUG-068 | 判据 B 遇到悬空的 `script = ExtResource("99_missing")` 时 `continue` 跳过，仍然 PASS | 容错写成了静默跳过 | 悬空 script 引用必须 FAIL（引用完整性也是数据契约） |
| BUG-069 | 判据 B 用 `is_empty` 判空，把合法的 `0`（0 伤害、0 偏移）判违规 | 把「省略字段」与「值为 0」混为一谈 | 判据只看键是否存在，不判断值；本轮已修正，重做照抄 |
| BUG-070 | `tests/art_full_test.gd` 取单次最小采样、阈值 58，抖动一次就红 | 测试判据只采样一次 | 改成连续 N 次取最小，或按 p95；与 B 组无关但同批暴露 |
| BUG-071 | 默认值清零后 `scripts/player/player.gd:8` 注释「资源默认值即 M1 验收值」变成假话 | 改默认值没有全仓搜注释 | 改默认值前 `git grep` 同义表述（默认值 / 验收值），同一批改注释 |

### 2.2 第二轮（本次批2 实施，工作区现有）

| 编号 | 事实 | 为什么会派生 | 重做时怎么避免 |
|---|---|---|---|
| BUG-087 | `handoff_graybox_tres（已退役）` 写「test_room 已数据化、四个常量全删」，而 `scripts/levels/test_room.gd` 当时仍硬编码 | 上一轮只改文档没改脚本 | 先改代码再改文档；文档断言写成可自证的形式（引用脚本里的函数名） |
| BUG-089 | `scripts/player/player.gd:9` 注释同 BUG-071 的原因过期 | 同 BUG-071 | 同 BUG-071 |
| BUG-090 | 判据 B 只覆盖 5 个脚本 36 个资源块；`attack_step.gd`（14 字段）、`weapon_data.gd`（4）、`anim_entry.gd`（8）、`anim_table.gd`（1）、`prop_placement.gd`（3）一个 `## @required` 都没有 | 先做「有默认值的字段」清单再补标记，漏了另外 5 个资源脚本 | 施工第一步列全 `scripts/resources/*.gd` 的 10 个文件，逐个决定必填字段，最后用工具打印总块数（本轮 106） |
| BUG-091 | `docs/bugs.md` 写「31 个资源块」，工具实测 36 | 手写数量 | 台账不写手算数字，改成「由工具输出，命令见 §7」；需要写时以工具输出为准 |
| BUG-092 | `scripts/resources/level_layout.gd` 注释「缺省 warm」与同字段 `## @required` 冲突 | 加判据时没读同字段的既有注释 | 给字段加 `## @required` 前先读它的注释和默认值，两者必须一致 |
| BUG-093 | `scripts/resources/prop_def.gd` 末尾缺换行 | 用 Python `write_text` 改文件，丢了尾部换行（Windows 还会把 LF 改成 CRLF） | 改文件用 `read_text` 后 `rstrip` 再补单个换行，或用 `write_bytes`；改完看 `git diff` 是否出现整文件变动 |
| BUG-094 | `docs/bugs.md` 自定「正文 ≤260 行（非空）」，实测已 275 行 | 每批都往 §3 加表，只加不归档 | 每批回填前先量行数；超限先把已修细节迁到 `docs/history/`，再写新内容 |

### 2.3 复查确认「不是 BUG」（重做时别浪费时间）

- 资源类默认 `Rect2()` 不会被空矩形坑到：全仓资源类 `.new()` 构造 0 处，只从 `.tres` 加载。
- `data/levels/l1_layout.tres` 6 个灰盒色与 HEAD 时脚本默认值逐位相同（4E5B6E / 6B7A8F / 8B9BB4 / 2F3542 / 333C57 / 1A1C2C）。
- `scripts/levels/test_room.gd` 重写保留相机注入，坑段不建碰撞。
- `loop` 显式化与 GDD §9.2 的「循环」列逐条一致（玩家 8 条、苔甲卫 3+4 条、苔鸦、Boss 16 条）；`anim_contract_test` 校验表与 SpriteFrames 一致，8 层全过。

## 3. 重做检查单（按顺序做，每步都有交付物）

1. **基线三绿**：`py -3.12 tools/run_checks.py --quiet`（8 项）、`py -3.12 tools/check_doc_refs.py --quiet`、`py -3.12 tools/compare_golden.py`，全部 exit 0 再动手。
2. **写判据**：新建 `tools/check_data_contract.py`，判据 A/B 按 §2.1 的 067/068/069 三条要求写；先跑空集确认 exit 2。
3. **枚举必填字段**：`scripts/resources/` 全部 10 个脚本逐个定必填字段，写 `## @required`；写完让工具打印总块数，记下实测值。
4. **默认值清零**：每个脚本改完立刻 `godot_validate_script`；10 个都改完再跑 19 个场景。
5. **数据落盘**：逐字段补 `.tres`，判据 B 通过再动下一个文件；`data/anim_table.tres` 追加条目时先确认 fps 属于允许集合。
6. **台账回填**：数字只抄工具输出；先量 `docs/bugs.md` 非空行数（≤260）。
7. **三绿 + 19 场景 + golden**：golden 一定会有差异，**逐条列表并解释**，不许写「一字未变」。
8. **收尾**：`git status` 检查有没有 CRLF 伪差异（`git diff --stat` 的行数要和预期一致）；删掉所有临时探针。

## 4. 用户立的纪律（重做同样有效）

- 修复方案第一句写「严禁伪造数据」；未完成的任务如实汇报，不得虚假汇报。
- 一批一存档；不自行提交，等用户提交后再开下一批。

## 5. 写文件的技术注意（本轮实际踩到）

- Windows + `core.autocrlf=true`：Python 直接 `write_text` 会把整文件改成 CRLF，`git diff` 出现伪差异（本轮 `data/weapon_rusted_blade.tres` 就这样被写成 CRLF，内容 hash 与 HEAD 相同，归一化后自动消失）。
- 用工具改大段 Markdown 时，`edit` 的长 `old_string` 容易因换行/空格不匹配；可靠做法是按小节标题定位后用脚本整段替换。
- 生成器类脚本（`tools/sprite_frames_builder.gd` 等）跑完必须立刻 `git status`：写盘模式会重排资源文件。
