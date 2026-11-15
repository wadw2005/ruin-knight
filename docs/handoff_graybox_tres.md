> ⚠ **与计划偏差：GX-02** 计划（§9.1）是加脚本常量 `CHECKPOINT_OFF_SPEED = 1.0`，实际改用数据字段 `prop.idle_fps`——理由与实测见 §9.1「A 组 GX-02 · 实施结果」。读到 GX-02 相关内容时先看这条。

# 交接参考：灰盒硬编码 → 实例化 .tres（关卡布局数据化）

> 本文件写给**新对话**接手的人（含下一位 AI）。目标只有一个：把 `scripts/levels/graybox_level.gd` 里写死的坐标/尺寸/颜色，搬到 `data/levels/*.tres`，让关卡由「资源 + 实例化」驱动，而不是由脚本常量驱动。
> **当前进度（2026-11-15）：S0–S7 全部完成，§9 台账 16 条已清零。** `l1_layout.tres` 已承载 13 段地形 + 9 区域 + 8 项摆放；`graybox_level.gd` 已是纯数据版（常量、`SEGMENTS`/`ZONES` 全部删除，layout 缺失即 `push_error`）。
> `art_skin` 两种表现都保留、都由数据驱动：`true` 铺瓦片 + 贴图道具；`false` 画纯色灰盒块，颜色来自 `layout.debug_color_for(kind)` / `prop.debug_color` / `prop.debug_color_on`（用户裁定保留灰盒能力，用于排查历史遗留与未换皮关卡）。
> 因此 §1–§3 记录的是**迁移前**的代码状态与执行计划，作为历史参考读；**当前真相以代码 + `data/levels/l1_layout.tres` + §9 台账为准**。

---

## 0. 任务边界（先讲清楚不做什么）

| 做 | 不做 |
|---|---|
| 把现有 L1 灰盒的 13 段地形、9 个区域、4+2 个道具/检查点、1 扇门搬进 `.tres` | 不做机关逻辑（塌台计时、尖刺伤害、回血泉回满、震波移动、虚影提前量） |
| 让同一套脚本能加载 Boss 场地 / L2 的布局资源 | 不改 gameplay 数值（那是 `data/combat_tuning.tres` 的活，另开任务） |
| 保留现有日志格式与验收路径（可回退） | 不改 `.godot/`、不改 `project.godot`（宪法 §8） |

原对话里给过的 A/B/C 三条路线，对应本文：
- **A｜改造灰盒读 tres**（本文 §3–§5 的 S-A1/S-A2）= 现在要做的第一步；
- **B｜铺 Boss / L2 坐标表**（S-B1/S-B2）= 第二步；
- **C｜机关逻辑 + `combat_tuning.tres`** = 不在本文范围。

---

## 1. 现状：硬编码在哪、有多少

### 1.1 文件
| 文件 | 行数 | 说明 |
|---|---|---|
| `scripts/levels/graybox_level.gd` | 429 | L1 全程序化：地形/区域/道具/检查点/门 |
| `scenes/levels/l1_graybox.tscn` | 24 | 只挂脚本 + Player + Camera + Background + FpsMonitor；`art_skin = true` |
| `scenes/levels/l2_temple.tscn` | — | 只有 1 个 `TileMapLayer`（1096 B），**不是** L2 关卡 |
| `scenes/levels/test_room.tscn` | — | 手感测试房 |
| Boss 场地 | — | **没有场景**，只有 `scenes/enemies/boss.tscn`（敌人本体） |

### 1.2 需要搬走的数据（含行号，可直接对照抄成 tres）

**地形段 `SEGMENTS`（:52-66，13 条，字段 x/y/w/h/kind）**

| # | x | y | w | h | kind |
|---|---|---|---|---|---|
| 1 | 0 | 148 | 336 | 16 | ground |
| 2 | 336 | 132 | 64 | 16 | step |
| 3 | 400 | 116 | 64 | 32 | step |
| 4 | 512 | 116 | 88 | 32 | step |
| 5 | 600 | 148 | 480 | 16 | ground |
| 6 | 1080 | 148 | 720 | 16 | ground |
| 7 | 1400 | 116 | 120 | 16 | platform |
| 8 | 1520 | 84 | 120 | 16 | platform |
| 9 | 1800 | 148 | 40 | 16 | ground |
| 10 | 1840 | 116 | 360 | 32 | step |
| 11 | 1840 | 52 | 360 | 16 | ceiling |
| 12 | 2200 | 148 | 1000 | 16 | ground |
| 13 | 2740 | 116 | 160 | 16 | platform |

**区域 `ZONES`（:68-78，9 条，x/w，全高 180、layer 64 / mask 2）**
S0_start 0/320 · S1_traverse 320/440 · S2_combat_a 760/320 · S3_checkpoint_a 1080/320 · S4_high_platform 1400/400 · S5_low_ceiling 1800/400 · S6_combat_b 2200/400 · S7_combat_c 2600/400 · S8_goal 3000/200

**道具 / 标记（`_build_markers` :206-214、`_add_marker` :218-245）**
| 物件 | x | 底 y | 视觉 w×h | solid | 贴图 |
|---|---|---|---|---|---|
| 石碑 | 900 | 148 | 12×28 | ✅ 实体障碍 | `props_stele_12x28` |
| SAVE 标记（左） | 60 | 148 | 8×16 | ❌ | `props_save_marker_8x16` |
| SAVE 标记（右） | 3060 | 148 | 8×16 | ❌ | 同上 |
| 泣石像（角色标记） | 1580 | 84 | AnimatedSprite2D `weeping_idol_body_frames`，anim=`idle`，offset (0,−16) | ❌ | 帧表 tres |
| 苔鸦（角色标记） | 2000 | 92 | `moss_crow_body_frames`，anim=`hover`，offset (0,0) | ❌ | 帧表 tres |

**检查点（`_build_checkpoints` :332-390）**
- 2 个：id=1 x=1080、id=2 x=2200，floor_y=148
- 触发 Area2D：48×64 @ (x+24, floor_y−32)，layer 64 / mask 2
- 视觉：`AnimatedSprite2D`（`centered=false`）@ (x−8, floor_y−40)，16×40
- 动画：`off`（单帧、不循环）→ 触发后 `light`（3f@10fps、不循环、停末帧，style-bible §1.3）
- 判定盒 48×64 **比视觉宽**，迁移时不要"顺手改齐"

**终点门（`_build_goal` :393-428）**
- 触发 Area2D：32×64 @ (3150, 116)，layer 64 / mask 2
- 视觉：`Sprite2D`（`centered=false`）左上角 (3134, 84)，32×64，关态 `props_gate_closed_32x64` → 开态 `props_gate_open_32x64`（:425-429 直接换 texture）

**其它常量**：`LEVEL_WIDTH=3200`、`ROOM_HEIGHT=180`、`PLAYER_SPAWN=(24,148)`、`FALL_LIMIT=260`、`GOAL_DOOR_X/Y=3134/84`；灰盒纯色 `COLOR_GROUND/STEP/PLATFORM/CEILING/CHECKPOINT/CHECKPOINT_ON/GOAL/STELE/SAVE`（:13-21，换皮后仅 fallback 用）。

### 1.3 已有的"参数化"先例（照抄这个模式）
| 项 | 内容 |
|---|---|
| `scripts/resources/player_tuning.gd` | `extends Resource`、**不使用 `class_name`**（项目统一 `preload` 引用）、`@export_group` 分组、`@export_range(0,400,1,"suffix:px/s")` + 中文单位注释 |
| `data/player_tuning.tres` | `[gd_resource type="Resource" format=3 uid=...]` + `[ext_resource type="Script" path="res://scripts/resources/player_tuning.gd"]` + `[resource] script = ExtResource(...)` |
| `scenes/player.tscn` | `[ext_resource type="Resource" path="res://data/player_tuning.tres" id="2_tuning"]` → 节点 `tuning = ExtResource("2_tuning")` |
| 同类资源 | `anim_entry.gd` / `anim_table.gd` / `attack_step.gd` / `weapon_data.gd`，全部 `extends Resource`、全部不用 `class_name` |

---

## 2. 目标设计（三层：资源类 → 数据 → 场景）

### 2.1 资源类（新增 3 个，都在 `scripts/resources/`）
| 文件 | 字段（全部 `@export`，带中文单位注释） |
|---|---|
| `segment_spec.gd` | `rect: Rect2`（x/y/w/h）、`kind: StringName`（ground/step/platform/ceiling）、`color: Color`（灰盒 fallback） |
| `zone_spec.gd` | `zone_name: StringName`、`rect: Rect2`、`collision_layer: int = 64`、`collision_mask: int = 2` |
| `prop_spec.gd` | `prop_id: StringName`、`kind: StringName`（checkpoint/save/stele/gate/pillar/fountain/slab/spikes）、`texture: Texture2D`、`frames: int = 1`、`frame_size: Vector2i`、`top_left: Vector2`（`centered=false` 时就是左上角）、`solid: bool = false`、`collision_size: Vector2`、`fps: float = 0`、`loop: bool = false`、`trigger_size: Vector2`（检查点/门的 Area 尺寸） |
| `level_layout.gd` | `level_width: float`、`room_height: float`、`player_spawn: Vector2`、`fall_limit: float`、`segments: Array`、`zones: Array`、`props: Array`（关卡身份由场景的 `level_id` 承载，不进 layout） |

**Godot 4 注意（需在第 1 步实测一次）**：资源类没有 `class_name`，数组导出写成
```gdscript
const SegmentSpec := preload("res://scripts/resources/segment_spec.gd")
@export var segments: Array[SegmentSpec] = []
```
这种「用 preload 常量当类型」在 Godot 4.7 一般可用；若 Inspector 报类型错误，退回 `Array[Resource]` + `.tres` 里手写 `Array[Resource]`，并在加载时 `assert(x is SegmentSpec)`。**先用一个最小 `.tres` 验证，再批量迁移。**

### 2.2 数据（新增 `data/levels/`）
| 文件 | 内容 |
|---|---|
| `data/levels/l1_layout.tres` | §1.2 全部数据：13 segments + 9 zones + 5 markers + 2 checkpoints + 1 gate |
| `data/levels/boss_arena_layout.tres` | 石柱 24×64 ×2（x=16~40 / x=280~304，底 y=148）、碎石平台 48×8（阶段二 y=116）、回血泉 24×24（门外）、终点门 32×64 |
| `data/levels/l2_layout.tres` | 崩塌石台 16×8 ×4（间隔 56 px，跨 184 px 尖刺坑）、尖刺 16×16 ×11、存档点、终点门 |

### 2.3 脚本改造（最小 diff）
`scripts/levels/graybox_level.gd`：
- 新增 `const LevelLayout := preload(...)` + `@export var layout: LevelLayout`（Inspector 拖 `.tres`）
- `_ready()` 改为：有 `layout` 就用它填 `SEGMENTS/ZONES` 等，等价于现在的循环；**无 `layout` 时回退到现有常量**（保证 S7 验收、现有截图脚本不炸）
- `_build_*()` 的循环体不动，只改数据来源；日志保持 `[level] ...` 格式不变（`check_constitution` 会 FAIL 没有 `[...]` 前缀的 print）
- 灰盒纯色 fallback 保留（`art_skin=false` 时仍能跑）

### 2.4 可选：`scenes/props/prop_animated.tscn`
多帧件（检查点柱 3f、崩塌石台 3f）若要能在编辑器里直接拖、手动微调，就包一层 `Sprite2D/AnimatedSprite2D` 场景，导出 `texture/frames/frame_size/fps`。**这是可选项**，不做也能完成 A/B 两步。

---

## 3. 执行步骤（每步可单独验证、可回退）

| 步 | 内容 | 验收 |
|---|---|---|
| **S-A0** | 写 3 个资源类 + 1 个最小 `data/levels/_probe.tres`，验证 `Array[Spec]` 导出在 Inspector 与运行时都能读 | 编辑器能打开 `.tres`、无报错；headless 打印数组长度 |
| **S-A1** | 建 `data/levels/l1_layout.tres`（§1.2 全部条目），改造 `graybox_level.gd` 读 layout，保留回退 | `godot_run_headless(scene="scenes/levels/l1_graybox.tscn", quit_after=60)` → 日志 `[level] ready ... segments=13`；`run_checks` exit 0 |
| **S-A2** | 截图对比改造前后（同一相机位置），确认道具位置像素级一致 | 截图无位移差异 |
| **S-B1** | `boss_arena_layout.tres` + `scenes/levels/boss_arena_graybox.tscn`（同一脚本，`layout` 指向 boss 资源） | 场景能跑，石柱/平台/泉出现在 GDD 坐标 |
| **S-B2** | `l2_layout.tres` + `scenes/levels/l2_graybox.tscn`（石台 + 尖刺 + 存档点 + 门） | 同上；尖刺拼 11 块无缝隙 |
| **C（另开）** | 机关逻辑 + `data/combat_tuning.tres`（塌台 0.60 s、震波 90 px/s、虚影提前 0.60 s、回血泉一次性） | 属 M3/M4 |

---

## 4. 约束清单（踩了会 FAIL）

1. **不用 `class_name`**：`scripts/resources/` 下所有资源类都 `preload` 引用（`player_tuning.gd:3` 明确写了这条）。
2. **全类型标注**：`check_constitution.check_typed_vars` 会抓 `var x =`（无类型）。
3. **日志格式**：`print` 必须带 `[模块]` 前缀，格式 `[level] event key=value`（`check_log_format`）。
4. **文件命名 snake_case**：`SNAKE_CASE = ^[a-z][a-z0-9_]*\.(gd|tscn|tres|py|md)$`，扫 `scripts/ scenes/ data/ tests/`；`data/levels/` 子目录没问题。
5. **目录只允许六个**：`scenes scripts assets data tests docs`（`check_directory_layout`）。
6. **不动 `.godot/`、改 `project.godot` 前提醒关编辑器**（宪法 §8）。
7. **gameplay 数值只来自 `data/*.tres`**（宪法 §5）——这正是本次任务的意义。
8. 提交前必跑：`$env:PYTHONIOENCODING='utf-8'; $env:PYTHONUTF8='1'; py -3.12 tools/run_checks.py --quiet`，7 项全 PASS 且 exit 0。

---

## 5. 已知坑（都要提前避开）

1. **未导入的 PNG 不能 `preload`**：`props_slab_crumble_sheet_3f_16x8` 与 `temple_spikes_16x16` 在本地缺 `.ctex`，实测 headless 报
   `ERROR: Unable to open file: res://.godot/imported/props_slab_crumble_sheet_3f_16x8.png-0f2ab9e23d240ef0ac1ea817d24eaca6.ctex` → exit 1。
   解决：编辑器打开项目导入一次（`.ctex` 不入库），或加载改用 `Image.load(ProjectSettings.globalize_path(path))` + `ImageTexture`（`out/verify/accept_rk059_props.gd` 就是这么做的）。
2. **编辑器重导入会改写 `.import` 的 uid**：当前工作区有 10 个 `.import` 处于「uid 被编辑器换掉」的未提交状态（S4 三件 + S5 五件 + S6 两件），旧 uid **全仓库零引用**，接受新 uid 是安全的。
3. **props 锚点**：`centered = false`，节点 `position` 就是左上角，帧底贴地；**不要**套 `offset.y = 帧高/2 − 脚底行` 的通式（style-bible §1.3 :119）。
4. **检查点判定盒 48×64 ≠ 视觉 16×40**，门判定 32×64 = 视觉，石碑 12×28 有碰撞，SAVE 纯装饰——迁移时按原样保留。
5. **`art_skin` 布尔开关**：改造后建议由 layout 决定（无 layout 才走灰盒），别让两个开关同时存在。
6. **`.tres` 里不要写注释行**（Godot 资源格式不支持，会解析失败）。

---

## 6. 验证命令（照抄）

```powershell
# 静态检查（7 项）
$env:PYTHONIOENCODING='utf-8'; $env:PYTHONUTF8='1'; py -3.12 tools/run_checks.py --quiet

# 关卡跑 60 帧看日志（走 godot_* 工具，不要用 shell 直接启 Godot）
# godot_run_headless(project_path="C:\\Users\\zhangxian\\Documents\\ruin-knight",
#                    scene="scenes/levels/l1_graybox.tscn", quit_after=60)
# 期望： [level] ready id=l1 width=3200 segments=13 checkpoints=2 art_skin=on

# 截图（交互实例）
# godot_run_project(scene="scenes/levels/l1_graybox.tscn") → godot_screenshot → godot_command eval get_tree().quit()
```

参考验收场景：`out/verify/accept_rk059_props.tscn` + `out/verify/accept_rk059_props.gd`（15 件道具/FX 的尺寸、色板、alpha、描边断言，`bad=0` 的写法可复用）。

---

## 7. 交接状态（截至 2026-11-15，S0–S7 完成）

- **本任务存档序列**（`git log --oneline`，旧→新）：`18616e9` 结构快照工具（S0）→ `f9a0713` 资源类 + `.tres` 自检工具（S1）→ `2ddea84` 六份道具 + 13 段 9 区（S2–S3）→ `4b2723b` 删 `level_name` + 八项摆放（S3.1–S4）→ `5764eea` 关卡脚本纯数据化（S5–S6）→ `55c5927` 相机基线（GX-14）→ `137060f` 删 `tile_skin`/`visual_top_left`（GX-08/09/13）→ `c200cde` 区域高度派生 + 体检告警（GX-16/15/04/02）→ `fc7cd5d` 测试脚本读数据（GX-10）→ `ec0260b` S7 收官验收 + 改关卡手册（本文 §10）。
- **工作区**：干净。`data/props/checkpoint_pillar.tres` 在 `git status` 里偶现 `M` 但 `git diff` 为空——`core.autocrlf=true` + `* text=auto eol=lf` 的索引 stat 缓存，无内容差异。
- **已决**：①10 个 `.import` uid 变动已在 `42169c8` 提交；②layout 按关卡拆（`l1_layout.tres` + `test_room_layout.tres`，boss/l2 待建）；③检查点/门保持脚本构建，不改成 `prop_animated.tscn` 实例；④`level_name` 字段删除，关卡身份由场景 `level_id` 承载。
- **仍待做（不在本任务内）**：`boss_arena_layout.tres`、`l2_layout.tres` 尚未产出；机关逻辑未数据化。

---

## 8. 建议的开工顺序（给新对话）

> **本节是开工前的计划，S0–S7 已全部执行完毕，保留作历史记录。** 现在要改关卡请看 §10。

1. 读 `.github/copilot-instructions.md` + 本文；
2. S-A0 最小验证（`Array[Spec]` 能否导出）——**只做这一步，先汇报**；
3. S-A1 迁移 L1（`l1_layout.tres` + 脚本改造 + 回退开关）；
4. S-A2 截图比对；
5. 再决定 S-B1/S-B2 是否继续，以及是否顺手把 10 个 `.import` uid 提交掉。

---

## 9. 遗留问题登记（S0–S7 全完成后单独处理）

> 口径：用户 2026-11-15 裁定——**本轮只登记、不修**，等 S0–S7 全部走完再单独开一轮处理。
> 例外：GX-11 / GX-12 必须跟着迁移同步做；GX-02 / GX-05 / GX-06 / GX-07 是 S5/S6 实现「必须照做」的约束，做到了才算迁移正确。
> 状态口径：`待处理` / `S6 已处理` / `本轮不动`。**修掉的条目改状态、不删行**（台账只此一份）。

| 编号 | 位置 | 问题 | 处理建议 | 状态 |
|---|---|---|---|---|
| GX-01 | `graybox_level.gd` 原 `:18`（已删的 `COLOR_CHECKPOINT_ON`） | 灰盒模式（`art_skin=false`）下点亮检查点变黄，`checkpoint_pillar.tres` 只有灭态 `debug_color` | `prop_def` 加亮态色字段 | **S6 已处理**：`prop_def` 新增 `debug_color_on`，`checkpoint_pillar.tres` 填 `ffcd75`，灰盒分支点亮时改用它 |
| GX-02 | `graybox_level.gd` 原 `:274-286` | 检查点是**双动画**：`off`（单帧、speed 1.0、不循环）+ `light`（3 帧、fps 10、不循环）；`prop_def` 只有一组 `frames/fps/loop` 表达不了 | 按 behavior 硬编码 `off` 的 speed=1.0，不可合并成单动画 | **已处理（A 组）**：`off` 的 speed 改读数据字段 `prop.idle_fps`（`checkpoint_pillar.tres` 写 1.0），脚本内不再有 1.0 字面量；dump `off[loop=false speed=1.00 n=1 …]` 与 atlas 区域逐字未变（diff=0）。偏差见 §9.1 GX-02 实施结果 |
| GX-03 | `prop_placement.gd:11` | 注释写「地面线…视觉图帧底贴地」，对**角色不成立**（角色是节点位置 + `anim_offset`） | 注释区分两类锚点 | **S6 已处理** |
| GX-04 | `level_layout.gd:14-20`、`prop_placement.gd:13` | 默认值全是 L1 实际值（3200 / 180 / (24,148) / 260 / y=148），新建 L2、Boss 场地 layout 忘改会**静默沿用** | 默认改 0 + 脚本侧缺失即报错 | **已处理（A 组）**：`level_width/room_height/fall_limit` 默认 0、`player_spawn` 默认 ZERO，`_config_ok()` 缺项 `push_error` + return；`prop_placement.y` 默认改 0（顶部，明显错位） |
| GX-05 | `graybox_level.gd` 原 `:366` `:369` | 灰盒柱 polygon 用字面量 `8.0` / `40.0` | 由 `prop.visual_size()` 推导（宽/2、高） | **S6 已处理**：`half_w = visual.x * 0.5`、`floor_y - visual.y` |
| GX-06 | `graybox_level.gd` 原 `:380` | `Vector2(x - 24.0, floor_y)` 的 `24` 是 `trigger_offset.x` 的副本 | 改读 `prop.trigger_offset.x` | **S6 已处理**：`_checkpoint_position = Vector2(x - offset.x, floor_y)` |
| GX-07 | `graybox_level.gd` 原 `:397` `:413-416` | 门 Area `(3150.0,116.0)`、门 polygon `3134/84/3166/148` 全是字面量 | 由「摆放点 + `trigger_offset` + `visual_size`」推导 | **S6 已处理**：Area 用 `trigger_size`/`trigger_offset`，polygon 用 `size.x * 0.5` 与 `floor_y - size.y` |
| GX-08 | `scripts/resources/tile_skin.gd` | 全仓库无人调用的资源方法（`top_for`/`color_for`），按用户裁定不接 layout → 零运行时验证 | 接 layout 或改走 `TileMapLayer` 时一并处理；确定不走瓦片路子就直接删 | **已处理（B 组）**：删 `tile_skin.gd` + `.uid`、`level_layout` 的 preload 与字段、`level_data_check` 的 `skin=` 打印；地形贴图仍在 `graybox_level.gd` 的 `SKIN_TOP`/`SKIN_FILL` |
| GX-09 | `scripts/resources/prop_def.gd` `visual_top_left()` | 对 character 返回 `(x, y)`（`visual_size()` = 0），误用于角色会静默错位 | 只在非角色分支用；或方法内加断言 | **已处理（B 组）**：方法整体删除（零调用点），`prop_def.gd:7` 注释改写算式本身 |
| GX-10 | `feel_test.gd:7,10`、`test_room.gd:5,7` | `ROOM_HEIGHT=180`、`FALL_LIMIT` 在 3 个文件各存一份（既有技术债） | **已处理（D 组）**：`feel_test` 读 `l1_layout.tres` 的 `room_height`/`fall_limit`；`test_room` 读自带 `data/levels/test_room_layout.tres`（640/180/(24,148)/300），四个常量全删 | D 组 |
| GX-11 | `scenes/tests/level_data_check.tscn` | `paths` 里含临时 `data/levels/probe_layout.tres` | 改指 `l1_layout.tres` | **S3 已处理**（S6 已删 `compare_script`，见 GX-12） |
| GX-12 | `tools/level_data_check.gd` 原 `:93-102` | `_compare()` 用 `get_script_constant_map()` 读 `SEGMENTS`/`ZONES`：S6 删常量后 `code_segments` 为空 → 打印 `error=count` → diff>0 → **退出码 1，自检链自己变红** | 与删常量同一改动内移除对拍机制 | **S6 已处理**：`tscn` 删 `compare_script` 行；工具删 `RECT_EPSILON`、`compare_script`、`_compare/_segment_eq/_zone_eq/_close/_rect_text`，`_dump_layout` 末尾 `return 0`，尾注写明数据正确性由 dump 对拍 + traversal 兜住 |
| GX-13 | `scripts/resources/tile_skin.gd` 的 4 个 color 字段 vs `level_layout.gd:26-29` 的 `debug_*` | 同 4 个地形色存在两份，改一处忘另一处会漂移 | 随 GX-08 一起处理（删 `tile_skin` 即消失） | **已处理（B 组）**：随 `tile_skin.gd` 删除，四色只剩 `level_layout.debug_*` 一份 |
| GX-14 | `graybox_level.gd:59` 原 `Vector2(160.0, …)` | `160.0` 是「逻辑视口宽 320 的一半」硬编码，改基础分辨率就错 | 由逻辑视口宽推导 | **已处理**：新增 `_half_view_width()` 读 `ProjectSettings` 的 `display/window/size/viewport_width` |
| GX-15 | `level_layout.gd:49-50`、`prop_def.gd:32,34,48` | 未知 kind 静默回退地面色；检查点缺 `trigger_size` 就永不触发；`debug_color` 默认白块 | 加 `push_warning`；检查点缺触发盒 `push_error` | **已处理（A 组）**：`debug_color_for()` 未知 kind 告警一次；`_check_prop_data()` 检查点缺触发盒 `push_error`、灰盒白块 `push_warning`，均按 key 去重 |
| GX-16 | `data/levels/l1_layout.tres` 9 条 zone（全 `Rect2(x,0,w,180)`）vs `level_layout.gd:14` | 区域高度逐条写死 180，改 `room_height` 后两者脱节 | `size.y <= 0` 视为满高，用 `room_height` 补 | **已处理（A 组）**：9 条 zone 高度改 0，`_add_zone()` 补 `room_height`；G1 zone pos 仍 90 |

### 9.1 修复方案与风险预判（按建议顺序执行，2026-11-15）

> 用途：每条修复动手前先认下风险；以后出现回归，按「抓取点」反查是哪一步引起的。
> 观测点：**G1** = `graybox_dump` 对拍（`art_skin=true`，md5 必须 `D8CF02B1FFB6F96FAE4C7229BBE0190E`）；**G2** = `out/graybox_tres/graybox_mode_check.tscn`（`art_skin=false` 的 polygon 数与颜色）；**G3** = `scenes/tests/l1_traversal_test.tscn`；**G4** = `py -3.12 tools/run_checks.py`；**G5** = `level_data_check`。
> **盲区**：G1 跳过 `Camera2D`，相机类回归只有 G3 能抓；`tests/*.gd` 不在 G1–G4 任何一项内，改测试脚本必须手跑场景。

#### C 组 GX-14 · 相机初始位置 `160.0` 字面量

- **方案**：新增 `_half_view_width()`，读 `ProjectSettings.get_setting("display/window/size/viewport_width")` 取一半（= 160）。
- **R1 视口取值错（高）**：项目是 `stretch/mode="canvas_items"` + `scale_mode="integer"` + `window_width_override=1280`，`get_viewport_rect().size.x` 很可能返回 **1280**（窗口物理尺寸）而非逻辑 320 → 相机初始 x 变 640，偏右 480px。G1 抓不到（跳过 Camera2D），只有 G3 会报 `camera_violations>0`。故选 ProjectSettings 而非运行时视口。
- **R2 headless 视口为 0（中）**：无窗口模式下若取运行时视口可能得到 0 → 相机落 x=0；ProjectSettings 不受影响。
- **R3 浮点顺序（低）**：`160.0` 与 `320.0 * 0.5` 在 `%.3f` 下同值，dump 无差异。
- **实测取证（2026-11-15，已做）**：交互窗口 1280x720 下 `get_viewport().get_visible_rect().size` 仍返回 `(320,180)`；headless 同样 `(320,180)`、`DisplayServer.window_get_size()` 为 `(0,0)`。**R1 未发生**，但取 `ProjectSettings` 更稳（不依赖 stretch 的实际状态）。
- **修复结果**：`_half_view_width()` 返回 `160.0`；开机实测 `cam_x=160.0 cam_y=90.0`、玩家 `(24,148)` → 屏幕 `(96,592)`（帧底贴地）；G3 `camera_violations=0`。
- **修完必跑**：G1（md5 不变）+ G3（`camera_violations=0`）+ G4；另用一次性探针打印视口实际尺寸，把 R1 落成证据（探针放 `out/`，不入库）。

#### B 组 GX-08 + GX-09 + GX-13 · 死代码与重复

- **方案**：删 `tile_skin.gd`（含 `.uid`、`level_layout.tile_skin` 字段、`tools/level_data_check.gd` 的 `_path_of(layout.tile_skin)` 打印、`l1_layout.tres` 的 ext_resource 与字段行）；删 `prop_def.visual_top_left()`；四色重复随 `tile_skin` 一起消失。
- **R1 先删脚本后改 `.tres`（高）**：`.tres` 仍带 `[ext_resource] tile_skin.gd` → 加载报 `Cannot open file` → `layout == null` → `missing_layout` 直接 return，整关零节点。顺序固定：**先删读取方（G5 打印行）→ 再删 `.tres` 字段与 ext_resource → 最后删脚本与 `.uid`**。
- **R2 G5 编译失败（高）**：`level_data_check.gd:50` 的 `_path_of(layout.tile_skin)` 是编译期错误（字段不存在），自检工具整个加载不了，与 GX-12 同类事故。同一提交内同步删。
- **R3 悬空 `.uid`（中）**：`scripts/resources/tile_skin.gd.uid` 忘了删 → 指向不存在脚本；G4 不管（只扫 `assets/`）。
- **R4 灰盒配色不受影响（低）**：四色已迁到 `level_layout.debug_*`；但 **G2 必跑**（G1 只覆盖换皮模式）。
- **R5 换皮贴图仍是脚本内 `SKIN_TOP`（中）**：删除后"贴图来自数据"不成立，须在脚本注释与本文 §5 写明「地形贴图仍在脚本内，tile_skin 未接线、已删」。
- **修完必跑**：G5 + G1 + **G2** + G3 + G4。
- **实施结果（2026-11-15，已做）**：`l1_layout.tres` 实际从未存 `tile_skin`（ext_resource 仅 `1_layout`…`10_moss_crow`，无 `tile_skin.gd`）→ **R1/R2 的前提不成立**，无悬空引用；删除顺序仍按「读取方 → 字段 → 文件」执行（`level_data_check` 的 `skin=` 打印 → `level_layout` 的 preload/字段 → `.tres`（无需改）→ `tile_skin.gd` + `.uid`）。G5 `done count=7 failed=0`（`skin=` 已消失）、G1 md5 不变 diff=0、G2 `polygons=19` PASS、G3 PASS frames=2108、G4 7 项 PASS。残留检查：`grep -i "tile_skin|top_for|color_for|visual_top_left"` 只命中本文台账，代码内零命中。

#### A 组 GX-16 · 区域高度与 `room_height` 脱节

- **方案**：`rect.size.y <= 0` 视为"满高"，构造时补成 `Rect2(rect.position, Vector2(rect.size.x, room_height))`；9 条 `.tres` 高度改 0。
- **R1 派生顺序错（高）**：`_add_zone()` 用 `rect.size * 0.5` 定中心。只改数据不补高 → 区域高度 0、中心 y=0 → 所有 `zone_enter` 消失。表现：G1 报 zone 的 Area2D pos 从 90 变 0；G3 不受影响（区域不挡人）→ 只有 G1 能抓。
- **R2 失去局部高度能力（中）**：不要改成"完全由 room_height 决定"，用 `<= 0 兜底` 语义，保留字段。
- **R3 9 行手改漏改（低）**：漏改那条高度仍 180，数值恰好相同 → G1 不变，静默不一致。改完 `grep` 校验 9 条全为 0。
- **修完必跑**：G1（zone pos 仍 90）+ G3（`zone_enter S0..S8` 全序列）+ G4 + G5。
- **实施结果（2026-11-15，已做）**：9 条 zone 高度改 0（`grep 'Rect2(\d+, 0, \d+, 0)'` 命中 9 行，R3 已核）；`_add_zone()` 在算中心**之前**补 `room_height`（R1 的派生顺序已按计划规避）。G1 md5 不变 diff=0（zone Area2D pos 仍 90、size 仍 180）、G3 九条 `zone_enter` 全在、G4 7 PASS、G5 `count=7 failed=0`（打印的 zone 高度已是 0，属预期数据变化）。

#### A 组 GX-15 · 静默降级加告警

- **方案**：`debug_color_for()` 未知 kind → `push_warning`（按 kind 去重）；`behavior == "checkpoint"` 且 `trigger_size == ZERO` → `push_error`。
- **R1 打破 stderr 判据（高）**：验收习惯是 `stderr: ""`，加告警后正常运行也有 WARNING → 分不清"新告警"与"回归"。改为**告警白名单**，允许文本记在本文。
- **R2 刷屏（中）**：13 段地形各报一次 → 用 `Dictionary` 按 kind 去重。
- **R3 判据漏限定 behavior（中）**：`stele` / `save_marker` 的 `trigger_size` 天生为 0，不加 `behavior == "checkpoint"` 限定会每关开头两条 ERROR。
- **R4 assert 化（低）**：保持 `push_error`（不改退出码）；改 `assert` 会让 headless 直接崩。
- **修完必跑**：G3 + G4，并核对 stderr 只出现白名单文本。
- **实施结果（2026-11-15，已做）**：三条告警都用 `out/graybox_tres/warn_probe.tscn`（一次性探针，不入库）实测会响且只响一次——`unknown_segment_kind kind=bogus`（连调两次只报 1 次，R2 去重生效）、`checkpoint_missing_trigger prop=probe_checkpoint`、`prop_debug_color_default`；限定 `behavior == "checkpoint"` 后 `stele`/`save_marker` 无 ERROR（R3 已避）。**白名单（正常运行允许出现的 stderr 文本，仅此三条前缀）**：`[level] unknown_segment_kind`、`[level] checkpoint_missing_trigger`、`[level] prop_debug_color_default`。L1 实跑 stderr 仍为空（三条都不触发），G3 PASS、G4 7 PASS。

#### A 组 GX-04 · 默认值改 0 + 缺失即报错

- **方案**：`level_width/room_height/fall_limit` 默认 0，`player_spawn` 默认 ZERO；`_ready` 里 `<= 0` → `push_error` + return（`player_spawn` 只告警）。
- **R1 `.tres` 没存字段（高）**：若某项实际省略用默认值，改 0 后 L1 立刻变 0 → 全关塌。动手前先逐字段确认 `l1_layout.tres` 显式写了四项（G5 打印可证）。
- **R2 合法 0 出生点（中）**：0 是合法坐标，加校验会禁掉"贴墙出生" → 只对三个 `<= 0` 校验，`player_spawn` 仅告警。
- **R3 `out/graybox_tres/fallback_check.tscn` 失效（中）**：S5 的"layout=null 能否跑"探针从此是预期失败 → 探针头部注释写清"S6 之后 layout 必需"。
- **R4 新摆放点 y=0（低）**：编辑器新建摆放落在画面上方，UX 变化不是 bug。
- **修完必跑**：G5 + G1 + G3 + G4。
- **实施结果（2026-11-15，已做）**：动手前先逐字段确认 `l1_layout.tres:176-179` **显式写了** `level_width = 3200.0` / `room_height = 180.0` / `player_spawn = Vector2(24, 148)` / `fall_limit = 260.0`（R1 已证伪：改 0 不影响 L1）；8 条摆放也都显式写了 `x`/`y`，故 `prop_placement.y` 默认改 0 安全。`_config_ok()` 对四项都做校验（`player_spawn` 用 `== Vector2.ZERO` 判未配置，不是 `<= 0`），失败时 `push_error("[level] bad_layout …")` + return，不建任何节点。G5 + G1（diff=0）+ G3 PASS + G4 7 PASS 全过。

#### A 组 GX-02 · 检查点双动画

- **方案**：只加常量与注释——`const CHECKPOINT_OFF_SPEED: float = 1.0`（灭态恒单帧、speed 1.0），`prop_def` 注释写明"检查点灭态不是数据驱动，见 GX-02"；**不加 `idle_*` 字段**。
- **R1 加字段导致切帧区域漂移（高·已回避）**：`_build_checkpoint_frames()` 用 `prop.frame_size` 算 `AtlasTexture.region`，灭态另有一套尺寸会让 G1 的 `off[(0,0,16,40)…]` 变 → 不做字段。
- **R2 两份 fps/frames 不同步（中·已回避）**：不引入第二源即无此风险。
- **R3 常量与数据脱同步（低）**：常量 1.0 与 `prop.fps` 无关，改 `fps` 不影响灭态正是要的语义，注释写明。
- **R4 `loop` 误用（低）**：若把灭态 loop 接到 `prop.loop`，将来 `loop=true` 会让灭态循环闪烁 → 保持灭态 `loop=false` 硬编码并注释。
- **修完必跑**：G1（`off[loop=false speed=1.00 n=1 …]` 不变）+ G3 + G4。
- **实施结果（2026-11-15，已做，★与本节计划有偏差）**：**没有**采用计划里的 `const CHECKPOINT_OFF_SPEED: float = 1.0`，改为给 `prop_def` 加数据字段 `idle_fps: float = 1.0`，`_build_checkpoint_frames()` 用 `prop.idle_fps`，`checkpoint_pillar.tres` 写 `idle_fps = 1.0`。**偏差理由**：常量 1.0 仍是脚本内字面量，与宪法 §5「gameplay 数值只来自 data」冲突；而 R1 的机理是「灭态另有一套**帧尺寸**才会让 `AtlasTexture.region` 漂」，本改动只换 speed 来源、region 仍取自 `prop.frame_size`，与该字段无关。**实测**：G1 md5 仍 `D8CF02B1FFB6F96FAE4C7229BBE0190E`、diff=0，dump 里 `off[loop=false speed=1.00 n=1 (atlas(…)@0.000,0.000+16.000,40.000)]` 逐字未变（R1 未发生）；R2/R4 因未合并动画、灭态仍 `loop=false` 而未引入；G3 PASS、G4 7 PASS。`level_data_check` 新增打印 `idle_fps=` 以便自检覆盖。

#### D 组 GX-10 · 测试脚本的房间常量

- **方案**：`tests/feel_test.gd`、`tests/test_room.gd` 的 `ROOM_HEIGHT` / `FALL_LIMIT` 改读各自需要的数据（`feel_test` 读 `l1_layout.tres`；`test_room` 自带或读专属数据，**不得**读 L1）。
- **R1 `test_room` 不是 L1（高）**：把 L1 的房间尺寸/坠亡线套到独立测试房 → 测试房判定反而错 → `test_room` 不读 L1。
- **R2 测试耦合数据（中）**：改 `.tres` 会波及测试，可接受，记录在案。
- **R3 历史基线失去可比性（中）**：`feel_test` 的跳跃/滞空数字基于 180/260；来源改了数值应完全一致，不一致即说明"原常量与数据本来不同"，需人判断。
- **R4 无闸门覆盖（低）**：`tests/*.gd` 不在 G1–G4 内 → 改完手跑 `feel_test` 与 `test_room`，输出贴进 commit 正文。
- **实施结果（2026-11-15，已做，按本节计划，无偏差）**：
  - `scripts/levels/feel_test.gd`：删 `ROOM_HEIGHT` / `FALL_LIMIT`，加 `const LayoutRes := preload("res://scripts/resources/level_layout.gd")` 与 `@export var layout: LayoutRes = preload("res://data/levels/l1_layout.tres")`；`_camera.set("room_height", layout.room_height)`、`_camera.global_position = Vector2(160.0, layout.room_height * 0.5)`、`_build_backdrop()` / `_build_grid()` 的局部变量 `room_h = layout.room_height`、坠亡判定 `_player.global_position.y > layout.fall_limit`。`ROOM_WIDTH=1456` 与 `SPAWN=(24,160)` **保留为本场景自己的几何**（手感场不是 L1 的横向布局）。
  - `scripts/levels/test_room.gd`：删 `ROOM_WIDTH` / `ROOM_HEIGHT` / `SPAWN` / `FALL_LIMIT` 四个常量，改读新增的 `data/levels/test_room_layout.tres`（`level_width=640`、`room_height=180`、`player_spawn=(24,148)`、`fall_limit=300`）；日志 `width=%.0f` 也改读数据（打印结果仍是 `width=640`）。
  - **R1 已守住**：`test_room` 读自己的 `.tres`（300），不碰 L1（260）。
  - **R3 逐字比对**：一次性探针 `out/graybox_tres/room_consts_probe.{gd,tscn}`（不入库）把玩家依次放到 y=240/259/261/290/299/301，改前改后输出**逐字相同**——`feel_test room=1456x180 spawn=(24.0,160.0)`，y=259 不重生、y=261 重生（阈值 260）；`test_room room=640x180 spawn=(24.0,148.0)`，y=299 不重生、y=301 重生（阈值 300）。
  - 两个场景直跑输出与改前一致（`[level] ready name=feel_test …`、`[level] ready name=test_room width=640 pit=48`），stderr 均空。
  - 附注：测试房那行 `[debug] fps=… frames=…` 是帧率监视器的逐帧抖动（54/61/61/61 vs 54/60/60/60），非结构差异。
---

## 10. S7 收官验收与「怎么改关卡」手册

### 10.1 S7 截图对拍（逐像素，不是肉眼）

- 方法：`godot_run_project(scene="scenes/levels/l1_graybox.tscn")` → `godot_command eval` 里冻结相机（`set_process(false)` + `set_physics_process(false)` + `position_smoothing_enabled = false`），分别在 `x = 160 / 1240 / 3040`（`y = 90`）等两帧后 `get_viewport().get_texture().get_image().save_png("res://out/graybox_tres/after_xNNNN.png")`，最后 `get_tree().quit()`。
- 比对：`py -3.12 out/graybox_tres/img_diff.py`（一次性脚本，不入库）对 `before_xNNNN.png` 与 `after_xNNNN.png` 做 `ImageChops.difference`。
- **结果：三个机位 `changed_px=0` / `bbox=None`，即与 S0 基线的三张图逐像素完全相同。** 说明 S1–S7 的全部改造没有动过一个可见像素。

| 机位 | before | after | 差异像素 | 包围盒 |
|---|---|---|---|---|
| x=160（出生点） | `before_x0160.png` | `after_x0160.png` | 0 | 无 |
| x=1240（检查点 1 前） | `before_x1240.png` | `after_x1240.png` | 0 | 无 |
| x=3040（终点门） | `before_x3040.png` | `after_x3040.png` | 0 | 无 |

### 10.2 最终五闸门状态（S7 完成时实测）

| 闸门 | 命令/入口 | 期望 |
|---|---|---|
| G1 结构对拍 | `godot_run_headless(scene="scenes/tests/graybox_dump.tscn", quit_after=180)` → 比 `out/graybox_tres/l1_before.txt` | 147 行、md5 `D8CF02B1FFB6F96FAE4C7229BBE0190E`、diff=0 |
| G2 灰盒模式 | `out/graybox_tres/graybox_mode_check.tscn` | `polygons=19 sprites=0` + 八色计数 + `[graybox] PASS` |
| G3 可通关 | `godot_run_headless(scene="scenes/tests/l1_traversal_test.tscn", quit_after=5000)` | `[test] L1 PASS frames=2108 x=3132.9 goal=true respawns=0 camera_violations=0` |
| G4 宪法自检 | `py -3.12 tools/run_checks.py` | 7 项 PASS，exit=0 |
| G5 数据体检 | `godot_run_headless(scene="scenes/tests/level_data_check.tscn", quit_after=120)` | `[data] done count=7 failed=0`，stderr 空 |

> G1 的 md5 只在「不改数据」的迁移期是硬闸门。**一旦按 §10.3 改了数据，md5 必然变**——那时正确的验证是 G3 + 截图，不是 md5。

### 10.3 怎么改关卡（日常操作，不需要改代码、不需要 AI）

| 想改什么 | 改哪里 | 字段说明 |
|---|---|---|
| 地形块的位置/大小 | `data/levels/l1_layout.tres` 的 `segments` | `rect = Rect2(x, y, w, h)`，`y` 是**块顶部**（`Rect2(0,148,336,16)` = 从 y=148 到 164）；`kind` ∈ ground/step/platform/ceiling，决定换皮用哪张瓦片、灰盒用哪个颜色 |
| 新增/删除一块地形 | 同上，复制一个元素改数值 | 数组顺序 = 构建顺序，顺序影响节点树序号（见下方注意） |
| 区域（音乐/遭遇/相机分区） | 同文件的 `zones` | `zone_name` + `rect`，**高度填 0 = 满房间高**（由 `layout.room_height` 派生） |
| 道具/检查点/门的位置 | 同文件的 `props` | `x` + `y`（= 地面线）+ `id`（检查点编号）；`prop` 指向 `data/props/*.tres` |
| 道具自身的贴图/帧数/碰撞/触发盒 | `data/props/*.tres` | `frames` / `frame_size` / `fps` / `loop` / `collision_size` / `trigger_size` + `trigger_offset` / `debug_color` / `debug_color_on` |
| 房间尺寸、出生点、坠落线 | `data/levels/l1_layout.tres` 顶部 | `level_width` / `room_height` / `player_spawn` / `fall_limit`（这四项缺失会 `[level] bad_layout` 并整关不构建） |
| 换哪张关卡数据 | `scenes/levels/l1_graybox.tscn` 根节点的 `layout` + `level_id` | `layout` 是 `res://data/levels/l1_layout.tres`；`level_id` 只用于日志与存档身份 |
| 灰盒/换皮切换 | 场景根节点 `art_skin` | `false` = 纯色块（颜色同样来自数据）；`true` = 铺瓦片 + 贴图道具 |

**改完必跑**：G4（宪法 7 项）→ G3（还能通关）→ 需要看画面时按 §10.1 截图对拍。

### 10.4 改数据时的四个注意

1. **构建顺序 = 结构契约**：`props` 里 markers（5 条）必须排在 checkpoints（2 条）之前，因为 `_ready()` 按 markers → zones → checkpoints → goal 分段构建；顺序变了，`graybox_dump` 的节点序号路径就会漂。要重排就先跑 G1 看 diff。
2. **改了 `level_width` / `room_height` 要同步 `tests/l1_traversal_test.gd:45`** 的相机边界（现在硬编码 `159.9` / `3040.1` / `90.0`，3040 ≈ 3200 − 160）。
3. **`test_room` 不许借 L1 数据**：它读自己的 `data/levels/test_room_layout.tres`（fall_limit=300，L1 是 260）。新建测试房请照抄这份 `.tres`。
4. **新建关卡**：复制 `l1_layout.tres` → 改四顶参数 + 结构 → 新建存档场景挂 `layout` + `level_id`。`level_layout.gd` 的默认值已被改成 0（GX-04），所以漏填会直接 `[level] bad_layout`，不会静默沿用 L1。
