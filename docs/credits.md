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

## 3. 复核记录

| 日期 | 事项 | 结论 |
| --- | --- | --- |
| 2026-11-11 | PixelLab ToS 链接可达性 | 已确认链接有效，生成物用于本项目的商用条款**尚未复核**（发布前必做） |
| 2026-11-11 | Endesga 32 许可 | Lospec 页面未标 SPDX；按"保留出处、免费使用"执行，商用前复核（§10.2） |
| 2026-11-12 | RK-014 尾项 jump_rise/jump_fall 入库（v5 重做） | 两帧各 1 帧 32×32（14×24 框、8 色、sym 0.805/0.816），128×128 生成 + 4× BOX 降采样；原图 `20261112_..._v2.png` 留档，记录六字段齐全；`.import` 未变（路径未变 → uid `uid://choeyanwrei2u` / `uid://6kayc3bd5gp8`），`.ctex` 待编辑器导入 |
| 2026-11-12 | RK-014 jump_rise/jump_fall **人工验收** | 用户原话「人工验收通过」；两份记录附录 A 十二问逐条全「是」；引擎内实播 `out/verify/preview_jump.tscn` PASS（`apex t=0.367 feet_y=64.0 -> fall`、`land t=0.700 back to idle`）；条带 md5 `6a90158fa45deaf13ea7d4e22c55c185` / `6426a289552ddfbaa446d03aef88723e` |
| 2026-11-11 | RK-015 block/parry 入库 | 两份原图已留档、记录六字段齐全、`check_palette.py --strict` 与 `check_art_source.py --strict` 均 exit 0；新版 PNG 的 `.import` 待下次启动 Godot 时生成 |
