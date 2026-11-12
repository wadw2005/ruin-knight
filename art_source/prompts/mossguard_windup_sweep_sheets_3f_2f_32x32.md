# mossguard_windup_sweep_sheets_3f_2f_32x32

- 入库文件名：`assets/sprites/enemies/mossguard/mossguard_windup_sheet_3f_32x32.png`（96×32 = 3 帧）+ `assets/sprites/enemies/mossguard/mossguard_sweep_sheet_2f_32x32.png`（64×32 = 2 帧）；锤子层两条见下表与 `weapon_enemy_mossguard_maul_sheets_96x32.md`

本次作业产出**两条条带**（一个 `animate_with_skeleton_v3` 作业的 5 帧按状态切开）：

| 条带 | 文件 | 帧 | 条带宽 | 帧率 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `windup` | `assets/sprites/enemies/mossguard/mossguard_windup_sheet_3f_32x32.png` | 3 | 96 px | 6 fps | 前摇抬锤（GDD §4.1：0.55 s、锤拖身侧、锤头灰→橙） |
| `sweep` | `assets/sprites/enemies/mossguard/mossguard_sweep_sheet_2f_32x32.png` | 2 | 64 px | 12 fps | 挥击（GDD §4.1：active 0.12 s、判定盒 26×20 贴地、偏移 13 px） |

- 锤子层：`weapon_enemy_mossguard_windup_sheet_3f_96x32.png`、`weapon_enemy_mossguard_sweep_sheet_2f_96x32.png`
  （见 `weapon_enemy_mossguard_maul_sheets_96x32.md`）
- md5：windup `0689410472eec802b92d8bb3a8dbcc31` / sweep `78c5748fd5a0c91f6eefddc0789e5474`
- 生成日期：2026-11-12（本地 22:0x，**v2**）
- 工具 / 模型 / 版本：PixelLab `animate_with_skeleton_v3`；`direction=east`、`view=side`、`no_background=true`、`frame_count=5`；
  版本号站点未回传，以作业号作可追溯标识
- 种子：**1660**
- 提示词（逐字；`action` 只写粗粒度动作，真正的姿势由逐帧关键点决定）：

```text
description: stone-armoured moss knight with a round great helm, a glowing orange eye slit, heavy grey shoulder plates and a mantle of green moss hanging down its back
action: attack
```

- 调用参数：`first_frame_url="upload:a43c408d-f135-422b-a42e-e4a0d65a0ffc"`（基准帧 32×32）/
  `first_frame_keypoints` + `keypoints` 来自 `out/rk016/kp_attack2.json`（5 帧 × 18 关节）→ **3 generations**
  （4–14 帧同价）。作业号 `79e466fc-a457-4fec-8bf0-0a50ebdd3b9e`。
- 姿势来源：`out/rk016/kp_attack2.py`（`kp_attack2.json` + `grip_attack2.json`）。
  5 个显式参数元组 → `pose(t)`：**踝关节 x/y 完全不动**（只动膝/髋/躯干/双臂），
  弧线 = 前方举锤（f0..f2 手升 2.4 px）→ 下劈（f3）→ 收势（f4）。

### 逐帧关键关节（像素坐标，源画布 32×32）

| 关节 | f0 (windup 1) | f1 (windup 2) | f2 (windup 3) | f3 (sweep 1) | f4 (sweep 2) |
| --- | --- | --- | --- | --- | --- |
| NECK | 16.6, 18.8 | 16.1, 19.1 | 15.4, 19.0 | 19.0, 19.7 | 19.5, 20.3 |
| NOSE | 20.8, 16.2 | 20.3, 16.5 | 19.6, 16.4 | 23.2, 17.1 | 23.7, 17.7 |
| RIGHT ARM（远侧腕） | 13.6, 25.4 | 12.9, 25.7 | 12.4, 25.5 | 16.0, 26.0 | 16.3, 26.3 |
| LEFT ARM（近侧腕，握锤手） | 21.0, 23.2 | 20.4, 22.0 | 20.0, 20.8 | 23.8, 23.8 | 24.4, 24.8 |
| RIGHT LEG（远侧踝） | 13.8, 29.7 | 13.8, 29.7 | 13.8, 29.7 | 13.8, 29.7 | 13.8, 29.7 |
| LEFT LEG（近侧踝） | 19.6, 29.7 | 19.6, 29.7 | 19.6, 29.7 | 19.6, 29.7 | 19.6, 29.7 |

- windup：握锤手 `(21.0,23.2) → (20.4,22.0) → (20.0,20.8)`，**逐帧上抬**，头微后仰（NECK x 16.6→15.4）；**双脚 5 帧完全不动**（无根位移烘焙，style-bible §6.6）。
- sweep：握锤手 `(23.8,23.8) → (24.4,24.8)` 前推下压，头随之前探。
- 脚底：5 帧全部 y31。

## v1 → v2 变更（用户验收反馈驱动，v1 报废）

- v1 作业 `4b4d3aba-d1b5-47eb-85f2-8319aa3f3193`（种子 1612，原图 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_attack_v1.png`，
  md5 `de6e521a22d307b00f64e8c5c6db7cd1`）的**帧间运动不连续**：windup f1→f2 仅差 **7 px**（几乎重复），
  而 f2→f3 硬跳 **222 px**、f3→f4 又是 **245 px**；同时 body bbox 中心 cx 从 14.5 漂到 18.0，**把 3.5 px 根位移烘焙进了帧**。
- 根因：旧 `out/rk016/kp_attack.py` 的 `sweep_frame()` 从 `rig()` 基准姿势重建（而非从 windup 末帧延续），且移动了腿部关节的 x。
- v2 修法：`kp_attack2.py` 用 5 个显式参数元组、**踝关节 x/y 锁死**、握锤手逐帧连续抬升/前推后重跑。
- 用户原话（验收意见）："待机、走路死亡动画验收通过，攻击虽然是分开做的，但需要做到拼在一起是一个完整的流畅的攻击动画"。

### 验收

| 项 | 结果 |
| --- | --- |
| 画布 / 帧宽 | windup 3×32 = 96×32；sweep 2×32 = 64×32；等宽无间隔 |
| 可见框 | f0 x7..23 / f1 x7..22 / f2 x4..22 / f3 x6..26 / f4 x6..26，**全帧 y8..31**（sweep 高 23/22 px） |
| 脚底 | 5/5 帧 y31；最低两行脚部 x 范围 7..22 / 8..22，**无整帧位移** |
| 色数 / alpha | 7 色（⊆ 8 色板）、alpha ∈ {0,255} |
| 可见像素 | 331 / 320 / 342 / 332 / 323 |
| 帧间差分（身体） | **67 / 105 / 264 / 112 px**（v1 为 43 / 7 / 222 / 245） |
| 帧间差分（锤子层） | 242 / 242 / 316 / 146 px |
| 视觉锤宽（§4.8） | 合成后锤尖到条带 x=76，距身体中心 48 为 **28 px = 判定盒 26 + 2 px**，刚好满足下限 |
| 拼成一条动画 | `accept_mossguard.tscn` 第 3 页 CHAIN：5 帧按 167/167/167/83/83 ms 逐帧时长串播（总计 666 ms），身体与锤子同一时间轴 |
| 引擎内实播 | PASS（自检 `states=6 ok=6 missing=0 frames_total=21`） |
| 用户验收 | 待用户在看板确认（门 G1 重开） |

### 已知不足（如实记录）

- **f2 → f3（抬锤顶点 → 落点）差 264 px**，本质是「一次 46° 的挥落只分到 1 帧」：这是在帧表锁死（sweep 只有 2 帧、12 fps）下
  必然的取舍，靠 12 fps 的短暂帧读成"打击瞬间"而非跳变。若要做慢速可见的弧线，只能加帧 —— 帧表由 GDD §9.2 锁定，本任务不加帧。
- **sweep 两帧的锤子几乎水平**：32 px 画布 + 20.6 px 锤长的几何上限决定「握点 y≈24 时锤头再往下压就会顶出 y=31」，
  锤子层的 `ground_clamp` 会把整条锤子往上推、脱离手掌。因此落点横置是当前画布下的正确解，不是偷懒。
- 若后续要给打击加"smear/残影"，应做成独立 FX 精灵（style-bible §1.19 允许 FX 超出身体帧），不改这两帧。

### 附录 A 十二问自检

| # | 问题 | 答案 | 证据 |
| --- | --- | --- | --- |
| 1 | 尺寸与帧宽、帧高对吗？ | ✅ | 96×32 / 64×32 |
| 2 | 只用 Endesga 32 的 32 色吗？ | ✅ | 7 色 ⊆ 8 色板 |
| 3 | alpha 只有 0 / 255 吗？ | ✅ | `check_palette.py --strict` |
| 4 | 外轮廓 1 px `#181425` 闭合吗？ | ✅ | v2 收口补 2 px（f2 一帧、s1 一帧），`fix_outline.py` |
| 5 | 高光左上、暗部右下吗？ | ✅ | 同基准帧 |
| 6 | 没有地面投影吗？ | ✅ | 最低行 = 脚底 |
| 7 | 脚底贴帧底、同一行吗？ | ✅ | 5/5 帧 y31 |
| 8 | 条带等宽、无间隔吗？ | ✅ | `strip.py` |
| 9 | 填黑缩小后剪影还能认出来吗？ | ✅ | windup 后仰楔形 vs sweep 前压楔形差异明显 |
| 10 | 危险色用对了吗？ | ⚠️ **有意的例外** | 身体层只有眼缝 `#f77622`；**锤头热色 `#f77622` 在锤子层**（windup f1/f2、sweep 两帧），这是 §5.3「危险=红橙」的正当用法，且不违反 §2.9（8 色板已含该色） |
| 11 | 文件名符合正则吗？ | ✅ | `mossguard_windup_sheet_3f_32x32.png` / `mossguard_sweep_sheet_2f_32x32.png` |
| 12 | 来源记录了吗？ | ✅ | 本文件 + credits §1/§2 |

## AI 生成披露

- **AI 生成（终稿 v2）**：5 帧身体由 PixelLab `animate_with_skeleton_v3` 生成，作业 `79e466fc-a457-4fec-8bf0-0a50ebdd3b9e`；
  原始输出 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_attack_v2.png`
  （**160×32 = 5 帧横拼**，两条条带共用这一张原图；md5 `21a6cff8f69269e97989b06831b89fb9`）。
- **报废版本 v1**：同工具，作业 `4b4d3aba-d1b5-47eb-85f2-8319aa3f3193`，原图
  `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_attack_v1.png`（md5 `de6e521a22d307b00f64e8c5c6db7cd1`），
  因帧间运动不连续报废，仅作可追溯留存，不入库。
- **非 AI 部分**：5 帧姿势关键点程序化生成（`kp_attack2.py`）；锤子层程序化绘制（含角度序列与热色时机）。
- 人工实质修改说明：量化、alpha 二值、脚底对齐、填洞、按状态**切成两条条带**；**收口时补闭合外轮廓 2 px**（`out/rk016/fix_outline.py`）；无手工补画、无镜像、无帧间重排。
- **商用条款**：<https://pixellab.ai/termsofservice> · 2026-11-12。

## 交接

- 时间轴：`windup` 3 帧 @6 fps；`sweep` 2 帧 @12 fps。两条条带在 `accept_mossguard.tscn` 第 3 页按 167/167/167/83/83 ms 串成 666 ms 一条。
- 判定盒在代码里（26×20，贴地、偏移 13 px，GDD §4.1），本批不改判定；美术只保证「视觉锤宽 ≥ 判定 + 2 px」。
- 锤头灰→橙的预警**不烘焙进身体帧**（§1.18），只在锤子层。
- `.import` 已成对。
