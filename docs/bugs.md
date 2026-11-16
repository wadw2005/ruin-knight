# 现存 BUG 台账（RK-023 收口后 → 批1 门禁可信化已修）

> 用途：供新开对话接手，逐条检查并修复现阶段所有 BUG。
> 初版 2026-11-15 22:50 (+08:00)，基线 HEAD=`5372ca8`；**批1 修订 2026-11-15 23:5x (+08:00)**；**A 组重做复验 2026-11-16 02:0x (+08:00)**（回档 `5372ca8` 后按 9 条硬规则重做，门禁 7 项 + 未验证 1 条）；**D 组修订 2026-11-16 03:0x (+08:00)**（文档对账 BUG-031..036，HEAD=`1ae03a6`）；**D 组复查 2026-11-16 03:3x (+08:00)**（BUG-077..079，见 §3.6b）；**终点体验批次 2026-11-16 20:2x (+08:00)**（BUG-080/081/082/084 修复 + golden 重建 507 指标，基线 HEAD=`c2110d5`，见 §3.10）。
> 本文只登记**事实与证据**，修复方案是建议不是命令；动手前仍按宪法 §7 先给计划。
> 编号约定：初版 B-01..B-10 保留为历史编号，新台账统一用 `BUG-001` 起的四位编号；对应关系见 §2.2。

---

## 0. 开工必读

1. `.github/copilot-instructions.md`（唯一权威规则）与 `AGENTS.md`（入口索引），先读再答规则类问题。
2. `docs/tools.md`（解释器固定写法 + 工具脚本清单 + 常见故障）。
3. 本文 §1 基线 → §2 总表 → 从 P0/P1 起修；§4 是**缺口不是 BUG**，不要当 BUG 改。
4. 解释器固定 `py -3.12`（numpy 2.1.2 / Pillow 11.0.0）；DSH 自带 python 亦可（numpy 2.3.5 / Pillow 12.3.0）。系统 `python` = 3.15.2 **无 numpy**，`tools/check_palette.py` 会打印提示并 exit 2，这是预期行为。
5. Godot 引擎路径已配置：`C:\Users\zhangxian\Downloads\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64.exe`（4.7.2 stable mono）。headless 一律用 `godot_run_headless`，**不要**用 pwsh 直接跑 godot（沙箱会 signal 11）。
6. 不自行 `git commit` / `push`；每条修完按四段汇报（做了什么 / 改了哪些 / 自检日志原文 / 需你验证 + 提交信息）。用户要求**每个大组（A/B/C…）修完停下汇报并给存档点备注**，由用户提交。
7. 修复只改本 BUG 范围的文件；**不要**顺手改资产像素、不要改 `docs/style-bible.md` 阈值（见 §5 红线）；带日期的历史稿（`docs/audit-*.md`、`docs/rk023_audit.md` 正文、`docs/handoff_*.md`）按用户裁定 `Q6=A` **只加勘误节，不改正文**。

---

## 1. 基线（修 BUG 时不得回退）

| 项目 | 当前值（2026-11-16 终点体验批次后实测，与 D 组/A 组重做时数值一致） | 复跑命令 |
|---|---|---|
| 统一自检 | 7 项 PASS，**未验证 1 条（M10 BLOCKED）**，exit 0 | `py -3.12 tools/run_checks.py` |
| 素材规模 | 126 PNG / 126 `.import` | `py -3.12 tools/check_imports.py` |
| 调色板 | bad=0，52 张免描边 | `py -3.12 tools/check_palette.py --strict --quiet` |
| 附录 A | 126 张 0「否」；Q12 126/126；**人工 204 处已签收**（`tools/human_signoff.txt`） | `py -3.12 tools/check_appendix_a.py --quiet` |
| 附录 B | WARN 0；M1–M9 PASS；**M10 BLOCKED**（运行时未接线）；**M11 PASS**（机器判据）；**M12 PASS**（读签核）；M2 石族 0.9531 / M3 E 0.0000 | `py -3.12 tools/check_art_metrics.py --quiet` |
| 60 FPS | `samples=33 fps_min=60 fps_max=60 fps_avg=60.0 goal=true frames=2108` | 窗口跑 `scenes/tests/art_full_test.tscn` |
| headless 回归 | 11 个 `scenes/tests/*.tscn` 全部 exit 0；19 个 `.tscn`（含 8 个关卡/预览场景）冒烟 exit 0 | `godot_run_headless --scene <scene>` |
| 数值回归（golden） | **19 场景 / 507 个指标**与 `tests/golden/scene_metrics.json` 一致（2026-11-16 重建，原 504；新增 `level\|-\|respawns` 与 jump_height 的 `fall_frames`） | `py -3.12 tools/compare_golden.py` |

> 批1 起 `run_checks.py` **能看见** M2/M3 的真实结果（读入库截图 `docs/evidence/rk023_l1_art_320x180.png`），因此上表「7 项 PASS」现在等于「度量也过」，唯一的不确定项被显式标成 M10 BLOCKED。
> D 组（2026-11-16，BUG-031..036）只改 `docs/` 与 `data/anim_table.tres` 的 note 字段，**上表数值全部未变**；护栏 `py -3.12 tools/check_doc_refs.py` 现扫 26 篇文档 / 脚本 246 / 路径 811 / 豁免 27 条，**DOC=0**。
> 终点体验批次（2026-11-16，BUG-080/081/082/084）只改 5 个脚本，`data/` 与 `assets/` 零改动；golden 基线由 504 → **507** 指标（新增 `level|-|respawns` 与 jump_height 的 `fall_frames`，都是本轮日志里本来就有、上一版因抖动没被判稳定的项）。

---

## 2. BUG 总表

### 2.1 A 组：门禁可信化（批1，已全部修复）

| ID | 优先级 | 区域 | 一句话 | 状态 |
|---|---|---|---|---|
| BUG-001 | P1 | 门禁 | `run_checks.py` 不给 `check_art_metrics.py` 传 `--screenshot`；默认截图指 gitignore 的 `out/`；无图时记 PENDING 却仍 PASS → M2/M3 永不 FAIL | ✅ 已修 |
| BUG-002 | P1 | 门禁 | M10/M11 的 `status` 硬编码 `NOT_IMPLEMENTED`，M11 其实已实现（检查点亮起 3f@10fps） | ✅ 已修 |
| BUG-003 | P1 | CI | `.github/workflows/constitution.yml:19` 只跑 `run_checks.py --fast`，附录 B 度量不进 CI | ✅ 已修（重做时补：保留隐藏 `--fast` 只用于给历史命令打印「已删除」说明并 exit 2，不再是静默跳过） |
| BUG-004 | P1 | 门禁 | 宪法自检没有「gameplay 数值只来自 `data/*.tres`」判据（`player_tuning.tres` 空壳能一路绿灯的根因） | ⏳ 移到批2（与数值落盘同批，避免提交点变红） |
| BUG-005 | P1 | 门禁 | 4 个检查在**扫描集为空**时一律 exit 0（fail-open）：`check_palette` / `check_asset_names` / `check_imports` / `check_appendix_a` | ✅ 已修 |
| BUG-006 | P2 | 门禁 | M5「单瓦片 ≤4 色」只按文件名后缀 `_16x16` 认定瓦片，改名即漏检/误检 | ✅ 已修 |
| BUG-007 | P1 | 门禁 | `run_checks.py` 把子检查 exit 2（环境错误）当 FAIL，且聚合只会返回 1，无法区分「不合规」与「跑不起来」 | ✅ 已修 |
| BUG-008 | P1 | 门禁 | `scenes/tests/sprite_frames_build.tscn` 实为**生成器**：跑一次改写 4 个 `data/sprite_frames/*.tres` 并剥掉全部 `uid`（实测 35 行 diff） | ✅ 已修 |
| BUG-009 | P2 | 门禁 | `check_appendix_a.py:432` Q12 打印「len/len」自比，分子分母同源 | ✅ 已修 |
| BUG-010 | P2 | 门禁 | `check_appendix_a.py:247-249` Q7 的 na 名单硬编码 `"moss_crow" in rel.parts` | ✅ 已修 |
| BUG-011 | P2 | 门禁 | `check_constitution.py` 日志格式只要求行内含任意 `[...]`，不校验 `key=value`；`FORBIDDEN_PATHS` 是死代码；`:121-122` 空操作 | ✅ 已修 |
| BUG-012 | P2 | 门禁 | `check_constitution.py` 的 `SCAN_DIRS` 不含 `autoload/` 与 `tools/`；也不检查 autoload 脚本是否注册进 `project.godot` | ✅ 已修 |
| BUG-013 | P2 | 文档 | `docs/tools.md` 大量 `--fast` 口径过期（命令示例、CI 描述、新克隆自证） | ✅ 已修 |

### 2.2 初版编号 B-01..B-10 与新编号对照

| 初版 | 新编号 | 初版 | 新编号 |
|---|---|---|---|
| B-01 | BUG-001 | B-06 | BUG-036（仓库卫生组，批3） |
| B-02 | BUG-002 | B-07 | BUG-037（`scripts/junk.gd`，批3） |
| B-03 | BUG-018 + BUG-041（文档组，批3） | B-08 | BUG-038（`.uid` 缺失，批3） |
| B-04 | BUG-019（文档组，批3） | B-09 | BUG-039（credits 指向 `out/`，批3） |
| B-05 | BUG-003 | B-10 | BUG-040（新克隆冷色图集未实测，批3） |

### 2.3 其余未修（批2/批3）

| 组 | 编号 | 优先级 | 内容（详见 §3.4–§3.7） | 状态 |
|---|---|---|---|---|
| B 数据契约 | BUG-014..022 | P1 | `player_tuning.tres` 14 字段 0 落盘 + 脚本默认值非空；`prop_def.gd` / `level_segment.gd` / `level_zone.gd` 默认值非空；`l1_layout` 缺 4 个灰盒色；`anim_table` 无 boss 条目；`test_room.gd` 硬编码地形；`player_tuning_2026-11-09-*.tres` 残留 | ⏳ 批2 |
| C 运行时 | BUG-023..030 | P1 | 未过存档点掉落重生到 (0,0)；F1 调参面板空指针；`flip_h` 写在 weapon 分支内；相机缺省=L1 尺寸；区域只连 `body_entered`；`feel_overlay` 同帧仍在树；`_checkpoint_count >= id` 忽略回访；检查点 `light` 逻辑帧率除零风险 | ⏳ 批3 |
| D 文档 | BUG-031..036（原记 031..041，重复登记合并为 6 条） | P1/P2 | `credits.md` 生成脚本口径；`docs/tools.md` 只登记 10/34；`audit-2026-11-12.md` 的「单一来源」对 Boss 不成立；`verify_scene.md` 引用不入库的 `out/`；backlog 计数与版本号；`anim_table` 的 GDD 行号漂移 | ✅ 已修（2026-11-16，见 §3.6） |
| F 测试判据 | BUG-076 | P2 | `tests/art_full_test.gd` 的 60FPS 判据取**单次运行的最小采样**（`MIN_FPS=58`），实测出现过 `fps_min=56 … FAIL` 一次、随后两次 `59/60 PASS`——同一提交两次跑结论不同，属采样抖动而非回归 | ⏳ 批3 |
| E 工具 | BUG-042..052 | P2/P3 | `max_white_block` 返回 side 与 docstring 不符；`sprite_frames_builder` FPS 白名单写死且不校验整除；`build_sprite_frames.gd` 与 runner 口径矛盾；`recolor_tiles` 双槽塌一色；`compose_bg_mid.py` 非幂等；`hand_edits.py` 盲写像素；`recover_ctex.py` 硬编码前缀；`tools/__pycache__` 残留；`level_data_check.gd` docstring 过期 | ⏳ 批3 |
| 批1 衍生 | BUG-053..060 + 072..075 | P2 | 见 §3.3（人工签核无机器凭据、M10/M11/M12 悄悄变绿、历史稿口径过期等；053/059 经 git 复核为**初判纠错**，非缺陷；060 是 2026-11-16 复查发现的漏修） | ✅ 已处理 |
| D 组衍生 | BUG-077..079 + 086 | P3 | 见 §3.6b：3 处表格竖线未转义（HEAD 已有，渲染成多列）；`tools.md` 小节重排后 `bugs.md` 两处仍指 §2.1；`tools.md` §2.1 标题称「必须全绿」但含需手动采集的 `compare_golden` | ✅ 已修（2026-11-16） |
| G 渲染/终点 | BUG-080..085 | P2/P3 | 见 §3.10：道具/检查点/终点门 z 序盖住玩家、通关后掉坑软锁、`jump_meter` 注释标签过期、关卡脚本用 `[player]` 打掉落重生、相机抖动期非整数像素、`test_room`/`feel_test` 重生分支不可达 | 080/081/082/084 ✅，083/085 ⏳ |

---

## 3. 逐条详情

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

### 3.4 B 组：数据契约（批2，未修）

| ID | 事实 |
|---|---|
| BUG-014 | `data/player_tuning.tres` 全文只有 `[resource] script = ExtResource("1_tuning")`，14 个字段 0 落盘；数值在 `scripts/resources/player_tuning.gd:9-41` 的默认值（max_speed 90 / acceleration 900 / friction 1200 / air_acceleration 700 / max_fall_speed 420 / jump_height 56 / time_to_apex 0.35 / fall_gravity_multiplier 1.6 / coyote_time 0.10 / jump_buffer_time 0.10 / corner_correction 3.0 / denial_reason_grace 0.08 / block_enter_delay 0.06 / block_move_mult 0.35）→ 违反宪法 §5 两条（数值只来自 data、默认值留空） |
| BUG-015 | `scripts/resources/prop_def.gd:24-34` 默认值非空（frames=1 / frame_size=16×16 / fps=10.0 / idle_fps=1.0 / debug_color 白），`data/props/goal_gate.tres` 靠默认值才跑 |
| BUG-016 | `scripts/resources/level_segment.gd:6` `Rect2(0,0,16,16)`、`level_zone.gd:9` `Rect2(0,0,320,0)` 默认值非空 |
| BUG-017 | `data/levels/l1_layout.tres` 8/12 字段，缺 `debug_ground/debug_step/debug_platform/debug_ceiling`（兜底在 `level_layout.gd:21-24`） |
| BUG-018 | `data/anim_table.tres` 41 条里**没有 boss**（boss 8 条动画 4/4/5/6/4/4/8/8 = 43 帧内联在 `data/sprite_frames/boss_body_frames.tres:201/218/238/261/278/295/324/353`）→ Boss 的 SpriteFrames 无法由生成器重建，帧尺寸 64×64 / offset.y=-32 无权威记录 |
| BUG-019 | `scripts/levels/test_room.gd:9-20` 仍 4 个 `COLOR_*` 常量 + 5 块硬编码地形；`data/levels/test_room_layout.tres` 只有 4 个字段 |
| BUG-020 | `data/player_tuning_2026-11-09-22-00-53.tres`（acceleration=1350.0）是调参面板快照残留，零引用 |
| BUG-021 | `scripts/levels/graybox_level.gd:482-485`：`light_fps` 若按宪法 §5 留 0，`_build_checkpoint_frames` 会除 0 |
| BUG-022 | `docs/m1_handoff.md:78` 如实写「数值在 .gd」，与宪法 §5 冲突而未标记——批2 落盘后一并回填 |

### 3.5 C 组：运行时（批3，未修）

| ID | 事实 | 实测 |
|---|---|---|
| BUG-023 | `scripts/levels/graybox_level.gd:48` `var _checkpoint_position := Vector2.ZERO`，`:73` 只把玩家放到 `layout.player_spawn`，**从不初始化重生点** | 实机：未过首个存档点掉到 (600,400) → 重生到 **(0, 0.4)** |
| BUG-024 | `scripts/ui/tuning_panel.gd:81` `_panel.visible = not _panel.visible` 未判空，而 `:50/:54` 提前 return 使 `_panel` 恒 null | F1 必崩（静态判定） |
| BUG-025 | `scripts/player/player.gd:183-188` `_body_sprite.flip_h = _facing_left` 写在 `weapon_sprite` 非空分支内 → 武器层缺资源时朝向永不翻转 | 静态 |
| BUG-026 | `scripts/camera/follow_camera.gd:17-19` 缺省 `room_width=3200 / room_height=180` 与 L1 相同 → 忘注入时静默套用 L1 尺寸 | 静态 |
| BUG-027 | `graybox_level.gd:283` 只连 `body_entered`，无 `body_exited`，`_active_zone` 永不清零 → 回头再进同一区域不重打 `zone_enter` | 实机 E/F |
| BUG-028 | `scripts/ui/feel_overlay.gd:22-26` 非 debug build 时 `queue_free()` 后当帧仍在树中（可能被访问） | 静态 |
| BUG-029 | `graybox_level.gd:473-475` `if _checkpoint_count >= id: return` → 先碰 2 号再回头碰 1 号被静默忽略（依赖 id 单调） | 实机 E |
| BUG-030 | `tests/` 复制第二份设计数值（`jump_height_test.gd:6` DESIGN_HEIGHT=56.0；`movement_test.gd:90/130/131/133`、`l1_traversal_test.gd:45`）+ 物理帧内 `child.free()` | 静态 |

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

### 3.7 E 组：工具（批3，未修）

- `check_art_metrics.py` `max_white_block` 按像素数选 best 却返回 side（与 docstring「最长边」不符）。
- `sprite_frames_builder.gd` `FPS_ALLOWED=[4,6,8,10,12]` 写死、帧数不校验整除。
- `build_sprite_frames.gd:5` 教 `--script` 方式，`build_sprite_frames_runner.gd:4` 明写该方式在 4.7 会卡住 —— 互相矛盾。
- `recolor_tiles.py:37-43` `SLOT_MAP` 把 `0xE8B796` 与 `0xEAD4AA` 都映射到 `0xC0CBDC`（双槽塌一色）；`--check` 用 PIL 重编码比 md5（Pillow 版本敏感）。
- `tools/bg_gen/compose_bg_mid.py:120` 以已入库成品为底板再叠（非幂等）；`hand_edits.py` 盲写像素无断言；`recover_ctex.py:1,6` 读 `.godot/imported` 且硬编码前缀 `20261114`。
- `tools/__pycache__/check_background.cpython-312.pyc` 残留（`check_background.py` 已不存在）；`graybox_dump.gd:19` 默认写 `res://out/`；`level_data_check.gd:2` docstring 仍称「与权威表逐行比对」但实现只 load+print。

---

### 3.8 F 组：测试判据（批3，未修）

#### BUG-076 60FPS 判据抗抖动不足

**事实**：`tests/art_full_test.gd:8` docstring 写「取最小采样值 fps_min >= MIN_FPS(58)」，`:15 const MIN_FPS: int = 58`，`:90 var ok: bool = fps_min >= MIN_FPS and goal`。同一提交三次 headless 实跑：`fps_min=56 / FAIL`、`fps_min=59 / PASS`、`fps_min=60 / PASS`——首次 FAIL 时 `goal=true`、`frames=2108` 均正常，属采样抖动（headless 与桌面窗口调度差异）。该条在 2026-11-16 批2 复查中记录过（曾编号 BUG-070），批2 回档后台账丢失，本条为重新登记。

**风险**：判据本身没错，但「单次最小值」把噪声当回归；M3 起战斗帧率更容易打脸，容易误判为代码回归。

**建议修法（待批3 定）**：改为「重试 3 次取最好一次」或「fps_min >= 56 且 fps_avg >= 59.5」，并把采样窗口写进 docstring；`scenes/tests/scene_contract_test.tscn` 一类的快检场景不受影响。

---

## 3.9 修复纪律（2026-11-16 立，修任何 BUG 前先读）

上一轮 A 组修完 13 条，又冒出 5 条尾巴（BUG-060/072/073/074/075）。它们**没有一条是运行时回归**，
全是「改了 A、忘了同步引用 A 的 B」。所以纪律围绕两件事：**先钉基准**、**改完自证**。

1. **先登记，再动手**。新发现一律先写进本文件（编号 + 复现命令 + 证据），不许边发现边顺手改。
2. **判是否阻断**。会挡住当前批次验收的才插队；否则并入下一批，不打断正在做的事。
3. **探针先红后绿**。每条 BUG 先写一个能复现的探针/命令（改前必须失败），改完同一探针必须通过；
   没有探针的条目不许改。
4. **改路径 / 删参数 / 改默认值 → 全仓 grep 旧写法**。这三类最容易留尾巴。
5. **两道护栏都要过**：
   - `py -3.12 tools/run_checks.py`（7 项，含阈值）→ 必须 exit 0；
   - `py -3.12 tools/check_doc_refs.py`（脚本/参数/路径引用）→ 必须 exit 0；
   - 数值回归：重采日志后 `py -3.12 tools/compare_golden.py` → 必须与 `tests/golden/scene_metrics.json` 一致
     （19 场景 / 507 指标；采集流程见 `docs/tools.md` §2.4）。
6. **一批一存档点**。一批改动 → 汇报 + commit message → 用户提交；出问题整批 `git revert`，
   不带病继续修下一条。
7. **不顺手重构**。修 A 组不动 B 组文件；发现别的 BUG 只登记，不改。

护栏本身的三条约束：

- `tools/check_doc_refs.py` 的豁免必须写进 `tools/doc_refs_allow.txt` 并注明理由（历史稿 Q6=A 正文不改 /
  M3 才建 / 故障注入示例），不许为了变绿而改检查逻辑。
- golden 基线只在**全绿状态**下重建（先门禁 exit 0、再 11 场景 exit 0），重建后必须复核 diff 无「意外新增指标」。
- 门禁项数以 `tools/run_checks.py` 为准（当前 7 项）；`check_doc_refs.py` 是 CI 第二步，**不计入 7 项**，
  历史记录（`docs/rk023_audit.md` 的「7 项 PASS」）不回改。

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

#### BUG-083 相机抖动期非整数像素（P3，等 M3）

`scripts/camera/follow_camera.gd:51` `global_position = Vector2(_center_x, room_height * 0.5).round() + shake_offset` —— 先 `round()` 再加抖动，抖动期是非整数像素，违背同函数注释「整数对齐避免半像素闪烁（GDD §2.6 P0）」。当前 `shake_offset` 无写入者（要 M3 受击/重击才写），**等 M3 实装抖动时一起改**（改成 `(... + shake_offset).round()` 并补断言）。

#### BUG-085 test_room / feel_test 重生分支不可达（P3，并入批2）

`test_room` 的 pit（`Rect2(160,180,48,16)`）是实心块、`feel_test` 的坑底是 `GROUND_TOP + TILE` 实心块，玩家最远只到 y≈176/180，而两者 `fall_limit=300` → 重生分支永不执行（死代码 + `[level] respawn` 永不出现）。与 BUG-019（`test_room` 读 layout 数据化）同一处，避免改两次，**并入批2**。

**本批复验（2026-11-16 20:2x）**：`py -3.12 tools/run_checks.py --quiet` → 7 项 PASS + 未验证 1 条（M10 BLOCKED）+ **EXIT=0**；`py -3.12 tools/check_doc_refs.py --quiet` → **DOC=0**；golden 重建后 `py -3.12 tools/compare_golden.py --logs out/logs2` → `PASS: 19 个场景 / 507 个指标与基线一致` **GOLD=0**；19 个 `.tscn` headless 冒烟全 exit 0（`art_full_test` 首跑碰到 BUG-076 的既有抖动 `fps_min=57`，重跑 `fps_min=60` PASS，与本次改动无关）。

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
10. 检查点重生点 = `(x - trigger_offset.x, floor_y)`（左偏 24px）是**迁移自原字面量、行为未变的有意设计**（`docs/handoff_graybox_tres.md:221` GX-06），不是 bug。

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
2. ~~**G 组渲染/终点体验（BUG-080/081/082/084）**~~ ✅ 2026-11-16 已修，见 §3.10（用户裁定 BUG-081 走方案1「通关即锁 + 结算」）；**BUG-083 等 M3 实装相机抖动时一起改**，**BUG-085 并入第 3 步的 B 组**（与 BUG-019 同改 `test_room`）。
3. **B 组数据契约 + BUG-004 宪法判据**：先给 `player_tuning.tres` 落 14 个值（用户已裁定），再清 `prop_def`/`level_segment`/`level_zone` 默认值、补 `l1_layout` 6 个 debug 色、把 Boss 43 帧补进 `anim_table`（同时扩 `anim_contract_test` 的 `KNOWN_LAYERS`/`SCENE_GUARDS`）、重写 `test_room` 读 layout、删 `player_tuning_2026-11-09-*.tres`；**最后**加「数值只来自 data/*.tres」判据，保证提交点全绿。
4. **F 测试判据（BUG-076）**：`tests/art_full_test.gd` 的 60FPS 判据由「单次最小采样」改为抗抖动（如取 P5 或要求连续 N 采样达标），并同步 `docs/verify_scene.md` 口径。
5. **E 工具（BUG-042..052）**：`max_white_block` 语义、`sprite_frames_builder` 帧数整除校验、`build_sprite_frames.gd` 与 runner 口径、`recolor_tiles` 双槽、生成器幂等与硬编码、`__pycache__` 残留清理。
6. **C 组运行时（BUG-023..030）**：BUG-023 重生点 → BUG-024 F1 崩溃 → BUG-025 朝向 → BUG-026 相机缺省 → BUG-027 区域退出 → BUG-029 检查点顺序 → BUG-028/030；每条先 headless 复现再改。
7. 每批之后跑 `py -3.12 tools/run_checks.py`（要求 exit 0 + 未验证项已登记）+ `tools/check_doc_refs.py` + `tools/compare_golden.py` + 11 个 headless 回归 + 必要实机确认；回填本台账后**停下汇报并给 commit message**，由用户提交。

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
#   （该判据取单次最小采样，偶发 fps_min=57/58 属既有抖动 BUG-076，重跑一次即可确认）

# L1 实机通关（需窗口，走 godot_run_project + eval）
#   把玩家传到 x=3150 → 期望 [level] goal_settled respawns=0、控制锁住、出现 TEMPLE CLEARED 结算
#   再把玩家丢到 (600,400) → 期望回到 (3150,148)，[level] settle_guard x=3150，respawn_count 不涨

# 11 个 headless 回归（feel_test 必须 --quit-after 120）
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
- D 组修完后的**读文档顺序**：`docs/tools.md` §2 三段（门禁 10 / 工作流 8 / 美术生成器 16 个全登记，不再凭记忆猜脚本）+ §2.4 护栏用法；`docs/credits.md` §0 口径（`tools/` 已入库可复跑 vs `out/` 未入库不可复跑）+ §3 带日期复核记录不回改；历史稿看 `docs/audit-2026-11-12.md` 的勘误 E1/E2 与 `docs/rk023_audit.md` §7 E1–E5。
- 资产像素本身没有已知坏图（126 张全过附录 A 机器项）；剩余问题集中在数据契约（B）、测试判据（F）、工具（E）与运行时逻辑（C）。
- 若新对话修复了本文任一条，请同步更新对应行（加「已修 + 提交号 + 日期」），避免台账再次变成假话。
