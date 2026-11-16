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

## 3.11 B 组：数据契约（批2，已修 2026-11-16，自 `docs/bugs.md` §3.4 迁出）

> 迁移时正文逐字保留（2026-11-16 补证 B-2a 时台账非空行达 264 > 260，按 §0「超出先归档」处置）。

> 验收口径：`py -3.12 tools/check_data_contract.py` → `A 默认值: 10 个资源脚本 / 84 个 @export，豁免 5 条`、`B 必填: 19 个 .tres / 106 个资源块，核 106 个`、`PASS`、exit 0。下文「判据 A」= `scripts/resources/*.gd` 的 `@export` 默认值必须为空；「判据 B」= 标了 `## @required` 的字段必须真的写进对应 `.tres` 块（写 0 算填）。
> S8 实机复验（2026-11-16）：L1 四点截图（起跳位/中段/1 号存档点/坑）均正常渲染；F1 面板 **14 个滑块**值逐项等于 `data/player_tuning.tres`（派生行 `v0=320 上升g=914 下落g=1463`）；`test_room` 实机把玩家放到 (180,140) → 实测重生到 `(24.0, 148.0)`。实机顺带发现 `BUG-088`/`BUG-089`（见 §2.1，未改）。

| ID | 事实（修前） | 修法 | 验收（实测） |
|---|---|---|---|
| BUG-004 | 宪法自检 9 条判据里没有「数值只来自 `data/*.tres`」，空壳资源能一路绿灯 | 新增 `tools/check_data_contract.py`（判据 A/B、`--root/--quiet/--json`、空集 exit 2、悬空 `script=` 必 FAIL）+ 白名单 `tools/data_contract_allow.txt`（5 条枚举哨兵）；接入 `run_checks.py`（7 项→8 项） | 8 项全 PASS、exit 0；4 例故障注入真红（默认值改回 90.0 / 删 `coyote_time` 行 / `ExtResource("99_missing")` / 空目录 exit 2） |
| BUG-014 | `data/player_tuning.tres` 只有 `script` 一行，14 个数值在 `player_tuning.gd` 默认值里 | 脚本默认全改 0 + 逐字段 `## @required` + `missing_fields()`（≤0 即缺）；`.tres` 落 14 个数值，与修前默认值逐位相同 | 判据 A/B 全绿；`player.gd` 的 `_validate_tuning()` 缺字段即 `[player] tuning_fields_missing`；F1 14 个滑块初值 = `.tres` |
| BUG-015 | `prop_def.gd` 默认非空（frames=1 / frame_size 16×16 / fps 10 / idle_fps 1 / 两色白） | 默认改 0/ZERO/透明；`## @required` + 按 behavior 的 `missing_fields()`；`_check_prop_data()` 改用它，白块判据改 `debug_color.a <= 0` | 判据 A/B 全绿；6 个 `data/props/*.tres` 未改即已满足（未造无意义 diff）；`checkpoint_pillar.tres` 的 fps 临时改 0 → `[level] prop_fields_missing … fields=fps` 真报 |
| BUG-016 | `level_segment.rect` = `Rect2(0,0,16,16)`、`level_zone.rect` = `Rect2(0,0,320,0)` | 两者默认 `Rect2()`，`rect`/`kind`/`zone_name` 标 `## @required`；`kind` 枚举补 `pit` | 判据 A/B 全绿（`l1_layout` 的 13 段 / 9 区块字段全在） |
| BUG-017 | `l1_layout.tres` 缺 4 个 debug 色，兜底在脚本默认值 | 补 6 色（4 个原有 + 新增 `debug_pit`/`debug_backdrop`，值取修前脚本默认）；新增 `missing_debug_colors()`，`_config_ok()` 在 `art_skin=false` 时校验 | 判据 B 全绿；`l1_layout` 19 键齐 |
| BUG-018 | `anim_table.tres` 41 条无 boss，Boss 43 帧内联在 `boss_body_frames.tres` | 追加 16 条（body 8 + weapon 8，帧数 4/4/5/6/4/4/8/8、fps 6/8/10/10/12/10/6/6、frame_size 64×64 / 192×64、offset (0,-32)、loop 仅 idle/walk）；`anim_contract_test` 的 `KNOWN_LAYERS` 补 boss/body、boss/weapon，`SCENE_GUARDS` 补 `boss.tscn` 的 Body/Weapon | dry-run `files=8`；写盘重建 `diffs=0`（8 文件等量替换，仅 sub_resource id 噪声）后已 `git checkout` 还原；`anim_contract_test fails=0`、`scene_guards=3` |
| BUG-019 | `test_room.gd` 4 个 `COLOR_*` + 5 块硬编码地形，layout 只 4 字段 | 脚本改读 `layout`（6 色 + 5 段），无 layout 即 `[level] missing_layout`；`test_room_layout.tres` 落 5 段 + 6 色 | headless 只打 `[level] ready name=test_room width=640 pit=48`（与 golden 两键一致） |
| BUG-020 | `acceleration=1350` 的调参快照零引用 | 删除该 `.tres`（删前 grep 确认无加载点） | 判据 B 的 `.tres` 计数 19（不再含它）；DOC 引用已改 |
| BUG-021 | `light` 动画 fps=0 时无条件除法 | 先 `has_animation("light")`，再 `light_fps <= 0.0` → `[level] checkpoint_light_fps_invalid` 并跳过 play/除法 | fps 改 0 探针：`ERROR … fps=0.000` 且不崩；还原后 `[level] checkpoint_light id=1 frames=3 fps=10 dur=0.30s` |
| BUG-022 | M1 交接稿（已退役）:78 写「数值在 .gd」 | 改为「14 值在 `data/player_tuning.tres`，脚本默认全 0」 | DOC=0 |
| BUG-085 | `test_room` 的 pit 是实心块（`y=180,h=16`），`fall_limit=300` → 重生分支不可达 | pit 段改 `Rect2(160,148,48,152)`，只画竖井不建碰撞、`z_index=-1` | 探针把玩家放到 (180,140)：`[level] respawn reason=fell x=24.0` → 落回 `(24.0,148.0)` |

**三类断言（`fix_strategy` H1；2026-11-16 补证 B-2c 补齐）**

| 断言 | 内容（可复跑） |
|---|---|
| 正向 | `py -3.12 tools/check_data_contract.py` → `A 默认值: 10 个资源脚本 / 84 个 @export，豁免 5 条`、`B 必填: 19 个 .tres / 106 个资源块，核 106 个`、`PASS`、exit 0；`--self-test` → `result pass=6 fail=0` exit 0 |
| 反向 | 四例故障注入全红（注入后 `git checkout -- <单文件>` 复原并核对 `git diff --stat` 为空）：`player_tuning.gd` 的 `max_speed` 默认回 `90.0` → `@export max_speed 默认值非空（90.0）`、exit 1；删 `data/player_tuning.tres` 的 `coyote_time` 行 → `缺必填字段 coyote_time`、exit 1；`script = ExtResource("99_missing")` → `悬空（ext_resource 里没有这个 id）`、exit 1（该块不计入，核 105）；`--root` 空目录 → `环境错误`、exit 2 |
| 引用 | 判据实现 `tools/check_data_contract.py`（A = `scripts/resources/*.gd` 的 `@export` 默认值必须空；B = `## @required` 字段必须落盘，写 0 算填）；5 条枚举哨兵 `tools/data_contract_allow.txt`；运行入口 `tools/run_checks.py` CHECKS 第 2 项（8 项之一）；命令块 `docs/bugs.md` §7；工具表 `docs/tools.md` §2.1；`check_doc_refs` exit 0（篇数/脚本/路径数以脚本输出为准） |

## 3.12 B 组补证 B-2b：运行时探针固化（BUG-099，已修 2026-11-16，自 `docs/bugs.md` §3.4b 引用）

**做法**：新增 `tests/data_contract_runtime_test.gd`（172 行）+ `scenes/tests/data_contract_runtime_test.tscn`（6 行），
把 B 组只用过一次的三个运行时探针固化成场景；**不采入 golden**（回归入口在 `docs/bugs.md` §7）。

| 探针 | 覆盖 BUG | 断言（全部读 `data/*.tres` 驱动，不写死坐标） | 实测 detail（2026-11-16 23:5x） |
|---|---|---|---|
| P1 checkpoint_light_guard（5 项） | BUG-021 | 柱子存在 → `light` 存在且 fps>0 → 触发盒由 `prop.trigger_offset/size` 推导 → 把 light speed 压到 0 后**不播放**且存档点仍激活 → 恢复帧率并重进后**真的播放** | `P1_data has_light=true fps=10.000`、`P1_geometry center=(1104.0, 116.0) size=(48.0, 64.0)`、`P1_fps0_skip anim=off checkpoint_count=1`、`P1_fps_ok_play anim=light playing=true`，日志 `[level] checkpoint_light id=1 frames=3 fps=10 dur=0.30s` |
| P2 test_room_pit（3 项） | BUG-019 / BUG-085 | 出生点/坠落线/坑段几何都在 → 从坑中心上方投下必须越过 `fall_limit` → 复位后落点 == 出生点（±1/±2 px） | `P2_layout spawn=(24.0, 148.0) fall_limit=300.0 pit=[P: (160.0, 148.0), S: (48.0, 152.0)]`、`P2_pit_is_hole deepest=300.2`、`P2_respawn back=(24.0, 148.0)`，日志 `[level] respawn reason=fell x=24.0` |
| P3 sprite_frames_parity（4 项） | BUG-018 | `anim_table` 可载 → builder dry-run `ok=true` 且 errors 空 → 层数 == 8 且 == 表内层数 → 每层产物动画名/个数与表一致 | `P3_build_ok ok=true errors=[]`、`P3_layer_count files=8 table=8`、`P3_files_match mismatch=[]` |

**正向**：`godot --headless --path . scenes/tests/data_contract_runtime_test.tscn`（或 `godot_run_headless` 同参数）→ 12 项断言全 `result=PASS`、末行 `[test] data_contract_runtime result fails=0`、**exit 0**。
**反向（改前必红，三例全部实测，注入后立即恢复并 `git diff` 复核为空）**：
1. `data/props/checkpoint_pillar.tres` 的 `fps = 10.0` → `0.0`：exit 1，fails=2（`P1_data fps=0.000`、`P1_fps_ok_play anim=off`）；
2. `data/levels/test_room_layout.tres` 的 pit 段 `kind = "pit"` → `"ground"`：exit 1，fails=3（`P2_layout pit=[P: (0.0, 0.0)…`、`P2_pit_is_hole deepest=148.0`、`P2_respawn back=(0.0, 147.9879)`——实心块把玩家托在 y≈148）；
3. `scripts/levels/graybox_level.gd:521` 的 `if light_fps <= 0.0:` → `if light_fps < 0.0:`（守护被削弱）：exit 1，fails=1（`P1_fps0_skip anim=light`）——正是 BUG-021 的回归签名。
**引用**：`godot` 场景 `scenes/tests/data_contract_runtime_test.tscn`；脚本 `tests/data_contract_runtime_test.gd`；常量 `TABLE_PATH`/`OUT_DIR`/`EXPECTED_LAYERS=8`；`docs/bugs.md` §3.4b（指针）、§7（命令）、§9（寿命）。
**已知预期噪声**：通过时 stderr 恰有 1 行 `ERROR: [level] checkpoint_light_fps_invalid id=1 fps=0.000`（P1 故意制造的退化输入），**不是失败**；多于 1 行或出现其它 ERROR 才算异常。

## 3.13 BUG-100：坑从 kind 的一个值拆成独立字段 hole（已修 2026-11-17）

> 归属偏差：`docs/fix_strategy.md` §6.2 曾把 BUG-100 判给「对话 2」；用户 m01316 要求在本对话修并已落地，§12 已登记勘误。第一轮（2026-11-16）曾用同一方案修完并回档（用户 m01503 要求重做以避免衍生），第一轮补丁留在 `out/bug100_round1_code.patch`（未入库）。

**事实（P3）**：B 组把 `level_segment.kind = "pit"` 加进共享枚举，但只有 `test_room.gd` 把它实现成「洞」；`graybox_level._add_segment` 对任何 kind 都无条件建 `StaticBody2D` + `CollisionShape2D`，换皮时 `_skin_top_texture("pit")` 还回落到 `SKIN_CEILING`。探针原文：`[probe] static_body delta=1 collision_shape delta=1`、`[probe] pit_body pos=(1624.0, 164.0) layer=1 children=2`、`[probe] skin_top_pit_is_ceiling=true`。同批 `debug_pit`/`debug_backdrop` 被门禁要求全局必填却只有 `test_room` 读（L1 为过门禁写了两个永不渲染的色）。

**修法**：① `level_segment.gd` 删掉 `"pit"` 枚举值，新增 `@export var hole: bool = false`——false = 实心 = 旧行为，故天然过判据 A、数据零改写；拆字段而非加枚举值，理由见策略 §11.7 与 `docs/case_bug100_shared_value.md`。② `graybox_level._add_segment(top_left, size, kind, hole)` 首行 `if hole: add_child(_hole_visual(...)); return`（不建 `StaticBody2D`、不换皮），`_hole_visual` 用 `layout.debug_color_for_hole()`、`z_index = PROP_Z`；`_skin_top_texture` 补显式 `"ceiling"` 分支、`_:` 改 `push_warning("[level] unknown_skin_kind kind=%s fallback=ceiling")`。③ `test_room.gd` 判据从 `segment.kind == "pit"` 改 `segment.hole`，坑色改 `debug_color_for_hole()`，并自校验 `debug_backdrop`。④ `level_layout.gd` 的 `debug_pit`/`debug_backdrop` 去掉必填标记，`missing_debug_colors()` 只在布局真含 `hole` 段时才要求 `debug_pit`，`debug_color_for` 删 `"pit"` 分支。⑤ `data/levels/test_room_layout.tres` 坑段改 `kind = "ground"` + `hole = true`。⑥ `data/levels/l1_layout.tres` 删两行永不渲染的 `debug_pit`/`debug_backdrop`。⑦ `tests/data_contract_runtime_test.gd` 新增 P4 六项断言（闭合 G-09），P2 改读 `hole`。

**验收（实测）**：`godot_run_headless` 跑 `scenes/tests/data_contract_runtime_test.tscn` → 18 项断言全 PASS、`[test] data_contract_runtime result fails=0`、exit 0，stderr 恰 1 行预期噪声；P4 数字 `P4_base_solid bodies=2 shapes=15`、`P4_hole_is_hole hole_bodies=1 solid_bodies=2`、`P4_hole_no_shape hole_shapes=14 solid_shapes=15`、`P4_hole_visual want=(0.2, 0.2353, 0.3412, 1.0)`、`P4_hole_no_skin hole_skin=0 hole=0 solid_skin=2 solid=0`。19 场景 headless 重采 19/19 exit 0；`compare_golden` 0 差异（516 指标）；`run_checks` 8 项 PASS + 未验证 1 条（M10 BLOCKED）；`check_doc_refs` exit 0。

| 断言 | 原文（实测） |
|---|---|
| 正向 | 上面「验收」的两段命令与末行；判据自检 `--self-test` → `result pass=7 fail=0` |
| 反向 | 四例注入全红（注入后从快照恢复，`git diff` 复核）：① 删掉 `_add_segment` 的 `if hole:` 分支 → `P4_hole_is_hole FAIL hole_bodies=2 solid_bodies=2`、`P4_hole_no_shape FAIL hole_shapes=15 solid_shapes=15`、`P4_hole_visual FAIL`、`P4_hole_no_skin FAIL`，fails=4；② `test_room` 退回 `kind == "pit"` → `P2_pit_is_hole FAIL deepest=148.0`、`P2_respawn FAIL back=(184.0, 147.9953)`，fails=2；③ 洞色改 `debug_color_for("ground")` → `P4_hole_visual FAIL`，fails=1；④ 洞也走 `_add_skin` → `P4_hole_no_skin FAIL hole_skin=2 hole=0`，fails=1 |
| 引用 | `git grep -n '"pit"'` 在 `scripts/`、`data/`、`tests/` 零命中；坑的实现点 `debug_color_for_hole` 落在 `scripts/resources/level_layout.gd` / `scripts/levels/graybox_level.gd` / `scripts/levels/test_room.gd` / `tests/data_contract_runtime_test.gd`；契约登记 `docs/bugs.md` §9；模式说明 `docs/case_bug100_shared_value.md` |

**勘误 §3.12**：§3.12 反向第 2 例写「pit 段 `kind = "pit"` → `"ground"`」已随 BUG-100 过时——现在坑是 `hole = true`，等价反向注入是**去掉 `hole = true`**。

## 3.14 BUG-101：判据 B 把注释里的 @required 当标记（已修 2026-11-17）

**事实（P4，本批衍生）**：`tools/check_data_contract.py` 的 `scan_script()` 用 `if "@required" in stripped` 判断注释行——在 `level_segment.gd` 的 `hole` 注释里写「本字段不标 @required」后，18 个段块全部报 `缺必填字段 hole`，`FAIL: data_contract 违约 18 项`：文档措辞能改坏门禁。

**修法**：新增 `REQUIRED_MARK_RE = re.compile(r"^##\s+@required(?:$|\s)")`，只认行首标记行；`--self-test` 增 S6 fixture（注释句子里出现 `@required`、该字段又没写进 .tres → 必须 exit 0）。

**验收（实测）**：改前加 S6 → `case=S6 FAIL expect=0 got=1 needle=miss`、`result pass=6 fail=1`、exit 1；改后 `pass=7 fail=0`、exit 0；真仓 `PASS: data_contract 默认值全空 + 必填字段全在 data/*.tres`（A 10 脚本 / 85 @export / 豁免 5；B 19 .tres / 106 块 / 核 106）；真实数据反证：`level_segment.gd` 的 `hole` 注释改回「本字段不标 @required」后真仓仍 PASS。

| 断言 | 原文（实测） |
|---|---|
| 正向 | `py -3.12 tools/check_data_contract.py --self-test` → `[self-test] case=S6 ok`、`result pass=7 fail=0`、exit 0；真仓同命令 → `PASS`、exit 0 |
| 反向 | 保留旧子串匹配时 S6 必红：`case=S6 FAIL expect=0 got=1 needle=miss`、`result pass=6 fail=1`、ST_EXIT=1 |
| 引用 | `git grep -n "@required"` 的标记行都是行首 `## @required`（含 `## @required Rect2() = …` 这种带说明的写法），行内提及（「标 ## @required 的字段…」「加了 @required 后…」）不再算标记；`docs/bugs.md` §9 两处寿命行已写「只认行首」 |

## 3.15 B-2a / B-2b 明细迁出（BUG-097 / BUG-099，自 docs/bugs.md §3.4b 迁入）

（原 §3.4b 内容逐字保留；因 `docs/bugs.md` 非空行上限，2026-11-17 回填 BUG-100/101 时迁出。表里的 `pass=6` 是 B-2a 当时的实测值，BUG-101 加了 S6 后为 `pass=7`。）

> 补的是 `fix_strategy` H2「探针必须沉淀」：B 组的四类故障注入原先都是手敲一次的命令，改完即失。

| 断言 | 原文（实测） |
|---|---|
| 正向 | `py -3.12 tools/check_data_contract.py --self-test` → `[self-test] result pass=6 fail=0`，exit 0；真仓 `py -3.12 tools/check_data_contract.py` → `PASS: data_contract 默认值全空 + 必填字段全在 data/*.tres`，exit 0（A 10 脚本 / 84 @export / 豁免 5；B 19 .tres / 106 块 / 核 106，与修前一致） |
| 反向 | 自检必须抓得住判据被改坏：把副本 `out/dc_mutated.py` 的 `is_empty_default` 改成恒 `True` 后跑 `--self-test` → `case=S1 FAIL expect=1 got=0 needle=miss`、`result pass=5 fail=1`，`MUT_EXIT=1`；改前探针本身是红的：`error: unrecognized arguments: --self-test`，`RED_EXIT=2` |
| 引用 | `git grep -n -- "--self-test"` 的落点分四处：实现与文档段 `tools/check_data_contract.py`；台账 `docs/bugs.md`；`docs/tools.md` 的工具表与命令区；本档案 §3.15。**只写落点不写死行号**（每次编辑都会漂） |

**B-2b 运行时探针（BUG-099）**：`tests/data_contract_runtime_test.gd` + `scenes/tests/data_contract_runtime_test.tscn`，当时 12 项断言（P1 检查点亮灯 fps 守护 / P2 `test_room` 真坑重生 / P3 `anim_table`→SpriteFrames parity），三断言与反向三例原文见 §3.12；BUG-100 之后扩到 18 项（新增 P4 的 6 项）。
运行：`godot --headless --path . scenes/tests/data_contract_runtime_test.tscn` → exit 0；stderr 恰 1 行预期 `ERROR: [level] checkpoint_light_fps_invalid id=1 fps=0.000`（P1 故意的退化输入，非失败）。
