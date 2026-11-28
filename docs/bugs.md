# 现存 BUG 台账（RK-023 收口后）

> 用途：新对话接手时逐条检查、修复。本文只登记事实与证据；修复方案是建议不是命令，动手前按宪法 §7 先给计划。
> 初版 2026-11-15 22:50，基线 `5372ca8`。**2026-11-16 20:5x 压缩整理**：已修条目压成一行，详情逐字迁入 `docs/history/bugs-archive-2026-11-16.md`。逐批修订记录见该档案文件头与 git log。
> 编号约定：初版 `B-01..B-10` 保留为历史编号，现行统一 `BUG-001` 起；对照见 §2.3。
> **本文的写法（2026-11-16 立；2026-11-27 放宽上限）**：一行一条；已修不展开（进档案）；未修 ≤30 行；正文 ≤320 行（不含空行），超出先归档；新增机制必须登记 §9（阶段 + 寿命 + 淘汰条件）。

> 上限放宽依据（2026-11-27）：原「未修 ≤15 行 / 正文 ≤260 行」在批3 期间被顶破——补登 BUG-095/096/102/103/104 时实测未修 19 行、正文 273 非空行，且每批仍在产生衍生条目。
> 上限的作用是逼归档，不是逼人不登记，所以按实测留约 1.5 倍余量重设（≤30 行 / ≤320 行）。
> 超限处置不变：先把已修明细迁 `docs/history/`，再写新内容；**不许为凑行数把不同组的 BUG 并成一行**（那会让按组派生失效）。
> 上限的**唯一真源是本文件头**：计划稿、派生日志、复盘稿只许指向这里、不得复述具体数字（复述即第二真源，见 §1.2 根因②）；历史稿按 §5 Q6=A 只加勘误、不改正文。

---

## 0. 开工必读

1. 规则权威：`.github/copilot-instructions.md`（唯一）与 `AGENTS.md`（索引）；规则类问题先读再答，不凭记忆。
2. 工具与解释器：脚本清单与护栏用法见 `docs/tools.md`；解释器固定 `py -3.12`（系统 `python` 3.15 无 numpy，`tools/check_palette.py` 打提示并 exit 2 属预期）。
3. Godot 4.7.2 mono：`C:/Users/zhangxian/Downloads/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64.exe`；headless 一律用 `godot_run_headless`，`project_path` **必须是绝对路径**（传 `.` 只打横幅后挂死），不要用 pwsh 直跑 Godot（signal 11）。
4. 工作方式：§1 基线 → §2.1 未修表 → §3 详情；§4 是**缺口不是 BUG**，别当 BUG 改。每条先写能红的探针再改；一批一存档，停下汇报并给 commit message，由用户提交（宪法 §7.6）。
5. 不越界：只改本 BUG 范围文件；不动 `assets/` 像素与 md5、不改 `docs/style-bible.md` 阈值；带日期历史稿按 `Q6=A` 只加勘误（见 §5 红线）。

---

## 1. 基线（修 BUG 时不得回退）

| 项目 | 当前值（2026-11-28 全仓审计复跑） | 复跑命令 |
|---|---|---|
| 统一自检 | 9 行 = 8 项 PASS + `runtime_probes` SKIP（C 组接入；B 组起含 `data_contract`），**未验证 2 条（M10 BLOCKED、无 Godot 时 `runtime_probes`）**，exit 0 | `py -3.12 tools/run_checks.py` |
| 素材规模 | 126 PNG / 126 `.import` | `py -3.12 tools/check_imports.py` |
| 调色板 | bad=0，52 张免描边 | `py -3.12 tools/check_palette.py --strict --quiet` |
| 附录 A | 126 张 0「否」；Q12 126/126；**人工 204 处已签收**（`tools/human_signoff.txt`） | `py -3.12 tools/check_appendix_a.py --quiet` |
| 附录 B | WARN 0；M1–M9 PASS；**M10 BLOCKED**（运行时未接线）；**M11 PASS**（机器判据）；**M12 PASS**（读签核）；M2 石族 0.9531 / M3 E 0.0000 | `py -3.12 tools/check_art_metrics.py --quiet` |
| 60 FPS | `samples=33 fps_min=60 fps_max=60 fps_avg=60.0 goal=true frames=2108` | 窗口跑 `scenes/tests/art_full_test.tscn` |
| headless 回归 | 11 个旧回归 `scenes/tests/*.tscn` exit 0；`scenes/tests/` 现 16 个（另 4 个 C 批探针 + `data_contract_runtime_test`，无 Godot 时 `runtime_probes` SKIP）；golden 采集 19 个场景（11 tests + 8 关卡/预览） | `godot_run_headless --scene <scene>` |
| 数值回归（golden） | **19 场景 / 529 个指标**与 `tests/golden/scene_metrics.json` 一致（2026-11-28 F 批重采 528 → 529，见下方 F 批注；E1 后重采绑定 `e6aa8f7`、指标数不变，见 `49859ff`；基线自带 `captured_commit`） | `py -3.12 tools/compare_golden.py` |

> 批1 起 `run_checks.py` **能看见** M2/M3 的真实结果（读入库截图 `docs/evidence/rk023_l1_art_320x180.png`），因此上表前 8 项 PASS 现在等于「度量也过」，唯一的不确定项被显式标成 M10 BLOCKED。
> D 组（2026-11-16，BUG-031..036）只改 `docs/` 与 `data/anim_table.tres` 的 note 字段，**上表数值全部未变**；护栏 `py -3.12 tools/check_doc_refs.py` 的扫描篇数与引用数由脚本自己打印（本文不复制这些数字，避免改一处就过期），**DOC=0** 才算过。
> 终点体验批次（2026-11-16，BUG-080/081/082/084）只改 5 个脚本，`data/` 与 `assets/` 零改动；golden 基线由 504 → **507** 指标（新增 `level|-|respawns` 与 jump_height 的 `fall_frames`，都是本轮日志里本来就有、上一版因抖动没被判稳定的项）。
> B 组（2026-11-16，BUG-004/014..022/085）golden 基线 507 → **516** 指标，重采后先 FAIL 18 处、逐条确认全是本批**预期差异**后才 `--write`：`anim|-|scene_guards 2→3`（S5 给 `SCENE_GUARDS` 加了 `scenes/enemies/boss.tscn`）、`build_sprite_frames|mode=dry_run|files 6→8`（新增 boss/body + boss/weapon 两层）、以及 `scenes/tests/level_data_check.tscn` 的 16 条 `data|*|frames 1→0` / `data|*|idle_fps 1.0→0.0`（S2 把 `prop_def.gd` 的 `frames`/`idle_fps` 默认值清零，非 checkpoint 道具本就不该有动画帧，dump 只如实打印字段）。
> C 组运行时（2026-11-27，BUG-023..030/083/088/089，`6dfdd0e` / `a7b72a2`）与 F 批验收（`0b3c6c8` / `9b11c7a` / `df0e0b4`）让 golden 516 → **528**，三处来源：①`follow_camera` 缺省改 0（BUG-026）后 7 个场景的 `camera|room=3200x180|*` 28 键整组改名；②BUG-105 给 `checkpoint_keep` 加 `state=kept` 判别键后 2 个场景各多 3 键；③`movement_test` 的 6 个 `expect_*` 首次被判稳定。基线同时开始记录 `captured_commit` / `captured_dirty` / `captured_at`（BUG-104）：来源路径脏或快照过期即打印 `[stale]` 并 exit 2。
> F 批四条（2026-11-28，BUG-076/087/106/107，`a8b3404`）再把基线 528 → **529**：`camera|room=0x0|*` 28 键整组改名为实际房间尺寸（净 0），`perf|result=PASS|avg_target` 新增 1 键；F 批基线 `c3bc1de`（采集 HEAD `a8b3404`）。E1 收口后重采绑定 `e6aa8f7`、指标数仍 529（`49859ff`，`captured_dirty=[]`）。

---

## 2. BUG 总表

### 2.1 未修（2026-11-28 收口：0 行）

> 在库 BUG 全部修复：E2 `09a0b21` 关闭 BUG-042..052 剩余四项；组 7 `e381ec0` 关闭 096 / 102 / 103 / 108 / 114 / 115。
> 逐条状态看 §2.2，详情在 §3 对应小节；新增问题按 §3.9-1 先登记再动手。

| ID | P | 一句话（详情见 §3） | 组 |
|---|---|---|---|

### 2.2 已修（详情在档案，本节不展开）

| ID | 内容 | 提交 | 详情 |
|---|---|---|---|
| BUG-001..003, 005..013 | A 组门禁可信化（M2/M3 缺图即 FAIL、M10/M11 真判据、CI 全量、空集拦截、M5 按尺寸、`run_checks` 三态、生成器默认 dry-run、Q12 真分子、Q7 名单、日志格式、`SCAN_DIRS`、`tools.md` 口径） | `cbc522f` | 档案 §3.1 |
| BUG-031..036 | D 组文档对账（credits 已入库/未入库口径、`tools.md` 34 个全登记、audit 勘误 E1/E2、`verify_scene` 重写、backlog 58 项与 v1.20、GDD 行号 +10） | `c2110d5` | 档案 §3.6 |
| BUG-053..060 | A 组衍生（053/059 = 初判纠错；054 签核凭据、055 BLOCKED、056/057 勘误、058 版本、060 M12 证据路径） | `cbc522f` | 档案 §3.3 |
| BUG-072..075 | 门禁尾巴（backlog dry-run 两条命令、`--fast` 友好提示、constitution 9 项口令、`check_imports` 双向配对） | `cbc522f` | 档案 §3.3 |
| BUG-077..079, 086 | D 组衍生（3 处表格竖线转义、`§2.1`→`§2.4`、10 个 = 自动 8 + 护栏 2、字模字符集竖线） | `c2110d5` / `5c9ad69` | 档案 §3.6b |
| BUG-080..082, 084 | G 组（`PROP_Z=-1` 道具 z 序、通关即锁 + `Settlement` 结算 + 掉出界 `_keep_in_arena()`、`jump_meter` 注释、`[level] respawn`） | `5c9ad69` | 档案 §3.10 |
| BUG-004, 014..022, 085 | B 组数据契约（默认值清零 + `## @required` 契约 + 14 个 tuning 值/6+6 色/5 段/6 props 落盘 + 删快照 + Boss 16 条入 `anim_table` + `test_room` 读 layout 且坑改真坑 + 新增 `check_data_contract.py` 门禁） | `1b40afa` | 本文 §3.4 |
| BUG-097 | B 组补证 B-2a：`check_data_contract.py` 增 `--self-test`（7 例 `tempfile` fixture：S0 合法仓必绿、S1/S2/S3/S5 必红、S4 空目录 exit 2、S6 注释句里的 `@required` 不算标记）+ 台账命令块 + §9 寿命更新 | `8b533d5` | 档案 §3.15 |
| BUG-099 | B 组补证 B-2b：三个运行时探针固化成 `tests/data_contract_runtime_test.gd` + `scenes/tests/data_contract_runtime_test.tscn`（P1 检查点 light fps 守护 / P2 `test_room` 真坑 / P3 sprite_frames parity），12 项断言（BUG-100 后扩到 18）+ 三例反向注入 | `8b533d5` | 档案 §3.12 |
| BUG-098 | B 组补证 B-2c：档案 §3.11 原本只有「事实/修法/验收」，缺三类断言（正向/反向/引用）；`docs/fix_plan_all_bugs.md` §2 待修条数写 32（实测 24）、§3 对话 1 行未标 ✅ 与实际文件数 | `8b533d5` | 档案 §3.11 |
| BUG-100 | B 组衍生：坑是 `kind` 的一个值（`"pit"`），只有 `test_room` 认它，`graybox_level` 对所有 kind 无条件建碰撞 → 把 pit 写进任何 graybox 关卡就复刻 BUG-085；`debug_pit`/`debug_backdrop` 被门禁要求必填却只有 `test_room` 读 | `00f5d8d` | 档案 §3.13 |
| BUG-101 | 判据 B 用整行子串 `"@required" in 注释行` 判定必填标记 → 在注释里写「本字段不标 @required」就让 18 个段块报缺字段 `hole`（文档措辞能改坏门禁） | `d2c3a01` | 档案 §3.14 |
| BUG-042..052 | E 工具剩余：E1 `335c6ba` / `e6aa8f7` 收口门禁语义、生成器口径与仓库残留；E2 `09a0b21` 关闭 `recolor_tiles` 双槽（`ALLOWED_COLLAPSES` fail-closed、`--check` 改解码 RGBA 比较 `size`/`tobytes`）、`compose_bg_mid` 底板改 `build_bg_mid.build()` 现算 + `--check`、`hand_edits` 写前 `validate_ops`、`recover_ctex` 参数化 + `--self-test` | `335c6ba` / `e6aa8f7` / `09a0b21` | 本文 §3.7 |
| BUG-096, 102, 103, 108, 114, 115 | 组 7 六条：CI 注释改「8 项静态 + runtime_probes」并显式 `--skip-runtime`；`run_checks` 加 `--require-godot` 与 `user://` 写入失败的 `BLOCKED reason=user_write_denied`；`check_constitution` 删 `TUNING_SAVE` 白名单、改 snake_case 时间戳判据；golden 比对查未提交工作树（`--self-test` 21 例）；`sprite_frames` 写盘分支限域复测（8 个 `.tres`、`uid=` 52 行不变、SHA256 复原） | `e381ec0` | 本文 §3.7 |
| BUG-023..030, 083, 088, 089 | C 组运行时与 UI（检查点重生点初始化 / 面板空指针 / 武器层朝向 / 相机缺省改 0 / `zone_exited` 清零 / overlay 退场 / 检查点保序 / 测试数值改读 `data/` 且物理帧不 `free` / 相机先加抖动再取整 / 面板字段与布局 / 保存改写 `user://tuning/`） | `6dfdd0e` / `a7b72a2` | 提交 + 本文 §3.5（验收原文留档 `out/handoff/C-batch-report.md`，未入库） |
| BUG-104 | golden 基线绑定源版本并 fail-closed：`--write` 写 `captured_commit` / `captured_dirty` / `captured_at`，受监视路径脏即拒写；比对时 `captured_commit..HEAD` 出现受监视路径改动或缺字段 → `[stale]` exit 2（口径 2026-11-28 收窄为显式受监视路径，见 `docs/fix_strategy.md` §4 与 §12 第 11 条）；`--self-test` 13 例（含 `.uid` 必判过期；BUG-106 后扩到 16 例、E1 后 19 例、组 7 BUG-114 后 21 例）；重采 516 → 528 | `0b3c6c8` / `df0e0b4` / `b642406` | 本文 §3.8 |
| BUG-105 | `checkpoint_keep` 日志行加非数值判别键 `state=kept`，与 `goal_reached` 分属不同行标识 → 该行标识下的 `x`（goal 3150）恢复比对（改前它与 goal 撞标识、降级为 variable，断言静默失效） | `9b11c7a` | 本文 §3.8 |
| BUG-076, 087, 106, 107 | F 批测试判据与工具（FPS 双层阈值 / `feel_test` 坑底只画不建 / golden 行标识 allowlist + 消失成因 / 相机 ready 移到注入后）；golden 528 → 529 | `a8b3404` / `c3bc1de` | 本文 §3.8（验收原文 `out/handoff/F-batch-report.md`，未入库） |
| BUG-109 | 仓库卫生：`assets/sprites/boss/.gitkeep` 是旧路径空占位（0 B，Boss 素材实际在 `assets/sprites/enemies/boss/`）→ 用户授权后 `git rm` 该文件并删空目录；未改任何 PNG / `.import` / md5 | `b2bdcfb` | 本文 §3.7 |
| BUG-095 | 豁免表反向判据：`check_doc_refs.py` 删 `is_allowed()`，改 `match_allow()` 返回命中条目 + `used_allow` 逐条记账；遍历后 `allow - used_allow` 非空即指名红（exit 1），`--self-test` 4 → 5 例（新增「过期豁免必红」） | `e6aa8f7` | 本文 §3.7 + `docs/fix_strategy.md` §7.2.1 |
| BUG-110 | golden `--accept-disappeared` 场景粒度：支持场景限定键（`<scene>` + `<metric>=<cause>`，两者用竖线连接），同一指标可跨场景各记成因；旧 `<metric>=<cause>` 仅在「该指标只对应一个场景」时放行，多场景仍要求场景限定；`--self-test` 16 → 19 例（本条 +2，BUG-111 +1） | `e6aa8f7` | 本文 §3.7 + `tools/compare_golden.py` 用法行 |
| BUG-111 | 二次 `--write` 元数据：`capture_metadata(root, ignore=…)` 在算 `captured_dirty` 前排除基线目标路径；`--self-test` 增 `second_write_ignores_baseline`（两次写均 `captured_dirty=[]`） | `e6aa8f7` | 本文 §3.7 |
| BUG-112 | E1 衍生：FPS 允许集在运行时/合同测试仍有字面量副本。已把允许集下沉 `scripts/shared/anim_consts.gd:8`（唯一源），`scripts/player/player.gd:150` 改 `AnimConsts.FPS_ALLOWED.has(...)`，`tests/anim_contract_test.gd:90` 与 `tools/sprite_frames_builder.gd:94` 同源；`check_art_metrics.py` 增 `FPS_DEF_RE`/`FPS_LITERAL_RE`（换名复制也拦），`--self-test` 7/7 | `72dadea` | 本文 §3.7 |
| BUG-113 | E1 衍生：运行时武器条带宽缺整除判据。`scripts/player/player.gd:124-127` 在整数除法前判余数并 `push_error("[weapon] body_width_not_divisible …")`；`tests/anim_contract_test.gd:134` 加 `aud01_width_divisible` 合同断言；32/31 探针现出 3 条错误 | `72dadea` | 本文 §3.7 |

### 2.3 初版编号对照（2026-11-28 对账）

初版 B-01..B-10 只在 2026-11-15 的初版计划中使用；B-01..B-05 的现行号仍有效。
**B-06..B-10 不再映射到现行 BUG 号**：原映射占用的 BUG-036 已归 D 组（031..036），
BUG-037..040 在台账中没有独立记录。按「初版映射只作历史」处理，实际落地见下表：

| 初版 | 原映射 | 对账结论（2026-11-28） |
|---|---|---|
| B-01 | BUG-001 | 保留 |
| B-02 | BUG-002 | 保留 |
| B-03 | BUG-018 + BUG-041（文档组） | 保留 |
| B-04 | BUG-019（文档组） | 保留 |
| B-05 | BUG-003 | 保留 |
| B-06 | BUG-036（冲突） | BUG-036 已被 D 组占用；「仓库卫生组」由组 7 六条（BUG-096/102/103/108/114/115）与本轮卫生项承接，不另占号 |
| B-07 | BUG-037 | 原指 `scripts` 目录下的 `junk.gd`；本轮已删除该文件与其 `.uid`，不另占号 |
| B-08 | BUG-038 | 原指 `.uid` 缺失；实测 38 个 tracked `.uid` 均有对应文件，删 `junk.gd` 后其孤儿 `.uid` 一并删除，当前不复现 |
| B-09 | BUG-039 | 原指 credits 指向 `out/`；已由 BUG-031 的 `docs/credits.md` §0 口径覆盖（`tools/` 可复跑 / `out/` 未入库），BUG-039 无独立记录 |
| B-10 | BUG-040 | 原指新克隆冷色图集未实测；本轮在 `git archive` 冷启动副本跑 `recolor_tiles.py --check --tileset`，2 个图集均 OK，结果见本轮交接报告（`out/` 未入库） |

---

**编号复用（2026-11-16 立）**：`BUG-087/089/090..094` 在 B 组两轮（已回档）与现行台账含义不同——引用旧编号必须带阶段（例「B 组第一轮 BUG-069」）。对照表见 `docs/derived_bugs.md` §5.1；`BUG-070` 与现行 `BUG-076` 是同一问题的两次登记。

## 3. 逐条详情（未修展开；已修见档案）

### 3.1 A 组（门禁）：已修 → 档案 §3.1

BUG-001..003、005..013 全修，验收数字见档案（M2 石族 0.9531 / M3 E 0.0000、M11 PASS、M10 BLOCKED）。**BUG-004 已修**（`1b40afa`），见 §2.2。

### 3.3 批1 衍生（BUG-053..060 + 072..075）：已处理 → 档案 §3.3

053/059 经 git 复核为**初判纠错**（非缺陷）；其余为签核凭据、BLOCKED 状态、历史稿勘误、backlog 版本与 dry-run 命令、`--fast` 兼容、空集与双向配对、M12 证据路径。

### 3.4 B 组：数据契约（批2，已修 2026-11-16）→ 明细见 `docs/history/bugs-archive-2026-11-16.md` §3.11

> 验收口径：`py -3.12 tools/check_data_contract.py` → 判据 A/B 两行报告 + `PASS` + exit 0（数字只抄工具输出）。
> 判据 A = `scripts/resources/*.gd` 的 `@export` 默认值必须为空；判据 B = 标了 `## @required` 的字段必须真的写进 `.tres`（写 0 算填）。

### 3.4b B 组补证：判据自检与运行时探针（BUG-097 / 099 → 档案 §3.15；BUG-100 / 101 → §3.13 / §3.14）

> B-2a 的 7 例 fixture、B-2b 的 18 项断言与全部反向注入原文已迁 `docs/history/bugs-archive-2026-11-16.md` §3.15（本文件有非空行上限，明细不再留在这里）。


### 3.5 C 组：运行时（批3，2026-11-27 已修 → `6dfdd0e` / `a7b72a2`，验收见提交与本节；原文留档 `out/handoff/C-batch-report.md`，未入库）

> 11 条全部修完，红→绿原文与三类断言留档在 `out/handoff/C-batch-report.md`（未入库）；在库证据是 `6dfdd0e` / `a7b72a2` 与本节。逐条事实与根因见 `docs/derived_bugs.md` §3。
> **本节不保留修复前的行号**：C 组改动已让那些偏移失效，留旧行号就是「引用没跟」（§1.2 ① 的同型错误）。
> 修完后的关键行为：重生点按「(x − trigger_offset.x, floor_y)」初始化（设计如此，见 §5 红线）；回访区域重打 `zone_enter`；
> 回碰低号检查点不再静默（留 `checkpoint_keep` 行，见 §3.8 BUG-105）；相机缺省改 0、必须显式注入；
> overlay 退场当帧不再可访问；测试数值改读 `data/` 且物理帧内不 `free`；面板保存改写 `user://tuning/`（快照不入库）。


### 3.6 D 组（文档对账 BUG-031..036）：已修 → 档案 §3.6

### 3.6b D 组衍生（BUG-077..079 + 086）：已修 → 档案 §3.6b

### 3.7 E 组工具与组 7 卫生（E1 `335c6ba` / `e6aa8f7`、E2 `09a0b21`、组 7 `e381ec0` 均已落地；衍生 102/103/108/109/110..115 见下）

- `check_art_metrics.py` `max_white_block`：已把 `side` / `count` 分开累计（`side` = 全图最长白边、`count` = 最大面积块），M6 阈值仍 `count <= 4`；5×5 现行即 FAIL，真红点是 2×2 块 + 1×3 条旧报 `2px/4px`。已修 `335c6ba`。
- `sprite_frames_builder.gd`：`FPS_ALLOWED` 改为唯一来源（`check_art_metrics.py` 解析该 const，失败 fail-closed）；新增 `validate_table()` 统一做帧宽整除判据，坏表报 `width_not_divisible`；生成场景入口与 `--script` 入口同走它。已修 `335c6ba`。
- `build_sprite_frames.gd` / `build_sprite_frames_runner.gd`：`--script` 在 4.7 实测不卡（3/3 exit 0），但会真写 `data/sprite_frames/*.tres`；注释改为推荐场景入口（默认 dry-run），不删文件。已修 `335c6ba`。
- `recolor_tiles.py:37-43` `SLOT_MAP` 把 `0xE8B796` 与 `0xEAD4AA` 都映射到 `0xC0CBDC`（双槽塌一色）；`--check` 用 PIL 重编码比 md5（Pillow 版本敏感）。**已修 `09a0b21`**：双槽下沉为显式 `ALLOWED_COLLAPSES` 并 fail-closed（新碰撞即报错）；`--check` 改为解码磁盘 RGBA 比较 `size` + `tobytes`，Pillow 版本差异不再假红。
- `tools/bg_gen/compose_bg_mid.py` 的 `build()` 以已入库成品为底板再叠（非幂等；修前底板读取在 `:120`，现 `build()` 在 `:129-132`）；`hand_edits.py` 盲写像素无断言；`recover_ctex.py` 读 `.godot/imported` 且硬编码前缀 `20261114`（修前 `:54` 默认值、`:69-70` 前缀过滤；现已参数化）。**已修 `09a0b21`**：底板改由 `build_bg_mid.build()` 现算（幂等）并加 `--check`/`--reference`；`hand_edits` 写前跑 `validate_ops`（形状 HxWx4、坐标范围、`x0<=x1`、颜色 `#rrggbb`）；`recover_ctex` 加 `--godot-dir`/`--out`/`--prefix`（默认前缀保留旧行为）与 `--self-test`。
- `__pycache__` 残留已清（仅无源 pyc 才算红，清理后余 14 个均有源且在 `.gitignore`）；`graybox_dump.gd` 默认改 dry-run（`out=- ok=true mode=dry_run`，`write=true` 才落盘）；`level_data_check.gd` docstring 已改为「只 load + 报类型」，正确性靠 graybox 对拍与 traversal。已修 `335c6ba` / `e6aa8f7`。

#### BUG-102（衍生自 C 批，2026-11-27，已修 `e381ec0`）：`runtime_probes` 门禁在 CI 曾永不执行

**事实**：C 批把 4 个探针场景接入 `tools/run_checks.py` 的 `runtime_probes` 步骤，Godot 发现顺序为 `RK_GODOT` → PATH `godot`/`godot4`；找不到时打「未验证: runtime_probes …」并返回 SKIP/exit 0。本机实测 `runtime_probes SKIP exit=0`；`.github/workflows/constitution.yml` 只跑 `python tools/check_constitution.py`，无 Godot 安装步骤 → CI 上该步骤永远 SKIP，门禁「通过」与「探针真跑过」解耦。

**复现**：`py -3.12 tools/run_checks.py --quiet` → `runtime_probes  SKIP  exit=0` + `未验证: runtime_probes（未找到 Godot…）`；反向（**沙箱外 / 正常桌面环境**）：设 `RK_GODOT` 指向真实 Godot 后同一命令输出 `runtime_probes PASS`；DSH 沙箱内会误报 FAIL，见下条补充与 BUG-108。

**2026-11-28 审计补充**：在 DSH 文件沙箱内设 `RK_GODOT` 跑同一命令，`runtime_probes` 反而 `FAIL exit=1`——`c2a_probe.tscn` 的 089 在 `ResourceSaver.save` 处 `result=19`（stderr `ERROR: Cannot save file 'user://tuning/...'`），因为 py 子进程里的 Godot 写 `user://` 被沙箱拦；同一场景经 `godot_run_headless` 跑为 `ok=true`、exit 0。该差异已按衍生单八字段上报监管窗口，2026-11-28 发号 **BUG-108**（见下）；编号落地前，不把「设 `RK_GODOT` 必 PASS」当成本机验收口径。

**根因分类**：④ 判据只覆盖一部分（覆盖「本机没装」，未覆盖「CI 永远没装」）。

**修法（已落地 `e381ec0`）**：`run_checks.py` 增加 `--require-godot`（找不到 Godot 即 FAIL，供有引擎的开发机）与 `--skip-runtime`（显式跳过，输出「跳过 1 项」而不是「全部通过」）；CI 改用 `--skip-runtime` 并在 workflow 注释里声明「探针只在本机执行」，不再冒充全量通过。**验收**：CI 命令 = `python tools/run_checks.py --skip-runtime`；`--self-test` 5/5 覆盖「缺引擎时 `--require-godot` 判 FAIL」与「默认 SKIP」两态。

**影响面**：仅 `tools/run_checks.py` 与 CI workflow；不影响 gameplay 与现有检查（该入口现输出 9 行 = 8 项静态 + 运行时探针）。

#### BUG-103（衍生自 C 批，2026-11-27，已修 `e381ec0`）：`check_constitution.py` 白名单曾放行 `player_tuning_<ts>.tres`

**事实**：BUG-089 已把 F1 面板保存目录固定为 `user://tuning/`，`res://data/` 不再产生新快照；但 `tools/check_constitution.py:47-49` 的例外表仍白名单放行 `data/player_tuning_<ts>.tres`，注释写「允许保留」，与 BUG-020/089「消除生成源」相反。文件已不再生成，例外条目失去对应 BUG 行，属残留判据。

**复现**：`git grep -n "player_tuning_" tools/check_constitution.py` → 命中 3 行；`py -3.12 tools/run_checks.py --quiet` 绿，说明该例外当前无人触发、也无报警。

**根因分类**：② 同一事实写多处 + ③ 注释与判据相反（例外表未绑定未修 BUG 行）。

**修法（已落地 `e381ec0`）**：删除 `TUNING_SAVE` 白名单；快照改由 snake_case 时间戳判据识别（`player_tuning_<ts>.tres` 不再无条件放行），`--self-test` 覆盖该分支。**验收**：`check_constitution.py --self-test` PASS（时间戳快照判红、普通文件不判红）；`git ls-files` 对 `data/player_tuning_*` 0 命中。

**影响面**：仅 `tools/check_constitution.py` 例外表；删除后若仓库残留旧快照，constitution 会立即红，可顺带清残留。

#### BUG-108（衍生自 C 批验收，2026-11-28 发号，已修 `e381ec0`）：沙箱内设 `RK_GODOT` 跑门禁时 `runtime_probes` 曾假红

**事实**：`tools/run_checks.py` 用 `subprocess` 起 Godot 跑 4 个探针场景；在 DSH 文件沙箱内设 `RK_GODOT` 指向真实 Godot 时，`scenes/tests/c2a_probe.tscn` 的 089 断言在 `ResourceSaver.save` 处拿到 `result=19`（stderr `ERROR: Cannot save file 'user://tuning/…'`）→ `[probe] check tag=089 ok=false` → `runtime_probes FAIL exit=1`。同一场景经 `godot_run_headless`（工具通道）跑为 `ok=true`、exit 0。根因不是探针代码，而是宿主沙箱拦了 py 子进程的 `user://` 写入。

**复现**：设 `RK_GODOT` 后 `py -3.12 tools/run_checks.py` → `FAIL: 1 项未通过（runtime_probes）` RC=1；对照 `godot_run_headless scenes/tests/c2a_probe.tscn` → exit 0。

**根因分类**：④ 判据只覆盖一部分（只区分「找不到 Godot → SKIP」与「跑完 → PASS/FAIL」，没有「找到但写 `user://` 被拦」这一态）+ ③ 文档与实测相反（上方 BUG-102 原有「设 `RK_GODOT` 即 PASS」的复现句，已限定为沙箱外）。完整八字段见 `docs/supervision_ledger.md` §2.2.5。

**修法（已落地 `e381ec0`）**：①`run_checks` 增加 `user_write_denied()` 预检，命中时打 `runtime_probes BLOCKED reason=user_write_denied` 并计入「未验证」，不把环境限制算成探针 FAIL；②缺 Godot 时只有 `--require-godot` 才判 FAIL，默认 SKIP 并打印可判别行；③文档侧沙箱内改走 `godot_*` 逐场景跑并贴 exit 0 原文（已随本条改）。

**影响面**：仅本地在 DSH 沙箱内按台账复跑门禁的人；不涉及 gameplay、资产、`data/*.tres`。CI 无 Godot 仍 SKIP，但现在是 `--skip-runtime` 的**显式**跳过（BUG-102 已修 `e381ec0`），两者口径独立。

#### BUG-109（仓库卫生，2026-11-28 发号并当日修）：`assets/sprites/boss/.gitkeep` 是旧路径空占位

**事实**：`assets/sprites/boss/.gitkeep`（0 B，已跟踪）是 Boss 目录迁到 `assets/sprites/enemies/boss/` 之前的占位；现行 Boss 素材在后者（`boss_idle_sheet_4f_64x64.png` 等 8 条身体条带，共 43 帧；目录 16 个文件 = 8 PNG + 8 `.import`）。

**授权**：删除属 `assets/` 写域（§5 红线），2026-11-28 用户明确回「109删除」后才执行；全程未动任何 PNG、`.import`、md5。

**修法（本笔）**：`git rm assets/sprites/boss/.gitkeep` 并删空目录；Boss 素材仍在 `assets/sprites/enemies/boss/`（8 条身体条带 / 43 帧 + 各自 `.import`，零改动）。

**影响面**：零运行时影响；仅仓库卫生，以及「同一实体两条路径」的观感风险。

#### BUG-110（F 批工具债，2026-11-28 发号，归 E1）：`--accept-disappeared` 缺场景维度

**事实**：`tools/compare_golden.py` 的 `--accept-disappeared <key>=<cause>` 只接收指标键；同名指标跨 7 个场景时只能对 4 个指标键各登记一条成因，输出里无法区分成因对应哪个场景；成因只 `print`，不写入基线 JSON。

**复现**：`py -3.12 tools/compare_golden.py --write --accept-disappeared '<metric>=<cause>'` → 同名指标跨场景共用一条成因；`parse_accept_disappeared()` 返回的字典只有 metric 键。

**根因分类**：④ 判据只覆盖一部分（只按指标键，不按场景）。

**建议修法（E1，已落地 `e6aa8f7`）**：accept 键支持场景限定（`<scene>` + `<metric>=<cause>`，竖线连接）并保留旧 `<metric>=<cause>`（仅单场景可用）；`--self-test` 加「同名指标跨两场景」2 例与「旧写法单场景」1 例（16 → 19）。**验收**：`--self-test` 19/19；真基线 529 未重采、比对一致。

**影响面**：仅 `tools/compare_golden.py` 的审计粒度与文档；不影响运行时与当前 529 指标。

#### BUG-111（F 批工具债，2026-11-28 发号，归 E1）：二次 `--write` 把基线自身记入 `captured_dirty`

**事实**：修改 `tests/golden/scene_metrics.json` 后再次运行 `--write`，`capture_metadata()` 的 `dirty_paths()` 会把基线文件本身算作来源脏路径，写进 `captured_dirty`；因 `tests/golden/` 属允许来源，不会 `[stale]`/exit 2，但元数据留下「来源脏」假陈述。本批靠先恢复 HEAD 基线再单次 `--write` 规避，最终 `captured_dirty=[]`。

**复现**：改基线后直接 `py -3.12 tools/compare_golden.py --write` → `captured_dirty` 含 `tests/golden/scene_metrics.json`。

**根因分类**：① 改一处引用没跟（基线目标路径未从来源脏路径集合排除）。

**建议修法（E1，已落地 `e6aa8f7`）**：`capture_metadata(root, ignore=…)` 在算 `captured_dirty` 前排除基线目标路径；`--self-test` 加 `second_write_ignores_baseline`（两次 `--write` 均 `captured_dirty=[]`）；不改数值比对逻辑。**验收**：`--self-test` 19/19。

**影响面**：仅 `--write` 的元数据与可重复性；不影响数值比对与 gameplay。

#### BUG-112（E1 衍生，2026-11-28 发号，已修 `72dadea`）：FPS 允许集曾有运行时/合同测试副本

**事实（修前）**：E1 把 `tools/check_art_metrics.py` 的 M10 允许集改为解析 `tools/sprite_frames_builder.gd:16` 的 `const FPS_ALLOWED`，但当时全仓仍有字面量副本：`scripts/player/player.gd:143` 与 `tests/anim_contract_test.gd:16`。**已修（`72dadea`）**：允许集下沉 `scripts/shared/anim_consts.gd:8` 唯一源；`player.gd:150` 改 `AnimConsts.FPS_ALLOWED.has(snappedf(fps, 0.001))`，`tests/anim_contract_test.gd:90` 与 `tools/sprite_frames_builder.gd:94` 同源引用；`check_art_metrics.py` 增 `FPS_DEF_RE`/`FPS_LITERAL_RE` 与「换名复制」判据。

**复现**：修前 `git grep -n "4.0, 6.0, 8.0, 10.0, 12.0" -- scripts/ tests/` 命中 2 行；修后 `git grep -n --untracked '4.0, 6.0, 8.0, 10.0, 12.0' -- '*.gd' '*.py' '*.tres' '*.tscn'` 只命中 `scripts/shared/anim_consts.gd:8`。

**根因分类**：② 同一事实写多处（第二真源）+ ④ 判据只覆盖一部分（本批只收 tools/ 门禁侧）。

**修法（已落地，`72dadea`）**：A 案（共享值下沉）+ 门禁补强——`tools/check_art_metrics.py` 同时扫 `scripts/`/`tests/`/`tools/`/`autoload/`，发现第二处字面量即红；`--self-test` 7/7（含换名复制注入 6/7、fixture 缺文件不崩栈）。

**影响面**：`scripts/player/player.gd` 运行时帧率白名单、`tests/anim_contract_test.gd` 合同测试、以及后续任何改 FPS 允许集的批次；不涉及像素资产与 golden。八字段见 `docs/supervision_ledger.md` §2.2.8；证据 `out/handoff/E1-BUG-112-113-report.md`。

#### BUG-113（E1 衍生，2026-11-28 发号，已修 `72dadea`）：运行时武器条带宽缺整除判据

**事实（修前）**：`scripts/player/player.gd:121` 用条带宽整数除法推帧数、`:122` 只校验「算出的帧数 == `body_frames`」，没有 `strip_w % frame_w == 0` 判据。**已修（`72dadea`）**：`player.gd:124-127` 在除法前判余数，非 0 即 `push_error("[weapon] body_width_not_divisible step=… strip=… frame=…")`；`tests/anim_contract_test.gd:134` 加 `aud01_width_divisible` 合同断言。

**复现（修前/修后）**：修前 32/31 探针 exit 0、stderr 空（截断 1 恰等于 `body_frames` 1）；修后同一探针输出 3 条 `body_width_not_divisible`（probe_0/1/2，栈顶 `player.gd:125`）。当前武器 96/32、96/32、160/32 余数 0，不触发。

**根因分类**：② 同一判据写多处（builder 侧已修，运行时仍是整数截断）+ ④ 判据只覆盖一部分（合同测试只逐帧核单帧宽，不核条带宽整除）。

**修法（已落地，`72dadea`）**：A 案——运行时余数判据 + 合同测试同式断言（见上）；未新增合成坏数据的常驻负向用例（临时探针 `out/e1_audit/e1_probe.tscn` 未入库）。

**影响面**：`scripts/player/player.gd` 武器步校验；当前数据不触发，属潜伏；换条带/加帧（帧宽非 2 的幂或条带留边）即可能显形；不涉及资产与 golden。八字段见 `docs/supervision_ledger.md` §2.2.9。


#### BUG-114（工具债，2026-11-28 发号，组 7，已修 `e381ec0`）：golden 曾不查未提交工作树

**事实**：`tools/compare_golden.py:333-374` 的 `source_problems()` 只做三件事——字段齐全、`captured_dirty` 里的受监视路径、`git diff <captured_commit>..HEAD` 的受监视路径；`dirty_paths()`（`:278`）只在 `capture_metadata()`（`:301-330`）里用，即**只拒绝采集时已脏**。采集干净之后、提交之前改受监视文件，比对仍然 PASS。

**复现（E1 R1 实测原文）**：工作树 `M scripts/player/player.gd`、`M tests/anim_contract_test.gd`、`M tools/check_art_metrics.py`、`M tools/sprite_frames_builder.gd`、`?? scripts/shared/anim_consts.gd`（HEAD=`49859ff`，基线 `captured_commit=e6aa8f7`）→ `py -3.12 tools/compare_golden.py` 输出 `PASS: 19 个场景 / 529 个指标与基线一致（新增指标 0 个，未纳入基线）`，exit 0。证据 `out/handoff/derived/BUG-0NN-待编号-golden-worktree.md`；2026-11-28 监管窗口在 HEAD `25f1e4c` 复现：只改 `scripts/player/player.gd` 不提交 → `PASS: 19 个场景 / 529 个指标与基线一致`，exit 0；`git checkout` 还原后 `git status` 对该文件 0 命中。

**根因分类**：④ 判据只覆盖一部分——把「绑定源版本」实现成「绑定已提交历史」，漏掉「采集后、提交前」这一段工作树状态。

**修法（组 7）**：`source_problems()` 在历史 diff 检查之后加一次 `dirty_paths(root)`，用 `affects_output()` 过滤；非空即返回「自采集以来工作树有未提交的受监视改动：<路径>（共 N 个）」→ `[stale]` exit 2。`--self-test` 19 → 21（新增「脏工作树必 stale」「只脏 docs/ 不算」两例）；文件头说明（`:26` 附近）同步写清「历史 + 工作树」两处都查。**验收（`e381ec0`）**：`M scripts/player/player.gd` 不提交 → `[stale] … 自采集以来工作树有未提交的受监视改动` exit 2；只改 `docs/` → PASS；`--self-test` 21/21。

**影响面**：所有「改代码 → 先看 golden 是否仍 PASS → 再决定提交」的批次；不涉及资产像素与数值本身。**停损**：加判据后若「刚 `--write` 完立刻 stale」→ 说明基线自身被算进脏集合，停手核对（`tests/golden/` 已由 `affects_output()` 排除）。

#### BUG-115（工具债，2026-11-28 发号，组 7，已修 `e381ec0`）：`sprite_frames` 写盘分支重构后复测

**事实**：E1 `335c6ba` 把 `build()` 的写盘循环整体重排（`validate_table()` 先行、`frames_by_key` / `order` 改由它返回、`counts` 不再在 load 阶段累加），保存函数 `_overwrite()`（现 `:210`）与 `_save_keep_uid()`（现 `:141`）本身未改；`tools/build_sprite_frames_runner.gd:8` 在修复前自承「`--script` 的 `write=true` 2026-11-28 实测 ok=true files=8；**本场景的 `RK_BUILD_WRITE=1` 未单独实测**」（该注释已于 `e381ec0` 改为实测结论）。

**风险**：写盘分支若坏，会在「改了 `anim_table` 后重建 SpriteFrames」时半写或丢 uid；该分支平时不被回归覆盖（默认 dry-run）。

**修法（组 7，不写 `data/`）**：用 `out/` 临时目录复测**同一个** `build()` 写盘路径——① 把 `data/sprite_frames/` 的 8 个 `.tres` 复制到 `out/probe_frames/`，记 `uid=` 行数（当前 52）；② 探针脚本（`extends SceneTree`）调 `Builder.new().build(Builder.TABLE_PATH, "res://out/probe_frames/", true)` 两次；③ 断言两次都 `ok=true`、`files` 键数=8、第一次后 `uid=` 行数仍 52、第二次与第一次的 diff **只允许** `sub_resource` / `AtlasTexture_` 的随机 id 行（已知噪声，见 `tools/sprite_frames_builder.gd:9-11`）、`git status` 里 `data/` 0 命中；④ 清掉 `out/probe_frames/`。

**当时的判断（后已推翻）**：场景入口的 `RK_BUILD_WRITE=1` 分支曾判为不复测——它与 `--script` 的差量只有 `OS.get_environment("RK_BUILD_WRITE") == "1"`（`:16`）与两行日志；当时担心真跑要改受监视的 `data/*.tres` 并触发基线重采。2026-11-28 用户授权后改在 `out/probe_frames/` 实测两次（见验收），`data/` 用 `git restore` 复原、未触发重采。

**升级条件**：若第 ③ 步出现 `uid` 行数变化，或 diff 出现 `sub_resource` 之外的行 → 升级为 P2，停手报监管者。

**验收（`e381ec0`）**：`RK_BUILD_WRITE=1` 在 `out/probe_frames/` 真写两次——两次 `ok=true` / `files` 键 8 / `uid=` 行 52 不变；两次 diff 仅 `sub_resource` 行；恢复后 SHA256 与仓库一致；`git status` 的 `data/` 零命中。

### 3.8 F 组：测试判据（批3；BUG-076 / 087 / 106 / 107 已修 → `a8b3404`，基线 `c3bc1de`）

> BUG-104（golden 绑定源版本）与 BUG-105（`checkpoint_keep` 撞行标识）于 2026-11-27 修完，提号与验收见 §2.2；
> 细案留在 `docs/fix_strategy.md` §7.1.3 / §7.1.4。F 批剩余四条于 2026-11-28 修完，验收原文在
> `out/handoff/F-batch-report.md`（未入库）；golden 由 528 → **529**，采集 HEAD `a8b3404`；E1 后重采绑定
> `e6aa8f7`（见 `49859ff`，指标数不变）。

#### BUG-076 60FPS 判据抗抖动（P2，已修 `a8b3404`）

**事实**：`tests/art_full_test.gd` 原 `MIN_FPS=58` 取单次最小采样；同一提交三次 headless 实测 56 / 59 / 60，属采样抖动。**修法**：`MIN_FPS=56` + 新增 `MIN_AVG_FPS=59.5`，`ok = fps_min >= 56 and fps_avg >= 59.5 and goal`，结果行补 `avg_target=59.5`。**验收**：5 次 headless 均 `fps_min=60`；注入 84 ms 单帧 → `fps_min=56 / fps_avg=59.9` 新判据 PASS（旧判据 FAIL）；`Engine.max_fps=59` → `fps_avg=59.0` 新判据 FAIL（旧判据 PASS，证明不是放宽）；50 fps 两者均 FAIL。

#### BUG-087 `feel_test` 坑底实心块（P3，已修 `a8b3404`）

**事实**：`scripts/levels/feel_test.gd:49` 用 `_build_block(... GROUND_TOP + TILE ...)` 建实心坑底，玩家停在 y≈176 < `fall_limit=260`，重生分支不可达。**修法**：新增 `_build_pit_visual(x0, x1)`，只建 `Polygon2D`（`z_index=-1`，从 `GROUND_TOP` 画到 `layout.room_height`），不建 `StaticBody2D` / `CollisionShape2D`；`:49` 改调它。**验收**：坑中心 `pit_bodies=0`，玩家放到 y=200 后恰 1 行 `[level] respawn reason=fell x=24.0`；普通 headless 跑 `feel_test` 0 行 respawn（反向）；旧串 `git grep "pit.x, pit.y, GROUND_TOP + TILE"` 0 命中。

#### BUG-106 golden 行标识撞车与指标消失无成因（P2，已修 `a8b3404`）

**事实**：`tools/compare_golden.py:89-101` 的 `line_id()` 找不到非数值 key 时返回 `模块|-`；`--write` 不读旧基线，指标消失也能写。**修法**：`ALLOWED_UNTAGGED` 登记 20 个合法无字符串键指标；`--write` 对消失的稳定指标强制 `--accept-disappeared <key>=<cause>`，无成因 exit 2；`--self-test` 13 → 16 例。**验收**：16/16 PASS（BUG-110 扩到 19/19，BUG-114 后 21/21）；真基线 528 → 529；本次 28 条 `camera|room=0x0|*` 消失按 4 个指标键登记成因（覆盖 7 场景），场景粒度限制见 BUG-110。

#### BUG-107 相机 ready 日志在房间注入前打印 `room=0x0`（P3，已修 `a8b3404`）

**事实**：`scripts/camera/follow_camera.gd:38` 在 `_ready()` 打印 `[camera] ready ... room=0x0`；room 由父节点 `_ready()` 注入。**修法**：ready 日志移到 `_validate_room()` 的有效分支（`was_valid` 去重），缺尺寸仍只打一次 `room_missing`。**验收**：`l1_graybox` 输出 `room=3200x180`；19 个日志 `room=0x0` 0 命中；golden 28 条 `camera|room=0x0|*` 消失、28 条实际房间尺寸键新增，总数不变。

> F 批审计遗留 E2（`tests/art_full_test.gd:7` / `:18` 两行注释精度）已于 `7c23c4e` 修完（仅注释，`MIN_FPS=56` / `MIN_AVG_FPS=59.5` 不变）；F-D01 / F-D02 为 `--accept-disappeared` 场景粒度与二次 `--write` 元数据工具债，2026-11-28 发号 **BUG-110 / BUG-111**、归 E1，已于 `e6aa8f7` 修完（当时 `--self-test` 19/19；BUG-114 后 21/21）；八字段见 `docs/supervision_ledger.md` §2.2.6 / §2.2.7。


## 3.9 修复纪律（2026-11-16 立，修任何 BUG 前先读）

上一轮 A 组修完 13 条，又冒出 5 条尾巴（BUG-060/072/073/074/075）。它们**没有一条是运行时回归**，
全是「改了 A、忘了同步引用 A 的 B」。所以纪律围绕两件事：**先钉基准**、**改完自证**。

1. **先登记，再动手**。新发现一律先写进本文件（编号 + 复现命令 + 证据），不许边发现边顺手改。
2. **判是否阻断**。会挡住当前批次验收的才插队；否则并入下一批，不打断正在做的事。
3. **探针先红后绿**。每条 BUG 先写一个能复现的探针/命令（改前必须失败），改完同一探针必须通过；
   没有探针的条目不许改。
4. **改路径 / 删参数 / 改默认值 → 全仓 grep 旧写法**。这三类最容易留尾巴。
5. **两道护栏都要过**：
   - `py -3.12 tools/run_checks.py`（9 行 = 8 项静态 + `runtime_probes`，含阈值与数据契约）→ 必须 exit 0；
   - `py -3.12 tools/check_doc_refs.py`（脚本/参数/路径引用）→ 必须 exit 0；
   - 数值回归：重采日志后 `py -3.12 tools/compare_golden.py` → 必须与 `tests/golden/scene_metrics.json` 一致
     （19 场景 / 529 指标；采集流程见 `docs/tools.md` §2.4）。
6. **一批一存档点**。一批改动 → 汇报 + commit message → 用户提交；出问题整批 `git revert`，
   不带病继续修下一条。
7. **不顺手重构**。修 A 组不动 B 组文件；发现别的 BUG 只登记，不改。

护栏本身的三条约束：

- `tools/check_doc_refs.py` 的豁免必须写进 `tools/doc_refs_allow.txt` 并注明理由（历史稿 Q6=A 正文不改 /
  M3 才建 / 故障注入示例），不许为了变绿而改检查逻辑。
- golden 基线只在**全绿状态**下重建（先门禁 exit 0、再 19 个采集场景 exit 0），重建后必须复核 diff 无「意外新增指标」。
- 门禁项数以 `tools/run_checks.py` 为准（**8 项静态 + `runtime_probes` 一步**，脚本输出 9 行）；`check_doc_refs.py` 是 CI 第二步，**不计入项数**，
  历史记录（`docs/rk023_audit.md` 的「7 项 PASS」）不回改。

## 3.10 G 组（渲染与终点，BUG-080..085）

080（`PROP_Z=-1` 道具 z 序）、081（通关即锁 + `Settlement` 结算 + 掉出界兜底）、082（注释标签）、084（`[level] respawn`）已修，详情见档案 §3.10；BUG-083 已随 C 批 `6dfdd0e` 修好（见 §2.2）；G 组已清（BUG-087 随 F 批 `a8b3404` 修好，见 §2.2/§3.8）：

#### BUG-083 相机抖动期非整数像素（P3，已修 `6dfdd0e`）

已修（`6dfdd0e`）：`scripts/camera/follow_camera.gd:71` 改为 `global_position = (Vector2(_center_x, room_height * 0.5) + shake_offset).round()` —— 先加抖动偏移再取整，抖动期仍为整数像素；`tests/c2b_probe.gd` 用 `shake_offset=(0.5,0.5)` 断言最终位置为整数。原「等 M3 实装抖动时一起改」不再成立。

#### BUG-085 test_room / feel_test 重生分支不可达（P3，**两面均已修**）

`test_room` 的 pit（`Rect2(160,180,48,16)`）是实心块、`feel_test` 的坑底是 `GROUND_TOP + TILE` 实心块，玩家最远只到 y≈176/180，而两者 `fall_limit=300` → 重生分支永不执行（死代码 + `[level] respawn` 永不出现）。

**2026-11-16（B 组）**：`test_room` 已随 BUG-019 修好——pit 段改数据里的 `Rect2(160,148,48,152)`（坑底 300 = `fall_limit`，无碰撞、`z_index=-1`），探针把玩家放到 (180,140) 实测 `[level] respawn reason=fell x=24.0` → `(24.0,148.0)`。`feel_test` 的同一半在 F 批由 BUG-087 修好（`a8b3404`）：`_build_pit_visual()` 只画不建，重生分支已可达。

---

## 4. 缺口（不是 BUG，别顺手改）

| ID | 缺口 | 现状 | 归属 |
|---|---|---|---|
| G-01 | 敌人关卡场景 | `scenes/enemies/mossguard.tscn`、`boss.tscn` 是**预览场景**（`scripts/debug/anim_preview.gd`，position 160,150，scale 2），`weeping_idol` / `moss_crow` 无场景 | RK-022 二期 |
| G-02 | L2 不可玩 | `scenes/levels/l2_temple.tscn` 只有 `TileMapLayer`（冷色 TileSet），无玩家/背景/脚本/终点 | M4 关卡任务 |
| G-03 | 60 FPS 只覆盖 L1 | 证据为 L1 全正式素材窗口实测；L2/Boss 无内容化压测 | 关卡建立后补测 |
| G-04 | ~~204 处人工签核无逐项签字~~ | **2026-11-15 已整体签收**（用户裁定 `Q5=A`），凭据 `tools/human_signoff.txt`，`docs/rk023_audit.md` §2.3 已填 | 已闭合 |
| G-05 | 无音频 | `assets/audio/{music,sfx}` 只有 `.gitkeep`；`AudioStreamPlayer` 命中 0 处 | M3 之后 |
| G-06 | 苔鸦 telegraph 首帧多停 1 tick（M10） | `data/anim_table.tres` 已记 `frames=3 / fps=8.0 / note 首帧多停`；`scripts/` 无落点 → M10 现为 BLOCKED | RK-022 二期 |
| G-07 | 灰盒模式道具是纯色块 | `art_skin=false` 时 checkpoint/goal/stele 画 Polygon2D；`art_skin=true` 才贴图 | 设计如此 |
| G-09 | 关卡数据 dump 不认 `hole` | `tools/level_data_check.gd:54` 只打印 `seg.kind`，不含 `level_segment.hole`；L1 将来若出现坑段，`level_data_check` 的 golden 指标不会变（BUG-100 的判据盲区，运行时侧已由 P4 兜住） | 下次动 dump 或 M4 关卡任务时补 |
| G-08 | 数据契约判据只覆盖「资源脚本」 | `check_data_contract.py` 判据 A 只扫 `scripts/resources/*.gd`；`feel_test.gd` 的 `GROUND_TOP=160`/`TILE`/4 个 `COLOR_*` 这类**关卡布局常量**仍写死在脚本里，不被判据覆盖 | 关卡布局常量是否也要外置，等 M4 关卡任务时裁定 |


---

## 5. 已知裁定与红线（不要推翻）

**裁定（已定，不要重新讨论）**

1. 附录 B M2 判据是**石族占比 ≥70%**（`stone`），字面「A+B ≥70%」只作诊断 —— 见 `docs/style-bible.md` 附录 B 第 2 行括注与 `docs/rk023_audit.md` §1；实测石族 0.9531 / A+B 0.3230 / E 0.0000。
2. Q7（脚底贴帧底）对 `moss_crow` 强制 `na`（飞行敌人按 center 锚定），名单在 `tools/appendix_a_na.txt`。
3. L1/L2 用冷色图集、Boss 关保留暖橙：`scripts/resources/level_layout.gd` 的 `@export tile_palette`（缺省 `warm`）；冷色瓦片是 0 gen 派生的 `*_cold_*` 文件，**不覆盖暖色原件**。
4. L1 贴皮用 `AtlasTexture` 加 `TextureRect` 平铺（`skin_uses_atlas` 断言），不是 `TileMapLayer`；`scenes/levels/l2_temple.tscn` 的 `collision_visibility_mode = 0` 是修过「碰撞多边形盖住美术」的结果。
5. `docs/credits.md` §3 是历史裁定表，**不得整段删除或重排**（本会话曾误删 30 行，靠 `git checkout` 恢复）。
6. **`Q4=A`（2026-11-15）**：门禁遇「无法判定」新增 **BLOCKED** 状态——exit 0、CI 绿，但汇总首行必须强制打印「未验证 N 项」，并登记本台账。
7. **`Q5=A`（2026-11-15）**：204 处附录 A 人工项由用户**整体签收**，不再逐项签字。
8. **`Q6=A`（2026-11-15）**：带日期的历史稿（审计稿、已入库 prompts 记录）**只加勘误节，正文不动**。
9. **m00263 三条（2026-11-15）**：`player_tuning` 的 14 个数值写进 `.tres`；M2/M3 截图入库；Boss 补进 `anim_table`。
10. 检查点重生点 = `(x - trigger_offset.x, floor_y)`（左偏 24px）是**迁移自原字面量、行为未变的有意设计**（原 Graybox 交接稿 GX-06，2026-11-16 退役），不是 bug。

**红线**

- 不改 `assets/` 像素、不改 md5；发现不合规先列清单等用户裁定（宪法 §7 / §8）。
- 不改 `docs/style-bible.md` 的阈值与 12 问正文（可补注释）。
- gameplay 数值只来自 `data/*.tres`；脚本里不写魔数（宪法 §5）。
- 不手改 `.import`；新增 PNG 用 `py -3.12 tools/mkimport.py` 生成配对。
- 不 `git commit` / `push` / `reset`，除非用户明确要求。


---

## 6. 建议修复顺序

> 现序（模式2，用户 2026-11-16 批准）：**D 文档 ✅ → G 渲染/终点（插队已修）→ B 数据契约 → F 测试判据 → E 工具 → C 运行时**（风险递增，文档先对账以免按错口径改代码；运行时最后，每条先写复现）。

1. ~~**D 文档对账（BUG-031..036）**~~ ✅ 2026-11-16 已修，见 §3.6。
2. ~~**G 组渲染/终点体验（BUG-080/081/082/084）**~~ ✅ 2026-11-16 已修，见 §3.10（用户裁定 BUG-081 走方案1「通关即锁 + 结算」）；**BUG-083 已随 C 批 `6dfdd0e` 修好（见 §2.2）**，**BUG-085 并入第 3 步的 B 组**（与 BUG-019 同改 `test_room`；`feel_test` 半拆 BUG-087，已随 F 批 `a8b3404` 修好）。
3. ~~**B 组数据契约 + BUG-004 宪法判据**~~ ✅ **2026-11-16 已修，见 §3.4**（`test_room` 的坑随之改真坑，BUG-085 的 `feel_test` 一半拆为 BUG-087，后由 F 批 `a8b3404` 修好）。原计划：先给 `player_tuning.tres` 落 14 个值（用户已裁定），再清 `prop_def`/`level_segment`/`level_zone` 默认值、补 `l1_layout` 6 个 debug 色、把 Boss 43 帧补进 `anim_table`（同时扩 `anim_contract_test` 的 `KNOWN_LAYERS`/`SCENE_GUARDS`）、重写 `test_room` 读 layout、删 `player_tuning_2026-11-09-*.tres`；**最后**加「数值只来自 data/*.tres」判据，保证提交点全绿。
4. ~~**F 测试判据（BUG-076 / 087 / 104 / 105 / 106 / 107）**~~ ✅ 2026-11-28 全部修完（104/105 `0b3c6c8` / `9b11c7a` / `df0e0b4`；076/087/106/107 `a8b3404`，基线 `c3bc1de`，528 → 529）。判据口径的权威是 `tests/art_full_test.gd` 的 docstring 与 `docs/rk023_audit.md` §7，**不是** `docs/verify_scene.md`（该文件无 FPS 内容）。
5. ~~**E 工具（BUG-042..052）**~~ ✅ 2026-11-28 全部收口：E1 已收口 `max_white_block` 语义、`sprite_frames_builder` 帧数整除、两入口口径、`__pycache__` 残留、graybox 默认 dry-run、`level_data_check` docstring；E2 `09a0b21` 关闭剩余四项（`recolor_tiles` 双槽 + 编码无关 `--check`、生成器幂等/断言、`recover_ctex` 参数化）。BUG-095 / 110 / 111 已随 E1 `e6aa8f7` 修完；BUG-112 / 113（E1 衍生）已修 `72dadea`：`anim_consts.gd:8` 单一源、`player.gd:150`、`player.gd:124-127`、`tests/anim_contract_test.gd:134`。BUG-096 / 102 / 103 / 108 / 114 / 115 已随组 7 `e381ec0` 修完。
6. ~~**C 组运行时（BUG-023..030 / 083 / 088 / 089）**~~ ✅ 2026-11-27 已修（`6dfdd0e` / `a7b72a2`），见 §3.5；顺序原为 BUG-023 重生点 → 024 F1 崩溃 → 025 朝向 → 026 相机缺省 → 027 区域退出 → 029 检查点顺序 → 028/030。
7. 每批之后跑 `py -3.12 tools/run_checks.py`（要求 exit 0 + 未验证项已登记）+ `tools/check_doc_refs.py` + `tools/compare_golden.py` + 11 个旧回归 + 4 个 C 批探针（有 Godot 时；无 Godot 时 `runtime_probes` SKIP）+ 必要实机确认；回填本台账后**停下汇报并给 commit message**，由用户提交。


---

## 7. 一键复跑清单

```powershell
# 统一自检（全量，含附录 B；M2/M3 读 docs/evidence 入册截图，缺图即 FAIL）
py -3.12 tools/run_checks.py

# 护栏（与 run_checks 同跑）
py -3.12 tools/check_doc_refs.py                       # 文档引用：脚本/参数/路径
py -3.12 tools/compare_golden.py                       # 数值回归（先按 docs/tools.md §2.4 采集 out/logs）

# 单项
py -3.12 tools/check_constitution.py
py -3.12 tools/check_data_contract.py
py -3.12 tools/check_data_contract.py --self-test     # 判据自检（7 例 fixture，不扫真仓）

# 运行时契约（B 组三个探针，需 Godot；exit 0，stderr 恰 1 行预期 ERROR）
godot --headless --path . scenes/tests/data_contract_runtime_test.tscn
py -3.12 tools/check_asset_names.py
py -3.12 tools/check_imports.py
py -3.12 tools/check_palette.py --strict --quiet
py -3.12 tools/check_art_source.py --strict --quiet
py -3.12 tools/check_appendix_a.py --quiet
py -3.12 tools/check_appendix_a.py --md out/appendix_a_table.md
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png

# sprite_frames 只读校验（默认 dry-run；要写盘才加 RK_BUILD_WRITE=1）
#   godot_run_headless --scene scenes/tests/sprite_frames_build.tscn

# 60 FPS（需窗口）
#   godot_run_project --scene scenes/tests/art_full_test.tscn
# 期望：[perf] summary samples=33 fps_min=60 fps_avg=60.0 goal=true frames=2108
# 期望：[perf] result=PASS fps_min=60 target=56 avg_target=59.5
#   （两层判据：单次 >=56、均值 >=59.5；稳态掉帧仍红）

# L1 实机通关（需窗口，走 godot_run_project + eval）
#   把玩家传到 x=3150 → 期望 [level] goal_settled respawns=0、控制锁住、出现 TEMPLE CLEARED 结算
#   再把玩家丢到 (600,400) → 期望回到 (3150,148)，[level] settle_guard x=3150，respawn_count 不涨

# 11 个旧 headless 回归（feel_test 必须 --quit-after 120；C 批 4 个探针另由 runtime_probes 跑）
#   scenes/tests/{movement,l1_traversal,scene_contract,jump_height,anim_contract,
#                 level_data_check,tile_palette,graybox_dump,sprite_frames_build,
#                 art_full,feel_test}.tscn
```


---

## 8. 交接备注

- 批1 修完的是**门禁可信度**：门禁说「过」现在意味着「真的量过」；无法判定的项显式记为 BLOCKED 并汇总打印，不再悄悄变绿。
- `docs/rk023_audit.md` 正文保持原样，偏差集中在其 §7 勘误表（E1–E5）；读旧稿时先看那节。
- 批2 会改动 `data/*.tres` 的数值落点，**任何依赖脚本默认值的行为都会变**（尤其 `player_tuning` 的 14 个字段）：改完必须重跑 headless 回归并与本文 §1 基线逐项对齐。
- 2026-11-16 终点体验批次（§3.10）引入了**统一的控制锁** `player.gd` 的 `lock_control()`：M3 做死亡/结算/过场时一律走它，不要在 `player.gd` 里另开 `_dead`/`_game_over` 门闩，否则两套锁互相打架；通关后的兜底 `_keep_in_arena()` 只对 `_goal_reached` 生效，别把它当成全局防坠。
- `Settlement` 是运行时 `CanvasLayer`（`SETTLE_LAYER=10`），不在场景文件里；要在编辑器里看它，得实机通关或临时 eval 调 `_play_settlement()`。
- D 组修完后的**读文档顺序**：`docs/tools.md` §2 三段（门禁 11 / 工作流 8 / 美术生成器 16 个，共 35 个全登记，不再凭记忆猜脚本）+ §2.4 护栏用法；`docs/credits.md` §0 口径（`tools/` 已入库可复跑 vs `out/` 未入库不可复跑）+ §3 带日期复核记录不回改；历史稿看 `docs/audit-2026-11-12.md` 的勘误 E1/E2 与 `docs/rk023_audit.md` §7 E1–E5。
- 资产像素本身没有已知坏图（126 张全过附录 A 机器项）；E1 收口后剩余问题集中在 `recolor_tiles` 双槽、`bg_gen` 幂等/断言/硬编码（E）、仓库卫生（对话 7）；BUG-112/113 已修（`72dadea`），B/C/F 已收口。
- 若新对话修复了本文任一条，请同步更新对应行（加「已修 + 提交号 + 日期」），避免台账再次变成假话。

## 9. 机制登记（寿命表，2026-11-16 立）

> **规矩**：修 BUG 期间新加的任何机制（门禁、护栏、数据文件、台账小节、运行时能力）必须在此登记一行——写清「修哪个阶段加的」「打算用多久」「什么条件下该删或复查」。寿命只有三种取值：`永久` / `阶段:<组名>`（该组收尾时复查） / `临时:<删除条件>`。
> 到了复查点不复查、或寿命已尽仍在跑，按新 BUG 登记进 §2.1。

| 机制 | 引入阶段 | 用途 | 寿命 | 复查 / 淘汰条件 |
|---|---|---|---|---|
| `tools/run_checks.py` | A 组 | 统一自检入口（8 项静态 + `runtime_probes`，B 组起含 `data_contract`）+ 三态 + 汇总首行「未验证 N 条」 | 永久 | `CHECKS` 项数上限 10（运行时探针是独立的第 9 步，不占该名额），超了先合并再新增 |
| `runtime_probes`（`tools/run_checks.py` 内的探针步骤） | C 组 | 用 Godot 跑 4 个探针场景（`c1` / `c2a` / `c2b` / `c2c_probe`）+ 4 个回归场景；找不到 Godot 时 SKIP 并计入「未验证」汇总 | 永久 | 正常桌面环境有 Godot 时必须 PASS（沙箱内 `user://` 不可写的例外见 §3.7 审计补充）；CI 用 `--skip-runtime` 显式跳过并打印「跳过 1 项」（BUG-102 已修 `e381ec0`），有 Godot 的环境用 `--require-godot` 改为必跑 |
| `tools/check_data_contract.py` | B 组 | 数据契约判据 A（`scripts/resources/*.gd` 的 `@export` 默认值必须为空）+ 判据 B（`## @required` 字段必须写进 `.tres`）；`--self-test` 7 例 fixture 防「恒绿 / 恒红」（B 组补证 B-2a；S6 = 注释句子里出现 `@required` 不算标记，BUG-101） | 永久 | 新增资源脚本必须带 `## @required`；换判定口径要先改注释与白名单；必填标记只认行首 `## @required` |
| `tools/data_contract_allow.txt` | B 组 | 判据 A 的枚举哨兵豁免（`none`/`body`/`feet`/`ground`/`warm` 共 5 条，未命中即 FAIL） | 永久 | 枚举默认值变更时同步，只许减不许滥加 |
| `tests/data_contract_runtime_test.gd` + `scenes/tests/data_contract_runtime_test.tscn` | B 组补证 B-2b | 四个运行时探针固化（P1 检查点 light fps 守护 / P2 `test_room` 真坑重生 / P3 `anim_table`→SpriteFrames parity / P4 `hole` 段在两个建造器里都无碰撞不换皮），18 项断言 + 四类反向注入；不采入 golden | 永久 | 新增运行时不变式先加探针再改行为；产物层数变化同步 `EXPECTED_LAYERS`；共享值语义变更同步 P4 |
| `scripts/resources/level_segment.gd` 的 `hole` 字段 | B 组衍生（BUG-100） | 与 `kind` 正交的物理语义：`hole = true` 的段不建碰撞、不换皮，只画深色竖井；两个建造器共用同一解释 | 永久 | 新增段消费方必须读 `hole` 而不是猜 `kind`；坑色 `debug_pit` 只在布局含 `hole` 段时必填；消费者登记表见 `docs/case_bug100_shared_value.md` 附录（§11.3 实例） |
| 资源脚本的 `## @required` + `missing_fields()` | B 组 | 「默认值留空 + 字段必填」的机器可读契约，运行时缺字段即 `push_error` | 永久 | 新增 `@export` 必须同标 `## @required` 或写清为什么不标 |
| `tools/check_constitution.py` | A 组 | 宪法机械判据（9 项，含 autoload 注册；扫描含 `tools/`） | 永久 | 宪法改节时同步 |
| `tools/check_art_metrics.py` | A 组 | 附录 B 初值度量（M2/M3 缺图即 FAIL、M10 BLOCKED、M11/M12 真判据） | 永久 | 阈值只改 style-bible，不改本脚本常量 |
| `tools/check_appendix_a.py` | A 组 | 附录 A 机器项 + 人工项按 `human_signoff.txt` 对账 | 永久 | 签核改逐项时换实现 |
| `tools/check_palette.py` | A 组 | 调色板与描边（52 张免描边） | 永久 | 色板文件变更时复查 |
| `tools/check_asset_names.py` | A 组 | 资产命名与尺寸 | 永久 | 命名规则变更时同步 |
| `tools/check_imports.py` | A 组 | PNG↔`.import` 双向配对 | 永久 | 导入流程变更时复查 |
| `tools/check_art_source.py` | A 组 | prompts 六问开工卡 | 永久 | 开工卡六问变更时同步 |
| `tools/human_signoff.txt` | A 组 | 204 处人工签核的机器凭据（`M12 36` + Q5 59 / Q6 36 / Q9 36 / Q10 73） | 永久 | 签核制度变更时重写 |
| `tools/appendix_a_na.txt` | A 组 | Q7 na 名单（`moss_crow`） | 永久 | 名单变更时同步 |
| BLOCKED 状态 + 「未验证 N 项」汇总行 | A 组 | 区分「没量过」与「量过没过」（`Q4=A`） | 永久 | — |
| `tools/check_doc_refs.py` + `tools/doc_refs_allow.txt` | 护栏（`1ae03a6`） | 文档引用：脚本/参数/路径/表格结构/机制登记；每条豁免当轮必须命中（反向判据，BUG-095） | 永久 | 豁免超 40 条或出现误报时复查 |
| `tools/check_doc_refs.py` 判据 8（正文草稿标记，2026-11-28 增） | 监管（队长自身失误复盘） | `docs/*.md` 正文出现 `-del-` / `-tmp-` / `-wip-` / `BUG-0N…` / `TODO` / `FIXME` / `TBD` / `XXX` 即 FAIL；fenced 块与反引号 span 内不计；`--self-test` 5 例（正文命中必红 / 反引号引述不算 / fenced 不算 / 过期豁免必红 / 真实仓零红） | 永久 | 引述这些词一律放进反引号或 fenced；真实仓误报先改写法，确需放行再扩 allow（当前 0 条） |
| `tests/golden/scene_metrics.json` + `tools/compare_golden.py` | 护栏（`1ae03a6`） | 19 场景 / 529 指标数值回归；基线带 `captured_commit`，受监视路径有改动即 `[stale]` exit 2（BUG-104）；无字符串键指标走 `ALLOWED_UNTAGGED`，稳定指标消失必须 `--accept-disappeared`（BUG-106），支持场景限定键（BUG-110）；二次 `--write` 不把基线自身算来源脏（BUG-111） | 永久 | 场景增删或受监视路径改动后在全绿状态 `--write` 重建；基线必须单独一笔提交；比对还须查**工作树**，受监视文件未提交改动即 `[stale]`（BUG-114，已修 `e381ec0`） |
| `docs/evidence/rk023_l1_art_320x180.png` 等入册证据 | A 组 | M2/M3/M12 读的入库件（不读被忽略的 `out/`） | 永久 | 换图须重拍并记 sha256 |
| `docs/history/bugs-archive-*.md` | 压缩（本批） | 已修 BUG 详情归档 | 永久（只追加） | 每批新建一个日期文件 |
| `player.gd` 的 `lock_control()` + `Settlement` 结算层 | G 组 | 通关即锁与结算（M3 死亡/过场复用） | 永久 | M3 接入死亡/过场时复核，不要另开 `_dead` 门闩 |
| `graybox_level.gd` 的 `PROP_Z=-1` | G 组 | 道具/检查点/终点门压在玩家之下 | 阶段:M3 | 引入 `y_sort_enabled` 或换渲染方案时淘汰 |
| 本台账 §3.6 修复纪律 + §9 寿命表 | 护栏 / 压缩 | 防「改 A 忘同步 B」与台账膨胀 | 永久 | 纪律条目超 10 条时合并同类 |
| `docs/history/handoff_retired_2026-11-16.md` + 交接稿退役策略 | 压缩（本批） | 把「交付即过期」的开工交接稿移出活文档面（12 篇 / 2209 行），只留批次 / 行数 / 去向；原文用 `git show <退役前提交>:<原路径>` 取回 | 永久 | 新交接稿交付后同批登记并退役；索引只写去向，不复制会过期的数字口径 |
| `docs/derived_bugs.md` | 压缩（本批） | 修复期派生 / 暴露 / 误判 BUG 总账：阶段 + 事实 + 根因 + 预防 + 密度 | 永久（只追加） | 新批次按 §0 一览加一行；历史阶段小节不改；台账 §2.1 仍是状态权威 |
| `docs/fix_plan_b_group.md` / `docs/fix_plan_all_bugs.md` | 计划（本批） | 逐组施工计划 + 对话切分（字段映射表、验收口径、红线引用） | `临时:各组落地后转存档` | B 组已落地 → 已标「方案存档」；其余组落地后同批标注，全部完成后移入 `docs/history/` |
| 编号复用约定（§2.3 一句 + 派生总账 §5.1 对照表） | 压缩（本批） | 防「087/089/090..094」在回档前后含义混淆；引用旧编号必须带阶段 | 永久 | 台账最高号变成 095 起后可删对照表，只留「不得复活已丢弃编号」一句 |
| 已修小节的「正向 / 反向 / 引用」三行断言（`docs/history/bugs-archive-*.md` + `docs/bugs.md` §3.4b） | B 组补证 B-2c | 每个已修批次在档案小节里贴一条可复跑的正向、一条必红的反向、一条引用落点，复跑时逐条对照 | 永久 | 新增已修批次必须三行齐全；缺行视为回填未完成（`fix_strategy` H1）；「引用」行只写落点、**禁写死行号与命中数**（它们随每次编辑漂移，复核一律跑 `git grep`） |
