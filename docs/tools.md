# 工具与自检（RK-023 入库检查）

本文件固定「用哪个 Python」和「跑哪些检查」，新克隆照此执行即可复现。
规则来源：`docs/style-bible.md` §7.3（命名）、附录 A（单张图 12 问）、
`assets/README.md` §4（导入口径）、`docs/backlog.md` RK-023。

## 1. 解释器（必须固定）

系统 `python`（3.15）**没有 numpy**，直接跑 `check_palette.py` 会
`ModuleNotFoundError`。下面两个解释器实测可用，二选一：

| 解释器 | 路径 | 实测版本 |
|---|---|---|
| Python 3.12（推荐） | `py -3.12` | numpy 2.1.2 / Pillow 11.0.0 |
| DSH 自带 Python | `C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe` | numpy 2.3.5 / Pillow 12.3.0 |

装依赖（3.12）：

```bash
py -3.12 -m pip install -r tools/requirements.txt
```

`check_palette.py` 在缺 numpy 时会打印可照做的提示并返回 2，不再抛裸异常。
以下命令示例统一写 `py -3.12`；用 DSH 自带 Python 时把 `py -3.12` 换成该 exe 的完整路径。

## 2. 脚本清单

共 **44** 个脚本（`tools/**/*.py|*.gd`，不含 `.uid` 与 `__pycache__`；另有 1 个 bash 脚本 `tools/collect_ci_logs.sh` 只跑 CI，不计入该口径），分三类：**门禁与护栏 18**（§2.1：其中 **9 个由 `run_checks.py` 自动跑且必须全绿**，`run_checks.py` 本身是入口，另 4 个是护栏——`check_doc_refs.py` 在 CI「文档引用自检」步、`compare_golden.py` 需先按 §2.4 采集日志再比对、`check_ci_baseline.py` 在 CI「golden 快照校验」步校验 ci 基线 ⊆ 本地基线、`scan_scene_logs.py` 在同一步的 `compare_golden` 之后扫已落盘日志，四者的 `--self-test` 都在 CI「门禁脚本自检」步；批 2 起另 4 个流程门禁——`check_open_items.py`、`batch_exit_check.py`、`check_gate_coverage.py`、`m3_entry_check.py` 按批出口/M3 准入手跑）、**工作流 10**（§2.2，按需手跑）、**美术生成器 16**（§2.3，历史脚本，直接写 `assets/`）。`run_checks.py` 另有 `runtime_probes` 一步（无 Godot 时 SKIP）。新克隆只需 `py -3.12 tools/run_checks.py`（内含 §2.1 的 9 个自动检查）。

**登记规矩（由 `check_doc_refs.py` 强制）**：`tools/` 下每个脚本都必须在本文件登记；门禁类脚本（`check_*.py` / `run_checks.py` / `compare_golden.py`）还必须在 `docs/bugs.md` §9 写明**用在哪一批、寿命多久**（`永久` / `阶段:<组>` / `临时:<删除条件>`）。到期不复查或寿命已尽仍跑，按新 BUG 登记。

### 2.1 门禁与护栏（18 个：run_checks 自动 9 + 入口 1 + 护栏 4 + 流程 4）

| 脚本 | 检查什么 | 失败退出码 | 对应规则 |
|---|---|---|---|
| `tools/check_constitution.py` | §1 宪法存在与结构、§6 禁用写法、§5 类型标注、§4 命名/目录（`autoload/` 的 `.gd` 同受 §5/§6 扫描；`autoload/*.gd` 必须注册进 `project.godot`）、§5 日志 `[模块] key=value`、§3 320×180、§8 忽略 `.godot/`——共 **9 项** | 1 | 项目宪法 |
| `tools/check_data_contract.py` | **数据契约**：判据 A —— `scripts/resources/*.gd` 的 `@export` 默认值必须为空（枚举哨兵逐条登记在 `tools/data_contract_allow.txt`，未命中即 FAIL）；判据 B —— 标了 `## @required` 的字段必须真的写进 `.tres` 块（写 0 算填），悬空 `script=ExtResource(...)` 必 FAIL。扫 `data/**/*.tres` 与 `scripts/resources/*.gd`，空集返回 2（`--root` 可换根、`--json` 出机器可读）；`--self-test` 用 `tempfile` fixture 复验判据**会红也会绿**（S0 合法仓必须 exit 0，S1 非空默认值 / S2 缺必填 / S3 悬空 / S5 白名单烂 exit 1，S4 空目录 exit 2；S6 注释句里的 `@required` 不算标记） | 1（2=环境/空集） | 宪法 §5 / 本文件 §2 |
| `tools/check_asset_names.py` | assets/ 全部 PNG：snake_case、禁用词、`_w x h` 尺寸后缀、条带帧宽、目录前缀 | 1 | style-bible §7.3 / 附录 A 第 11 问 |
| `tools/check_imports.py` | assets/ 下 `.import` 与 PNG **双向**配对：ctex 哈希、source_file、uid 唯一、每个 `.import` 有同名 PNG、每个 PNG 有同名 `.import`（漏配即 FAIL）、Lossless/无 mipmap | 1 | assets/README.md §4 |
| `tools/check_palette.py` | Endesga 32 色板、alpha 只有 0/255、1 px `#181425` 外轮廓 | 1 | style-bible §2.1 §2.2 §4.1 |
| `tools/check_art_source.py` | art_source 原图命名、prompts 记录字段、开工六问、报废小节 | 1 | style-bible §10.1 / AGENTS.md |
| `tools/check_appendix_a.py` | 附录 A 十二问：Q1 尺寸 / Q2 色板 / Q3 alpha / Q4 外轮廓 / Q7 脚底 / Q8 条带等宽 / Q11 命名 / Q12 来源 机器判定；Q5 Q6 Q9 Q10 人工项按 `tools/human_signoff.txt` 的数量对账，Q7 的 na 名单读 `tools/appendix_a_na.txt`；扫描集为空时返回 2（`--md` 出逐图表，`--silhouette` 出 Q9 盲测图） | 1（2=环境/空集） | style-bible 附录 A |
| `tools/check_art_metrics.py` | 附录 B 十二项：M1/M4–M9 自动量测；M2 主调石族 / M3 E 读入册截图 `docs/evidence/rk023_l1_art_320x180.png`（**缺图或尺寸≠320×180 直接 FAIL**）；M10 苔鸦首帧多停 = 数据 + 运行时校验，运行时未接线时记 **BLOCKED**；M11 检查点亮起读 `data/props/checkpoint_pillar.tres` 与 `graybox_level.gd` 判 PASS；M12 读 `tools/human_signoff.txt` | 1（2=环境/空集） | style-bible 附录 B |
| `tools/check_coverage.py` | 场景覆盖完整性（V-07/V-12）：**目录枚举** `scenes/**/*.tscn`（不是 git ls-files，未 tracked 的新场景同样受检）；每个场景 ∈ golden 基线 ∪ `run_checks.py` 运行时清单 ∪ 白名单（仅 `gut_runner.tscn`）；每个 `*_probe.tscn` 必须接进 `RUNTIME_PROBE_SCENES`；缺口逐条 `[FAIL]` | 1（2=场景空集/golden 不可读） | 本文件 §2.4 |
| `tools/run_checks.py` | 统一入口，按顺序跑上面全部并汇总，末尾再跑 `runtime_probes`（12 个探针 + 5 个回归场景，需 Godot；找不到时 SKIP 并计入「未验证」；探针判定 = exit 0 + `[probe] summary fails=0` + 违规标记扫描（`state event=illegal_transition` / `SCRIPT ERROR`），c2b 与 data_contract_runtime 的故意 `ERROR:` 不误判）；子检查 exit 2 记 **ENV（无法判定）** 而不是 FAIL，汇总首行强制打印「未验证 N 条」；`--require-godot` 在缺引擎时把 `runtime_probes` 判 FAIL、`--skip-runtime` 显式跳过（CI 用），两开关互斥；`--require-verified` 强制每条「未验证」行命中 `docs/bugs.md` 的登记清单（未登记 exit 1，V-11）；`user://` 不可写记 `BLOCKED reason=user_write_denied`（BUG-102 / 108） | 1=FAIL / 2=ENV | 本文件 |
| `tools/check_doc_refs.py` | **文档引用自检**：docs/ 里出现的 `tools/*.py` 必须存在；同一命令片段里的 `--flag` 必须是该脚本真实认得的参数（argparse 与 `"in sys.argv"` 两种写法都认）；反引号里的仓库路径必须存在；表格列数与表头一致、单元格内反引号成对（裸竖线会被当列分隔符）；`tools/` 脚本反向登记齐全；门禁脚本必须在 `docs/bugs.md` §9 登记寿命；**正文草稿标记**（判据 8，2026-11-28 增）——`docs/*.md` 正文出现 `-del-` / `-tmp-` / `-wip-` / `BUG-0N…` / `TODO` / `FIXME` / `TBD` / `XXX` 即 FAIL，fenced 块与反引号 span 内不计；**豁免反向判据**（BUG-095）——每条 `doc_refs_allow.txt` 豁免当轮必须命中，否则指名红（`allow` 有、`used_allow` 无 → exit 1）；`--self-test` 5 例（正文命中必红 / 反引号引述不算 / fenced 不算 / 过期豁免必红 / 真实仓零红）。豁免逐行登记在 `tools/doc_refs_allow.txt`（历史稿按裁定不改，但必须留痕） | 1（2=空集） | 本文件 §2 / §2.4 |
| `tools/compare_golden.py` | **golden 数值回归**：解析 `out/logs/` 里的场景日志，与 `tests/golden/scene_metrics.json` 逐项比对（当前 19 个场景 / 559 个指标；2026-11-29 修复轮重采 529→539，`f77d662`，采集 HEAD `a07ad9b`；M3 入口前重采 539→559，基线 `captured_commit`=`11efe18`）。基线自带 `captured_commit` / `captured_dirty` / `captured_at`，**受监视路径**（会改变日志的来源：`scripts/` `scenes/` `data/` `tests/` `autoload/` `assets/`、`project.godot`、`tools/**/*.gd`；`docs/`、`tests/golden/`、`tests/gut/`、`tools/**/*.py`、Godot 不加载的扩展名（`.md` `.txt` `.py` `.gitkeep`）不算；`.uid` 反而算（`tests/gut/` 下的 `.uid` 随目录豁免）——`scenes/` 与 `data/` 里有 `uid://` 引用，改旁文件会改解析）、**当前工作树**（BUG-114）有受监视未提交改动即打 `[stale]` exit 2（fail-closed，`--allow-stale` 只供排查，输出首行带 `UNRELIABLE_RESULT`）；基线 `captured_commit` 须为 HEAD 祖先，`captured_commit..HEAD` 的受监视改动打印 `[change-scope] N files` 后**照常比对**（33 §7.5 ②）；新增指标 / 新场景**默认判红**：不注成因逐条 `[FAIL]` exit 1，`--allow-new <scene>\|<metric>=<cause>` 与 `--allow-new-scene <scene>=<cause>` 逐条成因才放行（未命中 / 多给 / 未列全 exit 2）；`--write` 重建基线（受监视路径脏时拒写；消失的稳定指标必须 `--accept-disappeared <key>=<cause>`、值变更 `--accept-changed <scene>\|<metric>=<cause>`、新增 `--accept-new <scene>\|<metric>=<cause>` 给出成因，否则 exit 2；同名指标跨场景时用 `<scene>\|<key>=<cause>` 场景限定键，旧写法仅在单场景可用，BUG-110）；无字符串判别键的合法指标由 `ALLOWED_UNTAGGED` 登记；`--write` 的 `captured_dirty` 不计基线自身（BUG-111）；`--self-test` 26 例（含 `captured_commit` 非祖先 / 缺字段 / `.uid` / 撞车 / 消失成因 / 场景限定 / 旧写法单场景 / 二次 write / 脏工作树 / 只脏 docs 不算 / change-scope 进比对 / 新增默认红 / 值变更成因）；默认比对；噪声行（`[perf] t=` 逐秒采样、`[debug] fps=`）与多次取值不同的指标自动排除；日志 manifest 须为 v2 盖章格式（`tools/stamp_logs.py`） | 1（2=缺日志/缺基线/基线过期/provenance 不符） | 本文件 §2.4 |
| `tools/check_ci_baseline.py` | CI golden 快照基线与本地基线的子集一致性（33 §7.9 ①）：ci 键 ⊆ local、同名键值逐键相等、local − ci 恰等于 art_full 场景键集合；违规逐条 `[FAIL]` exit 1（2=基线不可读/空集）；`--local` / `--ci` 可换基线路径、`--self-test` 5 例故障注入（绿 / ci 多键 / ci 少键 / 值不等 / 非 art_full 场景缺失） | 1（2=环境） | 本文件 §2.4 |
| `tools/scan_scene_logs.py` | **场景日志内容门禁**（H-03）：扫 `out/logs/*.log`（含 `### stdout` / `### stderr` 段），命中 `SCRIPT ERROR`、`state event=illegal_transition`、`Function blocked during in/out signal`、`ERROR:` 即 exit 1；`--allow-file` 逐行登记已确认无害的噪声（默认 `tools/log_scan_allow.txt`），`--logs-dir` 可换目录；`--self-test` 用 tempfile fixture 验证干净=0、注入=2、白名单降为 1；目录缺失或为空 exit 2。指标没变但日志有错时，这是 golden 比对之后的第二道判据 | 1（2=环境） | 33 §7.9 ① / 宪法 §7.8 |
| `tools/check_open_items.py` | 未处置项台账 fail-closed 判据 J1–J9（状态枚举/双向引用/risk 非空/待分诊≤10/归档证据可核）＋ U 项超期判据（closed 行不计；deadline 不可解析而 audit_link 含「裁定」时以裁定行为期限，其余按 opened_at+7 天兜底；超期标红上报不自动降级）＋ CAND 对账（基准=tracked 台账附件，不依赖 out/）＋ gate_trust 证伪日期 >30 天 [stale-trust] ＋ excused 段上限 5 条且批准人 Captain | 1（2=结构错误） | 33 §7.4 / 21 S-02 |
| `tools/batch_exit_check.py` | 批出口 S-03 六判据（体积 / bugs.md hunk 区间 / 旧串闭包派生核对 / golden / 报告 token / 路径范围）＋ ②③ 误报率标定（>10% 或例外>3 停批）＋ `--exit` M3-F 三绿**含①体积**（默认 `HEAD~1..HEAD`，`--base` 可改查批基..HEAD；400–600 需显式 `--manifest` 的 overage 报备，>600 HALTED，git 失败 fail-closed）；`--self-test` 19 例（含 `--exit` 体积三例） | 1（2=参数） | 33 §7.4 / 21 S-03 |
| `tools/check_gate_coverage.py` | 覆盖矩阵每格非空、判据 id 必须真实存在、M3 行 NOT-COVERED 必须有已裁定阶段 | 1（2=结构错误） | 21 S-04 |
| `tools/m3_entry_check.py` | M3 准入八判据聚合器（子脚本 exit code 即裁定，自身不二次判定；当前 HEAD 诚实红不得虚绿） | 1（2=环境） | 33 §3.8 |

**没有 `--fast`**（2026-11-15 删除）：它跳过 `check_art_metrics.py`，导致 CI 里附录 B 阈值从未被执行。现在 CI 与本地同一口径，全量跑。为兼容历史文档里的旧命令，参数仍被识别，但只打印「已删除，请全量运行」并以 `2` 退出（`EXIT_ARGS`），不会静默跳过任何检查。

配套的两个数据文件：`tools/human_signoff.txt`（附录 A 人工项签核，行格式 `键 | 日期 | 数量 | 说明`，M12 与 Q5/Q6/Q9/Q10 共用）与 `tools/appendix_a_na.txt`（Q7 免判的图，一行一个 glob）。

### 2.2 工作流脚本（10 个按需手动跑 + 1 个 bash 脚本只在 CI 跑）

| 脚本 | 干什么 | 是否写盘 | 备注 |
|---|---|---|---|
| `tools/mkimport.py` | 给缺 `.import` 的 PNG 按 md5/uid 规则补一份（参数块抄现有模板）；`--check` 只校验 | 写 `assets/**/*.import` | RK-059；口径与 `check_imports.py` 完全一致 |
| `tools/pixelize.py` | 把「伪像素」图批量转成真像素精灵（最近邻缩放 + 调色板量化 + 描边流程）；`check_appendix_a.py` / `check_art_metrics.py` 的读图也走它 | 写 PNG | 45 KB，RK-013/RK-016 起的后处理主力 |
| `tools/recolor_tiles.py` | 从暖色原件派生冷色 temple 图集（2 张）与 `temple_cold_tileset.tres`；L1 的表层/填充也从这两张图集取格（与 L2 同源像素）；`--check` 比对磁盘漂移，`--tileset` 同时派生 TileSet | 1 | RK-023 配色（`art_source/prompts/temple_tiles_cold_palette.md`） |
| `tools/sprite_frames_builder.gd` | `data/anim_table.tres` → `data/sprite_frames/*.tres`；`build(..., write=false)` **默认 dry-run**，`_save_keep_uid()` 保留 gd_resource 头与每条 ext_resource 的 uid；`validate_table()` 是帧数/fps/loop 与**帧宽整除**的唯一判据（`strip_w % frame_w != 0` → `width_not_divisible`，fail-closed）；`FPS_ALLOWED` 是本 const 的唯一来源，`check_art_metrics.py` 的 M10 解析它 | `write=true` 才写 | RK-022；帧数/fps/loop 的单一来源是 anim_table |
| `tools/build_sprite_frames.gd` | SceneTree 入口（`--script` 方式，直接 `write=true`） | 写 | 2026-11-28 实测 4.7 下 `--script` 不再卡（3/3 exit 0），但会**真写** `data/sprite_frames/*.tres`；仍推荐下面的场景入口（默认 dry-run） |
| `tools/build_sprite_frames_runner.gd` | `scenes/tests/sprite_frames_build.tscn` 的驱动；`RK_BUILD_WRITE=1` 才写盘，否则只校验；与 `--script` 入口同调 `build()` → `validate_table()` | 条件写 | 推荐入口，见 `docs/backlog.md` 复跑块 |
| `tools/graybox_dump.gd` | 灰盒结构快照：实例化关卡，把运行时建出的节点整表落盘 | 默认 dry-run（`out=- ok=true mode=dry_run`） | 默认不写盘；显式 `write=true` 才落 `out/graybox_tres/dump.txt`，迁移前后逐字节对拍 |
| `tools/level_data_check.gd` | 加载 layout / 道具 `.tres`，逐条打印成表并做类型检查 + **几何语义校验**（出生点/检查点重生点可站立、`fall_limit` 在房间下方、段与触发盒在房间内、终点落点可站立；判据来自 `scripts/shared/level_geometry.gd`，与运行时同一份）；默认自动扫描 `res://data/levels/` 下全部布局（`scan_layouts`，覆盖判据：新关卡自动受检，不依赖 `paths` 枚举）；目录内出现不可加载或非 `LevelLayoutRes` 的 `.tres` 一律判红（fail-closed） | 只读 | 2026-11-29 起不再只做类型检查；`graybox_dump` 对拍 + `l1_traversal` 实机仍是另一层 |
| `tools/stamp_logs.py` | 给 `out/logs` 全量补 stamp 清单：`_manifest.json` 升级/重盖为 v2（`collected_commit` / `collected_at` / `sha256` / `scenes`），盖前硬校验清单与 `.log` 双向覆盖、每条含 `### stdout` / `### stderr`；工作树有未提交的 tracked 改动一律拒盖（`--logs <dir>` 可指定目录） | 写 `out/logs/_manifest.json` | 采集五步的第 4 步；旧无 stamp 日志可被识别并被 `compare_golden.py` 拒收 |
| `tools/apply_plugin_autoload_patch.py` | 给**本机** DSH godot 插件打/撤 marker 补丁，让 `godot_run_project` 保留仓库自己的 `autoload/mcp_interaction_server.gd` | 改仓库外的插件文件（先备份 `.ruinknight.bak`）；仓库文件不动 | 默认 `--check` 只读；`--apply` / `--revert` / `--emit-patch`；本机缓解、可见命令与失效语义见 §2.5 |
| `tools/collect_ci_logs.sh` | CI「golden 快照校验」步的场景日志采集（Linux/bash）：按本地基线场景集（排除 `art_full_test`，headless 无 GPU）逐场景 headless 重采，写 `out/logs/*.log`（`### stdout` / `### stderr` 两段）与 v1 `_manifest.json`；任一场景退出码非 0 立即 exit 1；`GODOT_CMD` 环境变量可换引擎命令（桩验证用） | 写 `out/logs/` | 只在 CI 跑（本机采集走 godot_* 工具）；后接 stamp_logs → compare_golden |

**注意**：§2.2 里有 3 个脚本会写 `assets/` 或 `data/`（mkimport / recolor_tiles / sprite_frames_builder 的写盘模式）。跑完必须 `git status` 确认改动符合预期，再跑 `py -3.12 tools/run_checks.py`。

### 2.3 美术生成器（16 个，历史脚本）

> 这些脚本**直接写 `assets/`**，只在本机能跑通（部分依赖 `out/` 里的中间件）。重跑会覆盖入库成品，**除非要重做美术，否则不要执行**。生成器与产物的对应关系、参数与 md5 记录在 `art_source/prompts/`。

| 脚本 | 产出 | 备注 |
|---|---|---|
| `tools/bg_gen/bg_l1.py` | `assets/backgrounds/l1_temple/bg_l1_{far,mid,near}_320x180.png` | RK-020 L1 苔痕前庭，三层视差 0.2/0.5/0.8 |
| `tools/bg_gen/bg_l2.py` | `assets/backgrounds/l2_ruin/bg_l2_{far,mid,near}_320x180.png` | RK-020 L2 断旗回廊（2026-11-14 改版：拆掉中层亮雾带） |
| `tools/bg_gen/bg_boss.py` | `assets/backgrounds/boss/bg_boss_{far,mid,near}_320x180.png` | RK-020 Boss 锈王座厅，独立场景语言（锈橙 #d77643） |
| `tools/bg_gen/build_bg_far.py` | 远层 320×180（parallax 0.2） | 默认写到 `assets/backgrounds/l1_temple/` |
| `tools/bg_gen/build_bg_mid.py` | 中层底板（parallax 0.5） | 只留地面雾光带 + 断柱/断旗/雕像位置 |
| `tools/bg_gen/compose_bg_mid.py` | 中层合成件（程序化底板 + AI 断柱/断旗/雕像） | 底板由 `build_bg_mid.build()` 现算再叠（幂等）；`--check` 与 `--reference` 比对入库参照 |
| `tools/bg_gen/finalize_l1.py` | L1 定稿件（near 裁底 1 行、中层补旗杆） | 读 `out/rk020/old_style/*.png`，本地无该目录不可跑 |
| `tools/bg_gen/bg_kit.py` | 背景工具库（整数哈希/块抖动/环回绘制/最近色量化） | 已被 `bg_*` 引用，不直接产出 |
| `tools/bg_gen/bg_tools.py` | 附加工具（块状噪声/椭圆石原语/验收指标） | 同上 |
| `tools/bg_gen/wall_tiles.py` | 城墙瓦片模块（16×16 单元） | L1/L2/Boss 复用 |
| `tools/bg_gen/boss_walls.py` | Boss 专属砖石瓦片模块 | 破碎王座 + 残檐断壁 |
| `tools/bg_gen/band_fit.py` | 合成带 y116..148 明度拟合（style-bible §5.2 判据） | 角色 L=0.2645 → 带内需 ≥0.4645 |
| `tools/bg_gen/hand_edits.py` | 用户手改像素登记表 | 生成器重跑前套用，保证「重跑 == 入库 PNG」 |
| `tools/bg_gen/recover_ctex.py` | 从 `.godot/imported/*.ctex` 取回上一轮 AI 源图 | 默认前缀 `20261114`（保持旧行为）；`--godot-dir` / `--out` / `--prefix` 可换机，`--self-test` 自检 |
| `tools/prop_gen/build_props.py` | RK-059 场景道具 / FX / 瓦片（985 行） | 有 `--check` 与 dry-run 开关 |
| `tools/ui_gen/build_ui.py` | RK-021 血条 5 张 + 8×8 字体图集 | 有 `--check` |

**改完美术的最小自检**：`py -3.12 tools/run_checks.py`（命名/导入/色板/附录 A 全跑）+ `py -3.12 tools/compare_golden.py`。

### 2.4 护栏用法：改代码前先钉基准，改完自证没改坏

修 BUG 的风险不是「改错一行」，而是「改了一处、忘了别处」。两道护栏：

**① 数值回归（golden）** —— 基线 `tests/golden/scene_metrics.json`，采集流程：

```
1. 用 godot_run_headless 跑场景（project_path 必须绝对路径），把 stdout/stderr 落盘到
   out/logs/<scene>.log，格式：### stdout … ### stderr …（**文件名 = 场景路径去掉 `scenes/`
   前缀、`/` 换成 `__`**，如 `scenes/tests/movement_test.tscn` → `tests__movement_test.log`；
   `compare_golden.scene_from_log()` 按此反推，名字不符会报「manifest 登记但缺日志」）；
   同时应写 out/logs/_manifest.json
   记录每个场景的 scene / exit_code（脚本不启动 Godot，因为 shell 启 Godot 会被沙箱拦
   user:// 写入，见 docs/bugs.md §0）。**`art_full_test` 必须用 godot_run_project 窗口跑**
   （headless 无 GPU，帧率无意义），其余场景 headless；窗口跑完把 stderr 空行也按同样分隔符落盘。
2. 初次或用新的全绿状态重建基线：py -3.12 tools/compare_golden.py --write
   （`--write` 在基线顶层写 `captured_commit` / `captured_dirty` / `captured_at`；受监视路径
   有未提交改动会拒写 exit 2；稳定指标消失必须逐条 `--accept-disappeared <key>=<cause>`、
   值变更 `--accept-changed <scene>|<metric>=<cause>`、新增指标/新场景
   `--accept-new <scene>|<metric>=<cause>`（新场景 `<scene>=<cause>`），未列全 exit 2；
   同名指标跨场景用 `<scene>|<key>=<cause>`，旧写法仅单场景可用（BUG-110）；`captured_dirty`
   不计基线自身（BUG-111）。此时日志还是 v1 清单——`--write` 允许，stamp 是五步的第 4 步。）
3. 基线单独提交（干净树），采集 HEAD 与 `captured_commit` 必须一致。
4. 干净树上盖章：py -3.12 tools/stamp_logs.py
   （把 `_manifest.json` 升级/重盖为 v2：`collected_commit` / `collected_at` / `sha256` /
   `scenes`；盖前硬校验清单与 `.log` 双向覆盖、每条含 `### stdout` / `### stderr`；
   工作树有未提交的 tracked 改动一律拒盖 exit 2。）
5. 每次改完再采集一次到新目录：py -3.12 tools/compare_golden.py --logs out/logs2
   （manifest v2 的 `collected_commit` 必须等于 HEAD、`sha256` 与 `.log` 内容一致，否则
   `[stale]` exit 2；新增指标/新场景默认逐条 `[FAIL]` exit 1，逐条
   `--allow-new <scene>|<metric>=<cause>` / `--allow-new-scene <scene>=<cause>` 注明成因才
   放行，未命中/多给/未列全 exit 2；`captured_commit..HEAD` 的受监视改动只打印
   `[change-scope] N files` 并照常比对（值差异照常报出）；`--allow-stale` 只用于排查，
   输出首行带 `UNRELIABLE_RESULT`，不进验收。）
```

CI 侧同步比对（33 §7.9 ①）：workflow 新增「golden 快照校验」步——`tools/collect_ci_logs.sh` 在 headless 环境重采 18 个场景（**排除 `art_full_test`**：headless 无 GPU、帧率无意义），stamp 后与 CI 快照基线 `tests/golden/ci_scene_metrics.json` 逐键比对，比对通过后由 `tools/scan_scene_logs.py` 扫描 `out/logs/*.log`（SCRIPT ERROR / illegal_transition / 信号内改状态 / ERROR:），命中即红；该基线是本地基线的确定性子集（500 键 = 559 − 59，由本地基线确定性导出，生成命令记在它的 `note` 字段；2026-12-04 实测 `py -3.12 tools/check_ci_baseline.py` 输出「本地 559 键 / ci 500 键 / art_full 排除 59 键」），`tools/check_ci_baseline.py` 在 CI 该步首跑断言「ci 键 ⊆ 本地键、同名键值逐键相等、local − ci 恰等于 art_full 键集合」；改本地基线后必须按同口径重新导出 ci 基线，漏同步即 CI 红。

场景清单 19 个：11 个旧回归场景（从 `scenes/tests/` 取；`feel_test` 需 `--quit-after`；C 批 4 个探针、`respawn_fallback_test`、`data_contract_runtime_test` 与 `combat_probe`、`m3_probe` 不采集）+ `l1_graybox` / `test_room` / `l2_temple` / `player` / `parallax_bg` / `mossguard` / `boss` / `hello`。
指标涵盖跳跃（`v0=320.0`、`apex frames=21 height=56.1`、`land vy=402.3`）、三段攻击（`damage=8/9/18`、`combo_window=0.20`）、L1 通关（`frames=2108 x=3132.9 goal=true respawns=0`）、道具与检查点、动画表（各层动画数）、生成器 dry-run 结果等。

**② 文档引用回归** —— `tools/check_doc_refs.py`，CI「文档引用自检」步（它不计入 `run_checks` 的输出行，历史记录不回改）。它拦的正是 A 组出现过的尾巴：`--fast` 删了文档还写、证据图目录改名后引用没跟、生成器改成 dry-run 后文档仍教人直接写盘。

**③ 场景覆盖完整性** —— `tools/check_coverage.py`（`run_checks.py` 自动跑的第 9 项）：目录枚举 `scenes/**/*.tscn`（**不是** git ls-files，未 tracked 的新场景同样受检），每个场景必须 ∈ golden 基线 ∪ `run_checks.py` 的运行时清单 ∪ 白名单（仅 `gut_runner.tscn`）；每个 `*_probe.tscn` 必须接进 `RUNTIME_PROBE_SCENES`。新增场景忘了接 golden / 探针 / 回归清单，这里立刻红。

**④ addons/ 豁免（V-09，不做·登记）**：`compare_golden.py` 受监视前缀不含 `addons/`（vendored GUT 在 `addons/gut`），`check_coverage.py` 只扫 `scenes/**/*.tscn`——改 addons 不触发 golden `[stale]` 也不进覆盖扫描，豁免过宽；第三方 vendored 代码改动走审计不走 golden，**保持并登记，不做改判**（出处 33 §6.5 V-09 行；台账 `docs/open_items.md` V-09 行，wontfix）。

### 2.5 DSH 插件 autoload 补丁（本机缓解，仓库不自动生效）

**症状**：`godot_run_project`（含 `godot_command` 触发自启动的那条路径）会调插件 `ensureInteractionAutoload()`，把 tracked 的 `autoload/mcp_interaction_server.gd` **无条件**覆盖成插件自带的 vendored 版（27 行差异：`print_debug`→`print`、类型标注、`Parallax2D`），于是窗口采集一跑，工作树就混进无关改动、`check_constitution` 必红。仓库侧**不提交 vendored 版、不改门禁**（见 `docs/backlog.md:101` S0），只做两层：① 门禁兜底（`tools/run_checks.py` preflight、`tools/batch_exit_check.py` ⓪ 判据）；② 本机给插件打 marker 补丁，让它认仓库的 fork。

**机制**：仓库 autoload 文件头有 marker `# project-fork: ruin-knight vendored-sha=<sha8>`（sha8 = 插件 vendored `plugin/mcp_interaction_server.gd` 的 sha256 前 8 位）。补丁改插件 `plugin/godot-bridge.mjs` 的 `ensureInteractionAutoload()`：marker 存在且 sha8 与 vendored 文件现状一致 → `status=project-fork`、**不写盘**；sha 不符（插件升级、vendored 文件变了）或文件没有 marker → 走原逻辑覆盖（`upgraded` / `fixed`）。绑 sha 而不绑版本号，是因为 profile 的 `package.json` 用 git commit pin，版本号可能不变而文件已变。

**命令**（默认动作是 `--check`，只读）：

```bash
py -3.12 tools/apply_plugin_autoload_patch.py --check       # 验 marker 与 vendored sha、三处锚点齐全
py -3.12 tools/apply_plugin_autoload_patch.py --apply       # 打补丁；写前备份 .ruinknight.bak，写后自检失败自动回滚
py -3.12 tools/apply_plugin_autoload_patch.py --revert      # 按块反替换撤销（不依赖备份，pnpm 重装后也能撤）
py -3.12 tools/apply_plugin_autoload_patch.py --emit-patch  # 重新生成 tools/patches/godot-bridge-0.2.1-keep-project-autoload.patch
```

入库的 patch 是 **LF 归一化的审计快照**（仓库 `.gitattributes` 为 `* text=auto eol=lf`，保留 CRLF 会让「入库文件」与 `--emit-patch` 现场输出对不上、重跑显脏）：打补丁以 `--apply` 为准（与插件现状逐字节等价）；手工 `git apply --ignore-whitespace` 也能通过并生效，但新增行会落成 LF（插件本身是 CRLF，JS 仍可跑，`node --check` 已验）。

退出码：0 = 可打/已打/已撤，1 = 校验失败（锚点缺失、marker 与 vendored sha 不符），2 = 环境（插件目录不存在）。插件目录默认 `%USERPROFILE%\.dsh\profiles\desktop\node_modules\godot-bridge`，可用 `--plugin-dir` 或环境变量 `GODOT_BRIDGE_PLUGIN_DIR` 指别处。

**触发时机**：
- 平时窗口跑不用管；**DSH 升级或插件重装（pnpm install / 重装 profile）后先 `--check`**：插件换版本 → 锚点缺失（补丁被覆盖），vendored 文件变了 → marker sha 不符；两种都说明补丁失效，重跑 `--apply`，或回到 S0 的「窗口跑后 `git restore`」。
- 补丁改的是磁盘上的 `godot-bridge.mjs`，**运行中的 DSH 已加载旧代码**，打完要重启 DSH（或重载插件）才生效；因此「打完补丁当场窗口跑还是 `status=upgraded`」不算失败。

**失效语义（fail-closed）**：没有补丁的机器（CI、他人环境、新克隆）窗口采集仍会被覆盖 → 工作树出现 autoload 改动 → `run_checks.py` preflight 与 `batch_exit_check.py` ⓪ 判红、`check_constitution` 三项 FAIL。这是刻意的：宁可停下来复原，也不让 vendored 版当 fork 提交，更不为它改门禁。

**验收信号**：`godot_run_project` 返回的 `autoload.status` —— `project-fork` = 补丁生效且保留 fork；`ok` = 文件本来就与 vendored 相同；`upgraded` / `fixed` = 覆盖发生了（补丁未生效或 sha 不符）。判定补丁逻辑本身的 4 例 harness（marker 命中不写 / sha 过期覆盖 / 无 marker 覆盖 / 文件缺失写入）在 `out/scratch/patchtest/`（gitignored，属一次性取证，不是门禁）。

## 3. 常用命令

```bash
# 提交前：全量（含附录 A 与初值度量）
py -3.12 tools/run_checks.py
py -3.12 tools/run_checks.py --skip-runtime --require-verified   # V-11：未验证行必须全部已登记

# 单独跑
py -3.12 tools/check_constitution.py
py -3.12 tools/check_data_contract.py
py -3.12 tools/check_data_contract.py --self-test   # 判据自检（7 例 fixture，不扫真仓）
py -3.12 tools/check_asset_names.py
py -3.12 tools/check_imports.py
py -3.12 tools/check_palette.py --strict --quiet
py -3.12 tools/check_art_source.py --strict --quiet
py -3.12 tools/check_appendix_a.py --md out/appendix_a_table.md
py -3.12 tools/check_appendix_a.py --silhouette docs/evidence/appendix_a_silhouettes.png
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png
py -3.12 tools/check_art_metrics.py --self-test          # 判据自检（7 例 fixture）
py -3.12 tools/check_coverage.py                         # 场景覆盖完整性（run_checks 自动跑）
py -3.12 tools/check_ci_baseline.py                      # ci 基线 ⊆ 本地基线一致性（CI「golden 快照校验」步首跑）
py -3.12 tools/check_ci_baseline.py --self-test          # 判据自检（5 例 fixture）

# 文档引用自检（CI「文档引用自检」步与本地同跑）
py -3.12 tools/check_doc_refs.py
py -3.12 tools/check_doc_refs.py --self-test             # 判据自检（5 例 fixture）

# golden 数值回归（§2.4 五步：采集 → --write → 基线单独提交 → stamp_logs → 比对）
py -3.12 tools/compare_golden.py
py -3.12 tools/compare_golden.py --self-test
py -3.12 tools/compare_golden.py --write
py -3.12 tools/compare_golden.py --write --accept-disappeared "<scene>|<metric>=<cause>"
py -3.12 tools/compare_golden.py --write --accept-changed "<scene>|<metric>=<cause>"
py -3.12 tools/stamp_logs.py

# CI golden 快照校验（Linux runner 专用；本机采集走 godot_* 工具，见 §2.4）
bash tools/collect_ci_logs.sh

# 冷色瓦片（RK-023 配色）：派生 / 补 .import / 漂移检查
py -3.12 tools/recolor_tiles.py --tileset
py -3.12 tools/mkimport.py
py -3.12 tools/recolor_tiles.py --tileset --check
```

附录 A 的人工项（Q5 高光方向 / Q6 无地面投影 / Q9 剪影 2 秒 / Q10 颜色语义）
不在脚本里判否，签核栏在 `docs/rk023_audit.md`（步骤 6 生成）；脚本按 `tools/human_signoff.txt`
记的数量与实扫张数对账，数量不符或文件名缺失即 FAIL。
附录 B 的 M2/M3（A+B ≥70%、E ≤5%）按截图口径，默认读入库件
`docs/evidence/rk023_l1_art_320x180.png`；**截图缺失或尺寸不是 320×180 直接 FAIL**
（旧行为是记 PENDING 仍打印 PASS，已于 2026-11-15 修掉）。
M10（苔鸦 telegraph 首帧多停）在运行时接线前记 **BLOCKED**：不影响退出码，但会在汇总首行
强制打印「未验证 N 条」并登记 `docs/bugs.md`，避免「绿但没验证」。

退出码约定：`0` 通过（含 BLOCKED 未验证项）、`1` 有不合规、`2` 参数或环境错误（缺依赖、找不到目录、扫描集为空）。
`run_checks.py` 把子检查的 `2` 汇总为 ENV，并以 `2` 退出；子检查缺脚本算 FAIL（`1`）。

### 3.1 M3 复跑命令（本地工作拷贝 / 交接）

M3 收口复核清单的 tracked 权威版（`out/exec-m1m2-fix/M3-work-log.md` §10 为同一口径的历史完整版；该文件在 gitignored 的 out/，新克隆以本节为准）。解释器必须 `py -3.12`（系统 `python` 3.15 无 numpy，见 §1 与 M3-39）。下列数量为 M3 收口时点值（2026-12-05），后续批次以实跑为准。**新克隆没有 `out/logs`，不能直接跑本节的 `compare_golden`**：先按 §2.4 用 `godot_*` 采集 19 场景并 stamp，或只按 §5「新克隆自证」跑 `run_checks`（不含 golden 比对）。

```bash
git rev-parse HEAD                        # 记录当前提交；stamp 的 collected_commit 必须与之一致
git status --porcelain                    # 必须为空，否则 stamp_logs / --write 会拒绝
py -3.12 tools/compare_golden.py --json   # checked=559、diffs=[]、stale=[]、exit 0
py -3.12 tools/batch_exit_check.py --json --exit   # ok=true、fails=[]
py -3.12 tools/run_checks.py --quiet      # 9 PASS + runtime_probes SKIP
py -3.12 tools/check_open_items.py        # J1–J9 PASS
py -3.12 tools/check_data_contract.py     # A 脚本 / B .tres 键全命中
py -3.12 tools/check_doc_refs.py          # 0 失效
py -3.12 tools/check_constitution.py      # PASS
py -3.12 tools/check_ci_baseline.py       # 559 / 500 / 59
```

探针与 GUT 走 `godot_*` 工具（不要用 pwsh 起 Godot）：`gut_runner.tscn`（`[gut] pass=… fail=0`）、`combat_probe.tscn`（18/18）、`m3_probe.tscn`（19 tag / 20 行 check）。若 `out/logs/_manifest.json` 的 `collected_commit` 与 HEAD 不一致，`compare_golden` 会以 `[stale]` exit 2——那是日志旧了，不是指标回归；重采后再 stamp。

## 4. CI

`.github/workflows/constitution.yml` 在 ubuntu + Python 3.12 上跑 11 个 step。Godot 的版本、下载 URL 与 sha256 全部写死在 workflow 顶部的 `env`（`GODOT_VERSION` / `GODOT_ZIP_URL` / `GODOT_ZIP_SHA256`），不使用 `latest`：

- checkout：`actions/checkout@v4`（`fetch-depth: "0"`：golden 快照校验与本地比对都要完整历史做 `captured_commit` 祖先断言，浅克隆会误判 `[stale]`）
- setup-python：`actions/setup-python@v5`（3.12）
- 安装检查依赖：`pip install -r tools/requirements.txt`
- 缓存 Godot 4.7.2：`actions/cache@v4`：缓存 runner 工具目录下的 `godot-4.7.2-linux-x86_64`，key 为「版本 + sha256」，下载内容一变就换 key
- 安装 Godot 4.7.2：下载 zip（`curl -fsSL --retry 3`）→ `sha256sum -c` 复核 → 解压为缓存目录里的 `godot` 并 `chmod +x` → 写入 `$GITHUB_PATH` → 回显 `godot --version` 实际值，再断言匹配 `^(Godot Engine )?v?4\.7\.2\.stable(\.|$)`（官方 linux 构建输出形如 `4.7.2.stable.official.ed1daf0fb`，**没有** `Godot Engine v` 横幅；版本漂移即红）。sha256 取自 GitHub Releases API 的 asset digest，CI 每次下载后都重新复核
- 刷新全局脚本类缓存：`godot --headless --path . --import`：新克隆没有 `.godot/`，必须先重建全局类缓存；漏掉这步时 `addons/gut` 的 `class_name` 解析失败，GUT 会以 0 退出（假绿，0 用例）
- 机械自检：`python tools/run_checks.py --require-godot --require-verified --quiet`：运行时探针必跑，缺引擎即 FAIL（BUG-102 收口，不再出现「跳过 1 项」）
- GUT 单元测试：`godot --headless --path . scenes/tests/gut_runner.tscn`（本地/CI 同入口，F3）；除退出码外断言日志含 `[gut] pass=[1-9][0-9]+ fail=0` 单一计数断言（至少 10 个用例通过且无失败：单条断言同时拦 pass=0 假绿、pass=9 假绿与 fail>0，pass=9 必红、pass=10 必绿，33 §7.9 ②；`gut_cmdln` 直跑在类名未导入时会 push_error 后 exit 0 假绿，只看退出码不足以证明有测试通过，t15 F-16）
- golden 快照校验：`python tools/check_ci_baseline.py`（ci 基线 ⊆ 本地基线一致性）→ `bash tools/collect_ci_logs.sh`（headless 重采 18 场景，写 `out/logs/*.log` 与 v1 `_manifest.json`，任一场景退出码非 0 立即红）→ `python tools/stamp_logs.py`（升 v2）→ `python tools/compare_golden.py --baseline tests/golden/ci_scene_metrics.json --json`（500 键 = 559 − 59：headless 无 GPU，art_full 帧率无意义，CI 快照基线是本地基线的确定性子集）→ `python tools/scan_scene_logs.py`（扫已落盘日志；指标逐键相等但出现 `SCRIPT ERROR` / 非法迁移 / 物理回调内改状态也红，`--allow-file` 例外的日志原文须在 `tools/log_scan_allow.txt` 留痕）
- 文档引用自检：`python tools/check_doc_refs.py --quiet`（文档引用自检；不并入 `run_checks`，其输出行数不变）
- 门禁脚本自检：（2026-11-29 起全量）：`python tools/check_doc_refs.py --self-test`（5 例）、`python tools/compare_golden.py --self-test`（26 例）、`python tools/check_data_contract.py --self-test`（7 例）、`python tools/check_art_metrics.py --self-test`（7 例）、`python tools/check_ci_baseline.py --self-test`（5 例）、`python tools/run_checks.py --self-test`（9 例）、`python tools/scan_scene_logs.py --self-test`（3 例 + 真实日志干净校验）、`python tools/check_constitution.py --self-test`（时间戳快照 vs 正常快照）

> 真实 Actions 已于 2026-11-30 验证：首跑 run [`46419978401`](https://github.com/wadw2005/ruin-knight/actions/runs/46419978401)（`30239f5`）因「安装 Godot 4.7.2」步骤旧前缀断言误红；`fed66af` 改为可选前缀后，run [`46422790091`](https://github.com/wadw2005/ruin-knight/actions/runs/46422790091) 的 10 个 run step 全 success（日志下载需认证，结论取自 Actions API）。

静态检查与本地同口径，避免「本机过、CI 不过」。运行时探针与 GUT 自 2026-11-30 起在 CI 真跑（见 `docs/bugs.md` 的 BUG-102），`--skip-runtime` 只用于没装引擎的本地环境、不用于 CI。2026-11-15 之前 CI 跑的是
`--fast`（跳过度量），附录 B 的阈值在 CI 里从未执行过——这是 B-05。

注意：CI 环境里 `docs/evidence/` 的入册截图必须存在，否则 M2/M3 直接 FAIL；
它是入库文件，新克隆自带，不需要重新截图。

## 5. 新克隆自证

提交后（等价新克隆内容）：

```bash
git archive HEAD | tar -x -C out/verify/clone_check
cd out/verify/clone_check
py -3.12 tools/run_checks.py
```

提交前（把「工作区将要提交的内容」当克隆，含未跟踪但不忽略的新文件）：

```bash
py -3.12 - <<'PY'
import subprocess, shutil, pathlib
files = subprocess.run(['git','ls-files','-z','--cached','--others','--exclude-standard'],capture_output=True).stdout.decode()
dest = pathlib.Path('out/verify/clone_check')
shutil.rmtree(dest, ignore_errors=True)
for rel in [p for p in files.split(chr(0)) if p]:
    src = pathlib.Path(rel)
    if src.is_file():
        dst = dest / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
PY
cd out/verify/clone_check
py -3.12 tools/run_checks.py
```

2026-11-15 实测（616 个文件）：当时 7 项全 PASS，`EXIT=0`（B 组后为 8 项）；`imports` 会提示「126 个 ctex 暂不存在」——`.godot/` 不入库，首次用编辑器打开会自动导入，属预期。

`out/` 被 git 忽略，所以新克隆里只有 `tools/`、`assets/`、`docs/` 等入库文件——
这正是「入库检查必须能跑」的意思。历史上放在 `out/rk018/` 的
`audit_names.py` / `check_imports.py` 已分别升级为
`tools/check_asset_names.py` 与 `tools/check_imports.py`。

## 6. 常见故障

| 症状 | 原因 | 处理 |
|---|---|---|
| `ModuleNotFoundError: numpy` | 用了系统 python 3.15 | 用 `py -3.12`，或 `pip install -r tools/requirements.txt` |
| `.import` 哈希不符 | PNG 改名后没让 Godot 重新导入 | 编辑器里重新导入（或删 `.godot/imported` 后打开项目），.import 随 PNG 成对提交 |
| ctex 目标不存在提示 | `.godot/` 不入库 | 属正常，首次打开项目自动导入 |
