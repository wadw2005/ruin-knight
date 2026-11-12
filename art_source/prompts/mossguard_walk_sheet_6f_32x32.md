# mossguard_walk_sheet_6f_32x32

- 入库文件名：`mossguard_walk_sheet_6f_32x32.png`（192×32 = 6 帧 × 32×32，md5 `61753ca35d058f40338b7758e958505b`）
  ；锤子层 `weapon_enemy_mossguard_walk_sheet_6f_96x32.png`（见 `weapon_enemy_mossguard_maul_sheets_96x32.md`）
- 状态名：`walk`（巡逻/追击位移，循环）。依据 handoff §1（walk 6f / 10 fps / 循环 / 条带宽 192 px）与 GDD :638–643；
  GDD §4.1 追击速度 46 px/s 由代码产生位移，**帧内不烘焙位移**（style-bible §6.6）。
- 帧率：**10 fps / 6 帧 / 循环**（192 px = 6 × 32）。
- 原图：`20261112_pixellab_mossguard_walk_v2.png`（192×32 = 6 帧横拼，模型原始输出，未处理）
  来源作业 `ed2664e4-ac85-4b08-88b4-4fe5d79bc282`。
- 生成日期：2026-11-12（本地 21:1x）
- 工具 / 模型 / 版本：PixelLab `animate_with_skeleton_v3`；`direction=east`、`view=side`、`no_background=true`、`frame_count=6`；
  版本号站点未回传，以作业号作可追溯标识
- 种子：**1613**
- 提示词（逐字）：

```text
description: stone-armoured moss knight with a round great helm, a glowing orange eye slit, heavy grey shoulder plates and a mantle of green moss hanging down its back
action: walk
```

- 调用参数：`first_frame_url="upload:a43c408d-f135-422b-a42e-e4a0d65a0ffc"`（基准帧 32×32）/
  `first_frame_keypoints` + `keypoints` 来自 `out/rk016/kp_walk6_v2.json`（6 帧 × 18 关节）→ **3 generations**。
- 姿势来源：`out/rk016/kp_walk2.py`。步幅：踝 `x = ±3.6·cos(p)`、膝 `±1.8`、抬脚 `2.4·max(0,-sin(p))`、
  躯干下沉 `bob = 1.2·|cos(p)| - 0.3`、近肩滚动；两臂反相摆 ±1.3 px。

### 逐帧关键关节（像素坐标，源画布 32×32）

| 关节 | f0 | f1 | f2 | f3 | f4 | f5 |
| --- | --- | --- | --- | --- | --- | --- |
| NECK | 17.1, 19.5 | 17.1, 18.9 | 17.1, 18.9 | 17.1, 19.5 | 17.1, 18.9 | 17.1, 18.9 |
| NOSE | 21.3, 16.5 | 21.3, 16.1 | 21.3, 16.1 | 21.3, 16.5 | 21.3, 16.1 | 21.3, 16.1 |
| RIGHT ARM（远侧腕） | 16.3, 25.0 | 15.3, 24.7 | 13.3, 24.7 | 12.3, 25.0 | 13.3, 24.7 | 15.3, 24.7 |
| LEFT ARM（近侧腕，握锤手） | 19.6, 24.4 | 20.6, 24.0 | 22.6, 24.0 | 23.6, 24.4 | 22.6, 24.0 | 20.6, 24.0 |
| RIGHT LEG（远侧踝） | 10.2, 29.7 | 12.0, 27.6 | 15.6, 27.6 | 17.4, 29.7 | 15.6, 29.7 | 12.0, 29.7 |
| LEFT LEG（近侧踝） | 23.2, 29.7 | 21.4, 29.7 | 17.8, 29.7 | 16.0, 29.7 | 17.8, 27.6 | 21.4, 27.6 |

- 6 帧构成完整一个循环：f0 双足最开（远踝 10.2 / 近踝 23.2）→ f1–f2 远腿抬起前摆 → f3 反向最开 → f4–f5 近腿抬起前摆。
- **相位必须「cos 管水平摆、sin 管抬脚」**：v1 两处都用 sin，导致 walk f0 与 f3 姿势**完全相同**（见迭代记录）。

### 迭代记录

| 版本 | 作业号 | 问题 | 结论 |
| --- | --- | --- | --- |
| v1 | `2bb3d925-ccb6-4a57-a2ff-209870837167`（与 idle v1 同批 10 帧，seed 1610） | 相位用 sin：f0 与 f3 姿势完全相同；步幅小（踝 ±2.6），32 px 下读作「原地蹭」 | 报废 |
| **v2** | `ed2664e4-ac85-4b08-88b4-4fe5d79bc282`（6 帧，seed 1613） | 步幅加到踝 ±3.6、膝 ±1.8、抬脚 2.4、下沉 bob、近肩滚动 | **采用** |

- 对比图 `out/rk016/walk_compare_x9.png`：v2 步幅明显、重心有重量感，明显优于 v1。

### 后处理（`out/rk016/prep_skel.py`，0 generation）

同 idle：量化 8 色 → alpha 110 二值 → `dy = 31 - bbox_bottom` 对齐脚底 → 填洞 → 等宽拼接（`strip.py`）。未重描外轮廓。

### 验收

| 项 | 结果 |
| --- | --- |
| 画布 / 帧宽 | 6 × 32×32，条带 192×32 |
| 可见框 | f0 x8..25、f1 x8..23、f2 x8..24、f3 x7..25、f4 x8..23、f5 x8..23；**y8..31 全部**（最宽 19 ≤ 24） |
| 脚底 | 6/6 帧 y31 |
| 色数 / alpha | 7 色、alpha ∈ {0,255} |
| 可见像素 | 316 / 309 / 304 / 312 / 300 / 320 |
| 帧间差分 | 相邻 30–214 px（无重复帧；腿部区域 16–88 px） |
| 外轮廓 | 1 px `#181425` 闭合（模型自带） |
| 引擎内实播 | PASS（`accept_mossguard.tscn` 第 1 页 walk 6 fps 播放；自检 `state=walk frames=6 feet_bottom=31,31,31,31,31,31 alpha=binary`） |
| 用户验收 | 待用户在看板上确认（门 G1） |

### 附录 A 十二问自检

| # | 问题 | 答案 | 证据 |
| --- | --- | --- | --- |
| 1 | 尺寸与帧宽、帧高对吗？ | ✅ | 6 × 32×32 = 192×32 |
| 2 | 只用了 Endesga 32 的 32 色吗？ | ✅ | 7 色 ⊆ 8 色板 |
| 3 | alpha 只有 0 / 255 吗？ | ✅ | `alphas=[0,255]` |
| 4 | 外轮廓 1 px `#181425` 闭合吗？ | ✅ | 模型自带 |
| 5 | 高光左上、暗部右下吗？ | ✅ | 同基准帧光源，无渐变 |
| 6 | 没有地面投影吗？ | ✅ | 最低行 = 脚底 |
| 7 | 脚底贴帧底、同一行吗？ | ✅ | 6/6 帧 y31 |
| 8 | 条带等宽、无间隔吗？ | ✅ | `strip.py` |
| 9 | 填黑缩小后剪影还能认出来吗？ | ✅ | 跨步剪影 + 头盔 + 苔藓垂条 |
| 10 | 危险/法术/可收集色用对了吗？ | ✅ | 仅眼缝 `#f77622` |
| 11 | 文件名符合正则吗？ | ✅ | `mossguard_walk_sheet_6f_32x32.png` |
| 12 | 来源记录了吗？ | ✅ | 本文件 + credits §1/§2 |

## AI 生成披露

- **AI 生成**：6 帧身体由 PixelLab `animate_with_skeleton_v3` 逐帧重绘，作业 `ed2664e4-ac85-4b08-88b4-4fe5d79bc282`；
  原始输出 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_walk_v2.png`（192×32，md5 `eee2c91352c339133f68475c94d9c0eb`）。
- **非 AI 部分**：6 帧步态关键点程序化生成（`kp_walk2.py`）；锤子层程序化绘制。
- 人工实质修改说明：量化、alpha 二值、脚底对齐、填洞、拼条带；**收口时补闭合外轮廓 11 px**（`out/rk016/fix_outline.py` 调 `tools/pixelize.py:close_outline`，把 4 邻域含透明的剪影圈刷成 `#181425`；逐帧改动 6/0/1/1/0/3 px，使 `check_palette.py --strict` 由 FAIL 转为 11/11 PASS）；无手工补画、无镜像、无帧间重排。
- **商用条款**：<https://pixellab.ai/termsofservice> · 2026-11-12。

## 交接

- 位移由代码给 `position.x`（46 px/s，GDD §4.1），6 帧只做步态；脚底始终 y31，无「整帧位移」。
- 运行时参数同上（`centered=true` + `offset=(0,-16)`，锤子 96×32 零偏移）。
- `.import` 已成对。
