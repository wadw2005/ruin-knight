# M1 灰盒 交接文档（handoff）

> 生成时间：2026-11-08 22:2x（Asia/Shanghai）
> 用途：新对话修 bug / 继续开发时的唯一事实来源。本文件内容来自实际工具输出与代码，不含推测。
> 项目根：`C:\Users\zhangxian\Documents\ruin-knight`
> 当前状态：**M1 灰盒 12 项全部验收通过，goal 已 complete；所有改动未 commit。**

开工前请先读：

1. `.github/copilot-instructions.md`（项目宪法，唯一权威）
2. 本文件
3. 相关规格：`docs/specs/player-movement.md`、`docs/GDD.md`、`docs/backlog.md`

---

## 1. 环境与运行方式（重要：有坑）

- Godot 可执行文件（4.7.2 stable mono）：
  `C:\Users\zhangxian\Downloads\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64.exe`
- 一律通过 godot_* 工具启动，**不要用 pwsh/bash 直接跑 godot**（沙箱会拦 user:// 写入，导致 signal 11 崩溃）。
- `godot_run_headless` / `godot_headless_op` 的 `project_path` **必须传绝对路径**。实测传 `"."` 会报 `Attempt to open script 'res://tests/xxx.gd' resulted in error 'File not found'`。
- 交互运行：`godot_run_project({project_path: "<绝对路径>"})`，成功后 `game_ready=true`，端口默认 9090。
- 停止：`godot_stop_project`。若实例是 external（用户在编辑器里启动），不要杀进程，提示按 F8。
- 改 `project.godot` 前提醒用户关闭编辑器。

### 常用命令

```text
# S01–S12 移动验收
godot_run_headless({project_path:"C:\Users\zhangxian\Documents\ruin-knight", scene:"scenes/tests/movement_test.tscn"})

# L1 全程机器人 + 相机校验
godot_run_headless({..., scene:"scenes/tests/l1_traversal_test.tscn"})

# RK-001/002/003 运行时契约
godot_run_headless({..., scene:"scenes/tests/scene_contract_test.tscn"})

# 宪法检查（退出码必须 0）
python tools/check_constitution.py        # 加 --quiet 只输出结论
```

---

## 2. M1 完成情况（12 项）

| 项 | 内容 | 验证方式 |
|---|---|---|
| RK-001 | 320×180 / 1280×720 / canvas_items + 整数缩放 / Nearest | 契约测试 |
| RK-002 | 6 输入动作（键鼠+手柄）/ 7 碰撞层 layer_names | 契约测试 |
| RK-003 | 玩家 CharacterBody2D + 16×24 身体 + 8×14 碰撞盒 + 脚贴地 | 契约测试 + 截图 |
| RK-004 | 地面移动 90 / 加速 900 / 摩擦 1200 | S01、S02 |
| RK-005 | 跳 v0=320 / g_up=914.29 / g_down=1462.86 | S03–S05 |
| RK-006 | 跳跃距离 + 相机死区 ±16、垂直锁定 | S06、S07、L1 遍历 |
| RK-007 | 土狼时间 0.10s | S08、S09 |
| RK-008 | 跳跃缓冲 0.10s | S10、S11 |
| RK-009 | 单段跳 + 3px 拐角修正 | S12、corner |
| RK-010 | 灰盒测试房 + 帧率≥58 | 冒烟 + `[debug] fps=60` |
| RK-011 | L1 S0–S4（0–1800） | L1 遍历 zone/检查点 |
| RK-012 | L1 S5–S8（1800–3200，低穹顶 48px，终点门） | L1 遍历 + 截图 |

M1 退出标准：S01–S12 可复现 ✓；L1 起点→终点不掉出世界 ✓；60FPS ✓；`check_constitution.py` 退出 0 ✓。

最近一次实测结果（可直接复现）：

- movement（参数外置 + 半步重力后复跑）：`fails=0`。S01 vx=90.00 dx=5.25；S02 slide=2.67；S03 apex=21；S04 height=56.07；S05 fall=0.283s vy=402.3；S06 x=55.3 dx=57.02；S07 x=59.9 dx=61.68 fell；S08 coyote=0.083；S09 coyote_expired；S10 buffered=0.083；S11 buffer_expired；S12 airborne；corner corrected_x=95.0 direct_x=200.0。
- L1：`frames=2108 x=3132.9 goal=true respawns=0 camera_violations=0`；zone S0→S8 全触发；checkpoint 1@1080、2@2200 均 active；goal_reached x=3150。
- 契约：`contract fails=0`。
- 宪法：`PASS: 全部宪法检查通过`，exit 0。

---

## 3. 文件清单与职责

### 脚本
| 文件 | 职责 / 关键点 |
|---|---|
| `scripts/player/player.gd` | 玩家控制器。手感数值一律来自 `@export var tuning`（类型 `PlayerTuningRes`，preload 自 `scripts/resources/player_tuning.gd`）；脚本内不再出现 90/900/1200 等数值，跳跃参数通过 `tuning.get_jump_velocity()` / `get_jump_gravity()` / `get_fall_gravity()` 每次调用推导 |
| `scripts/resources/player_tuning.gd` | 手感参数资源（`extends Resource`，不用 class_name，跨文件走 preload）。三组 `@export_group`：水平移动（max_speed 90 / acceleration 900 / friction 1200 / air_acceleration 700 / max_fall_speed 420）、跳跃（jump_height 56 / time_to_apex 0.35 / fall_gravity_multiplier 1.6）、容错（coyote_time 0.10 / jump_buffer_time 0.10 / corner_correction 3）；每个 `@export_range` 带单位后缀。推导：`v0=2h/t`、`g_up=v0/t`、`g_down=g_up×倍率`，均不存储 |
| `scripts/camera/follow_camera.gd` | 水平死区 ±16；朝向前瞻 `look_ahead` 12 px 写在 `offset.x`（`look_ahead_speed` 100 px/s 缓动，浮点 move_toward、写入 `roundf` 取整）：\|vx\| ≥ `look_ahead_start_speed` 45 px/s 时缓到「移动方向 × 12」，低于 45 保持当前 offset 不回正（防停下回正、防点按甩镜头）；房间边缘钳 0 防露白；x clamp [半屏宽, room_width-半屏宽]，半屏宽由视口 320/2/`zoom.x` 推导（不再写死 160）；y = room_height/2（垂直锁定）；中心浮点累积、赋值时 `round()` 消除半像素闪烁；`shake_offset: Vector2` 预留屏幕震动；`reset_look_ahead()` 供重生/换房间瞬移前清零 offset+震动并对齐中心（`change_scene` 新实例天然为 0，无需调用）；`target/room_width/room_height` 通过 `set()` 注入 |
| `scripts/levels/graybox_level.gd` | L1 运行时搭建：13 段 StaticBody2D+CollisionShape2D+Polygon2D；地形 y=148/132/116，S4 116/84，S5 天花板底 68（净高 48），S7 高台 116；ZONES S0–S8；检查点 1@1080、2@2200（48px Area2D，0.30s 亮起）；终点门 Area2D@3150；y>260 重生；公开 `is_goal_reached()`、`respawn_count()` |
| `scripts/levels/test_room.gd` | 640 宽测试房；3 格坑 160–208（坑底 top=180）；台阶 y=132@256、y=116@320 |
| `scripts/debug/fps_monitor.gd` | 每秒 `print("[debug] fps=%d frames=%d")` |
| `tests/movement_test.gd` | S01–S12 + corner；用 `Input.action_press/release` 注入；每步 `await physics_frame` 再 `await process_frame`；`_new_world` 用 `child.free()`；`_add_floor` 建 16 厚地板 |
| `tests/l1_traversal_test.gd` | 实例化 L1，机器人右移；RayCast2D probe position `(6,-2)` target `(0,8)` mask 1；on_floor 且 (is_on_wall 或 probe 未命中) 时按 jump 2 帧；逐帧校验相机 x∈[159.9,3040.1]、y≈90 |
| `tests/scene_contract_test.gd` | 分辨率/拉伸/过滤/输入/层/玩家尺寸契约 |

### 场景
`scenes/player.tscn`（Player：layer=2，mask=1，floor_snap_length=4，挂 `tuning = ExtResource("res://data/player_tuning.tres")`；CollisionShape2D 8×14 position (0,-7)；Body Polygon2D 16×24 画在 -8,-24..8,0；Head 金色）、`scenes/levels/l1_graybox.tscn`、`scenes/levels/test_room.tscn`、`scenes/tests/{movement_test,l1_traversal_test,scene_contract_test}.tscn`。

### 配置
`project.godot`：viewport 320×180；window override 1280×720；stretch mode canvas_items、scale_mode integer；`[rendering] textures/canvas_textures/default_texture_filter=0`；`[layer_names]` 7 层（world/player/player_attack/enemy/enemy_attack/projectile/trigger）；6 个 input 动作均含键盘+手柄事件；`run/main_scene=res://scenes/levels/l1_graybox.tscn`；`application/run/max_fps=60`。

---

## 4. 已踩过的坑（修 bug 前先看，避免重蹈）

### 4.1 物理帧顺序决定跳跃手感
当前 `_physics_process` 顺序：`_update_buffer → _handle_horizontal → _handle_jump_input → _apply_gravity(0.5δ) → 记录 pre_move_vy → move_and_slide → _correct_ceiling → _apply_gravity(0.5δ) → _post_move`。即**半步重力（速度 Verlet）**：重力每帧调用两次、各半帧。

- 半步顺序实测 apex=21 帧、高度 56.07 px、落地 vy=402.3、dx=57.02，与解析值（56.0 / 405 / 56.4）基本重合。
- 历史对照：改之前「整帧重力 + 先位移后重力」实测 apex=21、高度 58.74、vy=414.5、dx=58.52；把重力放在起跳前实测 apex=22 帧、滞空约 0.65s、水平位移 58.5，S06 会超上界。
- 落地速度取**位移起点**的 `velocity.y`（第一次 `_apply_gravity` 之后），比帧首速度多半帧重力；取帧首会得到 390.1，低于 S05 的 392.9 下界——这不是手感问题，是测量口径问题。
- `_apply_gravity` 在 `is_on_floor() and not _jump_used` 时提前 return；顶点判定用 `velocity.y >= -0.001`；落地帧 `_post_move` 把 `velocity.y=0`。

### 4.2 S06 的 58.7 上界现在是余量
规格正文写 56.4±2（上界 58.4），但 `docs/specs/player-movement.md` 附录 A 允许离散实现留余量，测试上界取 58.7。半步重力后实测 dx=57.02，已落在 56.4 附近；上界之所以不下调，是为了容纳「整帧重力 + 先位移后重力」这类朴素顺序（会跑到 58.5–58.7）。**如果用户报"跳跃距离太长/太短"，先确认期望以哪段口径为准，不要直接改常量，也不要只改测试上界。**

### 4.3 Sprite2D offset 符号与 style-bible 相反（2026-11-09 已订正）
style-bible 旧版写"脚底 = offset.y = 帧高/2 = +16（32×32 帧）"。实测 Godot 4.7：`centered=true` 时 `get_rect()` 左上 = offset - size/2。offset +16 会把帧画到节点下方 32px，**不是脚底贴原点**。M1 因此用 Polygon2D 直接画 -24..0（脚底锚点），未使用 Sprite2D。M2 接 SpriteFrames 时必须注意，否则角色会悬空/陷地。backlog 验收只查 16×24、8×14、脚贴地，已满足。

**订正结论（style-bible v0.4）**：`offset.y = 帧高/2 − 脚底行号`；脚底贴帧底即 `−帧高/2`（32×32 → `-16`，Boss 64×64 → `-32`，苔鸦按帧中心 → `0`）。`docs/style-bible.md` §1.2 表格与规则 1.20、`docs/backlog.md` RK-019/RK-022 已同步改。headless 探针实测（Godot 4.7.2）：32×32 帧 `offset.y=+16` → `get_rect().end.y=32`；`-16` → `end.y=0`；64×64 `+32` → `end.y=64`，`-32` → `end.y=0`。验收断言用 `get_rect().end.y == 0`，不要凭文档数字。

### 4.4 测试几何的坑
- RayCast2D 起点若在地板碰撞体内部（如 position.y=+1），**不会命中**，机器人会误判没地面不停乱跳并掉坑。必须从地面之上起（y=-2）向下探 8px。
- S07（4 格坑跳不过）必须把坑底做得足够宽（`_add_floor(-100,500,100)`），否则角色会从平台下方穿过一直下落，测试永远等不到"落坑"。
- `PackedVector2Array` **没有** `get_bounding_rect()`（会报 "Cannot find member get_bounding_rect in base PackedVector2Array"）。用 `Rect2(poly[0], ZERO)` 再逐点 `expand`。

### 4.5 工具链的坑
- headless 的 `project_path` 用相对路径会找不到脚本，见 §1。
- `python tools/check_constitution.py` 原来第 179 行查找 `rendering/textures/canvas_textures/default_texture_filter`，而 project.godot 实际键是 `[rendering]` 段下的 `textures/canvas_textures/default_texture_filter`，导致永远误报失败。**已改为正则 `^textures/canvas_textures/default_texture_filter\s*=\s*(\d+)$` 且只接受 0/1。** 这是对共用 CI 脚本的修改，若用户不接受，需回退并找到正确检查方式。
- 宪法检查要求：所有 `var` 显式类型（`var x := ...` 可以）；文件名 snake_case；所有 `print` 含 `[模块]`；viewport 320×180；不动 `.godot/`。
- `bin/*.png` 在项目树内，Godot 会自动生成 `.import` 并缓存到 `.godot/`，属正常现象；截图仅作证据。

---

## 5. 仓库当前状态（未提交）

```text
 M project.godot
 M tools/check_constitution.py
?? bin/m1_l1_goal.png
?? bin/m1_l1_s5_low_ceiling.png
?? bin/m1_l1_start.png
?? scenes/levels/
?? scenes/player.tscn
?? scenes/tests/
?? scripts/camera/
?? scripts/debug/
?? scripts/levels/
?? scripts/player/
?? tests/l1_traversal_test.gd
?? tests/movement_test.gd
?? tests/scene_contract_test.gd
```

未 commit（宪法 §7：不自行提交）。旧文件 `scripts/hello.gd`、`scripts/junk.gd`、`scenes/hello.tscn` 仍在，已不是主场景，可按需清理。

---

## 6. 建议的下一步 / 可能的 bug 入口

用户提到要"修 bug"，但未说明具体现象。新对话应先让用户给出：**复现步骤 + 期望 vs 实际 + 是否有报错/日志**，再按下列入口定位：

1. **移动手感**：先跑 `scenes/tests/movement_test.tscn`，确认 S01–S12 是否仍全过；若测试过但手感不对，问题在容差/规格解读而非代码。
2. **掉出世界/卡墙**：`scenes/tests/l1_traversal_test.tscn` 的 `respawns` 应保持 0；非 0 时打印卡住位置（x,y）再对照 `graybox_level.gd` 的 SEGMENTS。
3. **低穹顶顶头**：S5 天花板底 y=68、地板 y=116，净高 48；玩家 24 高，理论上可站可跳。若出现"跳起被卡"，检查 `_correct_ceiling` 的 `test_move` 偏移（±1..3）是否把玩家推出。
4. **相机**：`follow_camera.gd` 的 clamp 是 [160, room_width-160]，320 宽视口；若相机越界，先看 `room_width` 是否被正确 set。
5. **渲染/分辨率**：确认 `project.godot` 的 stretch 与 filter 未被回退；契约测试可直接验证。
6. **脚本报错**：用 `godot_run_headless --script` 或 `godot_validate_script`，不要开 debug:true 跑逻辑（eval 会被禁用）。

---

## 7. 给新对话的开场提示词（可直接粘贴）

```text
项目根 C:\Users\zhangxian\Documents\ruin-knight（Godot 4.7.2 mono）。
先读 .github/copilot-instructions.md 和 docs/m1_handoff.md，再动手。
M1 灰盒已完成且未提交，不要重做 M1，也不要 git commit。
我要修一个 bug：<在这里写现象、复现步骤、期望 vs 实际、报错/日志>。
先用现有测试（scenes/tests/movement_test.tscn、l1_traversal_test.tscn、
scene_contract_test.tscn）确认基线，再定位；改动要小，最后跑
python tools/check_constitution.py 并汇报。
```
