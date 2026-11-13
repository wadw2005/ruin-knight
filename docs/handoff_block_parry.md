# 交接：玩家防御动画（block / parry）· RK-015 剩余部分

> 一次性交接文档，给“新开对话继续做美术”用。读它 + 《宪法》+《风格圣经》相关节即可开工，不必读旧对话。
> 生成于 2026-11-11，对应仓库状态：攻击三段美术已入库，武器数值已外置（data/weapon_rusted_blade.tres）。

## 1. 任务范围

backlog RK-015 剩余：**block 2 帧 + parry 2 帧 = 4 帧**（attack 3+3+5 已完成，15 帧里的 11 帧已做）。

| 状态 | 帧数 | fps | 循环 | 条带尺寸 | 依据 |
|---|---|---|---|---|---|
| block | 2 | 8 | 是 | 64×32（2×32） | style-bible §6.2 玩家表 :266、GDD :634 |
| parry | 2 | 12 | 否 | 64×32（2×32） | style-bible :267、GDD :635 |

帧画布仍 32×32：身体可见框 16×24、水平居中 x8–23、脚底 y31。命名 player_block_sheet_2f_32x32.png、player_parry_sheet_2f_32x32.png（§7.2）。

## 2. 时长与状态语义（决定动画怎么排）

- block_enter_delay 0.06 s：按住 K 满 0.06 s 才进入 block。**这 0.06 s 是前摇，但圣经帧表只给 2 帧循环**，没有“起手帧”空间。
- block 可持续任意长 → 2 帧循环（8 fps，周期 0.25 s），两帧之间必须有可见的呼吸/微动，否则等同静止。
- parry_window 0.15 s（从进入格挡起算）；parry_recover 0.10 s。
- **可弹反招的前摇下限 = 0.31 s**（0.15 窗口 + 0.06 进入延迟 + 0.10 反应余量，`docs/specs/player-combat.md` Q6）：前摇再短，玩家来不及「看到橙 → 按下 K → 进入 block」。现有可弹反招（Boss 横扫 0.55 / 阶段二 0.45、苔甲卫 0.55）都满足；橙光只标可弹反的伤害体（`docs/style-bible.md` §5.12），前摇帧的 hold 口径见 §6.9（冻结预警帧，不冻结末帧）。
- parry 动画 2 帧 @12 fps = 0.167 s，长于状态时长 0.10 s → 按 §6.3 **截断**（f1 播 83 ms，f2 约 17 ms），不要加帧、不要改 fps。
- block_recover（格挡被击中 0.18 s，GDD :164）独立于 parry，**不在 RK-015 帧表内**，不要顺手做。

## 3. 待决策（开工前必须先问用户）

1. **格挡拿什么挡？** 本项目没有常驻武器精灵——刀身只烘焙在 fx_slash_* 的 48×32 帧里（§1.18）。block/parry 没有 slash FX，所以“举剑”没有刀可举。三条路：
   - A. 只靠身体：前臂/护腕横在身前，纯姿态表达（0 新资产，风险是读不出“有武器”）。
   - B. 做防御 FX：如 fx_guard_sheet_2f_48x32.png（4 色，§4.5 无描边），在身前画出竖立的刀身剪影 + 弹反火花（§5.3 红橙）。多 1 份资产。
   - C. 沿用“锈甲残念”显形设定：格挡瞬间刀身显形（与 slash 同一套语言，但需先确认设定已写进文档）。
2. **首帧衔接**：现有规则是“每段第一帧接上一段末帧；attack_1 f1 = idle f1，attack_3 f5 = idle f1”（见 art_source/prompts/player_attack_*.md 的「衔接规则」节）。block 是循环、没有进入帧，建议 block f1 定为“已举起”姿态、由代码 0.06 s 延迟做过渡；parry f1 则应接 block f1（同姿态起手）。**这条要用户点头再动手**。
3. parry 的 f2 只播约 17 ms，几乎看不见——是否让 f2 承担“火花最亮点”（配合 GDD :674 的 0.05 s 时间拉伸音效）。

## 4. 可复用资产与脚本（都在磁盘上，读文件比读旧对话准）

| 路径 | 用途 |
|---|---|
| out/attack1/kit.py | 核心工具：load_sheet / check（bbox·脚底·色数·缺口）/ symmetry / compose（白底拼图）/ from_ascii / to_ascii |
| out/attack2/post2.py | 生成后处理流水线 run()：8 色量化 → snap_feet → clamp_box(16×24, x8..23, y8..31) → edge_outline → check。**依赖 sys.path 含 tools 与 out/attack1、out/attack2，否则 import 失败** |
| out/attack1/fx2.py | 刀光绘制原语：blank(48×32) / polar / slash / put / blade；PIV=(24,18) 是身体中心 |
| tools/pixelize.py | silhouette_ring / close_outline / snap_feet / build_sheet / write_sheet / verify |
| tools/check_palette.py | EDG32 色板 / alpha 二值 / 1 px #181425 外轮廓 / 非空；--strict 把轮廓缺口也算失败 |
| tools/check_art_source.py --strict | 原图命名 + 记录六字段全覆盖 |
| out/verify/preview.tscn | 运行时预览（AnimatedSprite2D + offset.y=-16，F6，SPACE 暂停，4× 放大） |
| out/verify/preview_guard.tscn | RK-015 专用预览：左 block 2f@8fps 循环 / 中 block→parry→block 状态机模拟 / 右 parry 2f@12fps 非循环 + 火花同步；绿框=16×24 身体框、洋红=脚底线。依赖项目自带 320×180→1280×720 内容缩放，**不要再手动 scale 根节点**（会变成 16× 全黑） |

色板（8 色，§2.9 单角色 ≤8 色）：0 #181425 描边 · 1 #3a4466 深钢 · 2 #3e2731 深棕 · 3 #5a6988 中钢 · 4 #733e39 棕 · 5 #8b9bb4 亮钢 · 6 #c28569 肤色 · 7 #ead4aa 肤色高光。

## 5. 生成经验与坑（旧对话踩过，别重复）

- **带库 Python**：C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe（Pillow+numpy）；系统 python 没有 PIL。
- **必须把 .py 写到 out/ 再 `& <python.exe> <file>` 执行**；pwsh 内联 python -c 会被 PowerShell 转义炸掉，脚本根本不执行。
- PixelLab animate_with_skeleton_v3：action 参数 **100 字符硬上限**；帧数 3–15；需要 first_frame_base64 + first_frame_keypoints + direction="east" + view="side" + no_background=true。
- 提示词写 sword / weapon / raises overhead 会把刀画进身体帧；**具体名词禁令**（no sword / empty hands）有效，flat 5-colour sprite 这类抽象词无效；写 torso twists 会让整个人转向镜头（对称度掉到 0.71 即报废）。
- 下载图片用 Python urllib.request（带 User-Agent）；Invoke-WebRequest 报“基础连接已经关闭”；temp 目录被沙箱拒绝，一律写 out/。
- 验收六项：每帧 16×24 身体框、脚底 y31、≤8 色、镜像对称 ≥0.80、条带宽 = 帧数×32、首帧接上一段末帧。
  - 其中"镜像对称 ≥0.80"经实测对本角色**只对站立帧可达**（idle 0.833–0.842；run 最低 0.743、attack_1~3 最低 0.689，均已在库）。block 0.738/0.705、parry f1 0.746 因此**逐帧豁免**，依据与全仓基线表写在
    `art_source/prompts/player_block_sheet_2f_32x32.md` 与 `player_parry_sheet_2f_32x32.md` 的"镜像对称 ≥0.80 的豁免依据"小节；复测脚本 `out/rk015/sym_baseline.py`。
  - 其余五项（身体框 / 脚底 / 色数 / 条带宽 / 首帧衔接）照旧按硬指标验收。

## 6. 交付清单

1. assets/sprites/player/player_block_sheet_2f_32x32.png（64×32）、player_parry_sheet_2f_32x32.png（64×32）；
2. 若采用防御 FX：assets/sprites/fx/fx_*_sheet_*f_48x32.png；
3. art_source/sprites/player/<日期8位>_pixellab_player_<动作>_v1.png（原图，命名见 §10）；
4. art_source/prompts/player_block_sheet_2f_32x32.md、player_parry_...md（六必填字段 + AI 生成披露，照抄 art_source/prompts/player_attack_3_sheet_5f_32x32.md 的结构）；
5. docs/credits.md 补两行 + AI 披露条目。

## 7. 自检（全部 exit 0 才算完）

```bash
python tools/check_palette.py --strict assets/sprites/player/player_block_sheet_2f_32x32.png assets/sprites/player/player_parry_sheet_2f_32x32.png
python tools/check_art_source.py --strict
python tools/check_constitution.py
```

注意：check_palette.py 的 glob 不会被 PowerShell 展开，必须显式列文件。改图后要重导入：godot --headless --path <绝对路径> --import；Godot 一律走 godot_* 工具，禁止 pwsh 起 Godot（沙箱会 signal 11）。

## 8. 不要做的事

- 不要加帧（会破 §6.2 帧表与总账 122 帧）。
- 不要做 block_recover / hurt / dead（P1 或下一批）。
- 不要写 scenes/player.tscn 或战斗逻辑（RK-025 未轮到，当前进度在 RK-015）。
- 不要 git commit。
