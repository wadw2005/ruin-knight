# 地形瓦片：temple_ground 16 块 Terrain 瓦片（16×16 · Match Sides · 全程序化）

> 覆盖 `assets/tiles/temple/temple_ground_{mask}_16x16.png` 共 16 张 + 图集 `temple_ground_atlas_4x4_64x64.png`。
> 用途：给 Godot 4 的 TileSet Terrain（`TERRAIN_MODE_MATCH_SIDES`）提供**自包含**的 16 种邻接形态，
> 让 `TileMapLayer.set_cells_terrain_connect()` 能自动拼出小岛 / 横条 / 竖柱 / 洞，不再手工挑瓦片。
> 来源：`docs/handoff_rk018_terrain.md` §4.1–§4.2；规格依据 `docs/style-bible.md` §4.3（地形瓦片无描边）。
> **本次 0 gen，纯程序化**：生成器 `out/rk018/build_terrain_set.py`，重放必得同一组像素。
> 与 RK-018 的 8 张 v7 瓦片同族同色：地表块照 `floor_top_a/b`（4 色），砖身块照 `fill_stone`（3 色）。
>
> 两处已知偏离（登记在此，不隐去）：
> 1. 16 张整块铺满 16×16，**没有**给旧 8 张的"上边苔线+暗边"之外的任何额外留白；`0000` 这类孤立块上边有苔、左右下三边收暗边，属于设计（见 §3）。
> 2. 验收场景第 3 页改成"1× 原生尺度接缝观察"，**不做** handoff §4.3 里"分层拼法 vs Terrain 拼法"的对照页——分层对照需要手工挑旧 8 张瓦片且极易挑错，原生尺度接缝更直接对应 handoff §9 的停损判据。

- 入库文件名：`temple_ground_0000_16x16.png` … `temple_ground_1111_16x16.png`（16 张，mask 为上右下左四位）+ `temple_ground_atlas_4x4_64x64.png`（图集，TileSet 用）
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：**非 AI**：Python 3 + numpy（`RandomState` 固定种子散点）+ Pillow 12.3.0（`Image` 直写 RGBA）；无生成模型、无外部素材
- 种子：缺角用 `np.random.RandomState(7000 + int(mask, 2))`（16 块各不相同、可重放）；麻点用 `pits()` 的百分比参数（2.0/2.2/2.5/6.0）而非随机种子；脚本内无时间/环境依赖
- 提示词：N/A（程序化）。等价输入 = §2 结构常量 + §3 的 mask→(面/苔/收边) 规则 + 色表（§1）
- 人工实质修改说明：**100% 人工构造**，不存在"原图被修改"；每一像素来自字符网格 + 程序化散点，全程未手改 PNG。定稿前有 2 轮程序化返工，见 §6

## 0. 开工六问

- 画布与可见框：单张 16×16，画布即瓦片、无内边距（瓦片靠边平铺，不是精灵）；不设"身体可见框"，取而代之的硬约束是"四周不得出现 #181425"且"暴露边必须是 1 px #733e39 暗边"
- 基准帧或成组：**成组但静态**——16 块是一套邻接形态，彼此不构成动画；不涉及帧间位移，直接用原生 16×16 作画（不需要"画布 ≈ 身体最大边 2–4×"那条规则）
- 武器/独立层：无武器、无独立层；16 块全是地形底材，刀光/特效不在本批（FX 见 `fx_falling_rock_debris.md`）
- 帧数帧率循环：每块 1 帧、无 fps、无循环；帧总数已锁死 16 块（2⁴ 种邻接），**不自行加帧**
- 色板上限与描边：单张 ≤4 色、alpha 只有 0/255（16 块全 255，不透明）、**无描边**（`assets/tiles` 在 `tools/check_palette.py` 的 `OUTLINE_EXEMPT_DIRS` 内）；颜色必须 ⊆ `docs/palette/endesga-32.hex`
- 预算与报废余量：计划 0 gen、实际 0 gen（不花钱，允许报废轮次不限）；停损点 = 平铺/拼贴仍能读出接缝或错缝，修 2 轮不通过就停下来问用户（handoff §9）

## 1. 逐块色表与 md5

地表块（mask 最高位 = 0，即上边不连）走 `floor_top_a/b` 的 4 色族：

| 文件 | mask | 尺寸 | 色数 | 颜色 | md5 |
| --- | --- | --- | --- | --- | --- |
| `temple_ground_0000_16x16.png` | 0000 孤立 | 16×16 | 4 | `#3e8948` `#733e39` `#e8b796` `#ead4aa` | `e794c00ac04e6b156b9914eb841c1c2a` |
| `temple_ground_0001_16x16.png` | 0001 横条右端 | 16×16 | 4 | 同上 | `36119bc88c77ee132feaee9aef5dde59` |
| `temple_ground_0010_16x16.png` | 0010 竖柱顶 | 16×16 | 4 | 同上 | `76b0dd7c21c32fe50be62e05de8459cb` |
| `temple_ground_0011_16x16.png` | 0011 右上角 | 16×16 | 4 | 同上 | `82cf322a76490527a311724c85a5404c` |
| `temple_ground_0100_16x16.png` | 0100 横条左端 | 16×16 | 4 | 同上 | `9f66679181323d67db176771e3e29244` |
| `temple_ground_0101_16x16.png` | 0101 横条中段 | 16×16 | 4 | 同上 | `2f0a9ee4b06c34c1360dbecb47587b6d` |
| `temple_ground_0110_16x16.png` | 0110 左上角 | 16×16 | 4 | 同上 | `e16effc313403b9d6a54da1792d54a76` |
| `temple_ground_0111_16x16.png` | 0111 顶边 | 16×16 | 4 | 同上 | `c65639010b47566cb7e0c4863bd686c3` |

砖身块（mask 最高位 = 1，上边相连、不画苔）走 `fill_stone` 的 3 色族：

| 文件 | mask | 尺寸 | 色数 | 颜色 | md5 |
| --- | --- | --- | --- | --- | --- |
| `temple_ground_1000_16x16.png` | 1000 竖柱底 | 16×16 | 3 | `#733e39` `#b86f50` `#c28569` | `deba6ad6857a6e9160464e248b4e552d` |
| `temple_ground_1001_16x16.png` | 1001 右下角 | 16×16 | 3 | 同上 | `98be7ca2a75f8c8fe70de8b89058bb96` |
| `temple_ground_1010_16x16.png` | 1010 竖柱中 | 16×16 | 3 | 同上 | `9d3a6b06ea641144506dbeebfc19b6d0` |
| `temple_ground_1011_16x16.png` | 1011 右边 | 16×16 | 3 | 同上 | `804be3989bede65d75e023e16e4b46cb` |
| `temple_ground_1100_16x16.png` | 1100 左下角 | 16×16 | 3 | 同上 | `17baf5b09df5de19cee28fe3508b2145` |
| `temple_ground_1101_16x16.png` | 1101 底边 | 16×16 | 3 | 同上 | `83dc440c45edcb98ecdf1c402ea766e3` |
| `temple_ground_1110_16x16.png` | 1110 左边 | 16×16 | 3 | 同上 | `a290358b98a2c30592402374e64e6be4` |
| `temple_ground_1111_16x16.png` | 1111 内部 | 16×16 | 3 | 同上 | `b74c36a36b0b1a6d336a3314703df811` |

图集 `temple_ground_atlas_4x4_64x64.png`：64×64、6 色（两族并集）、alpha 全 255、`#181425` 0 次、md5 `fd5168ef62ed6d99bf6d95eb0e3c30fd`。
索引规则 `int(mask, 2)` → `x = i % 4, y = i // 4`（与 `make_tileset.gd` 的 `create_tile(Vector2i(i%4, i>>2))` 一致）。

两族并集 6 色：`#3e8948` `#733e39` `#b86f50` `#c28569` `#e8b796` `#ead4aa`。
`#181425`（描边色）在 16 块里出现 0 次、alpha 只有 255 一种——地形瓦片不描边，接缝靠明暗分带读出来。

## 2. 结构常量（`out/rk018/build_terrain_set.py`）

与 RK-018 v7 **完全同模数**（沿用 `build_tiles.py` 的 `course/pits/lit_edges/widen/bevel/moss_line`）：

- 皮高 8 px = 砖面 7 px + 灰缝 1 px；砖宽 8 px = 石面 7 px + 竖缝 1 px；上皮竖缝 x=0/8，下皮错缝 x=4/12。
- `course(g, top, face, mortar, joints, body=7)`：砖面 `top..top+6`，灰缝 `top+7`，竖缝列 `joints % 16`。
- 两块皮：`course(0, face, "E", (0, 8))` + `course(8, face, "E", (4, 12))`。
- `widen(g, y0, y1, x)`：x 列若是灰缝则复制 x+1，把上皮 x=8 / 下皮 x=12 的竖缝抹掉，制造一条比 8 px 更宽的砖，破 16 px 平铺的等距重复。
- **顺序硬约束**：`widen()` 必须在 `lit_edges()` **之前**（与 v7 的 `t_floor_top_a` 同序），否则受光列被复制成 2 px 亮线（§6 第 1 条）。
- `lit_edges(g, hi, joints, tops, span)`：受光左棱（左上方向光）。地表块上皮 `tops=(1,)`、下皮 `tops=(8,)`，`span=4`；砖身块上皮 `tops=(0,)`、下皮 `tops=(8,)`，`span=4`。
- `bevel(g, rows=(6, 14))`：把 y=6 / y=14（砖底）压暗一档，形成每皮砖的"砖底阴影"。
- `moss_line(g, gaps=(5, 11))`：y=0 苔线 + y=1 苔簇/苔影 + y=2..3 苔影，`gaps` 处露石面。**gaps 不含 15**——否则瓦片右缘断苔，跨块出现 1 px 缺口（§6 第 4 条）。
- `pits(...)`：麻点只落内部列，竖缝列 / 受光列一律不许落。地表块 `pits("E", 2.5, rows 3-5, allow_up)` + `pits("E", 2.0, rows 10-13, allow_lo)`；砖身块 `pits("Cc", 6.0, rows 2-5)` + `pits("Cc", 6.0, rows 10-13)` + `pits("E", 2.2, 同两段, 按行选表)`。
- 每块一个 2 px **缺角**，贴着倒角行：地表块 `cx ∈ [2,3,4,5,6,10,11], cy=5`；砖身块 `cx ∈ [2,6,7,8,9,10,11], cy=13`。目的：破平铺重复，并与下方暗边连成"砖块破角"而不是地面上一个黑洞（§6 第 5 条）。
- 收边（`edges=True`）：左/右/下暴露边**整列/整行压 `#733e39`**；上边暴露不画暗边——那一行是苔线。

## 3. mask → 形态规则（bit 顺序：上 右 下 左）

`BIT_UP=8, BIT_RIGHT=4, BIT_DOWN=2, BIT_LEFT=1`；`surface = (mask & 8) == 0`。

| mask | 形态 | 面/受光 | 苔 | 收边 |
| --- | --- | --- | --- | --- |
| 0000 | 孤立单块 | B / A | 有 | 左 + 右 + 下 |
| 0001 | 横条右端 | B / A | 有 | 左 + 下 |
| 0010 | 竖柱顶 | B / A | 有 | 左 + 右 |
| 0011 | 右上角 | B / A | 有 | 左 |
| 0100 | 横条左端 | B / A | 有 | 右 + 下 |
| 0101 | 横条中段 | B / A | 有 | 下 |
| 0110 | 左上角 | B / A | 有 | 右 |
| 0111 | 顶边 | B / A | 有 | 无 |
| 1000 | 竖柱底 | D / Cc | 无 | 左 + 右 + 下 |
| 1001 | 右下角 | D / Cc | 无 | 左 + 下 |
| 1010 | 竖柱中 | D / Cc | 无 | 左 + 右 |
| 1011 | 右边 | D / Cc | 无 | 左 |
| 1100 | 左下角 | D / Cc | 无 | 右 + 下 |
| 1101 | 底边 | D / Cc | 无 | 下 |
| 1110 | 左边 | D / Cc | 无 | 右 |
| 1111 | 内部 | D / Cc | 无 | 无 |

`A=#ead4aa B=#e8b796 Cc=#c28569 D=#b86f50 E=#733e39`。**1111 是纯砖身**（≈ `fill_stone` 观感），**0000 是唯一四周全收边 + 顶苔的块**。

## 4. 接缝自检（脚本内，0 problems 才落盘）

- 结构：≤4 色 / 颜色 ⊆ 色板 / `#181425` 0 次 / alpha 只有 0·255。
- 灰缝：y=7 与 y=15 整行 `#733e39`；上皮竖缝 x=0（自第 3 行起）、下皮竖缝 x=4 为 `#733e39`。
- 宽砖：x=8（rows 4-5）、x=12（rows 10-13）不得复现灰缝。
- 连通边：暴露边整列/整行必须全暗；**相连边不得出现孤立暗点**，且与 `edges=False` 版本逐像素一致（保证拼起来无缝）。
- 苔：只出现在 `surface` 块，且 ≥8 px；砖身块 0 px。
- `seam_scan()`：演示拼贴里相邻两块边界上连续暗线 >2 px 判失败。实测 worst dark-pair run = **2 px at (1,2,7)**（= row6 倒角 + row7 灰缝，属正常分带），通过。

## 5. TileSet 与验收场景

- `assets/tiles/temple/temple_tileset.tres`（`out/rk018/make_tileset.gd` 生成，92 行）：`tile_size 16×16`、`terrain_set_0/mode = 2`（MATCH_SIDES）、1 个 terrain `temple_ground`、`TileSetAtlasSource` 的 `texture_region_size 16×16`、逐格 `terrains_peering_bit/<side> = 0`（该边相连）或省略（该边空着）。
- 位规则：mask 位为 1 → peering bit `0`；为 0 → `-1`。
- 验收场景 `out/verify/accept_rk018_terrain.tscn` + `accept_rk018_terrain.gd`（`godot_run_project` 有窗跑，键位 1/2/3 切页、TAB、G 网格、P 截图、ESC）：
  - 页 1：16 块各 2× 铺开 + mask 标签（单块自检）。
  - 页 2：`TileMapLayer.set_cells_terrain_connect()` 刷 3×3 小岛 / 3×1 横条 / 1×3 竖柱 / 1×1 孤立块（2× 放大），逐格比对 `get_cell_atlas_coords()` 与期望 mask → `check kind=terrain cells=16 bad=0`。
  - 页 3：12×7 大岛 + 中间 2×2 洞 + 上方悬空横条（1× 原生尺度）看接缝。
- headless：`godot_run_headless(scene="out/verify/accept_rk018_terrain.tscn", quit_after=6)` → exit 0，
  16 行 `check kind=tile … verdict=ok`、`check kind=tres assertions=66 bad=0`、`check kind=terrain cells=16 bad=0`、`summary tiles=16 bad=0`。
- 截图：`out/verify/accept_rk018_terrain_page1.png` / `page2.png` / `page3.png`（1280×720，窗口 4× 拉伸）。
- **重要前置**：新 PNG 的 `.godot/imported/*.ctex` 只有在编辑器 import 之后才存在。仓库当前没有它们的 ctex，
  因此 `load(res://…temple_tileset.tres)` 会在 headless 下返回 null（`[ext_resource] referenced non-existent resource`）。
  验收脚本已按 `.import` 里的 `dest_files` 预判 ctex 是否存在：不存在就直接用同一份 PNG 在内存里建等价 TileSet
  （`tileset key=source value=code_fallback reason=atlas_not_imported`），并对 `.tres` 文本做 66 条结构断言。
  用户在编辑器里打开一次项目后，`_ts_source` 会自动变回 `tres`，同一条命令即可验证真资源。

## 6. 报废版本与原因

本次 0 gen，无"报废作业"；下面是 2 轮程序化返工（每轮都由脚本自检报错定位，不是靠肉眼猜）：

1. **返工 1（4 个真问题一起修）**
   - `widen()` 写在 `lit_edges()` 之后 → 受光列被复制成 2 px 亮线（自检报宽砖区出现成对亮像素）。
   - `pits()` 的 allow 表漏掉下皮竖缝 x=4 → 麻点把灰缝涂成 `#c28569`（自检报 `BAD 1000 joint x4 row 10`）。
   - `pits()` 的 E 点落在受光列 x=9 / x=13 → 被 `widen()` 复制成 2 px 暗块（自检报 `BAD 1110 wide brick x8 row 4`）。
   - `moss_line()` 默认 `gaps=(5, 11, 15)` 在 x=15 断苔 → 跨块出现 1 px 苔缺口，改成 `(5, 11)`。
2. **返工 2（观感）**：缺角原本落在砖面中部，拼起来像"地面中间一个黑洞"；移到贴倒角行（地表 `cy=5`、砖身 `cy=13`）后与砖底阴影连成破角。

停损未触发：修完 2 轮后 8× 拼版 / 3×3 平铺 / 3× 拼贴演示里接缝完全读不出。

## 7. 交接与重放

- 重放：`python out/rk018/build_terrain_set.py`（写 16 张 PNG + 图集 + `out/rk018/preview/terrain_*.png`，自带结构自检，exit 0 才算过）。
- `.import`：`python out/rk018/mkimport.py assets/tiles/temple/temple_ground_*.png`（已存在则 skip，`--force` 才重写；uid 一旦写定不要洗）。
- TileSet：`godot_run_headless(script="out/rk018/make_tileset.gd")` 重新生成 `temple_tileset.tres`。
- 验收：`godot_run_headless(scene="out/verify/accept_rk018_terrain.tscn", quit_after=6)`；有窗看画面用 `godot_run_project` 同一场景。
