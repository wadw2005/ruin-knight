# B 组数据契约修复计划（可独立执行）

> **本计划第一条纪律：严禁伪造数据。** 每一步只写实测输出；没做完的写「未做」，
> 不许用「应该是」「预计通过」代替命令结果。汇报里出现没跑过的数字，按事故处理。

> **勘误（2026-11-27）**：文中「限 260」「≤260 非空行」「未修 ≤15 行」等数字**已作废**，一律以 `docs/bugs.md` 文件头「本文的写法」为准（2026-11-27 放宽）；本文是已完成的执行记录，正文不回溯修改。
> **性质（2026-11-29 标注）**：方案存档——B 组已落地并提交（`1b40afa` + 补证 `8b533d5`），勿据本文重新开工；状态以 `docs/bugs.md` §2 为准。

> 配套台账：`docs/bugs.md`（状态与编号以此为准）；本文件只写「怎么修、怎么验」。
> 两者冲突时以 `docs/bugs.md` §5 裁定与红线为准。

> **2026-11-16 23:0x 状态**：B 组已由另一对话按本计划落地（工作区未提交）——`run_checks` 8 项 PASS、
> 数据契约 106 个资源块全绿、golden 516。**本文件自此为方案存档**：重跑或返工时先按 §1 复跑核实，
> 数字以当时实测为准（本文件里的 7 项 / 507 是出具时状态）。


---

## 1. 前置状态（2026-11-16 22:05 实测，开工前先复跑确认没变）

| 项 | 实测值 | 复跑命令 |
|---|---|---|
| HEAD | `137fb1a docs(rk023): 台账压缩 + §9 机制寿命表 + 文档结构三类新判据` | `git log --oneline -1` |
| 工作区 | 只应有 `M tools/doc_refs_allow.txt`（2 行「规划中」豁免，本计划收尾要删）+ `?? docs/b_group_rerun_notes.md` | `git status --porcelain -uall` |
| 门禁 | **7 项 PASS**（constitution / asset_names / imports / palette / art_source / appendix_a / art_metrics）+ 未验证 1 条（M10 BLOCKED）+ **exit 0** | `py -3.12 tools/run_checks.py` |
| 文档自检 | DOC=0（篇数以脚本输出为准） | `py -3.12 tools/check_doc_refs.py --quiet` |
| 数值回归 | 19 场景 / **507** 指标一致 | `py -3.12 tools/compare_golden.py` |
| 回档备份 | `out/backup_before_b_rerun/`（`batch2_diff.patch` 191 444 B + 两个新脚本 + 4 份 docs 副本） | `Get-ChildItem out/backup_before_b_rerun` |
| 解释器 | `py -3.12`（系统 python 3.15 无 numpy） | — |
| Godot | `C:\Users\zhangxian\Downloads\Godot_v4.7.2-stable_mono_win64\...\Godot_v4.7.2-stable_mono_win64.exe`；`godot_*` 的 project_path **必须绝对路径**（传 `.` 只打横幅后挂死） | — |

已由用户裁定、本计划直接执行（不再问）：

1. **BUG-085 本批修**（pit 改真坑）。
2. **`level_layout` 新增 `debug_pit` / `debug_backdrop` 两个字段**（否则 test_room 的坑色/背景色无处可放，删不掉 `COLOR_*`）。
3. **提交一笔**（S1 判据 + S2/S3 数据 + S6 test_room 互锁，拆开任一笔都过不了门禁）。

---

## 2. 缺陷清单（回档后逐条实测，行号为 2026-11-16 实测值）

| ID | P | 实测事实 |
|---|---|---|
| BUG-004 | P1 | 宪法自检无「gameplay 数值只来自 `data/*.tres`」判据：`tools/check_constitution.py` 的 10 条判据里没有这一项，A 组门禁全绿也发现不了空壳资源 |
| BUG-014 | P1 | `scripts/resources/player_tuning.gd:9-41` 14 个 `@export` 全带非零默认；`data/player_tuning.tres` 全文 6 行，只有 `script`（引用方 6 处） |
| BUG-015 | P1 | `scripts/resources/prop_def.gd:24-36` 默认值非空：`frames=1` / `frame_size=16×16` / `fps=10.0` / `idle_fps=1.0` / `debug_color` 白 / `debug_color_on` 白；无 `missing_fields()`；`graybox_level.gd:664-672` 只告警 `debug_color` 白。`data/props/goal_gate.tres` 只写 8 字段（引用方 11 处） |
| BUG-016 | P2 | `level_segment.gd:6` `Rect2(0,0,16,16)`；`level_zone.gd:9` `Rect2(0,0,320,0)` |
| BUG-017 | P2 | `data/levels/l1_layout.tres:174-183` 只有 8 个字段，缺 4 个 debug 色（兜底在 `level_layout.gd:21-24`：4E5B6E / 6B7A8F / 8B9BB4 / 2F3542） |
| BUG-018 | P1 | `data/anim_table.tres` 41 条 `[sub_resource]`、`boss` 命中 0；Boss 8 条动画 speed 内联在 `data/sprite_frames/boss_body_frames.tres:201/218/238/261/278/295/324/353`，43 帧 = 4/4/5/6/4/4/8/8 |
| BUG-019 | P1 | `scripts/levels/test_room.gd:9-20` 4 个 `COLOR_*` + 5 块 `BLOCKS`；`data/levels/test_room_layout.tres` 只有 5 键（640 / 180 / (24,148) / 300） |
| BUG-020 | P3 | 调参面板留下的 `player_tuning_2026-11-09` 快照（`acceleration=1350`）零引用残留（已按 S3 删除） |
| BUG-021 | P1 | `graybox_level.gd:512-517`：`play("light")` 后有 `has_animation` 判断，但随后无条件 `get_frame_count/get_animation_speed` 且 `float(count)/light_fps` → fps=0 除零 |
| BUG-022 | P2 | `m1_handoff（已退役）:77-78`：:77 说数值来自 `@export tuning`，:78 写「数值在 .gd」 |
| BUG-085 | P3 | `test_room.gd` 的 pit 块 `{"x":160,"y":180,"w":48,"h":16}` 是**实心块**，`fall_limit=300` → 重生分支不可达（死代码 + 日志永不出现） |

合计 11 条（BUG-085 并入 BUG-019 同处施工，编号仍单独保留）。

---

## 3. 字段映射表（本次必须做，上一轮就是缺这张表才返工）

> 规矩：计划里凡出现「搬进 .tres / 数据化 / 删常量」，必须给出「现有字面量 → 目标字段」映射；
> 缺字段的先在计划里点名新增，不许留到施工时才发现。

### 3.1 `player_tuning`（14 字段，值原样搬，不改玩法）

| 字段 | 值 | 单位/含义 |
|---|---|---|
| `max_speed` | 90.0 | px/s |
| `acceleration` | 900.0 | px/s² |
| `friction` | 1200.0 | px/s² |
| `air_acceleration` | 700.0 | px/s² |
| `max_fall_speed` | 420.0 | px/s |
| `jump_height` | 56.0 | px |
| `time_to_apex` | 0.35 | s |
| `fall_gravity_multiplier` | 1.6 | 倍 |
| `coyote_time` | 0.10 | s |
| `jump_buffer_time` | 0.10 | s |
| `corner_correction` | 3.0 | px |
| `denial_reason_grace` | 0.08 | s |
| `block_enter_delay` | 0.06 | s |
| `block_move_mult` | 0.35 | 倍 |

脚本侧：14 个默认值改 `0.0`，每字段上方独立一行 `## @required`；新增
`const FIELDS: Array[String] = [...]` 与 `func missing_fields() -> PackedStringArray`。
**注意**：GDScript 的 `const` 不能包类型构造器（写 `PackedStringArray([...])` 会 Parse Error），
必须用 `Array[String]`。

### 3.2 `prop_def`（默认值清零 + 按 behavior 必填）

| 字段 | 现默认 | 改为 | 必填条件 |
|---|---|---|---|
| `frames` | 1 | 0 | `checkpoint`（条带） |
| `frame_size` | 16×16 | `Vector2i.ZERO` | `checkpoint` |
| `fps` | 10.0 | 0.0 | `checkpoint` |
| `idle_fps` | 1.0 | 0.0 | `checkpoint` |
| `debug_color` | 白 | `Color(0,0,0,0)` | 灰盒（`art_skin=false`）时 |
| `debug_color_on` | 白 | `Color(0,0,0,0)` | `checkpoint` |
| `behavior` | `"none"` | 不改（枚举哨兵，进白名单） | — |
| `texture` / `trigger_size` / `trigger_offset` / `sprite_frames` / `default_anim` | 已空 | 不改 | 按 behavior，见 `missing_fields()` |

新增 `missing_fields() -> PackedStringArray`：

- `character`：`sprite_frames`、`default_anim` 非空；
- `checkpoint`：`texture`、`frames`、`frame_size`、`fps`、`idle_fps`、`trigger_size`；
- `goal`：`texture`、`trigger_size`；
- 其余：`texture`；
- 末尾再判 `fps < 0` / `idle_fps < 0` 追加带字段名的错误。

### 3.3 `level_segment` / `level_zone`

| 字段 | 现默认 | 改为 | 备注 |
|---|---|---|---|
| `level_segment.rect` | `Rect2(0,0,16,16)` | `Rect2()` | 标 `## @required` |
| `level_segment.kind` | `"ground"` | 不改 | 枚举扩为 `ground/step/platform/ceiling/pit` |
| `level_zone.rect` | `Rect2(0,0,320,0)` | `Rect2()` | 标 `## @required` |
| `level_zone.zone_name` | `""` | 不改 | 标 `## @required` |

### 3.4 `level_layout`（4 色清零 + 新增 2 字段）

| 字段 | 现默认 | 改为 | 备注 |
|---|---|---|---|
| `debug_ground` | 4e5b6e | `Color(0,0,0,0)` | `## @required` |
| `debug_step` | 6b7a8f | 同上 | `## @required` |
| `debug_platform` | 8b9bb4 | 同上 | `## @required` |
| `debug_ceiling` | 2f3542 | 同上 | `## @required` |
| `debug_pit` | **新增** | `Color(0,0,0,0)` | `## @required`；`debug_color_for("pit")` 分支 |
| `debug_backdrop` | **新增** | `Color(0,0,0,0)` | `## @required`；关卡背景色（`test_room` 用） |
| `tile_palette` | `"warm"` | 不改（哨兵，白名单） | **但必须先改 :28 注释**「缺省 warm」——加了 `@required` 后注释自相矛盾（上一轮 BUG-092） |

新增 `missing_debug_colors() -> PackedStringArray`（判 `.a <= 0.0`），由 `graybox_level._config_ok`
在 `art_skin == false` 时调用。

### 3.5 `l1_layout.tres`（补 6 色，值与脚本旧默认逐位一致）

| 键 | 值（Color 浮点） | 来源 |
|---|---|---|
| `debug_ground` | `Color(0.305882, 0.356863, 0.431373, 1)` | 旧默认 4E5B6E |
| `debug_step` | `Color(0.419608, 0.478431, 0.560784, 1)` | 旧默认 6B7A8F |
| `debug_platform` | `Color(0.545098, 0.607843, 0.705882, 1)` | 旧默认 8B9BB4 |
| `debug_ceiling` | `Color(0.184314, 0.207843, 0.258824, 1)` | 旧默认 2F3542 |
| `debug_pit` | `Color(0.2, 0.235294, 0.341176, 1)` | 333C57（L1 无 pit 段，只为满足必填） |
| `debug_backdrop` | `Color(0.101961, 0.109804, 0.172549, 1)` | 1A1C2C（同上） |

### 3.6 `test_room`：常量与块 → 段/字段（BUG-019 + BUG-085）

| 现有 | 值 | 目标 |
|---|---|---|
| `COLOR_BACKDROP` | 1a1c2c | `layout.debug_backdrop` |
| `COLOR_GROUND` | 4e5b6e | `layout.debug_color_for("ground")` |
| `COLOR_STEP` | 6b7a8f | `layout.debug_color_for("step")` |
| `COLOR_PIT` | 333c57 | `layout.debug_color_for("pit")` |
| `BLOCKS[0]` ground | 0,148,160,16 | `Rect2(0, 148, 160, 16)` |
| `BLOCKS[1]` pit | 160,180,48,16（实心） | **`Rect2(160, 148, 48, 152)`**：无碰撞、深色竖井、`z_index=-1`；玩家落到 `fall_limit=300` 触发重生 |
| `BLOCKS[2]` ground | 208,148,432,16 | `Rect2(208, 148, 432, 16)` |
| `BLOCKS[3]` step | 256,132,64,16 | `Rect2(256, 132, 64, 16)` |
| `BLOCKS[4]` step | 320,116,64,32 | `Rect2(320, 116, 64, 32)` |

`test_room_layout.tres` 补齐：5 段 + `level_width=640` / `room_height=180` / `player_spawn=(24,148)` /
`fall_limit=300` / `tile_palette="warm"` + 6 色。

**输出契约**（golden 已存在，不许改字面量）：
`[level] ready name=test_room width=640 pit=48` → 键 `level|name=test_room|width`、`level|name=test_room|pit`。

---

## 4. 施工步骤（每步先红后绿，失败即回滚该步）

### S0 基线冻结（不动文件）

1. 复跑 §1 三条（run_checks / check_doc_refs / compare_golden），把输出原文贴进对话记录。
2. `git diff > out/backup_b_before.patch`（当前工作区只剩 allowlist 2 行，patch 很小）。
3. 备份 `tests/golden/scene_metrics.json`、`data/player_tuning.tres`、`data/levels/*.tres`、`data/props/*.tres` 到 `out/backup_b_data/`。
4. 记录 507 指标里与本次相关的键：`level|name=test_room|pit`、`level|name=test_room|width`、`level|-|respawns`。

### S1 新增数据契约判据（只加检查，不改数据）

**新增脚本** `tools/check_data_contract.py`（单文件、无三方依赖；S1 实交 248 行。补证 B-2a 追加 `--self-test` 后实测 322 行，上限随之上调到 340）：

- **判据 A**：扫 `scripts/resources/*.gd` 的 `@export` 默认值，非空即 FAIL。枚举哨兵白名单
  （写进同目录 `data_contract_allow.txt`）：`prop_def.behavior="none"`、`anim_entry.layer="body"`、
  `anim_entry.anchor="feet"`、`level_segment.kind="ground"`、`level_layout.tile_palette="warm"`。
- **判据 B**：扫 `data/**/*.tres` 的 `[sub_resource]`/`[resource]` 块，按 `script = ExtResource("id")`
  映射脚本，核标了 `## @required` 的字段「存在且已写」——**允许写 0**（上一轮用 `is_empty` 判 0 违规，是 BUG-069）。
- **两条硬要求**（上一轮返工点）：
  1. 解析 `ext_resource` 的 id 必须匹配**前导空格的** ` id="`，否则 `uid="...id="...` 子串会把 uid 当 id（当时导致「检查 0 块却 PASS」）；
  2. 悬空 `script` 引用必须 FAIL，**不许 `continue`**；某资源脚本一个 `## @required` 都没有也 FAIL（防判据 B 空转）。
- 空集 exit 2；`--root` / `--quiet` / `--json`。
- 接入 `tools/run_checks.py` 的 `CHECKS`，位置在 `constitution` 之后 → **7 项变 8 项**。

**同一笔必须改完的「7 项」口径（8 处）**：`docs/bugs.md:24/33/166/179/311`、`docs/tools.md:109/157/194`；
再在 `docs/bugs.md` §9 登记 `check_data_contract.py` 与 `data_contract_allow.txt`（寿命「永久」，项数上限 10）。

**验收（S1 结束时是红的，属预期）**：`py -3.12 tools/check_data_contract.py` 必须 FAIL 并列出
11 个资源脚本里非空默认值（数量以实测为准，不许先写死数字）。

### S2 资源脚本默认值清零 + `## @required` + `missing_fields()`

改：`player_tuning.gd`、`prop_def.gd`、`level_segment.gd`、`level_zone.gd`、`level_layout.gd`
（以及 `attack_step.gd` / `weapon_data.gd` / `anim_entry.gd` / `anim_table.gd` / `prop_placement.gd`
的标记：这些本就已经是空默认，但**必须补标记**，否则判据 B 覆盖不到——上一轮就是这么漏的）。
调用方同步：`graybox_level._config_ok`（灰盒时校验 debug 色）、`_check_prop_data`（改用 `missing_fields()`）。

**验收**：`check_data_contract` 判据 A 转绿；判据 B 因数据未落盘仍红（列出缺字段），这是预期中间态。

### S3 数据落盘（数值原样搬）

`data/player_tuning.tres` 14 值；`data/levels/l1_layout.tres` 6 色；
`data/levels/test_room_layout.tres` 5 段 + 6 色（**先写 .tres，脚本还读 BLOCKS，场景不崩**）；
6 个 `data/props/*.tres` 按 `missing_fields()` 逐字段补齐；删 `data/` 下那份 `player_tuning_2026-11-09` 调参快照（BUG-020）。

**验收**：`check_data_contract` 判据 A+B 全绿（块数写实测值）；`godot_run_headless --scene scenes/levels/l1_graybox.tscn --quit-after 60` 无 ERROR；
`tuning_panel` 14 个滑块初值 == `.tres` 值（F1 实机或探针打印）。

### S4 BUG-021 守卫

`graybox_level.gd` 点亮分支：取 `light_fps` 前判 `has_animation("light")`；`light_fps <= 0.0` →
`push_error("[level] checkpoint_light_fps_invalid id=%d fps=%.3f")` + 跳过动画，**不做除法**。

**验收**：探针把 `checkpoint_pillar.tres` 的 `fps` 临时改 0 → 打印错误且场景 exit 0 不崩；还原后正常。

### S5 Boss 补进 `anim_table`（16 条）

- body 8 条：`boss_<state>_sheet_<n>f_64x64.png`，`frame_size=(64,64)`、`offset=(0,-32)`、`fps` = 6/8/10/10/12/10/6/6（idle/walk/sweep/stomp/leap/throw/phase_shift/death），`loop` = idle/walk true，其余 false；
- weapon 8 条：`weapon_enemy_boss_<state>_sheet_<n>f_192x64.png`，`frame_size=(192,64)`、`offset=(0,-32)`；
- 帧数 4/4/5/6/4/4/8/8；note 写 GDD §9.2:663-670；
- `tests/anim_contract_test.gd` 的 `KNOWN_LAYERS` 补 `boss/body`、`boss/weapon`，`SCENE_GUARDS` 补 `scenes/enemies/boss.tscn`（节点名 `Body`/`Weapon`）。

**验收**：`sprite_frames_build` dry-run 打印 `files=8`（含 boss 两组）；写盘重建后逐动画签名 `diffs=0`，
随后 `git checkout -- data/sprite_frames/` 还原，`git status` 对该目录无输出；`anim_contract_test` `fails=0`。

### S6 `test_room` 数据化 + BUG-085

重写 `test_room.gd`：删 4 个 `COLOR_*` 与 `BLOCKS`；读 `layout.segments`；`layout == null` →
`push_error("[level] missing_layout name=test_room")`；保留相机注入与 `[level] ready ... pit=48`；
pit 段只画竖井不建碰撞；保留 `[level] respawn reason=fell x=%.1f`。
**绘制坑**（上一轮踩过）：多边形用父节点局部坐标，父节点已 `position = center` 时不要再设一次 `position`，否则画到 2×center。

**验收**：`godot_run_headless --scene scenes/levels/test_room.tscn --quit-after 60` → `[level] ready name=test_room width=640 pit=48`；
实机把玩家放到 (180,140) → 日志 `[level] respawn reason=fell x=24.0` 且回到 (24,148)；
golden 的 `level|name=test_room|pit/width` 两键不变。

### S7 台账与文档回填（先量后写）

- `docs/bugs.md`：§2.1 删 11 行；§2.2 加一行（含提交号，提交后再填）；§3.4 换成「事实/修法/验收」表；
  §3.10 的 BUG-085 段标已修；§3.9 与 §1 的「7 项」全部改 8 并加 data_contract 行；§9 加 3 行寿命。
  写完先数非空行（现 183，限 260）。
- `m1_handoff（已退役）:77-78`：改成「权威数值在 `data/player_tuning.tres`（14 字段全名单）；脚本默认 0，
  `missing_fields()` 检出，`player.gd._ready` 报错，数据契约门禁把关」。
- `handoff_graybox_tres（已退役）` 的 GX-10 三处（宣称 `test_room` 已读 .tres）：按实现写成事实（本批才真正做完）。
- `docs/tools.md`：脚本总数 34 → 35、门禁 10 → 11、命令区加 `check_data_contract`。
- `docs/backlog.md`：版本行 v1.21 + 一句摘要；run_checks 项数 8。

### S8 复验（顺序固定，逐条贴原文）

1. `py -3.12 tools/run_checks.py` → **8 项 PASS** + 未验证 1 条（M10）+ exit 0；
2. `py -3.12 tools/check_doc_refs.py --quiet` → DOC=0；
3. 19 个 `.tscn` headless（`feel_test` 加 `--quit-after 120`）全部 exit 0；
4. 重采 19 份日志 → `py -3.12 tools/compare_golden.py` → 差异 0，或**逐条列出并解释**；
5. L1 实机：出生点、检查点 1/2、终点结算、掉坑重生各一张截图；
6. `test_room` 掉坑重生；
7. F1 面板 14 滑块初值。

**任一失败先定位再改，不许把断言放宽来变绿。**

---

## 5. 故障注入验收（必须真红）

| 注入 | 期望 |
|---|---|
| `player_tuning.gd` 的 `max_speed` 默认改回 `90.0` | 判据 A FAIL，exit 1 |
| 删 `data/player_tuning.tres` 的 `coyote_time` 行 | 判据 B FAIL（缺 @required 字段），exit 1 |
| 某 `.tres` 写 `script = ExtResource("99_missing")` | 悬空 script FAIL，exit 1 |
| `--root` 指向空目录 | exit 2 + 「空集不算通过」 |

---

## 6. 提交（用户裁定：一笔）

首行草案：

```
fix(rk023): 批2 数据契约——14 个 tuning 值落 .tres、默认值清零、Boss 16 条入 anim_table、新增 check_data_contract(8 项)
```

正文按「门禁 / 数据 / 脚本 / 文档」四组列改动 + 关键数值；结果行写：8 项 PASS + 未验证 1 条 + exit 0、
19 场景 exit 0、golden 507 指标（差异逐条）、未做项。**等用户提交，不自行 commit。**

提交后必须做的收尾：

1. `git status` 只应剩预期的 `docs/b_group_rerun_notes.md`（或用户决定是否入库）；
2. 删 `tools/doc_refs_allow.txt` 里本次加的 2 行「规划中」豁免（B 组已落地，豁免会掩盖真问题）并复跑 DOC；
3. `docs/bugs.md` §2.2 的提交号回填。

---

## 7. 上一轮 12 条派生 → 本计划对应措施（对照表）

| 上一轮派生 | 原因 | 本计划措施 |
|---|---|---|
| BUG-067 判据 A 不查 `@required` | 判据只覆盖一半 | S1 判据 B 要求「每个资源脚本至少 1 个标记」，0 标记即 FAIL |
| BUG-068 悬空 script 静默跳过 | `continue` | S1 明确「悬空必须 FAIL」+ 故障注入第 3 例 |
| BUG-069 合法 0 被判违规 | `is_empty` 语义 | 判据 B 只要求「显式出现」，允许 0 |
| BUG-070/076 FPS 判据抖动 | 单次最小采样 | 本批不碰 `art_full_test`（归 F 组对话） |
| BUG-071/089 注释过期 | 改默认值后注释没跟 | S2 先改 `level_layout.gd:28` 注释；S7 改 `m1_handoff` |
| BUG-087 文档先于实现 | 文档宣称已做 | S7 只写实现达到的事实；GX-10 三处按实现回写 |
| BUG-090 判据覆盖 36 块 | 只覆盖 5 个脚本 | S1 覆盖全部 11 个资源脚本 |
| BUG-091 台账 31/36 口径不一 | 数字多处 | 块数只由脚本打印，文档写「以脚本输出为准」 |
| BUG-092 注释与判据相反 | 加 `@required` 没改注释 | §3.4 表最后一行点名 |
| BUG-093 缺末尾换行 | 手写文件 | 写文件后检查末尾换行 + `git diff` 复核 |
| BUG-094 台账超行 | 只加不归档 | S7 先量（现 183），超 260 先归档 |

---

## 8. 本对话收工检查单

- [ ] 8 项门禁 PASS + 未验证 1 条 + exit 0
- [ ] DOC=0（且已删 2 行规划豁免）
- [ ] 19 场景 exit 0
- [ ] golden 一致（差异逐条解释）
- [ ] 4 例故障注入真红
- [ ] L1 实机 4 图 + `test_room` 掉坑
- [ ] F1 面板 14 滑块
- [ ] `data/sprite_frames/`、`assets/` 零改动
- [ ] 台账/文档全部回填，`docs/bugs.md` 非空行 ≤260
- [ ] 汇报四段（做了什么/改了哪些/自检原文/需你验证）+ commit message，未自行提交
