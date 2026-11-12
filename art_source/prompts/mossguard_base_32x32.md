# mossguard_base_32x32

- 入库文件名：**无**（基准帧不是交付条带）。21 帧交付 = idle 4 + walk 6 + windup 3 + sweep 2 + stagger 1 + death 5（`docs/handoff_mossguard.md` §1），
  本体基准帧只作**风格锚**：它是 P1–P5 每一条作业的 `style_image` / `first_frame_base64`，因此记录在案但**不进 `assets/sprites/`**。
  落盘：`out/rk016/anchor/anchor_v1_32.png`（32×32，md5 `95fb45b6b370af7ce78cf680bccdcdb2`）＋ 4× 放大件 `anchor_v1_128.png`（NEAREST）。
- 生成日期：2026-11-12（本地 20:5x 生成，v5 采用）
- 工具 / 模型 / 版本：PixelLab `create_image_pro`（Pro 生图，一次返回一批候选）；模型版本号站点未回传，以作业号作可追溯标识
- 种子：**1604**（v1–v4 依次 1601 / 1602 / 1603，均报废；见「迭代记录」）
- 提示词（v5 = 采用版，逐字）：

```text
Tiny 32x32 pixel art game sprite: ONE moss-covered stone-armor enemy knight, pure side view, facing RIGHT, standing idle, full body ~24 px tall, transparent background, empty hands, no weapon.

Because the canvas is only 32x32, use BIG SIMPLE SHAPES and few, well-placed pixels:
- Helmet: rounded dome 9-10 px wide, 7-8 px tall, made of two greys; a 3 px wide glowing orange visor slit sits on the front (right) face, one row below the top of the dome, with a dark brow pixel above it.
- Shoulders: two chunky pauldrons that widen the silhouette to ~18 px.
- Torso: a compact armored block with a lighter chest plate.
- One near arm: a short arm with a dark stone fist at hip height.
- Legs: two short legs, near leg in mid grey and far leg in dark grey, separated by a single 1 px dark gap; two stone boots on the bottom row.
- Moss: bright green moss on the helmet top, a patch on the near pauldron, and a dark teal moss strand hanging down the back.

Style: exactly 1 px dark outline around the silhouette, flat shading, no dithering, no anti-aliasing, no gradients, no ground shadow, no text, no cape.
```

- 调用参数（v5）：`width=32` / `height=32` / `no_background=true` / `style_image_base64` = 玩家待机第 0 帧
  （`assets/sprites/player/player_idle_sheet_4f_32x32.png` 第 0 格，32×32）/
  `style_copy=["outline","detail","shading"]` /
  `palette=["#181425","#3a4466","#5a6988","#8b9bb4","#193c3e","#3e8948","#63c74d","#f77622"]` /
  `palette_name="endesga32-subset8-mossguard"` / `max_colors=8` / `seed=1604`
  → 作业 `f8d49250-b664-49c7-ab61-1cb1bedeecc6`，**10 generations / 64 候选**（32×32 属 16–32 价带）。
  采用候选 = **c24**。

## 8 色板（全批共用，`docs/style-bible.md` §2.9 单角色 ≤8 色）

| 用途 | 色 | Endesga 名 |
| --- | --- | --- |
| 外轮廓 / 深影 | `#181425` | black |
| 石甲暗面 | `#3a4466` | navy |
| 石甲中间调 / 锤柄 | `#5a6988` | slate |
| 石甲亮面 / 锤头亮脊 | `#8b9bb4` | steel |
| 苔藓暗部 / 苔藓垂条底色 | `#193c3e` | dark teal |
| 苔藓主体 | `#3e8948` | moss |
| 苔藓亮点（本批未用到） | `#63c74d` | bright moss |
| 眼缝 / 锤头热色预警 | `#f77622` | orange |

## 迭代记录（5 轮 / 50 generations，是 P0 超支的唯一原因）

| 轮 | 画布 | 作业号 | 候选 | 结果 | 结论 |
| --- | --- | --- | --- | --- | --- |
| v1 | 128×128 | `be6edbf2-2055-45e2-81e4-47e9aaec84ec` | 4 | 全是正视/3-4 视角、宽大于高；降到 24 px 后成一坨蘑菇，无腿缝 | 报废 |
| v2 | 96×128（竖） | `b1e42d89-42c6-4fb5-9f06-c67a3e9e2f40` | 4 | 比例对了（13–17 宽 × 24 高），剪影仍是麻袋：腿不分、无面甲 | 报废 |
| v3 | 64×64 | `8d0bfd93-9a52-4e2c-8e6a-710562af6a97` | 16 | 形状最好的一批，但 0.5× 降采样把 1 px 线搅掉：腿缝 0–2 行、橙面甲只剩 0–2 px | 报废（改为**原生 32×32**） |
| v4 | 64×64（style-lock） | `ff59aad3-f64a-42e6-abd8-5c7f8356133c` | 16 | 明显「像骑士」了（圆顶盔 + 橙面甲 + 苔藓盖 + 腿分开），但整体偏银灰、驼背、苔藓成块 | 报废（手工修 c09 三轮失败） |
| **v5** | **原生 32×32** | `f8d49250-b664-49c7-ab61-1cb1bedeecc6` | **64** | 大半候选能直接读成「苔藓石甲骑士」；c24 = 结构最挺、腿缝清楚、橙面甲 6 px | **采用 c24** |

- **关键教训 1（重采样损失）**：原图 64×64 里人物约 48 px 高，缩到 24 px 是 0.5×，1 px 线被 2×2 块的众数投票搅糊。
  只有让模型**直接在目标分辨率作画**（32×32）才拿得到 1 px 级的部件。
- **关键教训 2（方形画布 + 「宽肩」= 团块）**：128 方形画布加「宽肩」描述，模型会生成又宽又矮的蘑菇；竖画布能纠比例，但纠不回部件。
- **关键教训 3（手工重构不可行）**：另写 `out/rk016/draw_anchor2.py` / `draw_anchor3.py` 两版逐矩形拼像素的基准帧，
  都是「站着的人偶」，体积偏瘦、部件被描边割裂，明显不如 AI 原图。24 px 身体只有约 300 可见像素，
  命令行拼矩形做不出 AI 的材质与有机形状 → **手工重构路线废弃**，改为「AI 原生分辨率 + 只改缺陷」。

## 人工实质修改说明（`out/rk016/clean_anchor.py`，0 generation）

c24 原图的两个硬缺陷，只做「不改构图」的清洁，不重画姿势：

1. 删掉 (8,28) 的孤立苔藓尖（悬空 1 px 单点），并把 (9,28) 补成 `#181425` 闭合缺口。
2. 近侧（前）腿原先缺脚底行：按 远腿 `x12..15 = "dmmd"` / 腿缝 `x16-17 = O` / 近腿 `x18..21 = "mmml"` / `x22 = O` 重画 y28–30，
   y31 整行刷 `#181425` 作鞋底线（§1.21 脚底同一行）。
3. y27 补 1 px `#181425`，把躯干与腿群的描边接回连通。

- 未改：头盔圆顶、橙面甲位置与长度、肩甲轮廓、苔藓垂条的大形状、整体高度。
- 结果：`out/rk016/anchor/anchor_v1_32.png`，可见框 **x8..23 / y8..31 = 16×24**（§1.2 上限 24×24 以内），
  可见像素 **319**，7 色（`#181425` 126 / `#8b9bb4` 58 / `#5a6988` 51 / `#3e8948` 40 / `#193c3e` 32 / `#f77622` 6 / `#3a4466` 6；
  `#63c74d` 未用到），alpha ∈ {0,255}，外轮廓 1 px `#181425` 闭合。

## 与 style-bible 的偏离（已在 `docs` 层面记录，用户已裁定 D3=①）

- `docs/style-bible.md` §9.2:434 的 sweep 提示词模板写「锤头用 `#b86f50` → `#f77622` 变色预警」，即冷锤头是**木/铜色**。
- 本批冷锤头改用**石质**灰阶（`#8b9bb4` / `#5a6988` / `#3a4466`）、柄用 `#193c3e`、热色仍是 `#f77622`。
- 理由：① 8 色板按 §2.9「单角色 ≤8 色」锁死，`#b86f50` 不在板内；加色即破 8 色上限；
  ② 苔甲卫是**石甲**敌人，石锤比木锤更合身份，且冷锤头与身体同材质，剪影读作「同一块石头」；
  ③ 预警机制不变（`#f77622` 仍只在 windup 后段与 sweep 出现），可读性达标。
- 用户裁定：D3=①（锤子层复用身体 8 色、不新增颜色）。

## 验收（G0，用户 2026-11-12 裁定「使用C24作为基准」并通过清洁版）

| 项 | 结果 |
| --- | --- |
| 视角 | 纯侧视朝右（`flip_h` 得朝左，§1.22） |
| 可见框 | x8..23 / y8..31 = **16×24**（§1.2 上限 24×24，未超） |
| 脚底 | y31，`offset.y = -16` |
| 剪影三特征 | 圆顶大盔 + 宽肩甲 + 背后苔藓垂条，缩到 16×16 仍可读 |
| 色数 / alpha | 7 色（⊆ 8 色板）、alpha 二值 |
| 外轮廓 | 1 px `#181425` 闭合，4 连通无缺口 |
| 12× / 20× 复查 | `out/rk016/anchor/anchor_v1_x20.png`（含 4 px 网格）不糊 |
| 用户验收 | PASS（m00335「使用C24作为基准」；清洁只删缺陷，未改构图） |

- 成本：**50 generations**（5 轮 × 10），是本批 P0 唯一的超支项（handoff §0 预估 10–20）。

## AI 生成披露

- **AI 生成部分**：上述 5 轮全部由 PixelLab `create_image_pro` 生成；采用轮次的模型原始输出保存为
  `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_base_v1.png`（32×32，未裁未改，
  md5 `544b3cfff3decdb635e3828d4f451f40`，= `out/rk016/base_v5/raw/c24.png` 原样拷贝）。
- **非 AI 部分**：清洁 3 处（见上）；8 色板的选色（用户裁定 D3）；后续五条作业的骨架关键点与锤子层几何全部程序化（见各条记录）。
- 人工实质修改说明：有（清洁 + 描边连通修复），但**未重画**；证明见 `clean_anchor.py`（逐像素 diff）。
- **商用条款**：<https://pixellab.ai/termsofservice> · 确认日期 2026-11-12；商用发布前复核一次。
