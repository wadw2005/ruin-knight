# 交接：temple 瓦片集 + 落石 FX（RK-018，首套瓦片）

> 规则以 [.github/copilot-instructions.md](../.github/copilot-instructions.md) 为唯一权威来源；工艺全文见 [art_gen_pitfalls.md](art_gen_pitfalls.md)，开工卡六问已内联进 AGENTS.md。本文件只写 RK-018 的专属口径，**可独立开工，不需要上一轮对话的上下文**。

## 0. 前置状态（2026-11-13）

- git：HEAD `9e9a8fd`（条带/FX 命名修复），工作树干净。上一任务 RK-017 已交付并入库（`412e6e6`）。
- 帧总账 **79 / 122**，待做 43（仅 RK-019 Boss）。**RK-018 不加帧、不碰 `data/anim_table.tres`**。
- `assets/tiles/` 与 `assets/tiles/temple/` 只有 `.gitkeep`；`assets/backgrounds/l1_temple/` 也只有 `.gitkeep`；全项目 `*.tscn` 里 **TileMap / TileSet 0 命中**（L1 仍是色块灰盒）。
  → 这是项目的**首套瓦片**，没有同族资产可抄：风格锚点只有 style-bible 色板 + 既有角色像素（`assets/sprites/player/`、`assets/sprites/enemies/mossguard/`）。
- 余额：以 `get_balance` 为准（上次 **1558.20 gen**，Tier 1，2026-12-10 重置）。本任务计划 **0 gen**。

## 1. 任务范围

| 类别 | 数量 | 落位 | 优先级 |
|---|---|---|---|
| temple 瓦片（16×16） | **8 张** | `assets/tiles/temple/` | P0 · M2 · 第 07 课 |
| FX 新做 | **3 件** | `assets/sprites/fx/` | P0 |
| FX 复用（已入库，不返工） | 2 件 | `assets/sprites/fx/` | — |

`docs/backlog.md:67` 的验收口径：**单瓦片 ≤4 色；FX alpha 0/255、无描边、覆盖判定盒最远边**。

已知现成 FX（RK-017 产物，直接复用）：
- `assets/sprites/fx/fx_stone_bullet_6x6.png`（泣石像石弹，4 色，带描边——已验收，不返工）
- `assets/sprites/fx/fx_telegraph_mark_16x16.png`（泣石像落点虚影，2 色）

## 2. 硬规格（不是自由发挥）

- **瓦片 16×16 固定**（style-bible §1.4 :58）。
- **网格原点 y = 4**：地面/平台 y = 148/132/116/84 全是 `4 mod 16`；按 y=0 铺会整体差 4 px。验收场景与文档都按这个写。
- **地形瓦片无描边**（§4.3 :217）：瓦片四周**不得出现 `#181425`**；顶面瓦片**顶部 1 px 高光线**（`#c0cbdc` 或 `#8b9bb4`）。
- **单瓦片 ≤4 色（含高光）**、**单特效 ≤4 色**（§2.9 :192）；alpha 只有 0/255；所有颜色必须 ⊆ `docs/palette/endesga-32.hex`。
- **无缝**：左右/上下平铺同款不得出现单像素亮线或暗缝；图案周期 8 或 16，边沿与对侧自洽。
- 光来自**左上**：高光在顶行（必要时左列），阴影在底/右。
- 色族只用石族 `#c0cbdc` / `#8b9bb4` / `#5a6988` / `#3a4466` / `#262b44` 与苔族 `#63c74d` / `#3e8948` / `#265c42` / `#193c3e`（§3 色族表 :148）。**瓦片禁用红橙与青**（青/红是泣石像蓄力与苔鸦预警的专用语义，§5.3）。
- 命名 `{区域}_{材质}_{变体}_{宽}x{高}.png`（§7.2 :327，例 `temple_wall_moss_a_16x16.png`）。**瓦片没有帧，所以宽高写整张尺寸**——这与条带「写单帧尺寸」不同，别混。
- **石柱 24×64、碎石平台 48×8 是 prop，不做成 16×16 瓦片**（§1.12 :106-107）；本轮不做 prop。
- FX：无描边、≤4 色、透明背景、**必须盖满判定盒最远边**；放 `assets/sprites/fx/`。

## 3. 已给建议的裁定（默认全取 A）

> 用户要求「打包开工文档，我要开新对话」，未逐条拍板；**默认按 A 执行**。新对话里用户若改口，以用户为准，并把改动记进 `docs/credits.md`。

| # | 问题 | A（默认） | 备选 |
|---|---|---|---|
| D1 | 瓦片无描边会被 `check_palette.py --strict` 判 FAIL（`OUTLINE_EXEMPT_DIRS = ("assets/sprites/fx",)` 只豁免 FX，`tools/check_palette.py:43`） | **扩豁免**：加入 `assets/tiles`，同步 docstring 与 `--strict` 文案，并在 `credits.md` 记一笔「依据 §4.3 地形瓦片无描边」 | 给瓦片加 #181425 描边（**违反 §4.3，不做**）；或只跑非 strict（等于放弃机械检查，不做） |
| D2 | 瓦片清单 | **8 张**（见 §4）：顶面 a/b、苔顶、填充石、苔填充、侧面、薄平台、天花板底面 | 6 张精简（去掉苔变体与天花板）／12 张扩展（加转角与断裂变体） |
| D3 | 生成路线 | **全程序化 0 gen**（Python 直接画 16×16，可无限迭代；AI 保证不了无缝接缝与 ≤4 色） | `create_image_pro` 10 gen / 64 候选 + 后处理量化到 4 色（接缝仍需手修，性价比低） |
| D4 | FX 范围 | **复用 2 + 新做 3**（落石 12×12、断旗虚影 26×26、石屑 4×4），全程序化 0 gen | 只做落石／石屑交给 `GPUParticles2D` 用纯色 Quad（仍建议给 4×4 纹理，省得引擎里画方块） |
| D5 | 是否出 TileSet 资源 | **不出**：本轮只交付 PNG + `.import` + 验收场景；TileSet `.tres` 与区块接入另开任务（同 RK-022 二期的口径） | 本轮顺手做 `temple_tileset.tres`（会把范围扩到 ProjectSettings/物理层，不建议） |

## 4. D2 的 8 张清单（4 色已定，先定色再画）

| 文件名 | 用途 | 4 色 |
|---|---|---|
| `temple_floor_top_a_16x16.png` | 地面顶面（受光面） | `#c0cbdc` 高光行 / `#8b9bb4` / `#5a6988` / `#3a4466` 缝 |
| `temple_floor_top_b_16x16.png` | 地面顶面变体（裂纹/缺角） | 同上，用 `#3a4466` 画 2–3 px 裂纹 |
| `temple_floor_moss_a_16x16.png` | 苔化顶面 | `#c0cbdc` / `#8b9bb4` / `#3e8948` / `#193c3e` |
| `temple_fill_stone_16x16.png` | 内部填充（无高光） | `#8b9bb4` / `#5a6988` / `#3a4466` / `#262b44` |
| `temple_fill_moss_16x16.png` | 苔化填充 | `#5a6988` / `#3a4466` / `#265c42` / `#193c3e` |
| `temple_wall_side_16x16.png` | 竖直侧面（ground/step 的边缘） | `#8b9bb4`（细高光） / `#5a6988` / `#3a4466` / `#262b44` |
| `temple_platform_thin_16x16.png` | 1 瓦片厚平台（顶亮底暗） | `#c0cbdc` 顶行 / `#8b9bb4` / `#5a6988` / `#262b44` 底行 |
| `temple_ceiling_under_16x16.png` | 天花板底面（低顶区） | `#8b9bb4` / `#5a6988` / `#3a4466` / `#262b44`（底行最深） |

灰盒关卡（`scripts/levels/graybox_level.gd:22-36`）的 4 种 kind —— ground / step / platform / ceiling —— 由这 8 张拼出：ground = top + fill，step = top + wall_side + fill，platform = thin，ceiling = under + fill。

## 5. D4 的 3 件 FX

| 文件名 | 用途 | 规格 |
|---|---|---|
| `assets/sprites/fx/fx_falling_rock_12x12.png` | 断旗落石 | 12×12，≤4 色，无描边，预留 1 px 边距（粒子旋转时不出框） |
| `assets/sprites/fx/fx_telegraph_mark_26x26.png` | 断旗落石虚影 | 26×26（style-bible :103 的 26 px），椭圆虚线环，2 色（`#2ce8f5`/`#0099db` 之外若场景偏青可用 `#8b9bb4`；先与 `fx_telegraph_mark_16x16` 保持同族） |
| `assets/sprites/fx/fx_rock_debris_4x4.png` | 石屑粒子纹理 | 4×4，2–4 色，给 `GPUParticles2D` 当 texture（引擎里只调 scale/rotation，不交付帧） |

> 石屑也可以完全交给粒子系统的纯色 Quad，但给一张 4×4 纹理成本是 0，且和石弹同族，建议做。

## 6. 可复用的脚本 / 工具（都已存在，别重写）

| 用途 | 文件 |
|---|---|
| 像素工具库（PAL / ascii / zoom / outline_fix / report） | `out/rk016/fixlib.py` |
| 程序化 FX 范例（6×6 石弹、16×16 虚影的画法） | `out/rk017/build_fx.py` |
| .import 生成（md5 哈希） | `out/pxo/mkimport.py` |
| .import 一致性审计（source_file/uid/哈希） | `out/rk016/check_imports.py` |
| 命名审计（大小写/尺寸后缀/前缀） | `out/rk018/audit_names.py` |
| 验收场景范式（三页：motion / sheets / chain） | `out/verify/accept_rk017.gd` + `.tscn`（已占位；本轮做 `accept_rk018` 时复制改） |
| 交付审计（帧数/脚底/alpha/描边/哈希） | `out/rk016/audit_all.py` |

- Python 必须用带 numpy 的那个：`C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`
- **PowerShell 不展开 glob**，`check_palette.py` 要显式列文件或传目录。
- 本任务 **不需要 MCP / 生成作业**（0 gen），所以不需要 `get_balance`、`create_image_pro`、`_submit_log.jsonl`。

## 7. 开工六问（预填，逐条抄进 prompts 记录）

1. **画布与可见框**：瓦片每张 16×16 **满画布**（瓦片无透明）；FX 各自 6/12/26/4 px、透明背景、主体预留 1 px 边距。
2. **基准帧或成组**：不是帧动画。先出 `temple_floor_top_a_16x16` 一张并做 4×4 平铺目检，像素语言与接缝过了再批量其余 7 张。
3. **武器/独立层**：无。
4. **帧数帧率循环**：0 帧（静态瓦片与 FX 静帧）；粒子运动由引擎驱动，不交付帧。
5. **色板上限与描边**：单瓦片 ≤4 色、**无描边**、顶面顶部 1 px 高光；FX ≤4 色、无描边要求。
6. **预算与报废余量**：**0 gen**（全程序化）；报废 = 重画，无余额风险；停损点 = 平铺仍见接缝/材质读不出，就停下问用户，不硬推 FX。

## 8. 交付清单（缺一不算完）

1. `assets/tiles/temple/` **8 张 PNG + 8 个 `.import`**。
2. `assets/sprites/fx/` **3 张新 FX + 3 个 `.import`**（复用 2 件已有，不重写）。
3. `art_source/prompts/` 记录 **2 份**：`temple_tileset_16x16.md`（8 张一批）、`fx_falling_rock_debris.md`（3 件一批）。新记录必须有
   **六问（§7 六行）+ 「报废版本与原因」小节 + 必填字段**（入库文件名 / 生成日期 / 工具 / 模型 / 版本 / 种子 / 提示词 / 人工实质修改说明），缺项 `check_art_source.py --strict` FAIL。
   程序化批次的「提示词」写 `N/A（程序化）` 并列出脚本路径与关键常量（照 `art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md` 范式）。
4. `docs/credits.md` §1 登记 + §2 披露（0 gen、程序化）+ §3 复核行。
5. 验收场景 `out/verify/accept_rk018.gd` + `.tscn`，仿 `accept_rk017`：
   - `[1] tiles`：8 张各 4×4 平铺，画 16×16 网格线，肉眼查接缝与高光行；
   - `[2] fx`：逐件 1× 与 8×，标尺寸与色数；
   - `[3] montage`：用 ground/step/platform/ceiling 四种 kind 拼一小段地形（含 3 格台阶与 1 个薄平台），**按网格原点 y=4** 摆放。
   `out/` 被 `.gitignore:6` 忽略，验收场景不入库（与 `accept_mossguard`/`accept_rk017` 同）。
6. **不做**：`temple_tileset.tres`、TileMap 场景、`project.godot`、`data/*.tres`。

## 9. 自检（三条全 exit 0 才算完）

```bash
python tools/check_palette.py --strict     # 11 张新图 + 既有 49 张全量
python tools/check_art_source.py --strict  # 记录字段 + 六问 + 报废 + 原图引用
python tools/check_constitution.py
```

额外两条（本任务特有）：
```bash
python out/rk018/audit_names.py            # 命名规范（瓦片写整张尺寸）
python out/rk016/check_imports.py          # .import 的 source_file / uid / 哈希
```
最后跑 headless 验收：`godot --headless --path . out/verify/accept_rk018.tscn --quit-after 6`（走 `godot_*` 工具，禁止 pwsh 起 Godot）。

## 10. 不要做的事

- 不给瓦片加 `#181425` 描边或任何深色边线（§4.3）；不把 `#181425` 画进瓦片任何像素。
- 不在 16×16 里塞 >4 色（含抗锯齿灰）；先定 4 色再画。
- 不用 AI 生成瓦片（接缝与 4 色都保证不了），除非用户当场改口。
- 不把石柱/碎石平台做成 16×16 瓦片；本轮不做 prop。
- 不写 `scenes/`、不碰 `data/anim_table.tres`、不动 `.godot/`、不改 GDD、不自行 `git commit`。
- **预览图不要写进 `assets/`**（放大图会被 `check_palette` 当成素材扫到 → 上一轮的 FAIL 就是这么来的）；一律写 `out/rk018/preview/`。

## 11. 停损与升级

- 平铺仍见接缝/材质读不出，修 2 轮不通过 → 停下问用户，不续推 FX。
- 想改「≤4 色」「无描边」「网格原点 y=4」「瓦片尺寸」任一 → 先问。
- FX 尺寸（6/12/26/4）与判定盒对齐有关 → 要改先问。

## 12. 新对话开场白（可直接复制）

> 读 AGENTS.md 与 `.github/copilot-instructions.md`，再读 `docs/handoff_rk018.md`；按 §3 的默认 A 开工（先做 D1：扩 `tools/check_palette.py` 的 `OUTLINE_EXEMPT_DIRS`），然后做 §4 的 8 张瓦片与 §5 的 3 件 FX，全部程序化。每步小步自检，不自行 commit。

## 13. 交付后追加：v3→v4 瓦片风格返工（2026-11-13）

用户看完成品反馈「瓦片整体风格偏灰，看不清哪里能站人」，贴了别人的暖土遗迹瓦片作参考，并裁定**选项 3**：可站面转暖土石族，背景墙与天花板底面保留冷灰压暗；要求"完成后用对照图对比最初版本"。

- **色族分工**：暖土石族 `#ead4aa`/ `#e8b796`/ `#c28569`/ `#b86f50`/ `#733e39` 只用于能站人的面及其正下方填充；冷灰族只用 `#5a6988`/`#3a4466`/`#262b44` 三色，只用于 `wall_side`（背景墙）与 `ceiling_under`（天花板底面）。原 v3 的 `#c0cbdc`/`#8b9bb4` 两个亮阶在瓦片里已不再使用。
- **§4 清单的意图修正**（相对本文件上游各节）：`wall_side` 从"台阶侧面"改为**背景墙**；苔藓从"满面撒"改为**只压顶边成一条线**；`fill_stone` 灰缝下由亮缝改**暗缝**；`platform_thin` 下半 10 行改**全透明**（单向平台下方透空，alpha 仍是 0/255 二值）。
- **拼法变更**（覆盖 §4 的 4 种 kind）：step = `floor_top_* + fill_* + fill_*`（不再夹 `wall_side`）；ceiling = `wall_side + ceiling_under`（内部也用冷灰，避免暖块出现在天花板上方）；ground / platform 不变。
- **验收场景同步改**：`out/verify/accept_rk018.gd` 的 step 与 ceiling 拼法、新增背景墙展示块、瓦片检查允许 alpha=0（`0 或 255` 才算二值）。headless 仍 `tiles=8 fx=3 ok=11 bad=0`。
- **仍 0 gen**；`.import` 不用重新生成（按路径取哈希）。v3 像素快照在 `out/rk018/before/`，对照图 `out/rk018/preview/compare_v3_vs_v4.png`（生成脚本 `out/rk018/compare_before_after.py`）。
- **待用户裁定**：3 件 FX（`fx_falling_rock_12x12` / `fx_rock_debris_4x4` / `fx_telegraph_mark_26x26`）仍是冷灰石色，与转暖后的寺庙瓦片色族不匹配。

## 14. 交付后追加：v4→v5 统一砖模数（2026-11-13）

用户贴他人遗迹瓦片用例，问「为什么他做的每个瓦片都是相同大小，而我们的瓦片不一样大，top 和内部瓦片不一样大小」。

**诊断（逐像素量过缝位）**：8 张画布本来就全是 16×16 —— 问题不在画布，在**内部砖模数**：

| 瓦片 | v4 的实际砖模数 |
| --- | --- |
| `floor_top_a/b`、`floor_moss_a` | 只有 x∈{0,8} 竖缝，y=1–13 无横缝 → 石块读作 **8×13 的大板** |
| `fill_stone` / `fill_moss` | y∈{0,8} 一皮砖；上带竖缝只在 x=0（砖宽 16）、下带 x=4（砖宽 12+4） |
| `wall_side` | 8 px 一档断面（x%8 三色），又是另一套 |

顶面与填充交界处两套模数对不上，眼睛就把它读成「两种大小的瓦片」；参考图全程同一套砖模数，所以看起来统一。

**v5 修法**：`out/rk018/build_tiles.py` 新增 `course(g, top, face, mortar, joints, body=7)`，全批统一成一套砖模数 ——

- 皮高 8 px = 砖面 7 px + 灰缝 1 px；砖宽 8 px = 石面 7 px + 竖缝 1 px；
- 上皮竖缝在 x=0/8，下皮错缝到 x=4/12（2:1 错缝，与参考图同读法）；
- 可站地面 / 苔化地面 / 内部填充 / 背景墙四类共用同一 `course()`，只有 `ceiling_under` 不做砖模数（天花板底面不该读作砖墙）；
- 明度台阶改为 顶面 `#e8b796` → 顶层填充 `#c28569` → 深层填充 `#b86f50`，灰缝统一 `#733e39`；`floor_moss_a` 的 4 色表里没有 `#733e39`，缝改暗绿 `#193c3e`；
- `platform_thin` 保持薄板（y0 高光 / y1–4 面 / y5 灰缝 / y≥6 透明），不做 8 px 皮高 —— 薄板本来就该比砖薄。

**结果**：8 张仍全 16×16、≤4 色（5 张 4 色 + 3 张 3 色）、alpha 只有 0/255、无 `#181425`、颜色全在 endesga-32；`wrap_x` 由 v4 的 70 降到 41（竖缝按 8 px 均匀分布，不再有整条 16 px 宽砖）。3×3 平铺目检：每皮错缝连续、砖块尺寸统一。验收场景 headless 复跑 `tiles=8 fx=3 ok=11 bad=0`。**仍 0 gen**；`.import` 不用重新生成。

**待裁定不变**：3 件 FX 仍是冷灰石色，是否同批转暖；以及 Godot 启动时重写的 11 个既有 `.import`（`dest` 哈希被引擎规范化）留用还是还原。

## 15. 交付后追加：v6 地面顶面加苔线（2026-11-13）

用户原话：「3 件 FX 暂时不更改，我希望地面（top）上面能有苔藓，让人一眼就知道这是地表」——即**FX 维持冷灰不动**（v4 起的那条待裁定关闭），但可站地面必须有苔。

**做法**：新增 `moss_line(g, gaps, shadow)`，把苔藓压在地表瓦片的第 0 行：

- `floor_top_a` / `floor_top_b`：y0 苔线 `#3e8948`，留 3 处缺口（x=5/11/15）露出石面 `#e8b796`；y1 补 9 处苔簇 + 4 处苔影；y2–y3 三处苔影与两处垂根；
- `floor_moss_a`：重度苔化（`gaps=(7,)`，只留 1 处缺口），y1–y2 继续加苔、y3 加苔影、y4–y5 沿 x=0/8 垂到第二皮；
- 苔影一律用暖褐 `#733e39`（不用暗绿，否则顶面瓦片会超 4 色）；三张顶面瓦片的色表因此统一为 `#e8b796 #c28569 #3e8948 #733e39`，灰缝与 `fill_stone` 同色，地面/填充交界不会出现绿缝与褐缝并存；
- 代价：顶面瓦片不再有 `#ead4aa` 高光行（苔线本身就是"能站"的标记），`#ead4aa` 只留在 `platform_thin`（薄板不苔）；
- `fill_stone` 保持无苔（"内部"与"地表"的差别），`fill_moss` 仍是苔化填充。

**候选对比**（都在 `out/rk018/preview/moss_top_candidates.png`，脚本 `out/rk018/try_moss_top.py`，未入库）：①苔线 + 暗绿缝 ②`#ead4aa` 高光留缺口 ③苔线 + 暖褐缝（选定）④满苔 + 暖褐缝。

**结果**：8 张仍全 16×16、≤4 色（5 张 4 色 + 3 张 3 色）、alpha 只有 0/255、无 `#181425`、全在 endesga-32；`wrap_y` 由 127 降到 59（苔线比高光行暗，与上一张板底灰缝落差小）。headless 验收 `tiles=8 fx=3 ok=11 bad=0`。**仍 0 gen**；`.import` 无需重生成。

**验收场景的静默 bug（本轮修掉）**：`out/verify/accept_rk018.gd` 的 `_draw_montage()` 一直按 `"floor_top_a"` 这类文件名风格传参，而 `TILES` 里的 `label` 是短名 `"top_a"`，`_tile_id()` 找不到就 `return -1` 静默跳过——所以 [3] montage 页其实从 v4 起就没画过地表瓦片，看上去"永远停在旧版本"。修法：`_tile_id()` 两边都先 `trim_prefix("floor_")` 再 `trim_prefix("temple_")` 归一化比对，并在找不到时 `push_warning`，以后不会再静默失败。修后重拍三张截图，montage 页的 ground/step/moss 顶面均能看到苔线。

**已裁定（用户 2026-11-13）**：11 个既有 `.import` 的引擎规范化**保留**，不还原。依据：`.import` 里的 `path` / `dest_files` 只指向 `.godot/imported/<name>-<md5>.ctex`（该目录被 `.gitignore` 第 2 行忽略），哈希 = `md5("res://"+相对路径)`（实测 `fx_stone_bullet_6x6` = `726f0e11…` 与 md5 结果一致）；旧值由上一批手搓脚本按别的算法写入。还原不稳定——下次开编辑器或 headless 导入，引擎会再写回标准值，这 11 个文件会重新变 M。`uid` 未变，场景按 `uid://` 引用，两侧都不影响功能。建议单独作为一条 `chore:` 提交，与 RK-018 的主体改动分开（尚未提交）。

## 16. 交付后追加：v7 受光棱与砖底倒角（2026-11-13）

用户原话（m00776）「画面过于死板，没有生气，暖色瓦片没有高光，是否需要修改？」，随后补（m00784）「细节部分也比较少」。三条可量化病因：① 砖面单色平涂，一皮砖只有一个颜色，只靠灰缝明度差把砖读出来，没有受光面/背光面的转折；② 逐张只有 3 个明度档（面 / 缝 / 苔）；③ 砖模数虽是 8×8 错缝 4，但每块砖长得一模一样，3×3 平铺下就是规则马赛克，稀疏麻点反而像噪点。

**做法**（`out/rk018/build_tiles.py`，色数不变）：

- `lit_edges(g, hi, joints, tops, span=5)` —— 每皮砖面**顶行** + **竖缝右侧一列**改成受光色（光固定左上），跳过苔线与透明字符；
- `bevel(g, rows=(6, 14))` —— 砖面**最下一行**压成 `#733e39`，形成砖块凸起的倒角影；
- `widen(g, y0, y1, x)` —— 去掉一条竖缝，每张留一条 16 px 宽砖，破掉 8×8 的完全重复；
- 应用面：`floor_top_a/b`、`floor_moss_a` 用 `#ead4aa` 作棱色（顶面瓦片色表从 B/Cc/g/E 变成 A/B/g/E）；`fill_stone`、`fill_moss` 用 `#c28569`（`fill_moss` 原暗绿缝改回暖褐 `#733e39`，腾出第 4 色）；`wall_side` / `ceiling_under` / `platform_thin` **不加**高光与倒角，背景族保持低对比，避免抢可站面的注意力。

**弃用方案**：把顶面砖面改成 `#c28569`（高光最抢眼）——它离 `fill_stone` 的面 `#b86f50` 只差一档，地面/填充明度分离度从 0.26 掉到 0.10，用户最早抱怨的看不清哪里能站会复发。选型与倒角对比图：`out/rk018/preview/v7_candidates.png`、`v7_scene.png`、`v7_shade.png`（脚本 `out/rk018/try_v7*.py`，未入素材库）。

**结果**：8 张仍全 16×16、≤4 色（5 张 4 色 + 3 张 3 色）、alpha 只有 0/255、无 `#181425`、全在 endesga-32；`wrap_x` 随棱色变亮略降（top_a 41 → 34）。`art_source/prompts/temple_tileset_16x16.md` 已同步 v7 色表 / md5 / 结构常量（新增 §2.1）与 v6 平涂被否的报废条目。**仍 0 gen**；`.import` 无需重生成；**未提交 git**。

**仍待裁定**：Godot 启动时重写的 11 个既有 `.import`（`dest` 哈希被引擎规范化）留用还是还原成 HEAD。
