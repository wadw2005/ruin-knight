# 已修 BUG 详情档案（自 docs/bugs.md 迁出）

> 归档时间 2026-11-16 20:5x，基线 HEAD=`5c9ad69`。
> **本文件只追加、不回改**：新批次修完把详情追加到末尾；主台账 `docs/bugs.md` 只保留「ID | 一句话 | 提交号」。
> 迁移时正文逐字保留，故各节小节号仍是当时的 §3.1 / §3.3 / §3.6 / §3.6b / §3.10。

---

### 3.1 批1 已修：门禁类（BUG-001..013 + 053..059）

#### BUG-001 M2/M3 永远 PENDING（已修）

**修前证据**：`tools/run_checks.py:33` 的元组没有 `--screenshot`；`tools/check_art_metrics.py:78` `DEFAULT_SCREENSHOT = "out/verify/rk023_l1_art.png"`（`.gitignore:6` 忽略 `/out/`）；`:254-268` 无图时 `pending=True`；`:399-403` `fails` 空即打印 PASS。故障注入实测：`--screenshot out/does_not_exist.png` → 打印 `[PENDING M2]` `[PENDING M3]`，末行仍是 `PASS`，`EXIT=0`。

**修法**：`DEFAULT_SCREENSHOT` 改为 `docs/evidence/rk023_l1_art_320x180.png`；M2/M3 **缺图或尺寸≠320×180 直接 FAIL**；`run_checks.py` 显式传该路径；`docs/.gdignore`（原本就是已生效的空文件）补 1 行注释说明用途，避免证据图被当资产导入。

**验收实测**：`M2 PASS 石族 0.9531（A+B 0.3230，苔族 0.0322）`、`M3 PASS E 0.0000`；把截图临时改名 → `FAIL: 2 条初值越界`，`EXIT=1`。

#### BUG-002 M10/M11 状态硬编码（已修）

**修法**：M11 改机器判据（读 `data/props/checkpoint_pillar.tres` 的 frames/fps/loop + `scripts/levels/graybox_level.gd` 是否含 `_build_checkpoint_frames` 与 `play("light")`）→ `PASS`；M10 = 数据校验（`data/anim_table.tres` frames=3 / fps=8 / note 含「首帧多停」）+ 运行时扫描，运行时 0 命中 → **BLOCKED**（新增状态，见 BUG-007）。

**验收实测**：`M11 PASS`；`M10 BLOCKED | 数据 frames=3 fps=8.0 loop=false，note 含首帧多停=是；运行时命中 0 处；运行时未接线：苔鸦无场景，talk/telegraph 属 M3 敌人 AI（G-06）`。

#### BUG-003 CI 只跑 --fast（已修）

`--fast` 与 `FAST_SKIP` 整块删除；`.github/workflows/constitution.yml:19` 改全量 `python tools/run_checks.py`；`docs/tools.md` §4 说明 CI 与本地同口径。重做时**保留隐藏的 `--fast` 仅为兼容历史命令**：打印「已于 2026-11-15 删除…请直接全量运行」并 `EXIT_ARGS(2)`（实测 exit 2，不再是被 argparse 拒绝的 unrecognized 报错）；`docs/rk023_audit.md` §7 E2 同步改口径。

#### BUG-005 空集 fail-open（已修）

`check_palette` / `check_asset_names` / `check_imports` / `check_appendix_a` 在扫描集为空时 stderr 打印「空集不算通过」并 `EXIT_ARGS(2)`。实测空目录注入 → 4 项全部 exit 2。

#### BUG-006 M5 靠文件名后缀（已修）

`check_art_metrics.py` 的 M5 改为按 PNG 实际尺寸 `!= (16,16)` 归组，不再看文件名。

#### BUG-007 run_checks 三态（已修）

`STATUS_BY_CODE = {0:"PASS", 1:"FAIL", 2:"ENV"}`；ENV 不算 FAIL，但汇总以 2 退出并打印「ERROR: N 项无法判定（…）」。用户裁定 `Q4=A` 的 **BLOCKED** 同步落地：`check_art_metrics` 的 BLOCKED 不计失败，但 `run_checks` 汇总**首行强制打印「未验证 N 条」**（quiet 也打印）。实测：7 项 PASS + 未验证 1 条 + `EXIT=0`。

#### BUG-008 sprite 生成器剥 uid（已修）

`tools/sprite_frames_builder.gd` 的 `build(table, out_dir, *, write := false)` 默认 **dry-run**；写盘走 `_save_keep_uid()`（先读旧文本，`ResourceSaver.save` 后用 `_restore_uid_line` 把 `gd_resource` 头与每条 `ext_resource` 的 uid 写回，且必须插在 `path=` 之前）；runner 用 `RK_BUILD_WRITE=1` 才写。实测：write 后 diff 只剩 `sub_resource` 随机 id 行；dry-run 后 `data/` 0 改动。

2026-11-16 重做复验（写盘模式，探针 `out/_probe_build_write.gd` → 已删）：6 个 `.tres` 全量重生成，**uid 保留 34/34**（`gd_resource` 头与每条 `ext_resource`），diff 492 行**全部**是 `sub_resource` 的随机 id（`AtlasTexture_xxxx` / `resource = SubResource(...)`），无一行属其它字段；复验后 `git checkout -- data/sprite_frames/` 还原，`git status -- data/` 为空。

#### BUG-009/010/011/012 appendix_a 与 constitution（已修）

- Q12 真分子（不再 len/len 自比）；Q7 na 名单抽成 `tools/appendix_a_na.txt`。
- 日志格式检查重写：模块名全小写、`]` 后必须跟事件名或 `key=`、key 小写；删 `FORBIDDEN_PATHS` 与引号空操作；新增 autoload 注册检查（按 `res://autoload/<stem>.gd` 路径比对 `project.godot`）；`SCAN_DIRS` 补 `tools`。扫 75 文件 PASS。
  - 2026-11-16 复查补充口径：`autoload/` 是**明确排除**而非漏项（`autoload/mcp_interaction_server.gd` 是 DSH 插件注入的 Godot 运行时单例，代码风格不属项目宪法管辖）；它的「是否被注册」由上面新增的 autoload 检查单独覆盖。若将来项目自己写 autoload 业务脚本，应改为纳入扫描。
- 顺手修 6 个文件的违规日志（`jump_meter` → `[jump]`/`[jump_result]`、`hello.gd` → `[hello]`、`movement_test`/`scene_contract_test` → `[test] name=… result=…`、`art_full_test` → `[perf]`、`tile_palette_test` → `[verify] check=… result=…`）。

#### BUG-013 docs/tools.md 口径过期（已修）

脚本表补 M2/M3 缺图即 FAIL、M10 BLOCKED、M11 机器判据、M12 读签核；`--fast` 说明改为「已于 2026-11-15 删除」；退出码改三态；§4 CI 改全量；§5 新克隆自证命令去 `--fast`；新增 `tools/human_signoff.txt`、`tools/appendix_a_na.txt` 用途说明。

### 3.3 批1 衍生新发现（BUG-053..060 + 072..075，均已处理；053/059 经 git 复核为初判纠错，非缺陷）

| ID | 事实 | 修法 |
|---|---|---|
| BUG-053 | **初判错误，已撤回**：曾判「文档称入册截图已入库、但仓库里没有 `docs/evidence/` 目录」。git 复核：该文件自 HEAD `5372ca8` 起即为跟踪文件（blob `ab73c87464861dc274e423d393da19563c70b490`，worktree sha256 `6abec0cd…`，`git status --porcelain` 对该路径无输出，工作区与 HEAD 一致）。真 BUG 只是默认截图路径指向被忽略的 `out/`（BUG-001 已覆盖） | 有效部分保留：附录 A 剪影图原先只写到被忽略的 `out/verify/`，本轮新增 `docs/evidence/appendix_a_silhouettes.png`（15 654 B）入库 |
| BUG-054 | 附录 A 的 204 处人工项没有任何机器凭据，签核与「已通过」无法对账 | 新增 `tools/human_signoff.txt`（`M12\|2026-11-15\|36` + Q5 59 / Q6 36 / Q9 36 / Q10 73），两个检查按数量对账 |
| BUG-055 | 附录 B 的 M10/M11/M12 状态可能悄悄变绿（NOT_IMPLEMENTED/HUMAN 都不进 fails） | 按用户裁定新增 BLOCKED + 汇总首行「未验证 N 条」 |
| BUG-056 | `docs/rk023_audit.md` 正文写「无 checkpoint 亮起美术」「204 处待签」，与代码和签收事实相反 | 按用户裁定 `Q6=A`：正文不动，末尾加 §7「勘误与口径修订」E1–E5 |
| BUG-057 | `docs/rk023_audit.md` §6.5/§6.6 的复跑命令是 `run_checks.py --fast`，现已失效（argparse exit 2） | 同上 §7 E2 明示 |
| BUG-058 | `docs/backlog.md:3` 版本记录停在 v1.18，未登记本批口径变化 | 追加 v1.19，并把 5 处「204 处人工签核待签」改为「2026-11-15 已签收」 |
| BUG-059 | **说明性改动，非缺陷**：`docs/.gdignore` 本就存在（空文件，blob `e69de29`），Godot 早已跳过 `docs/`，证据 PNG 从未被导入 | 仅补 1 行注释说明用途（`e69de29`→`870c4e5`）；「新增 .gdignore」的说法作废 |
| BUG-060 | **2026-11-16 复查发现的批1 漏修**：`check_art_metrics.py` 的 M12 仍从 `docs/verify/appendix_a_silhouettes.png` 取剪影图（该目录本轮已删），detail 因此打印「盲测图未入库」——门禁又一次输出假话；另有 2 处脚本注释/示例仍是旧路径（`--screenshot docs/verify/l1_art_320x180.png`、注释里的 `docs/verify.md`） | 三处改指真实入库件：`docs/evidence/appendix_a_silhouettes.png`、`docs/evidence/rk023_l1_art_320x180.png`、`docs/verify_scene.md`；实测 M12 detail 已打印 evidence 路径且不再说「未入库」 |
| BUG-072 | **2026-11-16 A 组复查发现的文档尾巴**：`docs/backlog.md:260-265` 仍写「改了 anim_table 必须先重生成」且只给一条 `godot --headless --path . scenes/tests/sprite_frames_build.tscn`——该场景在批1 已改默认 dry-run，照文档做等于没写盘 | 复跑块拆成 dry-run 与 `RK_BUILD_WRITE=1` 两条命令，并写明「默认不写盘 / 写盘保留 uid / 失败即不落盘 / PowerShell 写法」 |
| BUG-073 | **A 组重做时的 3 处尾巴**：① 历史文档里的 `run_checks.py --fast` 被 argparse 直接拒绝，用户看不懂；② `check_appendix_a.py` docstring 的示例仍写被忽略的 `out/verify/*`；③ `check_art_metrics.py:86` 注释仍称默认截图在 `out/` | ① 保留隐藏 `--fast`：打印「已于 2026-11-15 删除…请直接全量运行」并 `EXIT_ARGS`(2)；② 改 `--md out/appendix_a_table.md` / `--silhouette docs/evidence/appendix_a_silhouettes.png`；③ 改指 `docs/evidence/rk023_l1_art_320x180.png` 并说明 `out/` 新克隆没有副本 |
| BUG-074 | **2026-11-16 全盘复查发现**：`check_constitution.py` 新增 autoload 注册检查后，自检项数由 8 变 9，而 `docs/backlog.md:320` 的验证表仍写「8 项全 PASS（§1/§3/§4×2/§5×2/§6/§8）」 | 改为「9 项全 PASS（§1/§3/§4×3/§5×2/§6/§8）」，并把新检查写进 `docs/tools.md` 脚本表的 constitution 行 |
| BUG-075 | **2026-11-16 全盘复查发现，门禁 fail-open**：`tools/check_imports.py` 的 `collect()` 只取 `assets.rglob("*.png.import")`，只做「.import → PNG」单向配对。注入 `assets/tiles/temple/_probe_noimport_16x16.png`（无同名 .import）实测仍打印 `PASS: 126 个 .import 全部合规` **exit=0** —— 新 PNG 漏配 .import 会静默通过（Godot 首次用编辑器导入才补上，CI/新克隆都看不到） | 新增 `collect_pngs()` 与 `missing_import` 反向判据：每个 PNG 必须有同名 .import，缺失即 `[FAIL] … 缺少同名 .import（用 tools/mkimport.py 生成，勿手写）`；PASS/JSON 增加 PNG 覆盖数（`pngs`/`missing_import`），空集判断改「没有 .import 或没有 PNG」→ EXIT_ARGS(2)。实测：正常 126 .import / 126 PNG PASS exit 0；注入后 `127 个 PNG` → `FAIL: 1 项导入不合规（其中 1 个 PNG 缺 .import）` exit 1，全量门禁随之 `FAIL: 3 项未通过（asset_names, imports, appendix_a）` exit 1；`--root out/_empty` → exit 2 |


### 3.6 D 组：文档对账（BUG-031..036，✅ 2026-11-16 已修）

> 原台账把 D 组记为 BUG-031..041，但 §3.6 只落了 6 条事实（同一事实按文件重复登记、未细分到 11 条），本批按 6 条处理并保留原编号区间；`assets/README.md` 的命名自检与 RK-059 口径已在批1（§3.1 BUG-030/BUG-074）修掉，不重复计。
> 带日期历史稿（`docs/audit-2026-11-12.md`、`docs/audit-2026-11-08.md`、credits §3 复核记录）按裁定 **Q6=A 正文不动、只加勘误节**。

| 编号 | 事实（修前） | 修法 | 验收 |
|---|---|---|---|
| **BUG-031** | `docs/credits.md` 14 行来源写 `out/rk0*/*.py`（`out/` 被 .gitignore 忽略、新克隆不可复跑），而同文件 :55 的 L1 背景写 `tools/bg_gen/bg_l1.py` —— 两种口径混写 | 新增 **§0 生成脚本口径** 节（`tools/…` = 已入库可复跑 / `out/…` = 未入库历史脚本，新克隆不存在；重放走本地 out/ 或按 `art_source/prompts/` 记录重写；§3 带日期复核记录不回改）；正文 14 行括号改「**未入库**：仅本机 out/，新克隆不可复跑，见 §0」；§2.1 第 11 条（短剑武器层）补 3 行说明，指向已入库的 `art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md`（TIP_LEN=3.5 / TIP_OVER=1.5 / L=14.0 / HALF_W=2.2 / 内描边 alpha 110 / 逐帧握点角度 / md5） | `grep -c "out/"` 仍 91 处（路径照实保留，只加未入库标注）；`check_doc_refs` 通过 |
| **BUG-032** | `docs/tools.md` 只登记 10 个脚本，实有 **34** 个；另有 3 个生成器 docstring 自述过期 | §2 拆三段全量登记：**§2.1 门禁与护栏 10** / **§2.2 工作流 8**（mkimport、pixelize、recolor_tiles、sprite_frames_builder、build_sprite_frames、build_sprite_frames_runner、graybox_dump、level_data_check）/ **§2.3 美术生成器 16**（bg_gen 14 + prop_gen/build_props.py 985 行 + ui_gen/build_ui.py）；§2.3 加「直接写 assets/，重跑会覆盖入库成品」警告；原护栏节改名 §2.4。修 `bg_kit.py`/`bg_tools.py` 首行「临时脚本，放在 out/ 不入库」→「已入库：tools/bg_gen/」，`compose_bg_mid.py` 用法行 `python out/rk020/…` → `python tools/bg_gen/…` | 表内 34 行、0 重复；`check_doc_refs` 26 篇 235 个脚本引用全部成立 |
| **BUG-033** | `docs/audit-2026-11-12.md:21-23` 「动画 frames/fps/loop 只写在 anim_table，生成器不得手填」对 Boss 不成立（Boss 8 条动画内联在 `boss_*_frames.tres`） | 文末加 **`## 勘误（2026-11-16，正文不动）`**：E1 该口径对 player/mossguard/weeping_idol/moss_crow 成立（表 41 条），对 Boss 不成立（speed 在 `boss_body_frames.tres`:201/218/238/261/278/295/324/353 与 `boss_weapon_frames.tres`），去向 **BUG-018**；E2 契约测试 `KNOWN_LAYERS` 只 4 层、`SCENE_GUARDS` 只 player/mossguard，Boss 与 weeping_idol/moss_crow 不在断言范围，随 BUG-018 扩 | 正文零改动（`git diff` 只有新增勘误段）；BUG-018 留在 B 组 |
| **BUG-034** | `docs/verify_scene.md:20-23` 「现成资产先抄后写」列的 `out/verify/{accept_*.gd,preview_*.gd,…}` 全在被忽略的 `out/`；§9 解释器口径与 `docs/tools.md` §1 是两套 | §1 整段重写：先声明 `out/verify/` 只是本机历次验收副本、**不入库**（口径见 credits §0），再给四种可抄页面骨架（状态页 2× 放大 + 框线 + 脚底线 / 总览页 1× 平铺 / MOTION-SHEETS-CHAIN 三页 / 单体 + 武器层帧步进）；§9 首条改为「与 tools.md §1 同一份：推荐 `py -3.12`，DSH 自带 Python 也可用」 | `check_doc_refs` 不再报 `out/verify` 路径 |
| **BUG-035** | `docs/backlog.md:5` 「全部 57 项 + 1 可选泳道」与 §11 合计「58 项（P0 51/P1 6/P2 1）」矛盾；第 3 行版本停在 v1.6（同串已累积到 v1.19） | 第 3 行改 `版本 **v1.20** · 2026-11-16` 并在串尾追 v1.20 条目；第 5 行改「全部 **58 项** + 1 项可选泳道（`RK-001`..`RK-059` 共 59 个编号：58 项属 M1–M6，另 1 项是可选泳道 **RK-058**，P2、不计入），统计见 §11」 | 与 §11 合计行（`58 / 51 / 6 / 1`）、:213「另：可选泳道 1 项（RK-058，P2，不计入）」三处一致；泳道行确认是 `RK-058`（:188），`RK-059` 是 M4 场景道具 |
| **BUG-036** | `data/anim_table.tres` 17 条 note 引 GDD 行号全部比实际早 10 行（例 moss_crow telegraph note 写 9.2:649，实际 `GDD.md:659`） | GDD §9.2 动画表真实范围 **637–670**（`### 9.2 动画清单` :633、表头 :635/:636）。用一次正则 `§9\.2:(\d+)` +`10` 单遍替换（避免顺序替换串号），17 条全改：player idle 637 / run 638 / block 644 / parry 645；mossguard idle 648 / walk 649 / windup 650 / sweep 651；weeping_idol idle 654 / charge 655 / fire 656 / shatter 657；moss_crow hover 658 / telegraph 659 / dive 660 / climb 661 / death 662 | 脚本逐条比对「新行号的 GDD 帧数 == 表内 frames」，34 行表 0 例不匹配；`anim_contract_test` fails=0，`sprite_frames_build` dry-run 6 组 key 不变、data/ 零改动 |

### 3.6b D 组衍生发现（2026-11-16 复查，均已修）

> 复查方法：对全仓 docs/*.md 做**按未转义竖线切分**的表格列数校验 + `grep "§2.1"` 查小节号交叉引用 + 对 `docs/tools.md` 的 34 行脚本清单与磁盘实际文件做双向比对（实有 34 / 登记 34 / 缺登 0 / 幻影 0）。3 条全部属「改完文档没同步别处」的同类尾巴，与 A 组规律一致。

| 编号 | 事实 | 修法 | 归因 |
|---|---|---|---|
| **BUG-077** | 3 处表格单元格里的 `\|` 未转义，渲染时被当成列分隔符：`docs/bugs.md` §3.3 的 `M12\|2026-11-15\|36`（5 列 vs 表头 3）、`docs/credits.md` §3 的 `sword=on/back\|front`（4 vs 3）、`docs/m1_handoff.md` §脚本表的 `\|vx\| ≥ 45 px/s`（4 vs 2） | 三处均改为 `\|` 转义（只加反斜杠，字符内容不变） | **HEAD 既有**（三行的原始文本在 `1ae03a6` 里同样未转义），非本批引入 |
| **BUG-078** | `docs/bugs.md` 两处把护栏采集流程指到 `docs/tools.md §2.1`（:230 与 §7 的 compare_golden 注释），而本批把原 §2.1「护栏用法」重编为 **§2.4**，§2.1 现在是「门禁与护栏 10 个」 | 两处改指 §2.4 | **本批引入**（小节重排未全仓同步） |
| **BUG-079** | `docs/tools.md` §2.1 标题与 §2 引言写「门禁与护栏 10 个，必须全绿 / 新克隆只需跑 §2.1」，但 `run_checks.py` 只自动跑 8 个；`compare_golden.py` 必须先采集 `out/logs`，`check_doc_refs.py` 在 CI 第二步——「都必须全绿」会让新读者以为跑一条命令就覆盖 10 项 | 引言改「10 个 = run_checks 自动 8（必须全绿）+ 护栏 2（check_doc_refs 进 CI 第二步、compare_golden 按 §2.4 采集后比对）」，标题同步改「run_checks 自动 8 + 护栏 2」，并写明新克隆只需 `py -3.12 tools/run_checks.py` | **本批引入**（写清单时把护栏并入「必须全绿」口径） |
| **BUG-086** | `docs/backlog.md:247` 的 RK-021 行把 8×8 字模字符集原样写进表格单元格，末尾的裸 `\|`（字符集里的竖线符号）被当成列分隔符 → 该行渲染成 4 列，后半行「无小写 / 0 gen 全程序化 / 生成器 / 断言 / uid / 记录 / 验收 / 存档」整体错列（与 BUG-077 同一类，D 组列数校验只查了「修完的 3 处」没查全表，故当时报 0 处） | 该竖线改为 `\|` 转义（字符集内容不变，仍表示竖线符号） | **HEAD 既有**；本轮终点体验批次复查时用「单元格内反引号是否成对」判据扫出 |

**复查结论**：`data/anim_table.tres` 的 17 条 GDD 行号**五字段全对**（对象 / 动画 / 帧数 / 帧率 / 循环，逐条比对 GDD §9.2 表 637–662 行，**不匹配 0 条**；Boss 8 行 663–670 确不在 `anim_table`，正是 BUG-018 的证据）；`docs/tools.md` 34 行清单与磁盘**完全一致**；其余表格列数校验在修完 BUG-077 后为 **0 处异常**。

**未做（留作后续）**：小节号交叉引用（如「§2.1」）尚无门禁覆盖——`check_doc_refs.py` 只校验脚本/参数/路径，校验不到章节号；BUG-078 是靠人工 `grep` 抓到的。若要机械拦截，需给该脚本加第四类判据：docs 里出现的「某文档 §N.M」必须能在目标文档里找到同名小节标题（须注意本条自身也会被这条规则检查，故这里不写具体文件名以免又造一个失效引用）。列入 E 组改进。

**本批复验（2026-11-16）**：`py -3.12 tools/run_checks.py` → 7 项全 PASS + 未验证 1 条（M10 BLOCKED）+ **EXIT=0**；`py -3.12 tools/check_doc_refs.py` → 26 篇文档 / 脚本 235 / 参数 0 / 路径 771 全部成立、豁免 26 条、**DOC=0**；headless `anim_contract_test` fails=0、`sprite_frames_build` dry-run（6 组、data/ 零改动）、`level_data_check` count=7 failed=0。本批只碰 docs/ 与 1 个 .tres 的 note 字段，未触运行时逻辑。


## 3.10 G 组：渲染与终点体验（BUG-080..085，2026-11-16）

> 发现过程：D 组提交后只读复查（用户 m01979「再检查一次防止有遗漏BUG」）+ L1 实机走查。除 BUG-082 是本会话 A 组重做（`cbc522f` 把日志标签改小写）留下的注释尾巴，其余都在基线 `5372ca8` 就存在（`git show 5372ca8:scripts/levels/graybox_level.gd` 可见动态 `add_child`、`and not _goal_reached`、`[player] fell respawn`）。
> 本批只改 5 个脚本（`graybox_level.gd` / `player.gd` / `feel_test.gd` / `test_room.gd` / `jump_meter.gd`），未动 `data/`、未动 `assets/`。

#### BUG-080 道具/检查点/终点门绘制在玩家之上（已修）

**事实（P2）**：`scripts/levels/graybox_level.gd` 在 `_ready()` 里动态 `add_child` 全部地形与道具，节点序号都在 `Player`（序号 1）之后（实测 `GoalDoor` 序号 68、共 69 个子节点）。同一 canvas layer 内后加者覆盖先加者，而项目里没有任何 `z_index`、也没开 `y_sort_enabled` → 玩家走到检查点柱（16×40）或终点门（32×64）正中会被完全盖住。修前证据图：`out/verify/pillar_occlusion.png`（只剩脚下一线）、`out/verify/gate_order.png`（角色被门完全挡住，只透门内橙光）。与 `docs/style-bible.md` §5.10「可交互物不被背景装饰遮挡」的精神冲突。

**修法**：新增 `const PROP_Z: int = -1`，把三类动态视觉根节点（`_add_prop_sprite` 的 sprite、检查点柱节点、`_add_goal_door` 的门）设 `z_index = PROP_Z`——压在 `parallax_bg` 的 -10 之上、玩家 0 之下。z 序是渲染属性不是 gameplay 数值，不进 `data/*.tres`（宪法 §5）；也不给 `prop_def` 加 z 字段（§8 不过度设计）。

**验收**：`out/verify/fix_pillar_z.png`（玩家站 x=1080 检查点柱前，角色完整可见、柱在身后）、`out/verify/fix_settlement.png`（终点门内角色可见）。

#### BUG-081 通关后掉坑不再重生（软锁）→ 用户裁定方案1「通关即锁 + 到终点播结算」（已实现）

**事实（P3）**：`graybox_level.gd:111` `if _player.global_position.y > layout.fall_limit and not _goal_reached:` —— `_goal_reached` 为真后坠落判定整段失效，玩家掉出关卡无限下坠（实测传送到 (600,400) 后 y 一路到 707、`_respawn_count` 仍 0）。

**修法**：① `scripts/player/player.gd` 新增 `lock_control()`：`_control_locked = true`、`velocity = Vector2.ZERO`，`_physics_process` 顶部早退并清空连段/攻击状态、回 `idle`，打印 `[player] control event=locked`；② `_on_goal_body_entered()` 置位 `_goal_reached` 后调 `_lock_player()`（内部 `_player.call("lock_control")`）+ `_play_settlement()`（`CanvasLayer` 名 `Settlement`、layer=10（`SETTLE_LAYER`）、全屏暗化 `Color(0.031,0.043,0.071,0.55)` + 三行 `TEMPLE CLEARED` / `RESPAWNS n` / `TIME mm:ss`，日志 `[level] goal_settled respawns=n`）；③ 坠落判定改 `if ... > fall_limit: if _goal_reached: _keep_in_arena() else: _respawn()`，新增 `_keep_in_arena()` 把玩家摆回终点门中心并归零速度、打印 `[level] settle_guard x=…`，**不计数重生**。

**验收**：实机通关截图 `out/verify/fix_settlement.png`（`TEMPLE CLEARED` / `RESPAWNS 0` / `TIME 00:05`，背景压暗）；进程内探针 `is_goal_reached()=true`、`Settlement` 节点存在、`p.get('_control_locked')=true`、`velocity=(0,0)`；通关后再丢到 (600,400) → 0.5s 内回到 `(3150,148)`、`respawn_count()` 仍 0。

#### BUG-082 jump_meter 注释标签过期（已修）

**事实（P3）**：`scripts/debug/jump_meter.gd:4` 注释写 `[JUMP_RESULT]`/`[JUMP]`，实际打印 `:76 [jump] source=%s t=%.2f`、`:90 [jump_result] apex=%.1f t_apex=%.3f air=%.3f`（A 组重做 `cbc522f` 为过日志门禁改的小写）。**修法**：注释同步为小写。**验收**：`godot_validate_script` valid=true，全仓 `[JUMP` 0 命中。

#### BUG-084 关卡脚本用 `[player]` 打掉落重生日志（已修）

**事实（P3）**：`scripts/levels/graybox_level.gd:113`、`scripts/levels/feel_test.gd:67`、`scripts/levels/test_room.gd:40` 都是 `[player] fell respawn`，而该日志属关卡模块（宪法 §5 日志按模块打），M3 按 `[player]` grep 会误判成玩家逻辑。**修法**：三处统一 `[level] respawn reason=fell`。**验收**：golden 基线原本没有 fell respawn 指标，改名不影响数值比对（重建后 19 场景 / 507 指标一致）。


**本批复验（2026-11-16 20:2x）**：`py -3.12 tools/run_checks.py --quiet` → 7 项 PASS + 未验证 1 条（M10 BLOCKED）+ **EXIT=0**；`py -3.12 tools/check_doc_refs.py --quiet` → **DOC=0**；golden 重建后 `py -3.12 tools/compare_golden.py --logs out/logs2` → `PASS: 19 个场景 / 507 个指标与基线一致` **GOLD=0**；19 个 `.tscn` headless 冒烟全 exit 0（`art_full_test` 首跑碰到 BUG-076 的既有抖动 `fps_min=57`，重跑 `fps_min=60` PASS，与本次改动无关）。

