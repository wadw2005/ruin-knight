# 交接参考：灰盒硬编码 → 实例化 .tres（关卡布局数据化）

> 本文件写给**新对话**接手的人（含下一位 AI）。目标只有一个：把 `scripts/levels/graybox_level.gd` 里写死的坐标/尺寸/颜色，搬到 `data/levels/*.tres`，让关卡由「资源 + 实例化」驱动，而不是由脚本常量驱动。
> **当前进度（2026-11-15）：S0–S6 已完成，S7 待做。** `l1_layout.tres` 已承载 13 段地形 + 9 区域 + 8 项摆放；`graybox_level.gd` 已是纯数据版（常量、`SEGMENTS`/`ZONES` 全部删除，layout 缺失即 `push_error`）。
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

## 7. 交接状态（截至本文写作）

- **已存档的资产计划**：`1dd4361` `6467c1a` `ba12f39` `c057d18` `6d2e998` `7cf4088` `f94c2db`（RK-059 S1–S7 全绿，15 个文件入库）。
- **未提交**：10 个 `.import` 的 uid 变动；`docs/credits.md`、`tools/check_palette.py`、7 个未跟踪 `tools/*`（RK-023 批次，与本任务无关）。
- **待决**：①是否提交上述 uid 变动；②layout 按关卡拆 3 份 `.tres`（本文建议）还是 1 份多 layout；③检查点/门要不要改成 `prop_animated.tscn` 实例。

---

## 8. 建议的开工顺序（给新对话）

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
| GX-02 | `graybox_level.gd` 原 `:274-286` | 检查点是**双动画**：`off`（单帧、speed 1.0、不循环）+ `light`（3 帧、fps 10、不循环）；`prop_def` 只有一组 `frames/fps/loop` 表达不了 | 按 behavior 硬编码 `off` 的 speed=1.0，不可合并成单动画 | **S6 已实现**：`off` 仍 `set_animation_speed("off", 1.0)`，dump `off[loop=false speed=1.00 n=1 …]` 未变（diff=0） |
| GX-03 | `prop_placement.gd:11` | 注释写「地面线…视觉图帧底贴地」，对**角色不成立**（角色是节点位置 + `anim_offset`） | 注释区分两类锚点 | **S6 已处理** |
| GX-04 | `level_layout.gd:14-20`、`prop_placement.gd:13` | 默认值全是 L1 实际值（3200 / 180 / (24,148) / 260 / y=148），新建 L2、Boss 场地 layout 忘改会**静默沿用** | 默认改 0 + 脚本侧缺失即报错 | 待处理 |
| GX-05 | `graybox_level.gd` 原 `:366` `:369` | 灰盒柱 polygon 用字面量 `8.0` / `40.0` | 由 `prop.visual_size()` 推导（宽/2、高） | **S6 已处理**：`half_w = visual.x * 0.5`、`floor_y - visual.y` |
| GX-06 | `graybox_level.gd` 原 `:380` | `Vector2(x - 24.0, floor_y)` 的 `24` 是 `trigger_offset.x` 的副本 | 改读 `prop.trigger_offset.x` | **S6 已处理**：`_checkpoint_position = Vector2(x - offset.x, floor_y)` |
| GX-07 | `graybox_level.gd` 原 `:397` `:413-416` | 门 Area `(3150.0,116.0)`、门 polygon `3134/84/3166/148` 全是字面量 | 由「摆放点 + `trigger_offset` + `visual_size`」推导 | **S6 已处理**：Area 用 `trigger_size`/`trigger_offset`，polygon 用 `size.x * 0.5` 与 `floor_y - size.y` |
| GX-08 | `scripts/resources/tile_skin.gd` | 全仓库无人调用的资源方法（`top_for`/`color_for`），按用户裁定不接 layout → 零运行时验证 | 接 layout 或改走 `TileMapLayer` 时一并处理；确定不走瓦片路子就直接删 | 待处理 |
| GX-09 | `scripts/resources/prop_def.gd` `visual_top_left()` | 对 character 返回 `(x, y)`（`visual_size()` = 0），误用于角色会静默错位 | 只在非角色分支用；或方法内加断言 | 待处理（S6 未触发） |
| GX-10 | `feel_test.gd:7,10`、`test_room.gd:5,7` | `ROOM_HEIGHT=180`、`FALL_LIMIT` 在 3 个文件各存一份（既有技术债） | 登记备查，本次不动 | 本轮不动 |
| GX-11 | `scenes/tests/level_data_check.tscn` | `paths` 里含临时 `data/levels/probe_layout.tres` | 改指 `l1_layout.tres` | **S3 已处理**（S6 已删 `compare_script`，见 GX-12） |
| GX-12 | `tools/level_data_check.gd` 原 `:93-102` | `_compare()` 用 `get_script_constant_map()` 读 `SEGMENTS`/`ZONES`：S6 删常量后 `code_segments` 为空 → 打印 `error=count` → diff>0 → **退出码 1，自检链自己变红** | 与删常量同一改动内移除对拍机制 | **S6 已处理**：`tscn` 删 `compare_script` 行；工具删 `RECT_EPSILON`、`compare_script`、`_compare/_segment_eq/_zone_eq/_close/_rect_text`，`_dump_layout` 末尾 `return 0`，尾注写明数据正确性由 dump 对拍 + traversal 兜住 |
