# mossguard_death_sheet_5f_32x32

- 入库文件名：`mossguard_death_sheet_5f_32x32.png`（**160×32 = 5 帧 × 32×32**，md5 `8ea8ddf84766a82e8667c5dbacf2f7b9`）
  ；本状态**不带锤子层**（见「锤子层」一节）。
- 状态名：`death`。依据 handoff §1（death 5f / 10 fps / 条带宽 160 px / P1）与 GDD §4.1（苔甲卫被击杀后死亡演出）。
- 帧率：**10 fps、不循环**（handoff §1 帧表）；末帧停留由 RK-022 状态机控制。
- 原图：`20261112_pixellab_mossguard_death_v1.png`（**320×64 = 5 × 64×64**，md5 `0c3c504545a7a83c58fc2fc012838734`）
  = 采用的 5 张 64×64 模型原始输出按帧序横向拼接，**未做任何像素处理**。
- 生成日期：2026-11-12（本地 21:47–21:51）
- 工具 / 模型 / 版本：PixelLab `create_image_pro`（64×64 画布，一次返回 **16 候选**）；站点未回传版本号，以作业号作可追溯标识。
- 种子：**1650 / 1651 / 1652 / 1653 / 1654**（f1…f5 逐帧 +1）
- 提示词（逐字，5 条；`base` 前缀相同）：

```text
base = "stone-armoured moss knight: round great helm, glowing orange eye slit, heavy grey shoulder plates, a mantle of green moss hanging down its back, plain side view facing right, chunky pixel art. "

# f1 仍在站着、双膝打弯（作业 d61c1749-006d-4853-8e39-0d90aa41f888，采用候选 c15）
base + "Pose: still standing but knees buckling, torso upright, helm sagging forward, one arm flung out sideways."

# f2 单膝跪落（作业 38615da6-2655-461b-91c7-4b7c51d20264，采用候选 c03）
base + "Pose: down on one knee, torso leaning forward, one hand reaching down to the ground, helm bowed."

# f3 双膝双手撑地（作业 9ffe3a12-30fe-4d0c-8a33-796aceeb7227，采用候选 c12）
base + "Pose: on both knees with both hands on the ground, body bent far over, helm close to the floor, moss dragging."

# f4 侧倒撑肘（作业 78b950a1-8199-4ad3-b4af-e684691fc153，采用候选 c02）
base + "Pose: toppled onto its side, propped on one elbow, helm touching the ground, moss splayed out."

# f5 伏地收拢（作业 c2e7618c-4e3e-4145-a474-85cfd45d4ac8，采用候选 c13）
base + "Pose: collapsed forward onto the ground, body curled into a compact heap, helm low, moss heaped over the body."
```

- 调用参数（5 个作业完全相同，只有 `description` 与 `seed` 不同）：
  `width=64` / `height=64` / `no_background=true` /
  `style_image_base64` = 基准帧的 2× NEAREST 放大件 `out/rk016/anchor/anchor_v1_64.png`（**style_image 必须 ≤ 画布**，故不能直接喂 128 版）/
  `style_copy=["outline","detail","shading"]`（**必须是 list**；带 `palette` 时 **不能再写 `color_palette`**）/
  `palette` = `#181425 #3a4466 #5a6988 #8b9bb4 #193c3e #3e8948 #63c74d #f77622` + `palette_name="endesga32-subset8-mossguard"` /
  `max_colors=8` / `seed=1650..1654`
  → **10 generations / 16 候选 / 作业**（51–64 价带）。本状态合计 **50 gen**（v1 报废批次另计 50 gen，见下）。

## 叙事设计（五拍）

| 帧 | 姿态类别 | 设计身高 | 实测可见框 | 头顶行 | 可见像素 | 色数 |
| --- | --- | --- | --- | --- | --- | --- |
| f1 | 仍在站着、双膝打弯、单臂外甩 | 23 | **23×23**（x4–26 / y9–31） | 9 | 352 | 6 |
| f2 | 单膝跪落、上身前倾、手探地 | 20 | **22×20**（x5–26 / y12–31） | 12 | 282 | 6 |
| f3 | 双膝双手撑地、躯干前折 | 17 | **20×17**（x6–25 / y15–31） | 15 | 260 | 6 |
| f4 | 侧倒撑肘、头盔贴地 | 14 | **23×14**（x4–26 / y18–31） | 18 | 246 | 7 |
| f5 | 伏地收拢成一堆 | 11 | **16×11**（x8–23 / y21–31） | 21 | 133 | 6 |

- **高度阶梯**：设计 23 / 20 / 17 / 14 / 11，实测 **23 / 20 / 17 / 14 / 11**（逐帧一致，单调递减，每拍降 3 px）。
- **帧间剪影差**（`out/rk016/diff_death.py` 实测）：f1→f2 **206 px**、f2→f3 **92 px**、f3→f4 **90 px**、f4→f5 **119 px**；
  与 idle f1 的剪影差 **200 px**（硬切进死亡不会读成「原地缩小」）。
- 五帧最低点全部落在 **y31**；可见框全部 ≤ 24×24（**f4 宽 23 px 是唯一接近上限的一帧**，仍未越界）。
- 整条带 7 色（`#181425` 614 / `#8b9bb4` 195 / `#5a6988` 172 / `#193c3e` 146 / `#3e8948` 132 / `#f77622` 13 / `#3a4466` 1），alpha 仅 0 / 255。

## 迭代记录（为什么是 64×64 而不是 32×32）

| 版本 | 做法 | 结果 |
| --- | --- | --- |
| v1 | `create_image_pro` **32×32 原生画布** × 5 作业（`8aa00557` / `ee88fd30` / `c0363176` / `7b7037d5` / `67f7e0a4`，各 64 候选，**50 gen**） | **报废**。① 5 个姿态的高度全在 23–25 px（模型在 32 画布里永远画「站着的高度」），设计的身高阶梯完全没出现；② f4/f5 的倒地姿态宽度 30–32 px，**越过 24 px 可见框**（§1.2）；③ 逐帧缩放到目标身高要 0.5–0.75× 重采样，正是 RK-015 「一滩肉」的成因 |
| v2（当前） | 画布放大到 **64×64**（16 候选/作业），姿态描述改为**五个互不相同的姿态类别**（仍是逐帧静态姿势），后处理按目标身高做**众数重采样** | **采用**。高度阶梯逐帧命中；每帧宽度自动收进 ≤23 px（等比缩放，低的帧自然变窄，不再越框） |

> 与 RK-015 玩家 death 的差别：玩家用 128×128 / 4 候选 / **BOX** 重采样；本批用 64×64 / 16 候选 / **调色板众数**重采样。
> 众数重采样在 RK-016 基准帧阶段实测明显比 BOX 锐利（`out/rk016/resample_test.py`），故本批沿用众数。

## 后处理（`out/rk016/post_death2.py`，可复跑）

1. 读 64×64 原图 → 按 8 色板最近邻**量化**（感知权重 `[0.30,0.59,0.11]`）
2. alpha ≥ 110 **二值化**为 0 / 255
3. 取艺术 bbox，按**目标身高等比缩放**（23/20/17/14/11 px），像素值用**调色板众数投票**（覆盖度 < 0.30 记透明）
4. 宽度若仍 > 24 px 再等比收到 24 px（本批实际未触发）
5. 贴进 32×32：水平居中、最低点压到 **y31**
6. `fill_holes` 补 1 px 级封闭空洞
7. 五帧等宽无间隔拼成 160×32（`out/rk016/finalize_death.py`）
8. `.import` 由 `out/rk016/mk_imports.py` 生成（`dest_files` 哈希 = `md5("res://" + 路径)`）

## 锤子层

- **death 五帧不画锤子**（与玩家 death 不画剑一致；handoff §1.18 只要求武器层独立，不要求死亡帧携带）。
- 因此 `assets/sprites/weapon/` 下**没有** `weapon_enemy_mossguard_death_*`，验收场景里 death 状态下锤子层显示 `hammer=missing`（预期行为）。

## 验收

| 项 | 结果 |
| --- | --- |
| 画布 | 160×32 = 5 帧 × 32×32，等宽无间隔 |
| 可见框 | 23×23 / 22×20 / 20×17 / 23×14 / 16×11（全部 ≤ 24×24 上限） |
| 脚底 | 五帧全部 y31 |
| 色数 / alpha | 7 色；alpha ∈ {0,255} |
| 高度阶梯 | 23 → 20 → 17 → 14 → 11（单调递减，每拍 −3 px） |
| 引擎内实播 | PASS（`out/verify/accept_mossguard.tscn`：`state=death frames=5 width=160 feet_bottom=31,31,31,31,31 alpha=binary verdict=ok`，summary `ok=6 missing=0 frames_total=21`） |
| 用户验收 | 待用户在看板上确认（门 G1） |

### 附录 A 十二问自检

| # | 问题 | 答案 | 证据 |
| --- | --- | --- | --- |
| 1 | 尺寸与帧宽、帧高对吗？ | ✅ | 160×32 = 5 × 32×32 |
| 2 | 只用 Endesga 32 的 32 色吗？ | ✅ | 7 色 ⊆ 8 色板 |
| 3 | alpha 只有 0 / 255 吗？ | ✅ | 逐帧 `alphas=[255]` |
| 4 | 外轮廓 1 px `#181425` 闭合吗？ | ✅ | 量化后由模型自带轮廓 + 填洞保证闭合 |
| 5 | 高光左上、暗部右下吗？ | ✅ | 与基准帧同光向，无渐变无投影 |
| 6 | 没有地面投影吗？ | ✅ | 最低行 = 脚底 |
| 7 | 脚底贴帧底吗？ | ✅ | y31 |
| 8 | 条带等宽、无间隔吗？ | ✅ | 5 × 32 = 160 |
| 9 | 填黑缩小后剪影还能认出来吗？ | ✅ | 五拍从「斜楔站立」到「扁团块」逐拍不同（剪影差 90–206 px） |
| 10 | 危险/法术/可收集色用对了吗？ | ✅ | 仅眼缝 `#f77622`（f5 仅 0–2 px，随熄灭自然消失） |
| 11 | 文件名符合正则吗？ | ✅ | `mossguard_death_sheet_5f_32x32.png` |
| 12 | 来源记录了吗？ | ✅ | 本文件 + credits §1/§2/§3 |

## AI 生成披露

- **AI 生成**：五帧全部由 PixelLab `create_image_pro` 生成（5 个作业各 16 候选，共 **50 gen**）；
  另有一次报废的 32×32 批次（5 作业 × 64 候选，**另 50 gen**，全部未采用，见「迭代记录」）。
- 原始输出 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_death_v1.png`（320×64，md5 `0c3c504545a7a83c58fc2fc012838734`，未裁未改）。
- **非 AI 部分**：无（本状态无骨架数据、无程序化绘制）。
- 人工实质修改说明：选型（每帧 16 选 1）、量化 8 色、alpha 二值、按目标身高众数重采样（64 → 11–23 px）、
  居中压底、填洞、拼条带；**收口时补闭合外轮廓 10 px**（逐帧 0/2/0/0/8 px，`out/rk016/fix_outline.py`）；无补画、无镜像、无整帧复制。
- **商用条款**：<https://pixellab.ai/termsofservice> · 2026-11-12。

## 交接

- 时间轴（RK-022）：`death` 5 帧 @ 10 fps 连播，不循环；末帧停留时长由状态机决定（GDD §4.1 未硬性规定，建议 0.5 s 后进入消散/移除）。
- 死亡期间**不画锤子**：若将来需要「锤子脱手落地」，另开一条独立 FX/武器条带，不改本状态。
- 受击白闪 / 消融走运行时 `modulate` 与 `CanvasItem.modulate.a`，不占帧（style-bible §5.7）。
- `.import` 已成对（`mossguard_death_sheet_5f_32x32.png.import`），`.ctex` 待编辑器导入。
