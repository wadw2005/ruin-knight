# RK-018 交接文档：temple 瓦片接入 Godot「Terrain 自动拼贴」（16 块 Match Sides）

> 自包含交接。新对话只需读本文件 + `.github/copilot-instructions.md` 即可开工，不必回溯 RK-018 的对话。
> 目标不是再做一轮美术，而是把已有的 8 张 v7 瓦片**转成 Godot 4 的 Terrain 图集**，让关卡里用笔刷一涂就自动成型。

## 1. 一句话目标与验收标准

**目标**：为 `temple` 石质地形做一套 **16 块自包含瓦片**（不是当前 8 张分层叠加），配置为 Godot 4 TileSet 的 `Terrain`（`Match Sides`，2⁴ = 16 种组合），并做一个演示场景：刷一段「3×5 小岛 + 一根竖柱 + 一条横条」时，编辑器/代码自动选到正确的块（左上角 / 顶边 / 横条中段 / 竖柱顶 … 与用户给的参考截图一致）。

**验收**：

1. 演示场景里自动拼出的形状，与参考图的读法一致：外拐角收边、内拐角不断边、竖柱有顶有底、横条有左右端；
2. 16 块在 4×4 平铺 / 场景拼装下**看不到接缝**；
3. 全部程序化生成（0 gen），可重放；
4. 五条自检脚本 exit 0（见 §8）；
5. **不自行 `git commit`**（宪法 §7.6）。

## 2. 当前起点（RK-018 已交付什么）

素材（已在工作区，**未提交 git**）：`assets/tiles/temple/` 下 8 张 16×16 PNG + 各自 `.import`。

| 文件 | 色数 | 颜色 | 用途 |
| --- | --- | --- | --- |
| `temple_floor_top_a_16x16.png` | 4 | `#ead4aa` `#e8b796` `#3e8948` `#733e39` | 可站地面（顶边苔线 + 受光棱 + 砖底倒角） |
| `temple_floor_top_b_16x16.png` | 4 | 同上 | 同上 + 裂纹与缺角 |
| `temple_floor_moss_a_16x16.png` | 4 | 同上 | 重度苔化地表 |
| `temple_fill_stone_16x16.png` | 3 | `#b86f50` `#733e39` `#c28569` | 内部填充（砖身） |
| `temple_fill_moss_16x16.png` | 4 | `#b86f50` `#733e39` `#c28569` `#3e8948` | 苔化填充 |
| `temple_wall_side_16x16.png` | 3 | `#5a6988` `#3a4466` `#262b44` | **背景墙**（冷灰） |
| `temple_platform_thin_16x16.png` | 4 | `#ead4aa` `#e8b796` `#c28569` `#733e39` | 单向薄平台（y≥6 透明） |
| `temple_ceiling_under_16x16.png` | **3** | `#5a6988` `#3a4466` `#262b44` | 天花板底面 |

生成器：`out/rk018/build_tiles.py`（可重放）。可复用的 helper：

- `course(g, top, face, mortar, joints, body=7)` —— 一皮砖：面 7 px + 灰缝 1 px，**砖宽 8、皮高 8、上下皮错缝 4**（v5 起全批统一模数，v7 不变）；
- `pits(seed, color, pct, rows, cols, allow, grow=0.45)` —— numpy `RandomState` 固定种子的 2 px 小簇麻点；
- `moss_line(g, gaps=(5,11,15), shadow="E")` —— 第 0 行苔线 + 苔簇 + 苔影；
- `lit_edges(g, hi, joints, tops, span=5)` —— 每皮砖面顶行 + 竖缝右侧 1 px 受光（光固定左上）；
- `bevel(g, rows=(6,14))` —— 砖面最下一行压 `#733e39`，出凸起感；
- `widen(g, y0, y1, x)` —— 去掉一条竖缝造宽砖，破 8×8 重复；
- `overlay(g, {(x,y): ch})`、`to_img(g)`、`not_seam(joints, rows)`、`seam_report()`。

色族纪律（v4 起确立，**不要打破**）：暖土石族（`#ead4aa` 顶光 / `#e8b796` 受光面 / `#c28569` 中面 / `#b86f50` 暗面 / `#733e39` 缝与阴影）只给可站面与其正下方；冷灰族（`#5a6988` / `#3a4466` / `#262b44`）只给背景墙与天花板；苔族（`#3e8948` / `#193c3e`）只做苔。

## 3. 硬规格（沿用 RK-018，违反即 FAIL）

- 瓦片 **16×16**，整张即瓦片（无条带、无帧）；命名 `{区域}_{材质}_{变体}_{宽}x{高}.png`，宽高写整张尺寸；
- **单张 ≤4 色**；alpha 只有 0/255（本轮预计全不透明，除薄平台）；
- 颜色必须 ⊆ `docs/palette/endesga-32.hex`；
- **地形瓦片不加描边**，`#181425` 出现 0 次（`tools/check_palette.py` 的 `OUTLINE_EXEMPT_DIRS` 已含 `assets/tiles`）；
- 光来自左上；灰盒网格原点 `y ≡ 4 (mod 16)`（地面 y=148 / 平台 132 / 116 / 84）；
- `.import` 由 `out/rk018/mkimport.py` 生成：`dest` 哈希 = `md5("res://" + 相对路径)`（实测与引擎一致），`uid` 自造并全仓去重；
- **不许用 AI 生成瓦片**（全程序化，0 gen）。

## 4. 技术方案（三步）

### 4.1 烘焙 16 块自包含瓦片

新建 `out/rk018/build_terrain_set.py`（沿用同目录的 helper，import `build_tiles`）。对每个 mask 生成一块 16×16：

- **上边不连（bit 上 = 1 表示「上面也是地面」，所以「上=0」才是暴露的地表）** → 第 0 行画苔线（复用 `moss_line`），即「能站」的视觉标记；
- 上边连（上=1）→ 不画苔，砖身从 y0 开始延续，仍按 8 px 皮高算，保证跨瓦片错缝连续；
- 左边不连 → x=0 收 1 px 暗边 `#733e39`（可参差 1 px 破直线）；右边同理 x=15；
- 下边不连 → y=15 收 1 px 暗边；下边连 → 砖身延续；
- 每皮砖都要 `lit_edges`（A=`#ead4aa`）+ `bevel`（E=`#733e39`），保持 v7 的体块感；
- 内部块（1111）就是纯砖身，等价于 v7 的 `fill_stone` 观感。

16 种组合（bit 顺序 **上右下左**，与参考截图一致）：

| mask | 名字 | 相连边 |
| --- | --- | --- |
| `0000` | 孤立单块 | 都不连 |
| `1000` | 竖柱底 | 只有上 |
| `0100` | 横条左端 | 只有右 |
| `0010` | 竖柱顶 | 只有下 |
| `0001` | 横条右端 | 只有左 |
| `1100` | 左下角 | 上·右 |
| `0110` | 左上角 | 右·下 |
| `0011` | 右上角 | 左·下 |
| `1001` | 右下角 | 上·左 |
| `1010` | 竖柱中 | 上·下 |
| `0101` | 横条中段 | 左·右 |
| `1110` | 左边 | 上·右·下 |
| `1011` | 右边 | 上·下·左 |
| `1101` | 底边 | 上·左·右 |
| `0111` | 顶边 | 左·右·下 |
| `1111` | 内部 | 四边都连 |

命名建议：`temple_ground_{mask}_16x16.png`（例：`temple_ground_0110_16x16.png`）。输出目录仍 `assets/tiles/temple/`，或新开 `assets/tiles/temple/terrain/`（二选一，写进 prompts 记录）。

### 4.2 配置 TileSet + Terrain

新建 `assets/tiles/temple/temple_tileset.tres`（可用脚本或 `godot_headless_op` 的 `create_resource` / `manage_resource`）：

- `TileSet`，`tile_size = Vector2i(16, 16)`；
- `TileSetAtlasSource`，texture = 图集 PNG，`texture_region_size = 16×16`，每块 `create_tile(Vector2i(x, y))`；
- `add_terrain_set()` → `set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_SIDES)`；`add_terrain(0)`；
- 每块 `atlas.get_tile_data(coords, 0)`：`set_terrain_set(0)`、`set_terrain(0)`，然后按 mask 设置 4 个 peering bit：`TileSet.CELL_NEIGHBOR_TOP_SIDE` / `RIGHT_SIDE` / `BOTTOM_SIDE` / `LEFT_SIDE`（值为 0 表示同 terrain 相邻）；
- 图集排布建议 4×4（16 块）或按名字任意排，只要 coords 与 mask 对应表写清楚；
- **Godot 4.7 API 细节不要凭记忆写**：不确定时查官方文档（Context7），宪法 §6 禁止编造 API。

### 4.3 演示场景

新建 `out/verify/accept_rk018_terrain.gd` + `.tscn`（`Node2D`，`texture_filter = TEXTURE_FILTER_NEAREST`，视口 320×180）：

- 页 [1]：16 块各 4×4 平铺 + 16 px 网格线（复用 `out/verify/accept_rk018.gd` 的 `_tiled()`）；
- 页 [2]：**自动拼贴演示** —— 用 `TileMapLayer` 代码刷「3×5 小岛 + 一根竖柱 + 一条横条」，与参考图同构；
- 可选页 [3]：同一形状但用当前 8 张分层法拼一遍，做「分层 vs Terrain」对照；
- 键位沿用 RK-018：`1/2/3` 切页、`TAB`、`G` 参考线、`P` 存图（存到 `out/verify/accept_rk018_terrain_*.png`）、`ESC`；
- **踩过的坑必须避免**：`out/verify/accept_rk018.gd` 的 `_draw_montage()` 曾因 label 名对不上而 `return -1` **静默跳过**，导致整页从 v4 起没画过地表块。新脚本任何「找不到资源/图块」的分支都要 `push_warning`，不许静默。

## 5. 分步计划（默认 A，照此执行，不要自行扩大范围）

| 步 | 内容 | 产出 |
| --- | --- | --- |
| D1 | `build_terrain_set.py` 烘焙 16 块 + 拼 4×4 预览图 | 16 张 PNG、`out/rk018/preview/terrain_16_8x.png` |
| D2 | 目检（1× 与 8×）+ 修形（最多 2 轮，见 §9 停损） | 定稿 16 张 |
| D3 | 生成 16 个 `.import`（`out/rk018/mkimport.py`）并校验 | `.import` ×16、`check_imports.py` 0 mismatch |
| D4 | 建 `temple_tileset.tres`（Terrain / Match Sides） | `.tres` |
| D5 | 建演示场景 + headless 与截图验收 | `accept_rk018_terrain.tscn/.gd`、3 张截图 |
| D6 | 写 `art_source/prompts/temple_terrain_16x16.md`（六问 + 报废小节 + 必填字段） | prompts 记录 |
| D7 | `docs/credits.md` §1/§2/§3 + `docs/handoff_rk018_terrain.md`（若需要）+ 五条自检 | 全 exit 0 |

## 6. 关键路径与工具约定

- Python：`C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`（带 numpy / Pillow 12）；
- PowerShell **不展开 glob**；控制台是 GBK，脚本打印中文会乱码但**不影响判断**；调用脚本用 `$py='...'; & $py 'script'`；
- Godot：4.7.2 mono，**必须**通过 `godot_*` 工具启动（`godot_run_project` / `godot_run_headless` / `godot_command` / `godot_screenshot` / `godot_stop_project` / `godot_validate_script` / `godot_headless_op`），**严禁**用 `pwsh` 直接跑 Godot（沙箱会拦 `user://` 写入并 signal 11）；
- headless 验收：`godot_run_headless({scene:"out/verify/accept_rk018_terrain.tscn", quit_after:6})`；
- 有窗截图：`godot_run_project` → `godot_command key_press` → `godot_screenshot` → 解码 base64 写盘 → `godot_stop_project`；
- 验收场景读纹理用 `Image.load(ProjectSettings.globalize_path(path))` + `ImageTexture.create_from_image`，**绕开 `.godot/imported/*.ctex`**。
- **前置（新环境必做）**：跑 headless 前先用编辑器打开一次项目，让 `temple_ground_atlas_4x4_64x64.png`、`temple_named_atlas_4x2_64x32.png` 与 8 张命名瓦片生成 `.godot/imported/*.ctex`；否则 `load("res://assets/tiles/temple/temple_tileset.tres")` 返回 null（`[ext_resource] referenced non-existent resource`），`out/rk018/probe_l2_final.gd` 会 exit 1。**不得手写 `.godot/`（宪法 §8）**。

## 7. 交付清单

- 16 张瓦片 PNG + 16 个 `.import`（若决定放进子目录，路径要一致）；
- `assets/tiles/temple/temple_tileset.tres`；
- `out/verify/accept_rk018_terrain.gd` / `.tscn` / 3 张截图；
- `art_source/prompts/temple_terrain_16x16.md`；
- `docs/credits.md`：§1 登记 16 张 + `.tres`、§2 披露（**非 AI**：自写 Python + Pillow）、§3 复核行；
- **不做**：`project.godot` 改动、`data/*.tres` 改动、`data/anim_table.tres`（瓦片不计入 122 帧总账）、灰盒关卡改造。

## 8. 自检（全部 exit 0 才算完成）

```powershell
$py='C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe'
& $py 'tools/check_palette.py' '--strict'
& $py 'tools/check_art_source.py' '--strict'
& $py 'tools/check_constitution.py'
& $py 'out/rk018/audit_names.py'
& $py 'out/rk018/check_imports.py'
```

外加：`godot_validate_script` 通过、headless 验收打印 `ok=` 全绿、截图目检无接缝。

## 9. 禁令与停损

- 瓦片不加描边、不出现 `#181425`；单张 ≤4 色；不用 AI 生成；
- 预览图一律写 `out/rk018/preview/`（**不能进 `assets/`**，否则 `check_palette.py` 会扫到并 FAIL）；
- 不改无关文件；不改 `.godot/`；改 `project.godot` 前先提醒用户关编辑器；
- **停损**：自动拼贴仍见接缝、或 16 块之间错缝读不出来，修 2 轮不通过 → 停下来问用户，不要无限重做；
- **不自行 `git commit`**。

## 10. 当前未提交的改动（提交时注意）

- `M`：11 个既有素材的 `.import`（Godot 把 `dest` 哈希规范化为 `md5("res://"+路径)`）—— 用户已裁定**保留**，建议单独一条 `chore:` 提交；
- `M`：`docs/credits.md`、`tools/check_palette.py`（D1 扩 `OUTLINE_EXEMPT_DIRS`）；
- `??`：`assets/tiles/temple/` 下 8 张 PNG + 8 个 `.import`、`assets/sprites/fx/` 下 3 件新 FX + 3 个 `.import`、`art_source/prompts/` 下 2 份记录、`docs/handoff_rk018.md`、`docs/handoff_rk018_terrain.md`（本文件）。

RK-018 的五条自检当前全绿：`check_palette.py --strict` PASS 60 张（17 张免描边）、`check_art_source.py --strict` PASS（36 原图）、`check_constitution.py` 八项 PASS、`audit_names.py` 60/0、`check_imports.py` 11 imports / 0 mismatch；headless 验收 `tiles=8 fx=3 ok=11 bad=0`。

## 11. 开工前需要用户确认的两件事

1. **范围**：只做 `temple_ground` 一套 16 块？还是同时做「苔化版地面」「背景墙」「薄平台（3 块：左 / 中 / 右）」？建议先做地面一套跑通流程，其余按需再加；
2. **是否改造关卡**：建议**不动** `scenes/levels/l1_graybox.tscn`（现在是运行时用 `StaticBody2D + RectangleShape2D` 搭的灰盒），只新建演示场景；等 Terrain 跑通后再单开任务接入关卡。

## 12. 新对话开场白（直接粘贴）

```text
读 AGENTS.md 与 .github/copilot-instructions.md，再读 docs/handoff_rk018_terrain.md。
按 §5 的 D1 开工：先写 out/rk018/build_terrain_set.py 烘焙 temple_ground 的 16 块 16×16
（Match Sides，bit 顺序 上右下左，命名 temple_ground_{mask}_16x16.png），出预览图并自检；
之后按 D2–D7 走完，全部程序化（0 gen）。每步小步自检，不自行 commit。
```
