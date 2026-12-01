# RK-023 入库审计（第 07 课初值校准）

> 状态：**步骤 1–6 已完成**（工具迁移 → 附录 A/B 检查脚本 → credits 补登 → L1 正式素材化 → 60 FPS 实测与 M2 口径裁定 → 本文档落档 + CI + 新克隆实证）。步骤 7 只做总汇报与提交建议。
> 机器是权威、本文档是记录：所有数字都能复跑，命令见 §6。
> 目录：§1 主调面积口径裁定 · §2 附录 A 十二问（入库检查） · §3 附录 B 十二项（初值校准） · §4 60 FPS 实测 · §5 未实现与待签核清单 · §6 复跑指引与「新克隆可复跑」实证
> **性质（2026-11-29 标注）**：带日期的审计稿（2026-11-15 出具），正文是当时的快照、不回溯修改；勘误见 §7。§4 的 FPS 判据已被 BUG-076 改成双层阈值，现行权威是 `tests/art_full_test.gd` 的 docstring 与 §7 勘误。
## 1. 裁定一：主调面积（附录 B 第 2 项）按「石族」统计

### 1.1 结论

| 口径 | 数值 | 判定 |
|---|---|---|
| 字面 **A+B** 两色（`#8b9bb4` + `#3a4466`） | 0.3230 | 严格读法下 **不达标**（<0.70） |
| **石族** 五色（A/B + 过渡 `#c0cbdc` `#5a6988` `#262b44`） | 0.9531 | **达标**（≥0.70） |
| 苔族四色合计（诊断） | 0.0322 | 无对应判据，仅记录（见 §1.5） |
| 强调 E（`#e43b44`） | 0.0000 | 达标（≤0.05） |

**裁定：实机截图口径的「主调」按石族五色统计**（用户在 RK-023 步骤 5 采纳 B 方案，2026-11-15）。

### 1.2 数据来源（三帧一致，不是单帧偶然）

| 帧 | 尺寸 | A+B | 石族 | 苔族 |
|---|---|---|---|---|
| `docs/evidence/rk023_l1_art_320x180.png`（**已入册**，量测口径） | 320×180 | 0.3230 | 0.9531 | 0.0322 |
| `out/verify/rk023_perf_shot1.png`（原始 4×） | 1280×720 | 0.3233 | 0.9532 | 0.0322 |
| `out/verify/rk023_l1_cold_spawn.png`（出生点） | 1280×720 | 0.3252 | 0.9447 | 0.0394 |

入册截图身份：`docs/evidence/rk023_l1_art_320x180.png`，10 811 字节，
sha256 `6abec0cd57ca0970d23bbc2a8c25db719c770c41c8e430657939c7bd7fb8f9bf`
（与运行时副本 `out/verify/rk023_l1_art.png` 逐字节相同）。量测脚本**默认读入册件本身**
`docs/evidence/rk023_l1_art_320x180.png`（2026-11-15 修订：此前默认读被 gitignore 的
`out/verify/rk023_l1_art.png`，新克隆必然缺图），两者同源，任取其一都能复现下表数值。

画面主色构成（320×180 口径，逐色占比）：

| 颜色 | 角色 | 占比 |
|---|---|---|
| `#262b44` | 石族最暗（夜空 / 远景岩层） | 49.3% |
| `#3a4466` | **主调 B 石暗** | 21.5% |
| `#8b9bb4` | **主调 A 石亮** | 10.8% |
| `#5a6988` | 石族中间（石柱暗面） | 8.6% |
| `#c0cbdc` | 石族高光（地表砖面） | 5.1% |
| `#265c42` 等 | 苔族 | 3.2% |

### 1.3 为什么字面 A+B 必然只有三成

- style-bible §2.2 的 A/B 是石族的**两个代表色**（「受光石材」/「背光石材」），石族另外三色在 §2.3 被定义为「只做过渡」。实机画面里，过渡色承担的是「夜空整块」（`#262b44` 占 49.3%）与「地表高光」（`#c0cbdc`），本来就该是大面积而不是点缀。
- 若坚持 A+B ≥70%，必须把夜空 `#262b44` 提亮到 `#3a4466`、或把 `#5a6988` 提亮到 `#8b9bb4` —— 即牺牲夜空压深与地表高光两级层次（并且会连带影响附录 B 的 M7 明度差、M9 层次饱和度实测）。这属于改美术，不属于校准。

### 1.4 影响面（已落地）

| 位置 | 改动 |
|---|---|
| `tools/check_art_metrics.py` | M2 判据改为石族面积 ≥0.70；A+B 与苔族仍打印为诊断值；文件头十二项表同步 |
| `docs/style-bible.md` 附录 B 第 2 行 | 加括注「RK-023 口径：实机截图按石族统计……素材级仍逐色判定」；**阈值（70%）与正文 §2.2 未改** |
| `docs/tools.md` | `check_art_metrics.py` 行改为「主调石族与 E 需 `--screenshot` 实机截图」 |

**素材级判定不变**：附录 A 的 Q2（只用 Endesga 32）与附录 B 的 M4/M5（单角色 ≤8 色、单瓦片 ≤4 色）仍然逐文件逐色判定，本裁定只影响「截图口径的主调面积」。

### 1.5 同次记录的两个偏差（不判 FAIL，只留档）

1. **苔族只占 3.2%**，而 §2.2 的用途栏写「10~20%」。附录 B 十二项没有对应判据，所以不判 FAIL；当前关卡几乎纯石色，苔藓只在地表薄薄一条。若以后要补，属于美术侧增加植被密度。
2. **M10 / M11 仍是「数据已记录、运行时未实现」**：苔鸦 telegraph 首帧多停 1 tick（数据里有 note，`scripts/` 命中 0 处）、检查点亮起 3 帧@10fps（`assets/` 无对应素材），按约定留 RK-022 二期。

### 1.6 复跑

**A. 只复算数值**（不需要重跑游戏，直接量入册截图）：

```bash
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png --json
# 或跑全套（含附录 A / 命名 / 导入 / 调色板 / art_source）
py -3.12 tools/run_checks.py
```

**B. 需要重新出这张截图时**（窗口跑压测场景 → 抓 1280×720 原始帧 → 降采样到 320×180）：

```text
1) godot_run_project(scene = "scenes/tests/art_full_test.tscn")   # 必须窗口跑，headless 无 GPU，帧率没意义
2) godot_command(command = "screenshot") → 存 out/verify/rk023_perf_shot1.png（1280×720）
3) py -3.12 -c "from PIL import Image; Image.open('out/verify/rk023_perf_shot1.png').convert('RGB').resize((320,180), Image.NEAREST).save('out/verify/rk023_l1_art.png')"
```

同一次运行还会自己打印帧率结论（`[perf] summary …` 与 `[perf] PASS/FAIL`，见 §4），所以重跑游戏同时拿到「帧率 + 截图」两样证据；
不想重跑就直接用入册截图复算 M2/M3 数值。

**C. 入册副本与运行时副本是否一致**：

```bash
Get-FileHash docs/evidence/rk023_l1_art_320x180.png, out/verify/rk023_l1_art.png -Algorithm SHA256
```
## 2. 附录 A：单张图十二问（入库检查）

### 2.1 结论

- 受检 PNG：**126 张**（`assets/` 全目录：player 13、weapon 23、敌人 23、props 9、fx 14、瓦片 29、背景 9、UI 5、字模 1）。
- 机器可判项（Q1 / Q2 / Q3 / Q4 / Q7 / Q8 / Q11 / Q12）：**0 个「否」**。
- 人工签核项：**204 处**（Q5 59 处、Q6 36 处、Q9 36 处、Q10 73 处），签核栏见 §2.3，**2026-11-15 全部签收**（用户整体通过，脚本对账凭据 `tools/human_signoff.txt`）。
- 复跑：`py -3.12 tools/check_appendix_a.py`（exit 0 = 机器项全通过；`--md` 出逐图表，`--silhouette` 出 Q9 盲测图）。

### 2.2 十二问的判定口径与结果

| # | 问题（style-bible 附录 A） | 判定方式 | 126 张的结果 |
|---|---|---|---|
| 1 | 尺寸与帧宽高和文件名一致 | 机器：条带 n×fw==W 且 fh==H，单图尺寸==文件名 | 126 是 |
| 2 | 只用 Endesga 32 色板内的颜色 | 机器：逐像素比 `docs/palette/endesga-32.hex` | 126 是 |
| 3 | alpha 只有 0 / 255 | 机器：无中间 alpha | 126 是 |
| 4 | 外轮廓 1 px `#181425` 且闭合 | 机器：轮廓环缺口计数（FX / 瓦片 / 背景免描边） | 74 是 / 52 不适用 |
| 5 | 高光在左上、暗部在右下 | **人工**（看图判断走势） | 59 已签核 |
| 6 | 无地面投影 | **人工**（角色类才有投影风险） | 36 已签核 |
| 7 | 脚底贴帧底且同行 | 机器：逐帧最低不透明行 == h-1（仅角色；飞行敌人 moss_crow 5 张按中心锚定强制不适用） | 31 是 / 95 不适用 |
| 8 | 条带等宽无间隔 | 机器：W % n == 0 | 63 是 / 63 不适用 |
| 9 | 填黑缩小后剪影可辨 | **人工**（2 秒盲测，材料 §2.5） | 36 已签核 |
| 10 | 危险 / 蓄力 / 可收集颜色用对 | **人工**（规则见 style-bible §2.5 / §5.12） | 73 已签核 |
| 11 | 文件名符合第 7 节正则 | 机器：与 `tools/check_asset_names.py` 同一套规则 | 126 是 |
| 12 | 来源已记录 | 机器：`docs/credits.md` §1 或 `art_source/prompts/` 命中 | 126 是（credits 106 张 + prompts 记录 20 张） |

**为什么有些项「不适用」**：Q4 对 FX（发光 / 刀光）、瓦片、背景按 style-bible §4.1 免描边；Q5 / Q6 只对角色与武器有意义（瓦片是纹理，没有统一光源方向）；Q7 只对角色（瓦片 / 背景 / UI / 道具没有「脚底」）；Q8 只对条带（单图没有帧数）；props 9 张在脚本里归 `other`，只跑 Q1 / Q2 / Q3 / Q11 / Q12。

### 2.3 人工签核栏（Q5 / Q6 / Q9 / Q10）

| 类别 | 张数 | 待签核项 | 签核人 | 日期 | 结论 |
|---|---|---|---|---|---|
| character（player / 敌人） | 36 | Q5 高光方向、Q6 无地面投影、Q9 剪影可辨、Q10 危险色语义 | 用户（项目所有者） | 2026-11-15 | 通过（Q5 36 / Q6 36 / Q9 36 / Q10 36） |
| weapon | 23 | Q5 高光方向、Q10 危险色语义 | 用户（项目所有者） | 2026-11-15 | 通过（Q5 23 / Q10 23） |
| fx | 14 | Q10 危险色语义 | 用户（项目所有者） | 2026-11-15 | 通过（Q10 14） |
| 合计 | 73 张 / 204 处 | — | — | 2026-11-15 | **全部签收**；机器对账凭据 `tools/human_signoff.txt`（M12 与 Q5/Q6/Q9/Q10 共用，脚本按张数核对） |

### 2.4 逐图明细（自动生成，勿手改）

生成命令：`py -3.12 tools/check_appendix_a.py --md out/verify/rk023_appendix_a_table.md`。改动任何素材后必须重新生成，并把本节整段替换。

| 文件 | 类别 | Q1 | Q2 | Q3 | Q4 | Q5 | Q6 | Q7 | Q8 | Q9 | Q10 | Q11 | Q12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `assets/backgrounds/boss/bg_boss_far_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/boss/bg_boss_mid_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/boss/bg_boss_near_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/l1_temple/bg_l1_far_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/l1_temple/bg_l1_mid_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/l1_temple/bg_l1_near_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/l2_ruin/bg_l2_far_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/l2_ruin/bg_l2_mid_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/backgrounds/l2_ruin/bg_l2_near_320x180.png` | background | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/fonts/ui_font_8x8_atlas_128x32.png` | font | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/enemies/boss/boss_death_sheet_8f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_idle_sheet_4f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_leap_sheet_4f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_phase_shift_sheet_8f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_stomp_sheet_6f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_sweep_sheet_5f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_throw_sheet_4f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/boss/boss_walk_sheet_4f_64x64.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/moss_crow/moss_crow_climb_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | — | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/moss_crow/moss_crow_death_sheet_3f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | — | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/moss_crow/moss_crow_dive_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | — | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/moss_crow/moss_crow_hover_sheet_4f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | — | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/moss_crow/moss_crow_telegraph_sheet_3f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | — | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/mossguard/mossguard_death_sheet_5f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/mossguard/mossguard_idle_sheet_4f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/mossguard/mossguard_stagger_sheet_1f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/mossguard/mossguard_sweep_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/mossguard/mossguard_walk_sheet_6f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/mossguard/mossguard_windup_sheet_3f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/weeping_idol/weeping_idol_charge_sheet_4f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/weeping_idol/weeping_idol_fire_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/weeping_idol/weeping_idol_idle_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/enemies/weeping_idol/weeping_idol_shatter_sheet_4f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_crown_shard_8x8.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_falling_rock_12x12.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_guard_parry_sheet_2f_48x32.png` | fx | 是 | 是 | 是 | — | — | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_rock_debris_4x4.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_shockwave_16x10.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_slash_1_sheet_3f_48x32.png` | fx | 是 | 是 | 是 | — | — | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_slash_2_sheet_3f_48x32.png` | fx | 是 | 是 | 是 | — | — | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_slash_3_sheet_5f_48x32.png` | fx | 是 | 是 | 是 | — | — | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_stomp_crack_48x8.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_stone_bullet_6x6.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_telegraph_mark_16x16.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_telegraph_mark_24x24.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_telegraph_mark_26x26.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/fx/fx_telegraph_mark_48x48.png` | fx | 是 | 是 | 是 | — | — | — | — | — | — | 人工 | 是 | 是 |
| `assets/sprites/player/player_attack_1_sheet_3f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_attack_2_sheet_3f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_attack_3_baked_sheet_5f_48x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_attack_3_sheet_5f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_block_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_death_sheet_4f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_hurt_sheet_1f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_idle_sheet_4f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_jump_fall_sheet_1f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_jump_rise_sheet_1f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_parry_sheet_2f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_run_baked_sheet_6f_48x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/player/player_run_sheet_6f_32x32.png` | character | 是 | 是 | 是 | 是 | 人工 | 人工 | 是 | 是 | 人工 | 人工 | 是 | 是 |
| `assets/sprites/props/props_boss_pillar_24x64.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_checkpoint_pillar_light_sheet_3f_16x40.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_gate_closed_32x64.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_gate_open_32x64.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_heal_fountain_24x24.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_rubble_platform_48x8.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_save_marker_8x16.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_slab_crumble_sheet_3f_16x8.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/props/props_stele_12x28.png` | other | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_death_sheet_8f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_idle_sheet_4f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_leap_sheet_4f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_phase_shift_sheet_8f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_stomp_sheet_6f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_sweep_sheet_5f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_throw_sheet_4f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_boss_walk_sheet_4f_192x64.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_mossguard_idle_sheet_4f_96x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_mossguard_stagger_sheet_1f_96x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_mossguard_sweep_sheet_2f_96x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_mossguard_walk_sheet_6f_96x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_enemy_mossguard_windup_sheet_3f_96x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_attack_1_sheet_3f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_attack_2_sheet_3f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_attack_3_sheet_5f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_block_sheet_2f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_hurt_sheet_1f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_idle_sheet_4f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_jump_fall_sheet_1f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_jump_rise_sheet_1f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_parry_sheet_2f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/sprites/weapon/weapon_player_run_sheet_6f_48x32.png` | weapon | 是 | 是 | 是 | 是 | 人工 | — | — | 是 | — | 人工 | 是 | 是 |
| `assets/tiles/temple/temple_ceiling_under_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_fill_moss_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_fill_stone_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_floor_moss_a_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_floor_top_a_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_floor_top_b_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0000_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0001_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0010_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0011_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0100_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0101_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0110_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_0111_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1000_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1001_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1010_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1011_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1100_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1101_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1110_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_1111_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_atlas_4x4_64x64.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_ground_atlas_4x4_cold_64x64.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_named_atlas_4x2_64x32.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_named_atlas_4x2_cold_64x32.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_platform_thin_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_spikes_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/tiles/temple/temple_wall_side_16x16.png` | tile | 是 | 是 | 是 | — | — | — | — | — | — | — | 是 | 是 |
| `assets/ui/ui_boss_hp_bar_full_200x5.png` | ui | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/ui/ui_boss_hp_bar_p2_full_200x5.png` | ui | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/ui/ui_boss_hp_bar_track_200x5.png` | ui | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/ui/ui_player_hp_bar_full_60x4.png` | ui | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |
| `assets/ui/ui_player_hp_bar_track_60x4.png` | ui | 是 | 是 | 是 | 是 | — | — | — | — | — | — | 是 | 是 |

### 2.5 Q9 剪影盲测材料

- 生成命令：`py -3.12 tools/check_appendix_a.py --silhouette docs/evidence/appendix_a_silhouettes.png`（五角色待机首帧填黑，6× / 3× / 2× 三档同屏，背景 `#3a4466`，2040×1224）。
- 入库副本：`docs/evidence/appendix_a_silhouettes.png`（15 654 字节，2026-11-15 入库；此前只写在被忽略的 `out/` 下，新克隆看不到）。
- 已知观察：2× 小档位下 player / mossguard / weeping_idol 三个轮廓偏接近（都是「头 + 躯干 + 宽底」），签核以 3× 以上档位为准；moss_crow 是飞行剪影、boss 体型明显，两端都无歧义。

## 3. 附录 B：第 07 课十二项初值校准

一次运行量出 **270 条**结果（逐文件条目 + 汇总条目），WARN 0：

| # | 初值项 | 阈值 | 实测 | 判定 |
|---|---|---|---|---|
| M1 | 敌人 body 帧画布 | 32×32（实机叠帧看是否够放武器 / 特效） | 23 条敌人条带：mossguard 6 / moss_crow 5 / weeping_idol 4 为 32×32，boss 8 条为 64×64 | PASS（boss 64×64 是 style-bible §1 既定口径，非偏差） |
| M2 | 主调面积（实机截图口径） | ≥ 70% | 石族 0.9531（A+B 0.3230 作诊断，苔族 0.0322） | PASS（口径裁定见 §1） |
| M3 | 强调 E 面积 | ≤ 5% | 0.0000 | PASS |
| M4 | 单角色用色 | ≤ 8 | 82 个 sprites / weapon / fx 文件逐文件 ≤8；并集仅诊断：player 8、mossguard 7、moss_crow 7、weeping_idol 8、boss 8、weapon 11、fx 14、props 13 | PASS（口径是逐文件，见 style-bible §2.9） |
| M5 | 单瓦片用色 | ≤ 4 | 25 张 `*_16x16` 瓦片全部 ≤4（图集 64×64 / 64×32 不按单瓦片判） | PASS |
| M6 | 白色连续面积 | ≤ 4 px | 126 张全部 0 px | PASS |
| M7 | 角色 / 背景明度差 | ≥ 20% | L1 0.4697 vs 玩家 0.2645 → 0.2053；L2 0.4795 → 0.2150；boss 0.4777 → 0.2133 | PASS |
| M8 | 背景危险色 32×32 分块 | 0 | 三套背景均 0 px / 0 块 | PASS |
| M9 | 背景层对比度逐层递减 | 每层降 10% | L1 far 0.1316 < mid 0.1596 < near 0.2420；L2 far 0.1560 < mid 0.1974、near 0.1743；boss far 0.1046 < mid 0.3547、near 0.2454 | PASS（RK-020 按「平均饱和度排序」落地） |
| M10 | 苔鸦 telegraph 首帧多停 1 tick | 3 帧 @8fps + 首帧多停 | 数据已进 `data/anim_table.tres`（frames=3、fps=8.0、note 首帧多停=是），实现处 **0 处**（无 moss_crow 场景） | NOT_IMPLEMENTED → §5 |
| M11 | 检查点亮起 3 帧 @10fps | 3 帧 @10fps | 尚无 checkpoint 亮起美术（现为代码绘制 Polygon2D） | NOT_IMPLEMENTED → §5 |
| M12 | 剪影识别 2 秒 | 盲测通过 | 材料见 §2.5，待人工 | HUMAN → §2.3 |

复跑：`py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png`（exit 0 = 十二项无 FAIL；`--json` 出 270 条明细）。

## 4. 60 FPS 实测（M2 退出标准最后一项）

### 4.1 方法与参数

- 场景：`scenes/tests/art_full_test.tscn` + `tests/art_full_test.gd`（根 `ArtFullTest`，`extends Node`）。
- 加载真实关卡 `res://scenes/levels/l1_graybox.tscn`（`art_skin=true`，地形 / 道具 / 背景都是正式素材，`tile_palette="cold"`）。
- 驱动器：复用 `l1_traversal_test.gd` 的机器人——持续 `move_right`，RayCast2D 探地，前方悬空或遇墙就起跳；不是原地待机。
- 采样：`WARMUP_USEC=2_000_000`（前 2 秒预热不计）、`SAMPLE_USEC=1_000_000`（每秒记一次 `Engine.get_frames_per_second()`）、`MIN_FPS=58`（GDD 验收线）、`MAX_FRAMES=4200`（安全上限）。
- 必须**窗口**运行：headless 无 GPU，帧率读数没有意义。

### 4.2 实测输出（原文）

```text
[perf] summary samples=33 fps_min=60 fps_max=60 fps_avg=60.0 wall_avg=60.2 goal=true frames=2108
[perf] PASS (fps_min=60 target>=58)
```

- 全程最低 60、最高 60、平均 60.0；机器人第 2108 帧抵达终点（`goal=true`），说明是「边跑边量」而不是静止画面。
- 截图证据：`docs/evidence/rk023_l1_art_320x180.png`（同一次运行的画面，量测见 §1 / §3）。

### 4.3 结论与局限

- **达标**：`fps_min=60 ≥ 58`，且覆盖整条 L1（3200 px 长廊 + 13 段地形 + 8 项道具 + 三层视差背景）。
- 局限 1：只有 L1 一个场景。L2 / Boss 关卡尚未内容化（§5），那两个场景的 60 FPS 要在关卡建立后补测。
- 局限 2：`project.godot` 设了 `run/max_fps=60`，读数天然封顶 60 —— 能证明「不低于 58」，不能证明「能跑更高」；要测上限需临时解除封顶，不在本任务范围。
- 局限 3：本机 GPU + 1280×720 窗口（320×180 整数放大）；未覆盖低端机与 4K。
- 局限 4：敌人 / boss 的帧动画没有进入该场景（现有 `mossguard.tscn` / `boss.tscn` 是动画预览场景，不是关卡敌人），敌人同屏压测属 RK-022 二期。

## 5. 未实现清单与待签核清单

### 5.1 未实现清单（明确没做）

本节是「明确没做」的台账，避免下一个人以为已有；每项都写了归属。

| # | 未实现项 | 现状 | 归属 |
|---|---|---|---|
| 1 | 敌人场景接入（weeping_idol / moss_crow / boss） | 只有 SpriteFrames（`data/sprite_frames/*.tres`）与动画预览场景；无带 AI / 碰撞的敌人场景 | RK-022 二期 |
| 2 | 苔鸦 telegraph 首帧多停 1 tick（M10） | 数据已在 `data/anim_table.tres` 记全（frames=3、fps=8、首帧多停=是），代码无落点 | RK-022（AI 状态机） |
| 3 | 检查点亮起 3 帧 @10fps（M11） | 检查点仍是代码绘制的 Polygon2D；`props_checkpoint_pillar_light_sheet_3f_16x40.png` 已入库待接 | RK-022 / 正式关卡 |
| 4 | L2 关卡内容化 | `scenes/levels/l2_temple.tscn` 只有 TileMapLayer（冷色图集 52 格）+ 无玩家 / 背景 / 布局数据 | M4 关卡任务 |
| 5 | props 接入正式关卡 | RK-059 九张道具素材已入库并过检，场景摆放未做 | M4 关卡任务 |
| 6 | 音效 / BGM | `assets/audio/` 只有 `.gitkeep` | 后续音频任务 |
| 7 | 204 处人工签核（Q5 / Q6 / Q9 / Q10） | 签核栏空（§2.3） | 用户 / 美术复核 |
| 8 | 苔族占比 3.2%（style-bible §2.2 期望 10~20%） | 只在实机截图口径偏低；素材级苔色达标（Q2 / M4 / M5 逐色通过） | 留观，不判 FAIL |


### 5.2 风险与已知偏差台账（七步执行过程中累积，统一复查）

| # | 风险 / 偏差 | 影响 | 处置 |
|---|---|---|---|
| R1 | 实机截图口径的 M2 用「石族」而非字面 A+B（0.9531 vs 0.3230） | 判据与 style-bible 附录 B 字面不同 | 已在 §1 书面裁定 + style-bible 附录 B 加括注；素材级 Q2/M4/M5 仍逐色判定 |
| R2 | CI 只跑 `run_checks.py --fast`，`art_metrics`（M2/M3）不在 CI 内 | CI 绿 ≠ M2 达标 | 本地全量 `run_checks.py` 必跑；若要把 M2 纳入 CI，需给 `run_checks.py` 转发 `--screenshot`（未做） |
| R3 | CI YAML 未经解析器校验（本机无 pyyaml） | 首次 push 才知道 GitHub 是否接受 | 结构照 actions 最小写法；push 后看 Actions 结果 |
| R4 | ~~「新克隆可复跑」实证用的是提交前工作区快照（`git ls-files -co`，616 文件）~~ | 与真正 `git archive HEAD` 略有差异 | **已关闭**：两个提交落库后用 `git archive HEAD` 重跑，616 文件、7 项 exit 0，见 §6.6 |
| R5 | L1 的贴图是「AtlasTexture 取格 + TextureRect 平铺」而非 TileMapLayer | 不带 terrain 转角块；段起点不在 16 网格上 | 兼容垫片（灰盒段宽不可改，否则改跳跃距离）；正式关卡用 TileMapLayer 原生拼接即可 |
| R6 | 「表层砖块像倒置」是瓦片画法（一格两排砖，只有第二排带顶边高光） | 观感问题，非 bug | 已向用户说明；正式关卡重建时按单排砖画法处理 |
| R7 | 天花板仍是单张 `temple_ceiling_under_16x16.png`（图集无「底面」格） | 冷/暖两态共用同一张图 | 代码注释与 `tile_palette_test` 都把它列为唯一例外 |
| R8 | `assets/` 与 `docs/` 无音频目录内容、L2/Boss 关卡未内容化 | M2 的 60 FPS 只覆盖 L1 | 见 §5 第 4/6 项；关卡的 60 FPS 待建立后补测 |

### 5.3 复跑顺序建议

改素材后：`check_asset_names` → `check_imports` → `check_palette` → `check_art_source` → `check_appendix_a` → `check_art_metrics`；或一把跑 `run_checks.py`。改代码后另跑 5 个 headless 回归（movement / l1_traversal / scene_contract / jump_height / anim_contract）。

## 6. 复跑指引与「新克隆可复跑」实证

### 6.1 解释器（固定，别再猜）

| 用途 | 命令 | 依赖 |
|---|---|---|
| 本机首选 | `py -3.12` | numpy 2.1.2、Pillow 11.0.0（实测） |
| DSH 内置 | `%USERPROFILE%\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe` | numpy 2.3.5、Pillow 12.3.0（实测） |
| 系统 `python` | 3.15.2 | **无 numpy**，`check_palette` 会 `exit 2` 并提示装依赖 |

依赖声明在 `tools/requirements.txt`（`numpy>=1.26`、`pillow>=10.0`）：`py -3.12 -m pip install -r tools/requirements.txt`。

### 6.2 全套自检（提交前必跑）

```bash
py -3.12 tools/run_checks.py          # 7 项全量（含附录 B 的 M2/M3，需截图）
py -3.12 tools/run_checks.py --fast   # 跳过 art_metrics，CI 与快速关卡用
```

7 项依次是：`check_constitution` / `check_asset_names` / `check_imports` / `check_palette --strict` / `check_art_source --strict` / `check_appendix_a` / `check_art_metrics`。全部 exit 0 才退出 0。

### 6.3 重建审计证据

```bash
# 附录 A 逐图表（复制进 §2.4）
py -3.12 tools/check_appendix_a.py --md out/verify/rk023_appendix_a_table.md
# 附录 A 的 Q9 剪影盲测图
py -3.12 tools/check_appendix_a.py --silhouette docs/evidence/appendix_a_silhouettes.png
# 附录 B 十二项（读数 + 270 条明细）
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png --json
```

### 6.4 60 FPS 复跑

```text
1) godot_run_project(scene = "scenes/tests/art_full_test.tscn")   # 窗口跑，别用 headless
2) 等日志出现 [perf] summary … 与 [perf] PASS/FAIL 后 godot_stop_project
```

### 6.5 新克隆可复跑实证（2026-11-15）

做法：取「已跟踪 + 未跟踪但未忽略」的 616 个文件（等价于本次提交后的新克隆内容，**不含** `.godot/` 与 `out/`），复制到 `out/verify/clone_check/` 后直接跑：

```text
constitution  PASS  exit=0   （扫描 70 个文件）
asset_names   PASS  exit=0   （126 张）
imports       PASS  exit=0   （126 个 .import；提示 126 个 ctex 暂不存在，属预期 —— .godot/ 不入库）
palette       PASS  exit=0   （126 张，bad=0）
art_source    PASS  exit=0   （61 张原图）
appendix_a    PASS  exit=0   （126 张，Q12 126/126）
art_metrics   SKIP  exit=0   （--fast）
PASS: 7 项检查全部通过（跳过 1 项 art_metrics）   EXIT=0
```

结论：**依赖仓库内文件的检查在新克隆上全部可跑、且 exit 0**；`out/` 下的历史脚本不再是必需品。唯一环境前提是 §6.1 的解释器（有 numpy / Pillow）。

### 6.6 提交后 `git archive HEAD` 实证（2026-11-15）

6.5 用的是提交前工作区快照；两个提交落库后（`3b5fd4d` 冷色瓦片、本条 RK-023 收口提交）**重跑一次真正的版本库内容**，用来关闭风险 R4（`HEAD` 即本条提交，故不引用自身哈希）：

```powershell
git archive --format=zip HEAD -o out/verify/clone_archive.zip
Expand-Archive -Path out/verify/clone_archive.zip -DestinationPath out/verify/clone_archive   # 616 个文件
cd out/verify/clone_archive; py -3.12 tools/run_checks.py --fast
```

```text
constitution  PASS  exit=0
asset_names   PASS  exit=0
imports       PASS  exit=0
palette       PASS  exit=0
art_source    PASS  exit=0
appendix_a    PASS  exit=0
art_metrics   SKIP  exit=0   （--fast）
PASS: 7 项检查全部通过（跳过 1 项 art_metrics）   EXIT=0
```

再在同一份 archive 里跑全量（含 `art_metrics`，直接用入册截图），证明 M2/M3 不依赖游戏进程即可复算：

```text
py -3.12 tools/run_checks.py                                        → 7 项全 PASS，EXIT=0
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png
  M2 PASS  石族 0.9531（A+B 0.3230，苔族 0.0322）
  M3 PASS  E 0.0000
  player_lum 0.2645
```

结论：archive 版与快照版结论一致（616 文件、7 项 exit 0），**R4 关闭**。

---

## 7. 勘误与口径修订（2026-11-15 二次修订，2026-11-28 增 E6；正文不动）

本节按「历史稿加勘误节、正文不整段改」的口径，登记与当前实现不一致的陈述；读正文时以本节为准。

| # | 正文位置 | 原陈述 | 现况（2026-11-15） |
|---|---|---|---|
| E1 | §5 第 1 条、§3 相关行 | 「checkpoint 亮起美术未做 / 无素材」 | **不成立**：`assets/sprites/props/props_checkpoint_pillar_light_sheet_3f_16x40.png`（48×40，3 帧）已入库；`data/props/checkpoint_pillar.tres` frames=3 / frame_size=(16,40) / fps=10.0 / loop=false；`_build_checkpoint_frames()` 建帧、`play("light")` 激活，实机实测两座柱子在 `(1072,108)`、`(2192,108)` 各播 0.30 s 后停住 |
| E2 | §6.5 / §6.6 复跑命令 | `py -3.12 tools/run_checks.py --fast` | **`--fast` 已删除**（BUG-03）：现在传该参数会打印「已删除，请直接全量运行」说明并以退出码 2 结束（不再是 argparse 的 unrecognized 报错）。改用 `py -3.12 tools/run_checks.py` 全量，`art_metrics` 行不再显示 `SKIP`，而是真实 PASS/FAIL |
| E3 | §3 / §5 M10、M11 行 | 「M10/M11 未实现的留待 RK-022 二期」 | M11 已实现为**机器判据**（读 `data/props/checkpoint_pillar.tres` 的 frames/fps/loop + `graybox_level.gd` 是否含 `_build_checkpoint_frames` 与 `play("light")`）；M10 现在状态是 **BLOCKED**（苔鸦 telegraph 运行时未接线，属 M3 敌人 AI），不计 FAIL 但会在汇总首行打印「未验证 N 条」 |
| E4 | §2.1 / §2.3 | 204 处人工项「尚未签核」 | 已于 2026-11-15 **全部签收**（用户整体通过），凭据 `tools/human_signoff.txt`，`check_appendix_a.py` 按问题号与张数对账 |
| E5 | §6 结论 / 风险 R2 | 「CI 只跑 --fast，M2/M3 不在 CI 内」 | 已修：`.github/workflows/constitution.yml:19` 改为全量 `python tools/run_checks.py`；M2/M3 读入库截图 `docs/evidence/rk023_l1_art_320x180.png`，CI 无需游戏进程 |
| E6 | §7 60 FPS 判据（`tests/art_full_test.gd`） | 「`MIN_FPS=58` / `fps_min=60`，`target>=58`」 | 已改为两层：`MIN_FPS=56`（单次抖动容错）+ `MIN_AVG_FPS=59.5`（稳态），结果行 `target=56` / `avg_target=59.5`；84 ms 单帧注入 PASS（旧判据 FAIL）、`Engine.max_fps=59` 稳态 FAIL（旧判据 PASS）、50 fps 两者 FAIL；见 `a8b3404` 与 `docs/bugs.md` §3.8 |
| E7 | §3 M12 行 | 「HUMAN → §2.3 待人工」 | **已签核**：Q9 剪影盲测属 204 处人工签核（Q5/Q6/Q9/Q10），2026-11-15 整体签收于 `tools/human_signoff.txt`（`check_appendix_a.py` 按问题号与张数对账），M12 现判 PASS（读签核，见 `docs/bugs.md` §1 首表与 §9 机制表） |

另：`check_appendix_a.py` 的 Q7「强制不适用」名单已从代码里硬编码的 `"moss_crow" in rel.parts` 抽成 `tools/appendix_a_na.txt`；`tools/check_constitution.py` 新增「autoload 脚本必须注册在 project.godot」检查，扫描目录补上 `tools/`。

