# mossguard_idle_sheet_4f_32x32

- 入库文件名：`mossguard_idle_sheet_4f_32x32.png`（128×32 = 4 帧 × 32×32，md5 `2048913845c107045139a6534937db95`）
  ；锤子层 `assets/sprites/weapon/weapon_enemy_mossguard_idle_sheet_4f_96x32.png`（另见 `weapon_enemy_mossguard_maul_sheets_96x32.md`）
- 状态名：`idle`（待机，循环）。依据 `docs/handoff_mossguard.md` §1（idle 4f / 6 fps / 循环 / 条带宽 128 px）
  与 `docs/GDD.md` :638–643 帧表；style-bible §1.2（帧画布 32×32、身体可见框 24×24、`offset.y=-16`）、§6.6（idle 呼吸 ≤1 px、位移不烘焙）。
- 帧率：**6 fps / 4 帧 / 循环**（128 px 条带 = 4 × 32）。
- 原图：`20261112_pixellab_mossguard_idle_v2.png`（128×32 = 4 帧横拼，模型原始输出未做任何像素处理）
  来源作业 `f85e4769-994e-4406-b4b6-829a9f1e7efd`。
- 生成日期：2026-11-12（本地 21:0x）
- 工具 / 模型 / 版本：PixelLab `animate_with_skeleton_v3`（骨架驱动，逐帧从**同一张** 32×32 基准帧重绘，
  身份一致性来自基准帧）；`direction=east`、`view=side`、`no_background=true`、`frame_count=4`；
  模型版本号站点未回传，以作业号作可追溯标识
- 种子：**1611**
- 提示词（逐字）：

```text
description: stone-armoured moss knight with a round great helm, a glowing orange eye slit, heavy grey shoulder plates and a mantle of green moss hanging down its back
action: idle
```

- 调用参数：`first_frame_url="upload:a43c408d-f135-422b-a42e-e4a0d65a0ffc"`（= `out/rk016/anchor/anchor_v1_32.png` 上传件，32×32）/
  `first_frame_keypoints` = 基准帧实测 18 关节（`out/rk016/kp_idle4_v2.json` 的 `first`）/
  `keypoints` = 4 帧 × 18 关节（同文件 `frames`）→ **3 generations**（4–14 帧同价，与画布无关）。
- 姿势来源：`out/rk016/kp_idle2.py` 生成 `kp_idle4_v2.json`（分数坐标）+ `grip_idle4_v2.json`（每帧近侧腕握点，供锤子层用）。
  节奏：f0 静止 → f1 肩与双臂上抬 0.9 px → f2 头前移 1.1 px + 臂再抬 0.4–0.9 px → f3 头后移 1.1 px。

### 逐帧关键关节（像素坐标，源画布 32×32；完整 18 关节见 JSON）

| 关节 | first（= f0） | f1 | f2 | f3 |
| --- | --- | --- | --- | --- |
| NECK | 17.1, 18.6 | 17.1, 18.6 | 17.1, 18.1 | 18.2, 18.6 |
| NOSE | 21.3, 16.0 | 21.3, 16.0 | 21.3, 16.0 | 22.4, 16.0 |
| RIGHT ARM（远侧腕） | 14.3, 25.0 | 14.3, 25.0 | 14.3, 24.1 | 14.3, 24.6 |
| LEFT ARM（近侧腕，握锤手） | 21.6, 24.4 | 21.6, 24.4 | 21.6, 23.5 | 21.6, 24.4 |
| RIGHT LEG（远侧踝） | 13.8, 29.7 | 13.8, 29.7 | 13.8, 29.7 | 13.8, 29.7 |
| LEFT LEG（近侧踝） | 19.6, 29.7 | 19.6, 29.7 | 19.6, 29.7 | 19.6, 29.7 |

- 双腿**完全不动**（两踝恒在 y29.7）——呼吸只走上半身，符合 §1.21「脚底同一行」与 §6.6「idle 呼吸 ≤1 px」。
- **刻意不用竖向整体呼吸**：0.7 px 的躯干上抬会把头顶推到 y7，越过 24 px 可见框上限（y8..31）。

### 迭代记录

| 版本 | 作业号 | 问题 | 结论 |
| --- | --- | --- | --- |
| v1 | `2bb3d925-ccb6-4a57-a2ff-209870837167`（idle4 + walk6 一次 10 帧，seed 1610） | 用 sin 相位做 0.7 px 竖向呼吸：**f2 与 f3 完全相同（帧差 0 px）**，4 帧只剩 3 个姿势；且 f0/f1 帧差 126 px 是「整块上移 1 px」，读作抖动而非呼吸 | 报废 |
| **v2** | `f85e4769-994e-4406-b4b6-829a9f1e7efd`（4 帧，seed 1611） | 改成「肩/双臂上抬 + 头前后移」而非整体上抬；头顶恒在 y8 | **采用** |

- **关键教训（32 px 量化下限）**：<1 px 的关节位移会被 8 色量化 + alpha 二值吃掉。
  32 px 下列表里每一处有意位移都 ≥1 px，否则两帧必然重复。

### 后处理（`out/rk016/prep_skel.py`，0 generation）

1. 下载 4 帧（`animate_with_skeleton_v3` 的 12 帧上限内按帧索引取）；
2. 最近色量化到 8 色板；alpha 以 110 为阈值二值化；
3. `dy = 31 - bbox_bottom` 对齐脚底 y31（§1.20 / §1.21）；
4. 填洞（不与边界连通的透明洞）；
5. 拼等宽无间隔条带（`out/rk016/strip.py`）→ `assets/sprites/enemies/mossguard/`。

- **未重描外轮廓**：模型自带的 1 px 描边量化后已是 `#181425`，重描会把描边占比推到 43%、画面发噪（§4.1 已由模型满足）。

### 验收

| 项 | 结果 |
| --- | --- |
| 画布 / 帧宽 | 4 帧 × 32×32，条带 128×32，等宽无间隔 |
| 可见框 | f0/f1/f3 = x8..23、f2 = x8..24（宽 16–17），**y8..31 全部**（高 24，未超上限 24×24） |
| 脚底 | 4 帧全部 y31 |
| 色数 / alpha | 7 色（`#63c74d` 未用到）、alpha ∈ {0,255} |
| 可见像素 | 320 / 321 / 325 / 315 |
| 帧间差分 | f0→f1 96 px、f1→f2 141 px、f2→f3 71 px、f3→f0 46 px —— **4 帧互不相同** |
| 外轮廓 | 1 px `#181425` 闭合（模型自带，未重描） |
| 引擎内实播 | PASS（`out/verify/accept_mossguard.tscn` 第 1 页；自检日志 `[mossguard-accept] check state=idle frames=4 feet_bottom=31 … alpha=binary`） |
| 用户验收 | 待用户在看板上逐条确认（21 帧一次性验收，门 G1） |

### 附录 A 十二问自检（style-bible 附录 A）

| # | 问题 | 答案 | 证据 |
| --- | --- | --- | --- |
| 1 | 尺寸与帧宽、帧高对吗？ | ✅ | 4 × 32×32 = 128×32 |
| 2 | 只用了 Endesga 32 的 32 色吗？ | ✅ | 7 色 ⊆ 8 色板，`check_palette.py --strict` PASS |
| 3 | alpha 只有 0 / 255 吗？ | ✅ | `alphas=[0,255]` |
| 4 | 外轮廓 1 px `#181425` 且闭合吗？ | ✅ | 模型自带，无 4 连通缺口 |
| 5 | 高光在左上、暗部在右下吗？ | ✅ | `#8b9bb4` 在盔顶/肩顶、`#3a4466`+`#193c3e` 在背侧与腿后，无渐变无投影 |
| 6 | 没有地面投影吗？ | ✅ | 最低不透明行 y31 = 脚底 |
| 7 | 脚底贴帧底、同一行吗？ | ✅ | 4/4 帧 y31 |
| 8 | 条带等宽、无间隔吗？ | ✅ | `strip.py` 等宽拼接 |
| 9 | 填黑缩小后剪影还能认出来吗？ | ✅ | 圆顶盔 + 宽肩 + 背后苔藓垂条，16×16 仍可读（`out/rk016/anchor/anchor_v1_x20.png` 同构） |
| 10 | 危险/法术/可收集的颜色用对了吗？ | ✅ | `#f77622` 只作眼缝（本体特征），无 `#e43b44`/`#a22633` 危险红 |
| 11 | 文件名符合第 7 节正则吗？ | ✅ | `mossguard_idle_sheet_4f_32x32.png` |
| 12 | 来源记录了吗？ | ✅ | 本文件 + `docs/credits.md` §1/§2 |

## AI 生成披露

- **AI 生成**：4 帧身体全部由 PixelLab `animate_with_skeleton_v3` 从基准帧逐帧重绘，作业 `f85e4769-994e-4406-b4b6-829a9f1e7efd`；
  原始输出 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_idle_v2.png`（128×32，未裁未改，md5 `51acb83f285b71d2c552b362d8b33702`）。
- **非 AI 部分**：18 关节姿势与 4 帧节奏（`kp_idle2.py`，作者程序化生成）；锤子层（`out/rk016/hammer2.py`）。
- 人工实质修改说明：量化 8 色、alpha 二值、脚底对齐、填洞、拼条带；**无手工补画、无镜像、无帧间重排**。
- **商用条款**：<https://pixellab.ai/termsofservice> · 确认日期 2026-11-12；商用发布前复核一次。

## 交接

- 时间轴（留待 RK-022）：`idle` 4 帧 @6 fps 循环；朝左用 `flip_h`（§1.22）；
  身体 32×32 `centered=true` + `offset=(0,-16)`；锤子条带 96×32 同参数**零偏移**（96/2 = 16+32）。
- 世界层：锤子是独立精灵、单层、绘制在身体**之下**（style-bible §1.18 / §1.19）；死亡时不画锤（见 death 记录）。
- 碰撞盒 14×20 / 受击盒 16×22 不得改（GDD :133、handoff §2）—— 本批只动美术。
- `.import` 已与 PNG 成对存在（`uid` 自造、`dest_files` 用 `md5(res://路径)`，`[params]` 抄自玩家同板条带：
  `compress/mode=0` 无损、`fix_alpha_border=true`）。首次开编辑器（或 `--import`）时生成 `.ctex` 缓存。
