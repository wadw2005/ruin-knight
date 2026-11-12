# mossguard_stagger_sheet_1f_32x32

- 入库文件名：`mossguard_stagger_sheet_1f_32x32.png`（32×32 = 1 帧，md5 `6d59d0a488b077f7f7a42fa1978e0c19`）
  ；锤子层 `weapon_enemy_mossguard_stagger_sheet_1f_96x32.png`（见 `weapon_enemy_mossguard_maul_sheets_96x32.md`）
- 状态名：`stagger`（前摇被 3 段以上命中时进入的硬直，单帧）。依据 handoff §1（stagger 1f / P1 / 32 px）
  与 GDD §4.1（stagger 0.40 s、可弹反硬直 1.10 s；硬直时长由代码控制，单帧美术足够）。
- 帧率：**单帧静止**（无循环；0.40 s 硬直期间停在这一帧）。
- 原图：`20261112_pixellab_mossguard_stagger_v1.png`（32×32，模型原始输出未处理；= 32×32 批次的候选 c41）
  来源作业 `1791eae4-1065-4668-be76-d878e273f214`。
- 生成日期：2026-11-12（本地 21:2x）
- 工具 / 模型 / 版本：PixelLab `create_image_pro`（32×32 一次返回 **64 候选**）；版本号站点未回传，以作业号作可追溯标识
- 种子：**1620**
- 提示词（逐字）：

```text
stone-armoured moss knight staggering backwards after being hit: round great helm snapped back, glowing orange eye slit tilted up, heavy grey shoulder plates, a mantle of green moss hanging off its back, one knee buckling, body leaning back off balance, plain side view facing right
```

- 调用参数：`width=32` / `height=32` / `no_background=true` /
  `style_image_base64` = 基准帧 `out/rk016/anchor/anchor_v1_32.png`（32×32，**必须 ≤ 画布**）/
  `style_copy=["outline","detail","shading"]` /
  `palette` 8 色 + `palette_name="endesga32-subset8-mossguard"` / `max_colors=8` / `seed=1620`
  → **10 generations / 64 候选**（16–32 价带），采用候选 **c41**。
- 为什么用静态帧而不是骨架：stagger 是**1 帧**，骨架作业的最低价是 3 帧（3 gen），1 帧直接用 `create_image_pro`
  拿 64 个候选更划算，也更容易挑到「被打退」的夸张姿态。

## 选型

- 64 候选全部下载评分（`out/rk016/prep_r5.py`：`fit` / `px` / 腿缝行数 / 橙像素 / moss / light / holes / score），
  短名单 8 张：`out/rk016/stagger1/picks_x12.png`（c41 c46 c08 c16 c50 c03 c22 c37）。
- **采用 c41**：头被击后仰、护目镜上翻（眼缝朝上）、步幅撑开、双臂后甩 —— 是整批里唯一「重心明显后坐」的读法。
- 弃：c50 肩甲畸形（多出一块悬空板）；c46 有飞散杂点（右侧散落 3–4 个孤立像素块，量化后成噪点）；
  c08/c16 只是「站着稍后仰」，读不出被打退。

## 锤子层握点定位（0.1 generation）

- 苔甲卫**没有肤色**，玩家「扫肤色—奶油—肤色三连找手」的办法失效。
- 改用 `estimate_skeleton`（作业 `ae39b83c-8a35-4013-b7cd-f10855e41154`，0.1 gen，喂处理后的 32×32）
  → `LEFT ARM`（朝东时**近侧**肢体）= 分数坐标 `(0.7979, 0.6445)` → 像素 **`(25.5, 20.6)`**，
  即 `out/rk016/build_stagger.py` 里锤子条带的握点 `(gx, gy)`。
- 锤子角度 **14°**、无热色（硬直时锤子自然下垂拖地，§1.18 武器独立精灵）。

### 后处理（`out/rk016/build_stagger.py`）

量化 8 色 → alpha 110 二值 → `dy = 31 - bbox_bottom` 对齐脚底 y31 → 填洞 → 单帧条带；
同一步脚本按握点生成 96×32 锤子条带（`out/rk016/hammer2.py` 的几何 + `out/rk016/hammer_build.py` 的角度表）。

## 验收

| 项 | 结果 |
| --- | --- |
| 画布 | 32×32（1 帧） |
| 可见框 | **x4..27 / y8..31 = 24×24**（正好用满 §1.2 的 24×24 上限，未越界） |
| 脚底 | y31 |
| 色数 / alpha | 7 色、alpha ∈ {0,255} |
| 可见像素 | 352 |
| 剪影 | 「后仰 + 撑开步幅 + 双臂后甩」的斜楔形，与 idle 直筒剪影一眼可分 |
| 引擎内实播 | PASS（`accept_mossguard.tscn`，自检 `state=stagger frames=1 feet_bottom=31 alpha=binary`） |
| 用户验收 | 待用户在看板上确认（门 G1） |

### 附录 A 十二问自检

| # | 问题 | 答案 | 证据 |
| --- | --- | --- | --- |
| 1 | 尺寸与帧宽、帧高对吗？ | ✅ | 单帧 32×32 |
| 2 | 只用 Endesga 32 的 32 色吗？ | ✅ | 7 色 ⊆ 8 色板 |
| 3 | alpha 只有 0 / 255 吗？ | ✅ | `alphas=[0,255]` |
| 4 | 外轮廓 1 px `#181425` 闭合吗？ | ✅ | 模型自带 |
| 5 | 高光左上、暗部右下吗？ | ✅ | 同基准帧，无渐变无投影 |
| 6 | 没有地面投影吗？ | ✅ | 最低行 = 脚底 |
| 7 | 脚底贴帧底吗？ | ✅ | y31 |
| 8 | 条带等宽、无间隔吗？ | ✅ | 单帧 |
| 9 | 填黑缩小后剪影还能认出来吗？ | ✅ | 24×24 满幅斜楔形 |
| 10 | 危险/法术/可收集色用对了吗？ | ✅ | 仅眼缝 `#f77622` |
| 11 | 文件名符合正则吗？ | ✅ | `mossguard_stagger_sheet_1f_32x32.png` |
| 12 | 来源记录了吗？ | ✅ | 本文件 + credits §1/§2 |

## AI 生成披露

- **AI 生成**：唯一一帧由 PixelLab `create_image_pro` 生成（作业 `1791eae4-1065-4668-be76-d878e273f214`，c41）；
  原始输出 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_stagger_v1.png`
  （32×32，md5 `3df5d87a52951bc9098ad7179034655c`，未裁未改）。
- **非 AI 部分**：`estimate_skeleton` 取腕点（工具输出，非人工）；锤子层程序化绘制。
- 人工实质修改说明：选型（64 选 1）、量化 8 色、alpha 二值、脚底对齐、填洞、拼条带；无补画、无镜像。
- **商用条款**：<https://pixellab.ai/termsofservice> · 2026-11-12。

## 交接

- 时间轴（RK-022）：进入 stagger 停在唯一一帧，0.40 s 后回 `chase`；可弹反硬直 1.10 s 复用同一帧。
- 受击白闪/弹反高亮用运行时 `modulate`，不占帧（style-bible §5.7）。
- `.import` 已成对。
