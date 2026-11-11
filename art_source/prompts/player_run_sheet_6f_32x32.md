# player_run_sheet_6f_32x32

- 入库文件名：`player_run_sheet_6f_32x32.png`（192×32 = 6 帧 × 32×32）
- 状态名：`run`。依据 `docs/style-bible.md` §6.2（玩家 run 6 帧 12 fps）与 `docs/GDD.md` §8 玩家状态表；
  `walk` 是敌人用词（苔甲卫 / Boss），玩家不使用。
- 帧率：**12 fps**（§6.1 允许值），6 帧一圈 = **0.50 s**。目前仓库尚无 SpriteFrames，
  帧率的落地形式是这条记录；资源化留待 `docs/backlog.md` RK-022。
- 原图（现行 v2，即本文件成品所用的那份）：`20261111_pixellab_player_run_v2.png`（帧网格，96×96 = 3 列 × 3 行，
  前 7 格有效，每格 32×32）、`20261111_pixellab_player_run_v2.gif`（同一批帧的动画导出，7 帧，130 ms/帧，
  携带时间信息）。

  > 两份是同一次生成的两种导出，逐帧比对像素差异 0 px；GIF 有意保留，可直接播放用于人工验收节奏。
  > 从网格取材请用 PNG：第 i 帧（0 起）位于 `(i % 3 * 32, i // 3 * 32)`（**行优先**，已用 GIF 逐帧对齐验证）。

- 原图（上一版 v1，已被 v2 取代，按「原图不删」保留）：`20261111_pixellab_player_walk_v1.png`、
  `20261111_pixellab_player_walk_v1.gif`。它当时的成片改动见下文「v1 的四处改动（历史留档）」。
- 版本沿革：同一天先入库 v1（由它的 7 帧裁成 6 帧），随后重跑出 v2 并以 v2 替换。
  替换理由：v1 的逐帧相邻差 `[155,96,80,189,100,59]`（σ=44.7，最小 59、最大 189）大小跳变不均；
  v2 为 `[188,170,186,180,92,107]`（σ=39.1），节奏更均匀，看起来不顿。
  代价是 v2 平均每帧变化更大（113.2 → 153.8），动作幅度更「冲」。这是观感取舍，记在此处免得日后看不出为什么换过。
- 生成日期：2026-11-11
- 工具 / 模型 / 版本：PixelLab（网页端逐帧动画生成）；模型版本**未记录**
- 种子：**未记录**（站点未回传；提示词原文已补录，见下）
- 提示词：

```text
The armored knight surges forward with a rhythmic, heavy-footed stride, knees lifting with deliberate force as the torso shifts slightly to maintain balance during the sprint. The pauldrons and greaves exhibit subtle, synchronized momentum, swaying with the cadence of each step while the cape or fabric elements trail behind with fluid, secondary motion. The character maintains a consistent, ground-level velocity, pushing through the frame with mechanical precision and weight. Static camera, completely locked-off shot. Maintain the crisp 2D pixel art aesthetic, thick outlines, flat colors, and the strict original perspective throughout the entire fluid animation.
```

  > 以上为 v2 的生成提示词原文（用户于 2026-11-11 提供，逐字照录）。
  > 站点的下载文件名 `pixellab-The-armored-knight-surges-forw-1794396712861` 正是这段提示词开头
  > 前 40 个字符的截断（`The armored knight surges forw...`），可据此对账。

  > 结构上符合 `docs/style-bible.md` §9.1 的模板：主体 + 动作/节奏 + 镜头（static camera, locked-off）+ 风格约束
  > （crisp 2D pixel art、thick outlines、flat colors、original perspective）。

  > 仍缺的两项：**种子未记录**（站点未回传）；**v1 的提示词未留存**（v1 是另一次生成，
  > 只留下了 GIF 与 96×96 网格，见本文件「原图（上一版 v1）」一行）。

- 后处理（§9.3 六步）：
  1. Nearest 缩放到目标像素尺寸 —— **不需要**，原图每格已是 32×32、像素 1:1
  2. 量化到 Endesga 32 —— **不需要**，原图 8 色 100% 命中（`check_palette.py`：越界 0 px）
  3. alpha 清成 0/255 —— **不需要**，原图 alpha 已是 0/255
  4. 修 1 px 描边与左上高光、去投影 —— **未做**，v2 原图没有描边缺口或投影问题
  5. 统一帧宽、去帧间空白、脚底对齐 —— **基本不需要**：只裁掉重复帧（见下），成品各帧脚底本就是 y31
  6. 按第 7 节命名入库 —— 已完成
- 人工实质修改说明：成品与 v2 原图逐帧比对后只有一处改动——删掉 7 帧里的第 6 帧（与第 7 帧重复），其余 6 帧像素与原图逐字节完全一致

  1. **删掉重复帧（唯一改动）**：§6.2 规定玩家 run 是 6 帧，v2 原图是 7 帧。
     第 6 帧与第 7 帧是同一姿势（±2 px 对齐搜索残差 39 px、dy=+1，即第 6 帧整体高 1 px），
     原样 7 帧循环会在末尾顿一帧。删第 6 帧、留第 7 帧，理由是第 7 帧脚底本就 y31，不需要下移，
     改动量最小。删后相邻差从 `[188,170,186,180,185,179,107]` 变为 `[188,170,186,180,92,107]`。
     注：原图第 6 帧脚底在 y30（其余 6 帧 y31）；正因为删掉的是这一帧，成品 6 帧脚底才能全部是 y31。
  2. **没有其他像素改动**：调色板、外轮廓、单帧 bbox 均未动。逐字节校验
     `成品 f1..f5 == 原图 f1..f5`、`成品 f6 == 原图 f7`，成立。
- v1 的四处改动（历史留档；v1 条带已被 v2 覆盖，原图仍在 `art_source/sprites/player/`）：
  1. 修第 6 帧轮廓缺口 `(14, 28)`：把压在剪影最外圈的 `#733e39` 改为 `#181425`。
  2. 第 6 帧整体下移 1 px（原脚底 y30 → y31）。
  3. 重排帧序为 `6→7→1→2→3→4→5`，把循环接缝从 183 降到 59。
  4. 删掉重排后索引 2 的帧，把 7 帧凑成 6 帧（§6.2）。
- 验收：

  | 项 | 结果 |
  | --- | --- |
  | 画布 | 32×32 × 6（192×32） |
  | 身高 | `24, 25, 24, 23, 24, 24`（f2 顶到 y7，超 16×24 盒子 1 px，跑步自带起伏，未压） |
  | 脚底 | 6 帧全部 y31 |
  | 色数 | 8，全在 Endesga 32（与 idle 同一套 8 色，含 `#c28569`） |
  | `check_palette.py --strict` | PASS，bad=0，alpha 只有 0/255 |
  | md5 | `a7e8e73e2bddd523d72423d07ccc1f5d` |

- 旧 7 帧条带的处置：`assets/sprites/player/player_walk_sheet_7f_32x32.png` 及其 `.import`
  已从 `assets/` 删除，避免两份帧数冲突的成品并存；像素内容在 git 历史里可回溯。
- 商用条款链接与确认日期：<https://pixellab.ai/termsofservice> · 生成即受该条款约束
