# 背景接入指南（RK-020 三层视差背景 · 关卡设计用）

> 读完本文即可把三套视差背景接到任意关卡里，不需要回看 RK-020 的对话。
> 素材与判据细节见[已退役交接稿索引](history/handoff_retired_2026-11-16.md)（原 RK-020 交接稿，2026-11-16 退役）；美术规范见 [style-bible.md](style-bible.md) §1.13 / §3.7 / §4.4。

## 1. 30 秒接入（三步）

1. 关卡场景里实例化 `res://scenes/backgrounds/parallax_bg.tscn`，节点名用 `Background`；
2. 设 `scene_key` = `l1_temple` / `l2_ruin` / `boss` 之一；
3. **删掉关卡自己画的整屏不透明背景**（否则会盖住视差层）。

`.tscn` 里就是这几行：

```
[ext_resource type="PackedScene" path="res://scenes/backgrounds/parallax_bg.tscn" id="5_bg"]

[node name="Background" parent="." instance=ExtResource("5_bg")]
scene_key = "l1_temple"
```

节点本身不建子节点、不需要对齐坐标、不需要知道关卡多长——三层由脚本在 `_ready()` 里按 0.2/0.5/0.8 建好，横向靠 `Parallax2D.repeat_size` 无限循环。

## 2. 现有三套背景

| `scene_key` | 对应关卡（GDD） | 文件 | 色数 远/中/近 | 备注 |
| --- | --- | --- | --- | --- |
| `l1_temple` | L1 苔痕前庭（3200 px） | `assets/backgrounds/l1_temple/bg_l1_{far,mid,near}_320x180.png` | 4 / 8 / 8 | 夜空 + 星 + 山脊 + 神殿剪影；中层月照地雾 + 断柱/断旗/半埋雕像 |
| `l2_ruin` | L2 断旗回廊（4200 px） | `assets/backgrounds/l2_ruin/bg_l2_{far,mid,near}_320x180.png` | 8 / 8 / 8 | 亮石瓦片城墙 + 4 券洞 + 塌顶；中层无雾带（断旗/塌砖/积水） |
| `boss` | Boss 锈王座厅（480 px = 入口廊 160 + 场地 320） | `assets/backgrounds/boss/bg_boss_{far,mid,near}_320x180.png` | 5 / 8 / 8 | 锈橙遗迹内部 + 塌券洞 + 破碎王座（画面偏右 cx=232；两座月光拱窗已在 2026-11-14 重做时拆掉） |

## 3. 节点与参数（由 script 固定，关卡不要改）

| 层 | `scroll_scale` | `repeat_size` | `repeat_times` | 不透明行 | 内容职责 |
| --- | --- | --- | --- | --- | --- |
| far | 0.2 | (320, 0) | 3 | y0..179（满幅） | 天空/墙面、最远剪影、承担 §5.2 亮度（L2/Boss 靠远层墙） |
| mid | 0.5 | (320, 0) | 3 | y≈32..147（Boss 整面墙；L1 55..179、L2 112..147） | 主体构件（断柱/断旗/王座/积水等）+ 亮度带 |
| near | 0.8 | (320, 0) | 3 | y≈139..147（铁链已于 2026-11-14 删除，只留脚线上方窄边） | 脚线上方 1..4 px 的碎石/草尖毛边 |

- 整个 `Background` 节点 `z_index = -10`，子层随父节点同层；玩家与地板保持默认 0 即在其上。
- **中/近层 y148..179 是透明**——地面以下交给 RK-018 地板，背景不抢地面。
- 数值来源于 style-bible §1.13 / §3.7，**不要为了迁就某个关卡去改滚动比或加第 4 层**；要改先问用户。

## 4. 为什么 320 px 的图能配 3200 px 的关卡

`Parallax2D.repeat_size = (320, 0)` 让该层内容每 320 px 自动重复一次（`repeat_times = 3` 表示同时在视口里保留 3 份，足够覆盖最大滚动偏移）。所以：

- **一张 320×180 图 = 任意长度关卡**，不要按关卡宽度贴多份，也不要 `repeat_size = (关卡长度, 0)`。
- 代价：背景特征每 320 px 重复一次，3200 px 的 L1 会看到 10 次。这是 2026-11-14 已批准的取舍（P0 接受）。若以后要破周期，做法是给同一场景多生成 2–3 个 320 变体并按 x 轮换，**属新增美术量，需先问用户**。

## 5. 关卡设计必须遵守的 5 条

1. **不要画整屏不透明背景**：`l1_graybox.gd` 原来那块 3200×180 的 `Polygon2D`（`COLOR_BACKDROP = 1a1c2c`）已删除，就是被背景层替代的。新关卡同理，只留 `Background` 节点。
2. **不要把地板/地形抬到盖住 y116..148**：这一带是 §5.2 灰度判据的取样带，背景在这里的亮带是「角色与背景 20% 明度差」的唯一来源；挡住它等于让判据失效，视觉上角色也会和背景糊在一起。
3. **地板用 RK-018 瓦片**：`assets/tiles/temple/temple_tileset.tres` + `TileMapLayer` + `set_cells_terrain_connect(cells, 0, 0)`，`TileMapLayer.position = (0, 4)`，地表行 y=148。参考 `out/verify/accept_rk020.gd` 的 `_build_ground()`。
4. **不要用旧式的 `ParallaxBackground` + `ParallaxLayer`**：本套用 Godot 4.7 的 `Parallax2D`（已实测 0.200/0.500/0.800）。两套混用会出现双重位移。
5. **不要改 `assets/backgrounds/` 下的 PNG**：要改走生成脚本（`tools/bg_gen/bg_{l1,l2,boss}.py`）并复跑验收，见 handoff §10。用户在 Pixelorama 里手改后交付的 PNG 也必须先登记成 `tools/bg_gen/hand_edits.py` 的补丁（或对应开关），否则下一轮复跑会把手改抹掉。

## 6. 自检（接入后必须做）

```powershell
# 1) 脚本语法：用 godot_validate_script 或 --check-only
# 2) 关卡能起、背景三层都建出来（期望 3 行 [bg] layer + 1 行 [bg] ready）
godot --headless --path . scenes/levels/<your_level>.tscn --quit-after 120
# 3) 宪法机械自检
python tools/check_constitution.py
```

人工验证（3 点截图法）：把玩家瞬移到关卡 **起点 / 中点 / 终点** 各截一张，确认
① 三层都在动、远近速度不同；② 左右边缘没有接缝（不出现竖线或断层）；③ 背景没有盖住玩家/地板（z 序正确）；④ 重复发生时没有明显「卡一下」。

自动判据（若关卡要进验收脚本）沿用 `out/verify/accept_rk020.gd` 的口径：
- 接缝 `wrap ≤ max(2.0, 内部相邻列平均色差 p95)`；
- 三层合成 y116..148 平均明度与玩家 idle 帧（L=0.2645）差 ≥ 0.20；
- 32×32 分块危险色 = 0，全屏占比 ≤ 5%；
- 实测视差比 `1 - Δnode.x / Δcam.x` = 0.200 / 0.500 / 0.800（±0.02）。

## 7. 已知坑（都踩过）

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| 背景完全不显示 | 关卡自己画了整屏不透明 `Polygon2D` / `ColorRect` | 删掉，只留 `Background` 节点 |
| 地板上出现青绿色多边形 | `TileMapLayer.collision_visibility_mode = 1`（调试可视化） | 设回 0 / 删除该属性 |
| 背景盖住玩家或地板 | `z_index` 写反 | `Background` 的 `z_index = -10`，其它不动 |
| 纹理加载失败（新入库 PNG 尚未导入） | `.import` / `.ctex` 还没生成 | `parallax_bg.gd` 已内置回退：先 `load()`，失败则 `Image.load_from_file()` |
| 背景比地板「抖」半像素 | `follow_camera.gd` 每帧 `round()` 相机位置；视差层按浮点相机位移算 | 已知风险，320 px 视口下未观察到可见抖动；若出现，先固定相机逐帧比对截图，再考虑改相机或层位置取整 |
| 高分辨率 / zoom 下重复份数不够 | `repeat_times = 3` 按 320 px 视口估算 | 改 `parallax_bg.gd` 的 `REPEAT_TIMES`（唯一允许为分辨率调整的参数） |

## 8. 文件索引

| 文件 | 作用 |
| --- | --- |
| `scenes/backgrounds/parallax_bg.tscn` | 接入用节点（唯一需要实例化的场景） |
| `scripts/backgrounds/parallax_bg.gd` | 建三层、常量表 `SETS` / `SCROLL` / `REPEAT_TIMES`、`layer_node()` 取层 |
| `assets/backgrounds/{l1_temple,l2_ruin,boss}/*.png` + `.import` | 9 张成品 |
| `handoff_rk020（已退役）` | 美术侧判据、生成脚本、已知观感弱点 |
| `out/verify/accept_rk020.tscn` | 验收场景（6 页，headless 判据） |
| `out/verify/test_bg_{l1,l2,boss}.tscn` | 三个可玩测试关卡（短版 960/960/480，不入库） |
| `out/rk020/bg_{l1,l2,boss}.py` | 生成脚本（重放像素级一致） |

## 9. 还没接入的关卡

- **L1**：已接入 `scenes/levels/l1_graybox.tscn`（2026-11-14，用户 m03026 批准）。
- **L2**：`scenes/levels/l2_temple.tscn` 现在只有一块 16 格宽的地板（无玩家、无相机），真正的 L2 关卡（GDD §6.2，4200 px）尚未建立 → 建好场景后按 §1 三步接 `scene_key = "l2_ruin"` 即可。
- **Boss**：`scenes/enemies/boss.tscn` 是敌人不是场地；GDD §6.3 的 480 px 竞技场（入口廊 160 + 场地 320，地面 y=148，左右各一根 24×64 石柱 x=16~40 / x=280~304）需要新建关卡场景后接 `scene_key = "boss"`。

新建上述关卡属关卡设计任务，**不要顺手把战斗/演出一起塞进来**；背景接入只做 §1 三步。

> **排期裁定（2026-11-14，用户 m03115）**：L2 与 Boss 的关卡场景**在 M4 制作**（RK-038 / RK-039 / RK-041），做到那一步时按 §1 三步接入即可；本轮不新建这两个场景。
