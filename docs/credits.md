# docs/credits.md — 素材来源与授权登记

> 依据：`docs/style-bible.md` §10.2（色板许可）、§10.4（credits 5 列）、§10.5（字体）。
> 规则：**每个非自产素材都必须在本表有记录**；找不到 = 视为未登记，禁止随版本发布。
> 本文件只登记"来源与授权"，像素规则与技法一律以 style-bible 为准。

## 1. 素材登记

| 文件 | 类型 | 作者 | 许可证 | 来源 URL |
| --- | --- | --- | --- | --- |
| `docs/palette/endesga-32.hex` | 调色板（32 色） | ENDESGA | 未标注 SPDX；按"保留出处、免费使用"执行，商用前须复核（§10.2） | <https://lospec.com/palette-list/endesga-32> |
| `assets/sprites/player/player_idle_sheet_4f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/player_idle_sheet_4f_32x32.md` |
| `assets/sprites/player/player_run_sheet_6f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_run_sheet_6f_32x32.md` |
| `assets/sprites/player/player_attack_1_sheet_3f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_attack_1_sheet_3f_32x32.md` |
| `assets/sprites/player/player_attack_2_sheet_3f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_attack_2_sheet_3f_32x32.md` |
| `assets/sprites/player/player_attack_3_sheet_5f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_attack_3_sheet_5f_32x32.md` |
| `assets/sprites/fx/fx_slash_1_sheet_3f_48x32.png` | 刀光特效条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/attack1/fx2.py`（工作区临时目录） |
| `assets/sprites/fx/fx_slash_2_sheet_3f_48x32.png` | 刀光特效条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/attack2/fx_up.py`（工作区临时目录） |
| `assets/sprites/fx/fx_slash_3_sheet_5f_48x32.png` | 刀光特效条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/attack3/fx.py`（工作区临时目录） |
| `assets/sprites/player/player_block_sheet_2f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/player_block_sheet_2f_32x32.md` |
| `assets/sprites/player/player_parry_sheet_2f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_parry_sheet_2f_32x32.md` |
| `assets/sprites/fx/fx_guard_parry_sheet_2f_48x32.png` | 弹反火花特效条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/rk015/fx.py`（工作区临时目录） |
| `assets/sprites/player/player_jump_rise_sheet_1f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/player_jump_rise_sheet_1f_32x32.md` |
| `assets/sprites/player/player_jump_fall_sheet_1f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_jump_fall_sheet_1f_32x32.md` |
| `assets/sprites/player/player_hurt_sheet_1f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/player_hurt_sheet_1f_32x32.md` |
| `assets/sprites/player/player_death_sheet_4f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/player_death_sheet_4f_32x32.md` |
| `assets/sprites/weapon/weapon_player_*_sheet_*f_48x32.png`（10 条：idle 4 / run 6 / attack_1 3 / attack_2 3 / attack_3 5 / block 2 / parry 2 / jump_rise 1 / jump_fall 1 / hurt 1） | 武器图层条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/weapon/sword.py` + `out/weapon/gen_weapon.py`（工作区临时目录），记录见 `art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md` |
| `assets/sprites/player/player_run_baked_sheet_6f_48x32.png` | 烘焙动画条带（身体+短剑单层；AI 生成 + **用户手工调剑位**） | 项目作者（AI 辅助：PixelLab；手工编辑：Pixelorama） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/player_baked_run_attack_3_sheets_48x32.md` |
| `assets/sprites/enemies/mossguard/mossguard_idle_sheet_4f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/mossguard_idle_sheet_4f_32x32.md` |
| `assets/sprites/enemies/mossguard/mossguard_walk_sheet_6f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/mossguard_walk_sheet_6f_32x32.md` |
| `assets/sprites/enemies/mossguard/mossguard_windup_sheet_3f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/mossguard_windup_sweep_sheets_3f_2f_32x32.md` |
| `assets/sprites/enemies/mossguard/mossguard_sweep_sheet_2f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 同上 |
| `assets/sprites/enemies/mossguard/mossguard_stagger_sheet_1f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/mossguard_stagger_sheet_1f_32x32.md` |
| `assets/sprites/enemies/mossguard/mossguard_death_sheet_5f_32x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 同上 | 见 §2 与 `art_source/prompts/mossguard_death_sheet_5f_32x32.md` |
| `assets/sprites/weapon/weapon_enemy_mossguard_*_sheet_*f_96x32.png`（5 条：idle 4 / walk 6 / windup 3 / sweep 2 / stagger 1） | 敌人武器图层条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/rk016/hammer2.py` + `out/rk016/hammer_build.py`（工作区临时目录），记录见 `art_source/prompts/weapon_enemy_mossguard_maul_sheets_96x32.md` |

| `assets/sprites/enemies/weeping_idol/weeping_idol_idle_sheet_2f_64x32.png` | 像素动画条带（AI 生成基准帧 + 程序化换色） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/weeping_idol_idle_sheet_2f_64x32.md` |
| `assets/sprites/enemies/weeping_idol/weeping_idol_charge_sheet_4f_128x32.png` | 像素动画条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 见 §2 与 `art_source/prompts/weeping_idol_charge_sheet_4f_128x32.md` |
| `assets/sprites/enemies/weeping_idol/weeping_idol_fire_sheet_2f_64x32.png` | 像素动画条带（程序化绘制，非 AI） | 项目作者 | 项目自有 | 见 §2 与 `art_source/prompts/weeping_idol_fire_sheet_2f_64x32.md` |
| `assets/sprites/enemies/weeping_idol/weeping_idol_shatter_sheet_4f_128x32.png` | 像素动画条带（前 3 帧程序化 + 末帧 AI 生成碎石堆） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/weeping_idol_shatter_sheet_4f_128x32.md` |
| `assets/sprites/enemies/moss_crow/moss_crow_hover_sheet_4f_128x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/moss_crow_hover_sheet_4f_128x32.md` |
| `assets/sprites/enemies/moss_crow/moss_crow_telegraph_sheet_3f_96x32.png` | 像素动画条带（AI 生成 + 程序化红眼） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/moss_crow_telegraph_sheet_3f_96x32.md` |
| `assets/sprites/enemies/moss_crow/moss_crow_dive_sheet_2f_64x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/moss_crow_dive_sheet_2f_64x32.md` |
| `assets/sprites/enemies/moss_crow/moss_crow_climb_sheet_2f_64x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/moss_crow_climb_sheet_2f_64x32.md` |
| `assets/sprites/enemies/moss_crow/moss_crow_death_sheet_3f_96x32.png` | 像素动画条带（AI 生成 + 人工修正） | 项目作者（AI 辅助：PixelLab） | 项目自有；受 PixelLab ToS 约束 | 见 §2 与 `art_source/prompts/moss_crow_death_sheet_3f_96x32.md` |
| `assets/sprites/fx/weeping_idol_stone_bullet_6x6.png` / `weeping_idol_telegraph_mark_16x16.png` | 弹道与落点提示特效（程序化绘制，非 AI） | 项目作者 | 项目自有 | 生成脚本 `out/rk017/build_fx.py`（工作区临时目录），记录见 `art_source/prompts/fx_weeping_idol_projectiles.md` |

**待登记项（尚未入库，将来用到时补进上表）**：像素字体（§10.5，须 OFL/CC0 或自绘）、音效/BGM（GDD §9.3/§9.4）、任何第三方瓦片或参考图。

## 2. AI 生成披露（style-bible §10.3）

本项目的玩家精灵条带**部分画面由 AI 生成**，全部经过人工实质性修改后才入库；在此逐条披露，便于发布时说明与复核。

| 入库文件 | 生成方式 | 工具 / 模型 | 记录文件 | 人工实质性修改（摘要） | 商用条款 |
| --- | --- | --- | --- | --- | --- |
| `player_idle_sheet_4f_32x32.png` | AI 生成（animate_image）+ 人工修正 | PixelLab | `art_source/prompts/player_idle_sheet_4f_32x32.md` | 量化到 Endesga 32、收框、重描外轮廓、脚底对齐 | <https://pixellab.ai/termsofservice> |
| `player_run_sheet_6f_32x32.png` | AI 生成 + 人工修正 | PixelLab | `art_source/prompts/player_run_sheet_6f_32x32.md` | 同上 | 同上 |
| `player_attack_1_sheet_3f_32x32.png` | AI 生成（骨架驱动）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_attack_1_sheet_3f_32x32.md` | 调色板整体重建、几何收框、重描外轮廓；**f1 整帧改为待机 f1 的像素复制** | 同上 |
| `player_attack_2_sheet_3f_32x32.png` | AI 生成（骨架驱动）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_attack_2_sheet_3f_32x32.md` | 同上；**f1 整帧改为 attack_1 f3 的像素复制** | 同上 |
| `player_attack_3_sheet_5f_32x32.png` | AI 生成（骨架驱动）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_attack_3_sheet_5f_32x32.md` | 同上；**f1 = attack_2 f3、f5 = 待机 f1 的像素复制**，仅第 2–4 帧来自模型 | 同上 |
| `fx_slash_1/2/3_sheet_*.png` | **非 AI**：脚本程序化绘制 | 无（自写 Python + Pillow） | 各 attack 记录内的「刀光」小节 | 不适用（人工逐参数绘制） | — |
| `player_block_sheet_2f_32x32.png` | AI 生成（骨架驱动）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_block_sheet_2f_32x32.md` | 调色板整体重建、几何收框到 16×24、重描 1 px 外轮廓；无衔接复制帧 | 同上 |
| `player_parry_sheet_2f_32x32.png` | AI 生成（骨架驱动）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_parry_sheet_2f_32x32.md` | 同上；**parry f1 原图 17 px 宽，裁掉最右 1 列**收进 16 px | 同上 |
| `fx_guard_parry_sheet_2f_48x32.png` | **非 AI**：脚本程序化绘制 | 无（自写 Python + Pillow） | `art_source/prompts/player_parry_sheet_2f_32x32.md` 的「火花特效」小节 | 不适用（人工逐参数绘制） | — |
| `player_jump_rise_sheet_1f_32x32.png` | AI 生成（骨架驱动，**128×128 画布**）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_jump_rise_sheet_1f_32x32.md` | **4× BOX 降采样 128→32**、量化到 8 色、填洞、重描 1 px 外轮廓（0 缺口）、脚底对齐 | 同上 |
| `player_jump_fall_sheet_1f_32x32.png` | AI 生成（骨架驱动，**128×128 画布**）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_jump_fall_sheet_1f_32x32.md` | 同上（**4× BOX 降采样 + 填洞 + 重描**，无裁列） | 同上 |
| `player_hurt_sheet_1f_32x32.png` | AI 生成（骨架驱动，**128×128 画布**）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/player_hurt_sheet_1f_32x32.md` | **4× BOX 降采样 128→32**、量化到 8 色、填洞、重描 1 px 外轮廓（0 缺口）、脚底对齐；v1 因披风糊腿报废后重生成（去掉 `ragged dark cape`） | 同上 |
| `player_death_sheet_4f_32x32.png` | AI 生成（**逐帧静态姿势，128×128 画布 × 4 帧，4 个独立作业**）+ 人工修正 | PixelLab `create_image_pro`（带 `style_image` + 8 色调色板锁定） | `art_source/prompts/player_death_sheet_4f_32x32.md` | 每作业 4 张候选中挑选 1 张；**按目标身高 BOX 重采样**（128 → 23/20/17/14 px，逐帧非整数倍）、量化到 8 色、填洞、重描 1 px 外轮廓、居中压底；v1–v8（骨架动画路线）全部报废，见记录「迭代记录」 | 同上 |
| `player_run_baked_sheet_6f_48x32.png` | AI 生成身体与短剑 → **用户在 Pixelorama 手工调整剑位后整帧烘焙**（方案 A） | PixelLab（生成）+ Pixelorama（手工编辑） | `art_source/prompts/player_baked_run_attack_3_sheets_48x32.md` | 剑的位置/朝向按美术意图重摆，run 改动 2/0/8/2/5/9 px；烘焙为 48 宽单层，放弃两个状态的层分离（style-bible §1.18 豁免） | 同上 |
| `player_attack_3_baked_sheet_5f_48x32.png` | 同上 | 同上 | 同上 | attack_3 改动 2/14/99/127/0 px（f3/f4 剑下压穿过身体轮廓）；另补 2 px 描边以满足色板检查 | 同上 |
| `weapon_player_*_sheet_*f_48x32.png`（10 条） | **非 AI**：脚本程序化绘制（确定性几何光栅化） | 无（自写 Python 3 + Pillow 12.3.0） | `art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md` | 不适用（100% 人工：18 px 剑长 + 逐帧握点/角度由表驱动，8× 超采样 + BOX 降采样 + 强制 1 px 闭口描边） | — |
| `mossguard_idle_sheet_4f_32x32.png` | AI 生成（骨架驱动 `animate_with_skeleton_v3`，**32×32 画布 × 4 帧**）+ 人工修正 | PixelLab | `art_source/prompts/mossguard_idle_sheet_4f_32x32.md` | 基准帧为参考图逐帧重绘；量化 8 色、alpha 二值、脚底压 y31、填洞；v1 四帧里 f2≡f3（<1 px 位移被量化吃掉）报废后重做（肩/臂抬 1.3 px、头前后 1.1 px） | 同上 |
| `mossguard_walk_sheet_6f_32x32.png` | AI 生成（骨架驱动，**32×32 画布 × 6 帧**）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/mossguard_walk_sheet_6f_32x32.md` | 同上；v2 重做步幅（踝 ±3.6 px、抬脚 2.4 px、bob 1.2 px），6 帧剪影互不相同 | 同上 |
| `mossguard_windup_sheet_3f_32x32.png` / `mossguard_sweep_sheet_2f_32x32.png` | AI 生成（骨架驱动，**一个作业 5 帧拆两条带**）+ 人工修正 | PixelLab `animate_with_skeleton_v3` | `art_source/prompts/mossguard_windup_sweep_sheets_3f_2f_32x32.md` | 同上；**v2 重跑攻击**（v1 帧间 f1→f2 只差 7 px、f2→f3 硬跳 222 px、并把 3.5 px 根位移烘焙进帧而报废）：锁死踝关节、握锤手逐帧升/推，帧差改为 67/105/264/112 px；收口补 2 px 外轮廓 | 同上 |
| `mossguard_stagger_sheet_1f_32x32.png` | AI 生成（**逐帧静态姿势，32×32 × 64 候选**）+ 人工修正 | PixelLab `create_image_pro` | `art_source/prompts/mossguard_stagger_sheet_1f_32x32.md` | 64 选 1（c41：头后仰、护目镜上翻）；量化 8 色、脚底压 y31、填洞；握点由 `estimate_skeleton` 反投影（(25.5,20.6)） | 同上 |
| `mossguard_death_sheet_5f_32x32.png` | AI 生成（**逐帧静态姿势，64×64 × 16 候选 × 5 作业**）+ 人工修正 | PixelLab `create_image_pro` | `art_source/prompts/mossguard_death_sheet_5f_32x32.md` | 每帧 16 选 1；**按目标身高众数重采样**（64 → 23/20/17/14/11 px）、量化 8 色、alpha 二值、居中压底、填洞；v1 的 32×32 原生批次（5 作业 × 64 候选）因无身高阶梯 + 倒地帧越 24 px 框全部报废 | 同上 |
| `weapon_enemy_mossguard_*_sheet_*f_96x32.png`（5 条） | **非 AI**：脚本程序化绘制（确定性几何光栅化） | 无（自写 Python 3 + Pillow） | `art_source/prompts/weapon_enemy_mossguard_maul_sheets_96x32.md` | 不适用（100% 人工：28.6 px 石锤 + 逐帧握点/角度由表驱动，8× 超采样 + 众数降采样 + 强制 1 px 闭口描边；热色 `#f77622` 仅扫掠帧） | — |
| `weeping_idol_idle_sheet_2f_64x32.png` / `charge` / `fire` / `shatter` | 基准帧 = AI 静态生成（`create_image_pro` 32×32 64 候选）；**charge / fire 整条、idle 第 2 帧、shatter 前 3 帧全部为本地程序化**；shatter 末帧 = AI 生成碎石堆 | PixelLab `create_image_pro`（仅基准帧与废墟） | `art_source/prompts/weeping_idol_idle_sheet_2f_64x32.md` 等 4 份 | 量化到 Endesga 32 的 8 色、alpha 二值、底对齐 y31、重描 1 px 外轮廓；青色按坐标逐像素改写（亮青↔暗青），帧内 1 px 后坐/颤抖 | <https://pixellab.ai/termsofservice> |
| `moss_crow_hover` / `telegraph` / `dive` / `climb` / `death`（5 条） | AI 生成（`animate_image` 每动作 1 作业 5 帧，按 handoff 帧数截取） | PixelLab `animate_image` | `art_source/prompts/moss_crow_hover_sheet_4f_128x32.md` 等 5 份 | **原地**量化（不裁不移动，避免逐帧重定位抖动）、alpha≥110 二值、重描 1 px 外轮廓；telegraph 额外程序化补 2 px 红眼 #a22633 | 同上 |


### 2.1 披露要点（对外说明时照抄）

1. 玩家身体动画的姿态与配色**由 AI（PixelLab）生成**，随后被量化到 Endesga 32 的 8 色、收框到 16×24、
   重描 1 px 外轮廓，因此**最终像素与模型原始输出并不相同**（原图保留在 `art_source/sprites/player/`，每份记录都写了差异）。
2. 三段攻击的**首/末衔接帧不是 AI 生成**：`attack_1` f1 = 待机 f1、`attack_2` f1 = attack_1 f3、
   `attack_3` f1 = attack_2 f3、`attack_3` f5 = 待机 f1，均为逐像素复制（diff = 0）。
3. **所有刀光特效不是 AI 生成**，由脚本按极坐标月牙 + 锥形刀身程序化绘制。
4. 提示词里**不含任何受版权保护的角色/作品名**（§10.2 硬规则），只用"short knight in worn blue-grey plate armour"这类描述。
5. AI 工具的服务条款：PixelLab ToS（链接见上表），生成即受约束；**商用发布前须复核一次并把结论记在本文件**。
6. **block / parry 是两套独立动画，由状态机硬切，不沿用攻击三段的「整帧像素复制」衔接口径**：
   `block` 循环 2 帧、无进入帧（0.06 s `block_enter_delay` 由代码过渡），`parry` 非循环 2 帧；
   命中且距进入 ≤0.15 s 时 `block` → `parry`，`parry` 0.10 s 结束回 `idle`（GDD :182 / :184）。
   两套条带之间**不要求像素级衔接**，因此 block f1 与 parry f1 **都不是**整帧复制（剪影差 47 px 可查），
   这与攻击三段的硬衔接是两条不同规则。
7. **跳跃两帧（jump_rise / jump_fall）在 128×128 画布上生成再 4× BOX 降采样回 32×32**：
   32×32 直出时横向甩臂只有 2 px、描边后成镂空环（v1–v4 报废，见 rise 记录的「迭代记录」）；
   放大作画让手臂有 8–12 px 厚，降采样后仍是 2–3 px 实体。**费用只按帧数（3 帧 = 2 generations），与画布无关。**
   两帧均无裁列、无手工补画，对称度 0.805 / 0.816（≥0.80，不需豁免）。
8. **弹反火花 `fx_guard_parry` 不是 AI 生成**，由脚本按"2×2 核心 + 四向星芒 + 碎屑"程序化绘制（§4.5 无描边、§5.3 红橙）。
9. **hurt 沿用 jump 的「128×128 作画 + 4× BOX 降采样」路线**（32 px 直出时肢体与描边会糊成团）；
   **death 则改用「AI 逐帧静态姿势 + 按目标身高重采样」**：骨架驱动动画在 32 px 上只会给出「整块下沉」的形变，
   4 帧连续降采样后四肢与躯干并成一团，用户验收否决（原话「看上去一滩肉散下去的样子」）。改后每帧是独立可读的
   剪影，靠**高度阶梯 23→20→17→14 px** 与姿态类别（站立受创 / 单膝 / 撑地 / 伏地）叙事。
   碰撞盒 8×14 / 受击盒 10×16 全程未改（GDD :132），**演出视觉超出碰撞体是有意设计**，不得为此改碰撞盒。
   白闪与无敌闪烁均走运行时 `modulate`，未烘焙进 PNG。
10. **death 的 D2=A 豁免上限 L1–L8 执行情况**（2026-11-12 第 2 次交付）：L1 最大框 18×23 ≤24×24 达标；
    L3 高度 23≥20≥17≥14；L4 中心 x∈[14,17]；L7 色数 8/8/7/7、无缺口无半透明（均未动用豁免）。
    **L6 已修订**：原定「f1 对称度 ≥0.70 硬下限」，新 f1 为双臂外张的受击姿态（实测 0.473），该下限在本路线
    已不是有效判据（防止「肉堆」的职责由 L1 + L5 + L3 覆盖），故**从硬下限降为记录项**，待用户确认。
    L5（f4 填黑可辨）判「边缘通过」：14 px 高，靠头盔隆起读作「侧向倒地的身躯」。
11. **短剑武器层（10 条 48×32 条带，28 帧）不是 AI 生成**：由 `out/weapon/sword.py` 按几何常量
    （柄尾到顶点沿轴 20.5 px；内描边后逐帧 bbox 15–20 px）逐角度光栅化，`out/weapon/gen_weapon.py` 用「逐帧握点/角度表」摆放，
    8× 超采样 → `Image.BOX` 降采样 → 最近标签归类（alpha<110）→ **剪影边界像素刷 1 px `#181425`（内描边）**，只用 5 色。
    刀身末端 3.5 px 为**锥形收尖**（顶点外移 1.5 px，即 `TIP_LEN=3.5` / `TIP_OVER=1.5`），因此 32 px 下是尖头而非平口；
    收尖只改刀身末端，握点/角度/层级与最初版 v1 相同（记录 §3 第 13 条，选型见 `out/weapon/tip_zoom_v9.png`）。
    与身体帧对齐靠**画布居中**：身体帧贴在 48 宽武器画布的 x8–39，两精灵都用 `centered=true` + `offset=(0,-16)`，
    中心边界都是 24.0，**不需要任何运行时偏移**（与 `fx_slash_*` 刀光同一套约定，先例见 attack_1 记录 :68）。
    这 28 帧**不计入 GDD:662 的 122 帧总账**（武器是身体帧的附属图层，不在 GDD 动画表内）；
    `death` 4 帧按 D3 不出剑，`hurt` 保留剑。
    **绘制层级只有一层：短剑画在身体之下**（场景里武器精灵先 `add_child`，或 `z_index` 更低），身体剪影永远完整；
    单层下每帧可见剑像素 16%–77%（`out/weapon/verify_motion.py`，判据 = 剑像素在身体层对应位置是否透明），
    最低的是 attack_3 f1（16%）与 f2（31%）——「背剑过肩」两帧被头盔吞掉大半，是 v1 原样、用户未点名，留待单独确认。
    `idle` 4 帧与 `run` 6 帧**逐帧握点/角度不同**（记录 §3 第 14、15 条）：握点**锁定在手**（逐帧扫身体帧里的
    「肤色—奶油色—肤色」三连像素：idle 18,19/18,19/18,20/18,19、run 18,19/18,18/18,19/18,20/18,19/18,19），
    护手永远压在手心、不在手里滑动。idle 跟随呼吸（手随身体下沉 1 px，即 style-bible §6.6 的 idle 上限，角度不变）；
    run 的手纵向只走 1 px，动作用腕角换出来（35°/25°/35°/45°/35°/25°，±10°），剑尖行程 2.2–3.2 px。
    逐帧表与实测值见记录 §2、`out/weapon/verify_motion.py`。
    **2026-11-12 回退（当前有效）**：用户先要求「改回第一版」，随后「改回最初的版本，刚才修了两次，现在撤回到没修的版本」
    → v2–v5 的修正全部撤销（外描边环 + 尖端收尖、idle/run 逐帧握点、v3 逐帧双层、v5 握点外移到 x=20..23 与蓄力改举剑）。
    执行方式：从历史复原 v1 的 `sword.py`（L=14.0 / HALF_W=2.2 / 内描边 / alpha 阈值 110）与 v1 握点表，重放生成，
    与首次交付的 md5 **逐条一致（10/10）** 后覆盖入库；由此恢复的三个已知观感问题（剑尖平头、idle/run 剑静止、
    run f5/f6 与蓄力帧被手/头盔压住）已如实标明，随后按用户要求**逐项**修：第 13 条剑尖收尖、第 14 条 idle/run 跟随动作；
    剩下 run f5/f6 与蓄力帧的可读性仍未处理。
    **2026-11-12 手臂对位（当前有效）**：用户「run动作手臂摆动和剑摆动不匹配，attack_2的f1剑应该是在下面，
    从下往上挑的动作，attack_3的f3手臂位置和剑位置不匹配」→ 三处只改握点/角度：run 把握点锁死到手、只用腕角出动作
    （v7 的握点漂移才是"不匹配"的真因）；attack_2 f1 由过肩背剑 (15,19,250) 改髋前低垂 (17,20,30)，f2 顺势上挑；
    attack_3 f3 握点由 (21,17) 降到前伸的手 (20,22)、角度 355°，f4 同步下移到 (21,21)，砍落弧线连续。
    重放后 7 条条带 md5 不变，仅 idle/run/attack_2/attack_3 变化；5 色、无越界/裁切、剑尖 body x ≤ 35.4。
    **2026-11-12 同姿势合并（v9，当前有效）**：attack_2 f3 与 attack_3 f1 的**身体**本来就逐像素相同，剑却不同参数，
    用户要求统一 → 把 attack_2 f3 的握点/角度取成 attack_3 f1 的 (18,18,225)，两帧连剑也逐像素一致（记录 §3 第 16 条）。
    代价是该帧剑可见度 64% → 16%、f2→f3 剑尖位移 11 → 27.3 px，已如实记录并给出角度候选（300°→42%、315°/330°→49%）。

## 3. 复核记录

| 日期 | 事项 | 结论 |
| --- | --- | --- |
| 2026-11-11 | PixelLab ToS 链接可达性 | 已确认链接有效，生成物用于本项目的商用条款**尚未复核**（发布前必做） |
| 2026-11-11 | Endesga 32 许可 | Lospec 页面未标 SPDX；按"保留出处、免费使用"执行，商用前复核（§10.2） |
| 2026-11-12 | RK-014 尾项 jump_rise/jump_fall 入库（v5 重做） | 两帧各 1 帧 32×32（14×24 框、8 色、sym 0.805/0.816），128×128 生成 + 4× BOX 降采样；原图 `20261112_..._v2.png` 留档，记录六字段齐全；`.import` 未变（路径未变 → uid `uid://choeyanwrei2u` / `uid://6kayc3bd5gp8`），`.ctex` 待编辑器导入 |
| 2026-11-12 | RK-014 jump_rise/jump_fall **人工验收** | 用户原话「人工验收通过」；两份记录附录 A 十二问逐条全「是」；引擎内实播 `out/verify/preview_jump.tscn` PASS（`apex t=0.367 feet_y=64.0 -> fall`、`land t=0.700 back to idle`）；条带 md5 `6a90158fa45deaf13ea7d4e22c55c185` / `6426a289552ddfbaa446d03aef88723e` |
| 2026-11-12 | RK-015 三项决策裁定（hurt/death） | **D1=A** 纯姿态（不烘焙位移，击退若需要由代码给 `position.x`）；**D2=A** 四拍叙事节拍（站立受创→跪落屈身→侧倒撑地→伏地），4f@8fps + 末帧 hold 0.7 s = 1.20 s；**D3=0 FX**（白闪/无敌闪烁走运行时 `modulate`，不烘焙）。配套豁免上限 L1–L8 已写入 death 记录的「豁免依据」 |
| 2026-11-12 | RK-015 hurt/death 帧（共 5 帧）入库 | hurt 1f 32×32（14×24 框、8 色、sym 0.806）、death 4f 128×32（框 13/17/20/24 px、色 8/7/6/6、sym 0.831/0.743/0.494/0.545）；均 128×128 生成 + 4× BOX 降采样，原图 `20261112_..._v1.png` 留档，记录六字段齐全；death f2–f4 按 L1/L6 豁免；`.ctex` 待编辑器导入 |
| 2026-11-12 | RK-015 death **第 2 次交付（v9 重做）** | hurt 验收通过；death 被否（「看上去一滩肉散下去的样子」）。改用 PixelLab `create_image_pro` 逐帧静态姿势（4 作业 ×10 gen）+ style_image + 8 色锁定，按目标身高重采样：框 18×23 / 18×20 / 18×17 / 15×14，高度 23→20→17→14，色 8/8/7/7，条带 md5 `e9cf7ed41a39b4e0cd8b3389bc8d6a16`，原图 `20261112_pixellab_player_death_v2.png`（512×128）留档；**L6 由硬下限降为记录项**（f1 sym 0.473，新 f1 为双臂外张受击姿态），已写入 death 记录「豁免依据」 |
| 2026-11-12 | RK-015 hurt/death **人工验收（终）** | 用户原话「受击动画验收通过」（hurt）、「验收通过」（death v9 第 2 次交付）；L6 由硬下限降为记录项的修订随 v9 一并通过；两条记录「用户验收」行已改为通过，本批可提交 |
| 2026-11-11 | RK-015 block/parry 入库 | 两份原图已留档、记录六字段齐全、`check_palette.py --strict` 与 `check_art_source.py --strict` 均 exit 0；新版 PNG 的 `.import` 待下次启动 Godot 时生成 |
| 2026-11-12 | RK-015b 短剑武器层（10 条 48×32，28 帧）入库 | 程序化绘制（非 AI）：`out/weapon/sword.py` + `gen_weapon.py`，剑长 18 px（D2），逐帧握点/角度表见记录；5 色、`bad=0`/`gaps=0`/`semi=0`（`check_palette.py --strict` 全 PASS）；引擎对齐断言 10 条全 `ok=true`（`out/verify/review_weapon.tscn`，截图 `review_weapon_align.png`）；条带 md5 见记录；`.import` 已入库，`.ctex` 待编辑器；28 帧不计入 122 帧总账 |
| 2026-11-12 | RK-015b 武器层**验收场景** | `out/verify/accept_weapon.tscn` + `accept_weapon.gd`：上排 1× 逐帧三层（短剑→身体→刀光）、下排 2× 叠加与只身体对照，绿/青/橙参考框；按键 LEFT/RIGHT 状态、UP/DOWN 单帧、SPACE 播放、T 剑层、X 刀光、G 框、P 存图、ESC 退出；运行时 `Image.load` 建纹理，不依赖 `.ctex`（F6 直接可看）；`death` 自动隐藏武器层与青框以验证 D3 |
| 2026-11-12 | RK-015b 武器层 **v4（蓄力帧剑可见）** | v3 复核时发现 attack_2 f1 / attack_3 f1 的剑被头盔+躯干挡住（可见剑像素仅 22/21 px，读作空手举拳）。握点由 (17,17)/(18,18) 降到 (17,18)、角度由 240°/225° 放平到 220°/215°，可见像素升到 29/25 px；`attack_1` f1 保持 (14,19,225)。条带 md5：attack_2 `4c1c6a819bc7016dc8e121f289f1e007`、attack_3 `74bf03397f034e8b347caf2a3e6f8f26`；对比图 `out/weapon/windup_variants.png`、`out/weapon/windup_pick_16x.png` |
| 2026-11-12 | RK-015b 武器层 **v3（逐帧双层）** | 用户反馈「run 的 5、6 帧手摆出来时层级在剑之上，剑被手盖住」。单层武器无法同时满足「过肩蓄力被头盔遮住」与「持剑压住手」，改为同贴图挂 `weapon_back`/`weapon_front` 两精灵、逐帧只显其一（back 仅 attack_1 f1 / attack_2 f1 / attack_3 f1）；验收场景 `accept_weapon.gd` 加 `ORDERS` 表 + `_sync_weapon_order()`，帧下标签标 `[back]`/`[front]`、状态栏 `sword=on/back|front`；截图 `out/verify/accept_weapon_run_f5_layer.png`、`run_f6_layer.png`、`attack1_f1_back.png`、`attack3_f1_back.png` |
| 2026-11-12 | RK-015b 武器层 **v2（修剑锋 + idle/run 加动作）** | 用户反馈「attack_1 f1、attack_3 f1/f5、block f1、jump_fall、hurt、idle、run 的剑没有剑锋，像砍刀」「idle/run 剑不动」。改内描边→**外描边环** + 刀身收尖（3.6 px 渐收，阈值 110→60），全角度读作尖头；idle 逐帧 1 px 呼吸、run 逐帧 1 px 纵/横移 + 32°–38° 摆动；色数仍 5、`bad=0`/`gaps=0`/`semi=0`；条带 md5 已换新（见记录 §6），引擎截图 `out/verify/accept_weapon_run_v2_f2.png` 等 4 张 |
| 2026-11-12 | **像素动画资产生成通用手册建立** | 用户要求「不能只针对苔甲卫，其他项目的美术资产也要能用」 → `docs/art_gen_pitfalls.md` 改写为**与项目/工具无关**的通用文档（135 行，0–11 节）：画布与分辨率（成组别用原生小画布、众数重采样）、姿势与帧间连续（<1 px 位移被量化吃掉、高度阶梯每拍 3–5 px、从上帧延续）、参数与提示词（禁遮挡部件、style_copy 须 list）、成本结构（按调用固定计价 + 候选数随画布反向）、异步作业、后处理八步、质量闸门、记录可追溯、省 token 十二条、**翻车速查表**；项目专属内容收进 §11 附录。AGENTS.md 任务速查表已加入口。 |
| 2026-11-12 | RK-015b 武器层 **v5（整层回到身体之下 + 握点外移 + 蓄力改举剑）** | 用户原话「现在改的所有的动作全部都是剑在上面，覆盖了身体」→ 撤回 v3 的双层/全 front，恢复**单层、剑永远在身体之下**（场景里武器精灵先 `add_child`）。剑的可读性改由几何解决：握点整体外移到身体前缘 x=20..23，单层下每帧可见剑像素 52%–79%（`out/weapon/vis_all.py`）；run f5/f6 改 (21,20,28)/(20,20,28) 修好手盖剑；蓄力帧 attack_1 f1 / attack_2 f1 / attack_3 f1–f2 由「过肩背剑」改「举剑」（21,18,300 / 21,18,300 / 21,17,310 / 22,16,315），可见 60%/59%/63%/63%。10 条条带 md5 全部换新（idle `3801b1c6dc92fbeecb3ee1132aa5d22b`、run `7edb3cedf7ab727855d1ce69ae56c5fe`、attack_1 `3ec9fbacd2a9cffc051eead4964a38c2`、attack_2 `fcd83d61ee0fbad67aa1d8c5f8785ae0`、attack_3 `9db169e4c32ee549b1236630ce348220`、block `b3e44d16bbef645d7612f7294f807d6e`、parry `aa49b10b647e1da3be5c6bd311c3d945`、jump_rise `f37fb1f96be85e1250efcdfe484baca9`、jump_fall `347f5eee8c5fb0e8b22646ce3e72a1f3`、hurt `98855d59ba5d02de9edbd6051c64e34b`）；引擎截图 `out/verify/accept_weapon_*_v5.png` 8 张 |
| 2026-11-12 | RK-015b 武器层 **v6 = 回退到最初版 v1** | 用户先「改回第一版」，随后「改回最初的版本，刚才修了两次，现在撤回到没修的版本」→ v2–v5 修正全部撤销：恢复 `out/weapon/sword.py` 的 v1 版本（L=14.0、HALF_W=2.2、**内描边**、alpha 阈值 110）与 v1 握点表（idle/run 同图复制 18,19,35；jump_rise 18,18,25；jump_fall 18,19,40；hurt 17,19,45；attack_1 14,19,225 / 21,20,0 / 20,19,40；attack_2 15,19,250 / 21,16,340 / 21,20,20；attack_3 18,18,225 / 18,16,268 / 21,17,310 / 21,19,20 / 18,19,35；block 21,19,270 / 22,19,275；parry 21,16,300 / 21,18,330），重放生成并逐条比对首次交付 md5 **10/10 一致**后覆盖入库（idle `ddc88425…`、run `cdd6d73e…`、attack_1 `ecda2ae9…`、attack_2 `efc59679…`、attack_3 `6aac608a…`、block `a6f59228…`、parry `b434287c…`、jump_rise `2f28adb0…`、jump_fall `1ce54a6f…`、hurt `06994821…`）。代价（已知、待用户决定是否再修）：剑尖重回平头、idle/run 剑完全静止、run f5/f6 与蓄力帧被手/头盔压住（可见 20%–82%，`out/weapon/stats_v1.py`）；记录已同步改写 |
| 2026-11-12 | RK-015b 武器层 **剑尖收尖（当前有效，只改刀身末端）** | 用户「先完成剑尖收尖」→ 保持 v1 的握点/角度/层级/idle-run 动作不变，只把矩形刀身末端改为锥形：`TIP_LEN=3.5`、顶点外移 `TIP_OVER=1.5`，刀身拆成 `quad u=1.0..10.5` + 两个三角形 `(10.5,±2.2)->(15.5,0)`，光栅化与内描边流程不变。选型实测（`out/weapon/tip_variants_v6.png`、`tip_zoom_v7..v9.png` 28× 近看）：外描边环虽尖但整剑加粗 1 px（弃）；纯收尖 `over=0` 会缩短 bbox 1–2 px；最终 8 个代表角度 bbox 与 v1 相差 ≤1 px（`out/weapon/cmp_over.py`）。逐帧 bbox 15–20 px、5 色、无越界/裁切（`out/weapon/finalize_tip.py` 逐像素白名单扫描 `PROBLEMS: []`），可见剑像素 31%–87%。10 条条带 md5 换新（idle `0da26113…`、run `43638980…`、attack_1 `e6ee3340…`、attack_2 `5631b7e2…`、attack_3 `bc30a1c6…`、block `69b0145e…`、parry `a9728878…`、jump_rise `b0887970…`、jump_fall `d846727b…`、hurt `1d7b00e9…`），`gen_weapon.py` 的 `EXP` 已同步、重放 `all_match True`；引擎截图 `out/verify/accept_tip_*.png` 6 张 |
| 2026-11-12 | RK-015b 武器层 **idle/run 跟随动作（当前有效，只改这两状态）** | 用户「idle的剑没有跟着身体呼吸起伏而上下起伏，run的剑没有跟随手而晃动，这两个状态剑没有任何动作」→ 只改 `out/weapon/gen_weapon.py` 的 `TABLE` 里 idle 4 帧与 run 6 帧，其它 8 条状态、单层层级、收尖全部不动（重放后 8 条 md5 逐条一致）。先用 `out/weapon/hand_probe.py` 实测身体顶端行与手部质心：idle 顶端 8/9/9/9、hand_cy 18.8/19.7/19.8/19.7；run 顶端 8/7/8/9/8/8、hand_cy 18.8/18.8/18.8/19.8/18.8/20.1。据此 idle 逐帧握点 (18,18)(18,19)(18,19)(18,19)（呼吸 1 px，style-bible §6.6 上限）；run 握点 (18,19)(19,18)(19,18)(18,19)(17,20)(18,19)、角度 35/29/25/30/39/44，剑尖轨迹 (30.7,27.9)→(32.6,25.5)→(33.1,24.6)→(31.4,26.8)→(29.0,29.8)→(29.2,29.8)，逐帧位移 1.0–3.6 px。断言 5 色、bad=0、semi=0、无裁切、剑尖 body x ≤ 33.1（`out/weapon/verify_motion.py`）；条带 md5 仅 idle `0323cda0f2e5a90edcf7a2d2efc49613`、run `2898d8cf6c04ca0ce74d0be40a4e0db9` 变化，`EXP` 已同步、重放 `all_match True`；对照图 `out/weapon/final_idle_run_22x.png`、`run_motion_v8.png` |
| 2026-11-12 | RK-015b 武器层 **v8 手臂对位（当前有效）** | 用户「run动作手臂摆动和剑摆动不匹配，attack_2的f1剑应该是在下面，从下往上挑的动作，attack_3的f3手臂位置和剑位置不匹配」→ ① run：v7 把握点在 x17→19/y18→20 之间挪而手只走 1 px，剑在手里滑动才是"不匹配"的真因；改把握点锁死到手（逐帧扫肤色—奶油—肤色三连：手 y 19/18/19/20/19/19、x 恒 18），只用腕角出动作（35/25/35/45/35/25），剑尖行程 2.2–3.2 px；② attack_2 f1 由过肩背剑 (15,19,250) 改髋前低垂 (17,20,30)（低垂但不能指向正下方：18 px 剑从 y=20 向下必穿出画布/压地线，30° 是最大下压角），f2 (21,16,340) 顺势上挑；③ attack_3 f3 握点由 (21,17) 降到该帧前伸的手 (20,22)、角度 355°，f4 由 (21,19) 同步下移 (21,21)，砍落弧线连续。握点/角度表已抽到 `out/weapon/table.py`，md5 比对改用 `out/weapon/exp.json`。10 条全 5 色、bad=0、semi=0、无裁切；条带 md5 仅 idle `f4e5a53f927716f2cbca4081ae620088`、run `9832f16818e7df9a415796af0eedcc70`、attack_2 `e0a1a8427389aad23a779c7b5c7a84e3`、attack_3 `fce4258af7923dcfba433f3cef3a51cb` 变化，其余 6 条与上一版一致；引擎截图 `out/verify/accept_arm_{run_f2,run_f4,a2_f1,a2_f2,a3_f3,a3_f4}.png`；同时用正确口径重算可见性后发现 attack_3 f1 仅 16% 可见（v1 原样，未处理） |
| 2026-11-12 | RK-015b 武器层 **v9 同姿势合并（当前有效）** | 用户「attack_2的f3和attack_3的f1的剑位置不一样，能否用attack_3的f1替代attack_2的f3?」→ 两帧身体本就逐像素相同（attack_3 f1 = attack_2 f3 的复制），把 attack_2 f3 的握点/角度改成 attack_3 f1 的 (18,18,225)，两帧的剑也逐像素一致（diff bbox = None）。只改 `out/weapon/table.py` 一行；attack_2 条带 md5 `e0a1a842…` → `2e63b8c92f8ececc9b71203286fd69c3`，其余 9 条不变。代价：该帧剑可见度 64% → 16%，f2→f3 剑尖位移 11 → 27.3 px；已在记录 §3 第 16 条附角度候选（(18,18) 处 300°→42%、315°/330°→49%）供后续定夺 |
| 2026-11-12 | RK-015b **剑位手改素材已进 PixelLab Creator gallery** | 用户要自己在 PixelLab 的 Creator 里改剑位置 → 用 `get_upload_url` + 本地 multipart 上传（curl 在本机 schannel 下报 SEC_E_NO_CREDENTIALS，改用 Python urllib）把 14 帧「剑在身体上」的 48×32 合成帧送进 gallery（`save_to_asset target="gallery:new"`，免费、不消耗 generation）：run f1–f6 = `gallery:1b99dd4a…`/`91a14f29…`/`1caf6add…`/`40dec662…`/`5247f0e8…`/`821c8bc4…`，attack_2 f1–f3 = `34aa8957…`/`fe3419b9…`/`d5fdd5ab…`，attack_3 f1–f5 = `79b39edb…`/`c14cc733…`/`354a054f…`/`5c942808…`/`58aba146…`；本地同一批在 `out/export/<state>/`（含分层、meta、README）。回写方式：用户改完保存后给 gallery id，我用 diff 反推新剑层再矢量重画 |
| 2026-11-12 | RK-015b **按 accept_weapon.tscn 实际用图补传 gallery** | 用户澄清「我需要导入的是现在放进accept_weapon.tscn的动作图」→ 上传**场景真正加载的两套条带**：11 张 scene 合成图（剑在身体下 = 场景观感，48×32×n，idle/run/attack_1/attack_2/attack_3/block/parry/jump_rise/jump_fall/hurt/death）与 10 张 weapon 条带（`weapon_player_*_sheet_*f_48x32.png` 原文件，改剑位置用）：scene idle `0096f531…`、run `e9a665b1…`、attack_2 `af78f350…`、attack_3 `b7e0d17e…`；weapon idle `cecda954…`、run `495e0c04…`、attack_2 `678ed236…`、attack_3 `884a98cc…`（其余同表）。`get_upload_url` 有效期 15 min，过期返回 401 需重新申请 |
| 2026-11-12 | RK-015b 方案 A：run/attack_3 改为 48 宽单层烘焙条带（当前有效） | 用户交来 Pixelorama 工程并在其中手工挪剑，裁定「用A」→ 烘焙单层入库：`player_run_baked_sheet_6f_48x32.png`（288×32，md5 24d259f6…）、`player_attack_3_baked_sheet_5f_48x32.png`（240×32，md5 14c33d58…）。改动像素 run 2/0/8/2/5/9、attack_3 2/14/99/127/0；attack_3 f3 补 2 px 描边以满足色板检查。用户原稿存 art_source（未改像素）。层分离豁免见记录；check_palette / check_art_source / check_constitution 三项 exit 0 |
| 2026-11-12 | RK-015 收尾：**玩家美术资产盘点 + 三项裁定（供以后查阅）** | 盘点结论：帧表 11 个玩家状态全部入库（idle4/run6/jump_rise1/jump_fall1/attack_1 3/attack_2 3/attack_3 5/block2/parry2/hurt1/death4 = 32 帧），13 个玩家 PNG `check_palette.py --strict` 全 PASS（各 8 色、alpha 仅 0/255），27 个精灵 `.ctex` 全部已生成。用户裁定的三条：**① fx_slash_3 不重画**（接受 attack_3 f3/f4 剑下压后与新剑向的差异）；**② 本条盘点与待办清单存档备查**；**③ 当前阶段只做美术资产，场景/SpriteFrames 等代码工作尚未开始**（RK-022 仍未启动）。此前遗留的 run/attack_3 单层烘焙（方案 A）与 stale 武器层文件状况一并记录在此。 |
| 2026-11-12 | RK-016 开工前**交接文档建立** | 用户选择「先写交接文档再开新对话」→ 新建 `docs/handoff_mossguard.md`（114 行，自包含）：范围 21 帧（P0 15 + P1 6）+ 条带宽度/帧率表、画布 32×32 身体 24×24 居中 x4–27 脚底 y31 offset -16、锤子独立层与视觉≥判定+2、剪影测试；列出 D1–D4 四项**未裁定**决策（锤子程序化 vs 烘焙 / P1 是否同批 / 8 色子集 / 骨架 vs 逐帧 pro）；收入 RK-014/015 踩坑（32px 骨架整块下沉、description 禁提披风、pro 卡 5% 要 cancel、eval 多行脚本 error 43、Godot 必走 godot_* 工具等）、复用脚本清单、交付五项与三条自检命令。PixelLab 余额 1733.40 已记入。 |
| 2026-11-12 | RK-016 **五项决策裁定** | 用户裁定 D1=A（锤子做成独立程序化层）/ D2=同批（P0 验收后做 P1）/ D3=①（身体 8 色子集，锤子层复用不新增颜色；冷锤头用石质 `#8b9bb4`/`#5a6988`，热色 `#f77622`；与 style-bible §9.2:434 字面 `#b86f50` 的偏离已在两份 prompts 记录中写明理由）/ D4=A（P0 走骨架驱动 `animate_with_skeleton_v3`、P1 走逐帧静态 `create_image_pro`）/ D5=pro（基准帧用 `create_image_pro` 的 4 候选档而非 pro_flash 单候选）。预算 76–86 gen。 |
| 2026-11-12 | RK-016 **基准帧定稿（最贵的一课：50 gen）** | 五轮迭代：128×128（候选全是正视/3-4 视角，降到 24 px 成一坨蘑菇）→ 96×128（比例对了但剪影是麻袋）→ 64×64 16 候选（形状最好但近臂与躯干糊成一块）→ style-lock（同一 64×64 + 玩家 idle 第 0 帧作 `style_image_base64` + 8 色 `palette` 锁定，明显「像骑士」）→ **原生 32×32 64 候选**（突破点：直接在目标分辨率作画，绕开 0.5× 重采样损失）。用户裁定 c24 → `out/rk016/clean_anchor.py` 修三处（删 (8,28) 孤立苔藓尖、按 `far x12..15 dmmd / gap x16-17 O / near x18..21 mmml` 重画近侧腿与 y31 鞋底、补 y27 连接）→ `out/rk016/anchor/anchor_v1_32.png`（bbox x8..23 y8..31、7 色、px319、md5 `95fb45b6b370af7ce78cf680bccdcdb2`）+ `anchor_v1_128.png`。**结论：24 px 身体用命令式逐矩形手工重构（`draw_anchor2.py`/`draw_anchor3.py`）做不出 AI 的材质与有机形状，该路线已废弃。** |
| 2026-11-12 | RK-016 **P0 十条带入库 + 骨架驱动参数定稿** | 3 个骨架作业（idle4 v2 / walk6 v2 / windup3+sweep2 合一个 5 帧作业）+ 1 个静态作业（stagger 32×32 64 选 c41）；身体 5 条条带 + 锤子 5 条条带入库；`out/verify/accept_mossguard.gd/.tscn` 实跑 `ok=6/6 frames_total=21`。三条教训：① 32 px 下 <1 px 的关节位移会被量化吃掉（idle v1 的 f2≡f3 因此报废，改成肩/臂抬 1.3 px）；② 必须「cos 做水平摆、sin 做抬脚」，否则 walk f0 与 f3 姿势完全相同；③ 原生 32×32 批次里模型自带的 1 px 描边已满足 §4.1，**不要再跑 outline 重描**（描边占比会到 43%）。 |
| 2026-11-12 | RK-016 **death 五帧：32×32 报废 → 64×64 定稿（共 100 gen）** | v1 用 32×32 原生画布 5 作业 × 64 候选（50 gen）全部报废：五帧高度恒在 23–25 px 没有身高阶梯，且倒地帧实际宽 30–32 px **越过 §1.2 的 24 px 可见框**（对照玩家 `player_death_sheet_4f_32x32.png` 四帧 18×23/18×20/18×17/15×14 全部在框内）。v2 改 64×64 / 16 候选 × 5 作业（50 gen）+ 按目标身高做**调色板众数**重采样 → 身高阶梯 23/20/17/14/11 逐帧命中、宽度自动收进 ≤23 px。**踩坑：最近色距离用 `np.int16` 会整数溢出（255²×3 > 32767），整帧被量化成橙色；必须用 `np.float32`。** |
| 2026-11-12 | RK-016 **交付物收口：11 条 PNG + 11 个 `.import` + 7 份记录** | ①11 条条带入 `assets/sprites/`（身体 6 条在 `enemies/mossguard/`、锤子 5 条在 `weapon/`），`.import` 由 `out/rk016/mk_imports.py` 成对生成（`dest_files` 哈希 = `md5("res://"+相对路径)`，`uid` 自造）。②`art_source/sprites/enemies/mossguard/` 6 张模型原始输出（base / idle_v2 / walk_v2 / attack_v1 / stagger_v1 / death_v1），未裁未改。③`art_source/prompts/` 7 份记录（base、idle、walk、windup+sweep、stagger、death、锤子），六必填字段齐全。④`docs/credits.md` §1 加 7 行、§2 加 6 行、§3 加本 3 行。 |
| 2026-11-12 | RK-016 **自检第一次 FAIL：外轮廓缺口 23 px → 用 `close_outline` 修复** | `check_palette.py --strict` 报 3/11 不合格：walk 缺 11 px、windup 缺 2 px、death 缺 10 px（剪影圈上有非 `#181425` 像素，违反 style-bible §4.1）。修法：新增 `out/rk016/fix_outline.py`，逐帧调 `tools/pixelize.py:close_outline`（把 4 邻域含透明的剪影圈刷成 `#181425`，只改 RGB 不动 alpha），逐帧改动 walk 6/0/1/1/0/3、windup 1/0/1、death 0/2/0/0/8，其余 8 条条带 0 改动；三条条带 md5 已在各自 prompts 记录中更新（walk `61753c…`、windup `f316d8…`、death `8ea8dd…`）。 |
| 2026-11-12 | RK-016 **三条自检全 PASS + 验收场景 6/6** | ①`python tools/check_palette.py --strict <11 张>` → `PASS: 11 张全部合规（bad=0，alpha 只有 0/255）`，exit 0；②`python tools/check_art_source.py --strict` → `PASS: 原图命名与记录检查通过（27 张原图）`，exit 0（首轮曾 FAIL：6 份记录字段名写成「人工实质性修改」，脚本要的键是「人工实质修改说明」，已改正并补上 windup/锤子记录的「入库文件名」）；③`python tools/check_constitution.py` → 八项全 PASS，exit 0。验收场景 `out/verify/accept_mossguard.tscn` 实跑 `states=6 ok=6 missing=0 frames_total=21`。**未提交 git**（宪法 §7.6）。 |
| 2026-11-12 | RK-016 **攻击连续性返工（v1→v2，3 gen）** | 用户验收：「待机、走路死亡动画验收通过……需要做到拼在一起是一个完整的流畅的攻击动画」。诊断 v1（`atk_chain_diag.py`）：windup f1→f2 只差 7 px、f2→f3 硬跳 222 px、f3→f4 245 px，body bbox 中心 cx 14.5→18.0（**3.5 px 根位移烘焙进帧**，违 style-bible §6.6），根因是 `kp_attack.py` 的 `sweep_frame()` 从 `rig()` 重建且移动了腿部 x。v2 用 `kp_attack2.py`（5 个显式参数元组、踝关节 x/y 锁死、握锤手逐帧升/推）重跑 `animate_with_skeleton_v3`（作业 `79e466fc-a457-4fec-8bf0-0a50ebdd3b9e`，种子 1660，3 gen）→ 帧差 67/105/264/112 px；锤子层用 `hammer_build2.py` 按新握点重建（角度 −8/−26/−44/+2/+4）；收口补 2 px 外轮廓。验收场景加第 3 页 CHAIN（5 帧按 167/167/167/83/83 ms 逐帧时长串播，总计 666 ms）。 |
| 2026-11-12 | RK-016 **自检口径修订：FX 免描边（用户裁定 a）** | 盘点发现 `check_palette.py --strict` 全量跑在 4 个 RK-015 遗留特效上失败（`fx_slash_1` 120 px、`fx_slash_2` 109 px、`fx_slash_3` 175 px、`fx_guard_parry` 45 px），但实测这 4 个文件**轮廓环上 0 个 `#181425`**（449 px 全是 `#f77622`/`#a22633`/`#e43b44`/`#ead4aa` 发光色），而 style-bible §4.5:219 明写「特效：无描边；核心白/黄，外圈用同色相暗一档」——即文件本身合规、检查器未给 FX 豁免。用户裁定 **a（改检查口径，不动图）**，原话：「描边只需要给实体描边（角色、怪物、boss）」。改动：`tools/check_palette.py` 增 `OUTLINE_EXEMPT_DIRS = ("assets/sprites/fx",)` 与 `is_outline_exempt()`，`check_one(..., require_outline)` 新增参数，CLI 加「描边豁免」提示行、JSON 加 `outline_exempt` 字段；色板 / alpha / 半透明仍照常检查。验证：全量 `--strict` 38 张 PASS（exit 0，其中 4 张 FX 免描边）；**反向测试**把 `fx_slash_1` 复制到 `out/rk016/tmp_notfx.png` 后仍 FAIL（外轮廓缺口 120 px），证明豁免按目录而非按颜色；苔甲卫 11 条 `gaps=0` 不受影响。 |
| 2026-11-13 | RK-017 **泣石像 4 条 + 苔鸦 5 条 + 2 件 FX 入库** | 泣石像 idle 2f/64×32、charge 4f/128×32、fire 2f/64×32、shatter 4f/128×32；苔鸦 hover 4f/128×32、telegraph 3f/96×32、dive 2f/64×32、climb 2f/64×32、death 3f/96×32。以程序化为主，AI 仅 3 类调用（基准帧 10 gen、废墟 10 gen、苔鸦 5×1 gen，共 25 gen）。条带 md5：idol idle `f49a6f5d…`、charge `5eed3b0a…`、fire `9ef5fb15…`、shatter `d6ec788b…`；crow hover `000e00bc…`、telegraph `f283b51e…`（红眼改亮红后）、dive `599744ae…`、climb `e7729594…`、death `eb38a928…`。9 条 `.import` 已生成（uid 自造，dest hash = md5(res:// 路径)）；2 件 FX 的 `.import` 同步生成。 |
| 2026-11-13 | RK-017 **相对 handoff 的四处偏离** | ①**D1 改执行方式**：泣石像 idle/charge/fire 原计划逐帧 `create_image_pro`（约 40 gen），实际改为「1 次基准帧 + 本地程序化」（10 gen）——石碑不该被 AI 揉变形，青色脉冲用坐标改写最稳；shatter 末帧仍走 AI。②**苔鸦可见框按实测放宽**：handoff 原写 16×12（x8–23 / y10–21），14 帧实测极值 x6..23 / y7..21（hover f2 上缘 y7、dive f1 左缘 x6、death f2 右缘 x23），受击盒 12×10 未变。③**telegraph 红眼**：初版用 #a22633，2026-11-13 按裁定改为 style-bible §5.3 的亮红 #e43b44（该动作 7 色，仍 ≤8 色）。④**提示词原文不可取回**：本批 3 个 `create_image_pro` 作业回执不含 `description`，记录标为“要点重述”。四项均已写进对应记录与 `docs/handoff_rk017.md` §12。 |
| 2026-11-13 | RK-017 **自检 + 验收场景** | `check_palette.py --strict`（9 条条带 + 2 件 FX）、`check_art_source.py --strict`（新增 10 份记录：六字段 + 开工六问 + 报废小节齐全）、`check_constitution.py` 三条最终均 exit 0；验收场景 `out/verify/accept_rk017.tscn`。 |
| 2026-11-13 | RK-017 **五处不一致的处置（用户裁定“执行”）** | ①泣石像路线：确认程序化为最终执行方式，写进 `docs/handoff_rk017.md` §12.1（D1 注记 + 实际做法；AI 共 25 gen，远低于 ≤60 gen 预算）。②苔鸦可见框：按 14 帧实测极值由 16×12 放宽为 **18×15（x6..23 / y7..21）**，handoff §1 表 / §2 / §12.2 同步；受击盒 12×10 不变。③telegraph 红眼改 **#e43b44**（重跑 `out/rk017/build_crow.py`，0 gen），条带 md5 `6dd59c51…` → `f283b51e…`，该动作 7 色。④提示词取证：复核确认 3 个 `create_image_pro` 作业回执不含 `description`（泣石像作业 id 应为 `b57abd29-7fb3-4cee-81a2-42e7c74d820a`，此前记录误抄漏字符，已更正），新建 `art_source/prompts/_submit_log.jsonl`（8 个作业的 job_id / 种子 / 参数，description 记 null）+ `docs/art_gen_pitfalls.md` §8 增“提交前先落盘提示词”一条。⑤shatter 末帧：handoff §2 增例外条款（散落废墟允许 x6..25 / y10..31 = 20×22），验收脚本新增 `BOX_IDOL_SHATTER`。重跑验收 `states=9 ok=9 missing=0 frames_total=26`，各状态 `out_of_box_frames=0`；三条自检仍 exit 0。 |
