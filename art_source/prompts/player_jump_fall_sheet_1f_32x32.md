# player_jump_fall_sheet_1f_32x32

- 入库文件名：`player_jump_fall_sheet_1f_32x32.png`（32×32 = 1 帧）
- 状态名：`jump_fall`（下落段·单帧）。依据 `docs/style-bible.md` §6.2 玩家动画表（jump_fall 1 帧、帧画布 32×32）
  与 `docs/GDD.md` :174（`velocity.y >= 0` 时 jump_rise → jump_fall）、:175（落地 → land）；
  物理数值见 `docs/GDD.md` :185（jump_height 56 px、jump_v0 320 px/s、空中不可格挡）。
- 帧率：**单帧静止**（1 帧，无循环、无周期）。下落段时长由物理决定（约 0.175 s），引擎侧 `AnimatedSprite2D`
  停在 f1 即可；与 §6.3 的"超时长截断"无关（本状态没有需要承载的帧序列）。
- 原图：`20261112_pixellab_player_jump_fall_v2.png`（**128×128**，= 3 帧作业 `v5` 的**第 3 帧**，未做任何像素处理；
  第 1 帧是 jump_rise 的来源，第 2 帧（顶点）未采用）
- 生成日期：2026-11-12（本地 00:02 生成；本批跨零点，故用新日期）
- 工具 / 模型 / 版本：PixelLab `animate_with_skeleton_v3`（骨架驱动动画；未指定模板动画，只给 18 关节关键点；
  `direction=east`、`view=side`、`no_background=true`、`frame_count=3`、
  `first_frame_keypoints` = 待机 f1 实测骨架、`first_frame_base64` = **待机 f1 放大 4×（nearest）后的 128×128**，
  保证与待机同角色同视角）；模型版本号站点未回传
- 种子：**未记录**（PixelLab 不暴露种子；以作业号 `c290b136-8f6c-455e-94f2-4c864122ade1` 作为可追溯标识，
  3 帧共 2 generations；与 `player_jump_rise_sheet_1f_32x32.md` 同一作业）
- 提示词：

```text
description: blue-grey plate armour knight, crested helmet, empty hands, no sword
action: jumping, arms out low at both sides, front knee lifted, back leg trailing
```

  > 提示词是**接口原样回显**（v5 作业的 `description` / `action` 由服务端回传，逐字符可复核）。
  > `action` 字段 100 字符硬上限；`empty hands, no sword` 是必须的具体名词禁令（§1.18「身体帧只画身体」）。
  > 姿势由**逐帧骨架关键点**决定（下表，18 关节 x/y），脚本 `out/jump/prep_jump5.py`（工作区临时目录未入库）。
  >
  > **分辨率策略**：待机 f1 用 NEAREST 放大到 **128×128** 当参考，关键点为分数坐标（与分辨率无关），
  > 模型在 4× 画布上作画（手臂能画到 8–12 px 厚），再 4× BOX 降采样回 32×32。
  > 费用不变：`animate_with_skeleton_v3` 按**帧数**计费（3 帧 = 2 generations），与画布尺寸无关。
  > 动机见 `player_jump_rise_sheet_1f_32x32.md` 的"迭代记录"：v3 在 32×32 直出时手臂只有 2 px、被描成镂空环。

### 逐帧骨架（像素坐标，源画布 32×32）

| 关节 | f0 起始（= 待机 f1） | 本帧 |
| --- | --- | --- |
| NECK | 15.9, 18.3 | 15.6, 18.3 |
| NOSE | 20.1, 15.9 | 19.9, 15.7 |
| RIGHT EYE | 19.0, 14.4 | 18.8, 14.2 |
| LEFT EYE | 19.7, 14.3 | 19.5, 14.1 |
| RIGHT EAR | 15.8, 13.3 | 15.5, 13.5 |
| LEFT EAR | 18.0, 13.3 | 17.7, 13.5 |
| RIGHT SHOULDER | 13.7, 18.1 | 13.7, 18.2 |
| RIGHT ELBOW | 12.5, 21.6 | 12.2, 20.0 |
| RIGHT ARM（近侧腕） | 13.4, 24.2 | 11.0, 21.8 |
| LEFT SHOULDER | 18.1, 18.4 | 17.7, 18.4 |
| LEFT ELBOW | 17.4, 21.4 | 19.4, 20.2 |
| LEFT ARM（远侧腕） | 18.7, 23.8 | 20.8, 21.8 |
| RIGHT HIP | 14.8, 24.8 | 17.7, 24.2 |
| RIGHT KNEE | 14.6, 27.4 | 20.2, 26.6 |
| RIGHT LEG（前腿踝） | 13.8, 29.8 | 19.8, 29.8 |
| LEFT HIP | 17.7, 24.6 | 14.8, 24.2 |
| LEFT KNEE | 17.5, 26.9 | 12.6, 27.0 |
| LEFT LEG（后腿踝） | 17.8, 29.1 | 11.8, 29.4 |

- 腿：两踝拉到 **x11.8 与 x19.8**（张开 8.0 px，待机只有 4.0 px），膝盖 (12.6, 27.0)/(20.2, 26.6) 分向两侧 ——
  "下坠时双腿前后撑开"的剪影，与 rise 的"单腿收起"形成明确对比（两帧剪影差 34 px）。
- 手臂：两腕 (11.0, 21.8)/(20.8, 21.8) 前后甩开、**都在肩线 y18.2–18.4 之下**，刻意压住"不许举手"的边界。
- 躯干：NECK 由 15.9 后移到 15.6（后仰 0.3 px），整体仍站在最低行之上，不靠画布偏移表达高度。

### 衔接规则

| 衔接点 | 做法 | 实测 |
| --- | --- | --- |
| jump_rise → jump_fall | 两个独立单帧动画，由 `velocity.y >= 0` 硬切（GDD :174） | 两者剪影差 34 px |
| 待机 → jump_fall（走出平台直接下坠） | 状态切换，**不做像素复制** | 与 idle f1 剪影差 56 px |
| jump_fall → land | 本批不做 land；落地由状态机回 idle/run（GDD :175） | — |

- §6.2 帧表把 jump_rise / jump_fall 各定为 **1 帧**，没有"多条带衔接"的要求，也没有可复制的衔接帧；
  attack 批次那套"衔接帧整帧像素复制（diff = 0）"只用于连续出招。
- 两帧脚底都落在 y31（§1.21）：高度差由引擎 `position.y` 给，不由画布偏移给。

- 后处理（§9.3 六步 + 本批新增的降采样步，由 `out/jump/post5.py` + `out/jump/assemble5.py` 完成）：
  1. **降采样（本批新增）**：128×128 模型输出用 **BOX 4×4 平均**降到 32×32，alpha 以 110 为阈值二值化
  2. 量化到 Endesga 32 —— 执行：降采样会混出中间色，按感知权重 `[0.30, 0.59, 0.11]` 最近邻量化到 idle 同板 8 色
  3. alpha 清成 0/255 —— 已完成（`semi = 0`）
  4. **填洞**：不与画布边界连通的透明洞用相邻最多数色填平（本帧 0 处）
  5. 修 1 px 描边、去投影 —— 外轮廓重描 `#181425`，4 连通缺口 **0**（`--strict` PASS）
  6. 统一帧宽、脚底对齐 —— 脚底 y31，可见框 x9–22 / y8–31（**14×24**，未触 16 px 上限；本帧无裁列）
  7. 按 §7.2 命名入库 —— 已完成（`assets/sprites/player/`）
- 人工实质修改说明：**4× BOX 降采样（128 → 32，最大改动）** ＋ 量化到 8 色 ＋ 填洞 ＋ 1 px 外轮廓重描 ＋ 脚底对齐；
  姿势、帧数未改，**无手工补画、无镜像、无帧间重排**。
  1. 降采样是核心手法：模型在 4× 画布上把手臂/腿画厚，压缩回 1 格 1 像素后直接消灭碎片与镂空（对比 v3）。
  2. 可见框 14×24 比上限窄 2 px，是姿势本身收得紧（不是裁出来的）；这次**没有裁列**。
  3. 外圈断点统一用 `#181425` 闭合，缺口 0。

### 迭代记录

与 `player_jump_rise_sheet_1f_32x32.md` 共享同一作业与同一组四版报废记录（v1 骨架抬高超框 / v2 举手 / v3 断手镂空 / v4 手臂糊成一片），
本帧（v5 第 3 帧）为下落段。逐条细节见 rise 记录的同名小节。

## 验收

| 项 | 结果 |
| --- | --- |
| 画布 | 32×32（1 帧 × 32×32） |
| 可见框 | 14×24（x9–22 / y8–31，§1.2/§1.16 上限 16×24） |
| 脚底 | y31 |
| 色数 | 8（与 idle/run/attack/block/parry 同板），bad=0、semi=0 |
| `check_palette.py --strict` | PASS（bad=0 / semi=0 / outline_gaps=0） |
| 镜像对称度 | **0.816** ≥ 0.80（无需豁免） |
| md5 | 条带 `6426a289552ddfbaa446d03aef88723e`；原图 `91a8fbd260847cd8f1aaca43dd16a16c` |
| 与相邻帧关系 | 与 idle f1 剪影差 56 px、与 jump_rise 剪影差 34 px（一紧一张） |
| 引擎内实播 | PASS（`out/verify/preview_jump.tscn`）：左三列静帧对照（idle f1 / jump_rise / jump_fall），右列按 GDD :185 参数
  （v0 = 320 px/s、h = 56 px → g = 914.3 px/s²、上升 0.350 s、全程 0.700 s）跑完整跳跃循环；
  日志 `[jump] apex t=0.367 feet_y=64.0 -> fall`、`[jump] land t=0.700 back to idle`（64.0 = 176 − 56×2 的屏幕像素）；
  截图 `out/verify/preview_jump_rise.png` / `preview_jump_fall.png` / `preview_jump_seq.png` |
| 用户验收 | **2026-11-12 通过**（用户原话「人工验收通过」） |

### 附录 A 十二问自检（style-bible 附录 A，2026-11-12 逐条复跑）

| # | 问题 | 答案 | 证据 |
| --- | --- | --- | --- |
| 1 | 尺寸与帧宽、帧高对吗？ | ✅ 是 | 单帧 32×32（条带 1 帧 = 32×32），帧画布与 §1.2 一致 |
| 2 | 只用了 Endesga 32 的 32 色吗？ | ✅ 是 | 8 色（单角色上限 8），`check_palette.py` 报 `8 色`、`bad=0` |
| 3 | alpha 只有 0 / 255 吗？ | ✅ 是 | `semi=0` |
| 4 | 外轮廓 1 px `#181425` 且闭合吗？ | ✅ 是 | `outline_gaps=0`（`--strict` PASS），描边像素全部为 `#181425` |
| 5 | 高光在左上、暗部在右下吗？ | ✅ 是 | 亮钢 `#8b9bb4` 重心 dy=−7.93、棕 `#733e39` 重心 dy=+2.79（下移），亮钢 dx=−1.75；与左上 45° 光源一致 |
| 6 | 没有地面投影吗？ | ✅ 是 | 最低不透明行 y31 = 脚底，脚下无多余行；bbox 外全透明 |
| 7 | 脚底贴帧底、同一行吗？ | ✅ 是 | 脚底 y31（帧底行），§1.20/§1.21 |
| 8 | 条带等宽、无间隔吗？ | ✅ 是 | 单帧条带 32×32，天然等宽无间隔 |
| 9 | 填黑缩小后剪影还能认出来吗？ | ✅ 是 | 与 idle f1 剪影差 56 px、与另一跳跃帧差 34 px，缩到 16×16 仍可辨"收腿上升 / 张腿下落" |
| 10 | 近战危险/法术蓄力/可收集的颜色用对了吗？ | ✅ 是 | 只含玩家 8 色，无危险红 `#e43b44`/`#f77622`、无法术青（`bad_colors=0`） |
| 11 | 文件名符合第 7 节正则吗？ | ✅ 是 | `player_<状态>_sheet_<N>f_32x32.png`；`check_palette.py` / `check_art_source.py` 均 PASS |
| 12 | 来源（自产/AI/第三方）记录了吗？ | ✅ 是 | 本文件（六必填字段 + AI 披露）、`docs/credits.md` §1/§2 已登记 |

> 结论：**12 个"是"，允许入库**（style-bible 附录 A 末句）。用户人工验收于 2026-11-12 通过。

## AI 生成披露

- **AI 生成部分**：本帧（身体姿态）由 PixelLab `animate_with_skeleton_v3` 生成，作业号见上。
  模型原始输出（128×128）保存为 `art_source/sprites/player/20261112_pixellab_player_jump_fall_v2.png`，未删。
- **非 AI 部分**：无（模型输出 + 后处理；无衔接复制帧、无程序化绘制）。
- **人工实质性修改**（§10.3 要求）：4× BOX 降采样、量化到 8 色、填洞、1 px 外轮廓重描、脚底对齐。
- **商用条款**：<https://pixellab.ai/termsofservice> · 确认日期 2026-11-12（生成即受该条款约束）；商用发布前复核一次。

## 交接

- 时间轴：下落段全程停在 f1（单帧）。`jump_fall` 落地切 `land`/idle（GDD :175）。
- 引擎侧（留待 RK-022）：`AnimatedSprite2D` 32×32、单帧；朝左整体 `flip_h`（§1.22）。
- `.import` 与 PNG 成对存在（2026-11-11 已写，**路径未变所以哈希与 uid 仍有效**）：
  `assets/sprites/player/player_jump_fall_sheet_1f_32x32.png.import`，`uid="uid://6kayc3bd5gp8"`，
  参数取自同目录 idle 的 `.import`（`compress/mode=0` 无损、`fix_alpha_border=true`）。
  `.godot/imported/` 下的 `.ctex` 属本地缓存、不入库，首次开编辑器（或 `godot --headless --import`）时按该 `.import` 生成。
- 本批尚未提交 git（宪法 §7.6，等用户验收后一起提交）。
