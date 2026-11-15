# 冷色庭院图集（warm→cold 派生）· RK-023

- 入库文件名：`temple_ground_atlas_4x4_cold_64x64.png`、`temple_named_atlas_4x2_cold_64x32.png`
  （均在 `assets/tiles/temple/`）；另派生素材 `temple_cold_tileset.tres`（L2 的 TileSet，纹理指向这两张冷色图集）。
- 原图（art_source 原始生成区）：无独立原图——本批由 2 张已入库暖色图集派生（`temple_ground_atlas_4x4_64x64.png`、
  `temple_named_atlas_4x2_64x32.png`），派生脚本即生成器 `tools/recolor_tiles.py`，属程序化后处理，0 gen。
- 生成日期：2026-11-15
- 工具 / 模型 / 版本：自写 Python 3.12 + Pillow 11.0.0 调色板映射脚本（`tools/recolor_tiles.py`），无 AI 模型。
- 种子：不适用（确定性映射，逐像素替换，无随机）。
- 提示词：不适用（程序化派生，无生成提示词）。
- 人工实质修改说明：人工决定映射表（用户在 A 路线试色中从 v1/v2/v3/v4 四版里选定 v1），脚本只做精确槽位替换；
  未做任何手绘修补，输出像素 = 输入像素按映射表替换。

## 开工六问

- 画布与可见框：与暖色原件逐像素同尺寸（地形图集 64×64 = 4×4 格 × 16 px；命名图集 64×32 = 4×2 格）。不重排、不缩放，砖模数与暖色版完全一致（8×8 皮/砖，缝 1 px）。
- 基准帧或成组：都不是帧——是静态图集；逐格与暖色版对齐（4×4 terrain 16 格 + 4×2 命名瓦片 8 格），只换颜色不换几何。
- 武器/独立层：不涉及（地形图集，没有武器或特效层）。
- 帧数帧率循环：不涉及（无动画，无帧数/fps/循环）。
- 色板上限与描边：单瓦片 ≤4 色（图集逐格实测每格 ≤4 色；整张图集 5 色 / 6 色，暖色版 6 / 9 色，合并后下降）；alpha 仅 0/255；瓦片本来就免描边（`check_palette` 的 OUTLINE_EXEMPT_DIRS 含 `assets/tiles`）；所有色值 ⊆ Endesga 32。
- 预算与报废余量：0 gen（纯脚本），无报废风险；停损点 = `tools/recolor_tiles.py --check` 报 DRIFT 即回到脚本重跑，不手改 PNG。

## 映射表（v1，用户选定）

| 暖色槽（源） | 冷色（目标） | 石族位置 |
|---|---|---|
| `#733e39` 暗棕（灰缝/暗棱） | `#3a4466` | 石暗 |
| `#b86f50` 中棕（砖身暗面） | `#5a6988` | 石中 |
| `#c28569` 浅棕（砖身受光） | `#8b9bb4` | 石亮 |
| `#e8b796` 米黄（顶面） | `#c0cbdc` | 石高光 |
| `#ead4aa` 奶油（顶面最亮） | `#c0cbdc` | 石高光 |
| `#3e8948` 苔绿 | 保留 | 苔族（不参与换色） |

> 已知取舍：`#e8b796` 与 `#ead4aa` 合并到同一个 `#c0cbdc`，于是图集顶层两排砖由 4 色降为 3 色、顶面失去一级明暗。
> 这是 v1 试色被选中时的一致结果；若以后要让顶面保留两级高光，只改 `tools/recolor_tiles.py` 的 `SLOT_MAP` 一行
> （`#e8b796 → #8b9bb4`）并重跑，不需要重画。

## 使用方式（L1 与 L2 同源像素）

- **L2**：`scenes/levels/l2_temple.tscn` 的 `Ground`（TileMapLayer）挂 `temple_cold_tileset.tres`，由引擎按地形规则自动拼格。
- **L1**：`scripts/levels/graybox_level.gd` 不建 TileMapLayer（段起点 x 不是 16 的整数倍，改 TileMapLayer 会迫使改布局与碰撞几何），
  改为从同一张 `temple_ground_atlas_4x4_cold_64x64.png` 用 `AtlasTexture` 取格：
  表层 `(3,1)`、台阶 `(2,1)`、填充 `(3,3)`、薄平台取命名图集 `(2,1)`；地面段 1 格高时向下补 3 行填充（`FOUNDATION_ROWS`，纯视觉、碰撞不动）。
- **垂直相位**：`_add_skin_rect()` 只对 x 套 16 px 相位、y 不套——所有段的 y ≡ 4 (mod 16)，旧写法会把地表格顶部 4 px（苔藓帽）裁掉。
- **天花板**是唯一例外：图集里没有「底面」格，仍用单张 `temple_ceiling_under_16x16.png`（本来就是石族冷灰），不计入冷/暖统计。
- **Boss 关**：`tile_palette = "warm"`（`data/levels/l1_layout.tres` 同字段的缺省值），仍用暖色图集，保留橙色地形。

## 逐张尺寸 / 色数 / md5

| 文件 | 尺寸 | 色数 | 色表 | md5 |
|---|---|---|---|---|
| `temple_ground_atlas_4x4_cold_64x64.png` | 64×64 | 5 | `#3a4466` `#3e8948` `#5a6988` `#8b9bb4` `#c0cbdc` | `95aa283c0771d40ffd98192f3d41d574` |
| `temple_named_atlas_4x2_cold_64x32.png` | 64×32 | 6 | `#262b44` `#3a4466` `#3e8948` `#5a6988` `#8b9bb4` `#c0cbdc` | `921f7c8aee88aaa145926bcc6e934e97` |
| `temple_cold_tileset.tres` | — | — | 由脚本从 `temple_tileset.tres` 派生，只换 2 条 ext_resource（路径 + uid）与根 uid | `6696c4f407f8da5588871fa1728be5d5` |

> 首版曾额外派生 4 张单张冷色瓦片（floor_top_a/b、platform_thin、fill_stone）。L1 改为从图集取格后它们不再被任何场景或脚本引用，
> 已删除（从未入库），以免留下未使用素材。

## 报废

无报废版本：本批 0 gen、纯确定性映射，首跑即通过全部色板/尺寸规则。
（试色阶段的 v2 / v3 / v4 三版只在 `out/rk023/tint/` 下比较观感，未入库、不构成报废；首版的 4 张单张冷色瓦片是「改用图集取样」后的方案收敛，不是画坏报废。）

## 附录 A 十二问自检

| # | 问题 | 答案 | 证据 |
|---|---|---|---|
| 1 | 尺寸 / 帧宽高与文件名一致 | 是 | 图集 64×64 / 64×32，`check_asset_names` 通过 |
| 2 | 只用 Endesga 32 | 是 | 色表全部命中 `docs/palette/endesga-32.hex`（32 色），脚本内含断言 |
| 3 | alpha 仅 0/255 | 是 | 脚本对非 0/255 直接报错；`check_palette` alpha 规则通过 |
| 4 | 外轮廓 1 px `#181425` 闭合 | — | 瓦片免描边（`assets/tiles` 在 `OUTLINE_EXEMPT_DIRS`） |
| 5 | 高光左上 / 暗部右下 | 是 | 与暖色版逐像素同布局，只换色相；石族明暗顺序保持（`#c0cbdc` > `#8b9bb4` > `#5a6988` > `#3a4466`） |
| 6 | 无地面投影 | 是 | 派生不改几何，暖色版本就无投影 |
| 7 | 脚底贴帧底 | — | 不涉及角色帧 |
| 8 | 条带等宽无间隔 | — | 图集格宽 16 整除 64 / 64，`check_appendix_a` Q8 通过 |
| 9 | 填黑缩小剪影可辨 | — | 瓦片不参与剪影盲测 |
| 10 | 危险 / 蓄力 / 可收集色使用正确 | — | 瓦片不含危险色（无 `#e43b44` 等），`art_metrics` 背景危险色块仍为 0 |
| 11 | 文件名符合第 7 节正则 | 是 | `temple_<material>_cold_<w>x<h>.png`，`check_asset_names` 通过 |
| 12 | 来源已记录 | 是 | 本记录 + `docs/credits.md` §1 冷色行 |

结论：机器项全「是」，豁免/不适用项已注明，允许入库。

## 复跑

```bash
py -3.12 tools/recolor_tiles.py --tileset          # 重新派生 2 张图集 + 冷色 TileSet
py -3.12 tools/mkimport.py                          # 新 PNG 缺 .import 时补一份（已存在不动）
py -3.12 tools/recolor_tiles.py --tileset --check   # 与磁盘比对，漂移则 exit 1
```
