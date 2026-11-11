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
| `weapon_player_*_sheet_*f_48x32.png`（10 条） | **非 AI**：脚本程序化绘制（确定性几何光栅化） | 无（自写 Python 3 + Pillow 12.3.0） | `art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md` | 不适用（100% 人工：18 px 剑长 + 逐帧握点/角度由表驱动，8× 超采样 + BOX 降采样 + 强制 1 px 闭口描边） | — |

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
    单层下每帧可见剑像素 31%–87%（`out/weapon/stats_tip.py` 实测），最低的是 attack_3 f1（31%）与 attack_2 f1（34%）
    ——这两帧「过肩背剑」被头盔吞掉大半，是 v1 原样。
    `idle` 4 帧与 `run` 6 帧**逐帧握点/角度不同**（记录 §3 第 14 条）：idle 跟随身体呼吸（身体顶端行 f1 比其余帧高 1 px，
    故 f1 握点 y=18、其余 y=19，位移 1 px 即 style-bible §6.6 的 idle 上限）；run 跟随手臂摆动（握点 y 18→20、x 17→19、
    腕角 25°→44°，剑尖沿弧线走约 5 px，逐帧位移 1.0–3.6 px）。逐帧表与实测值见记录 §2、`out/weapon/verify_motion.py`。
    **2026-11-12 回退（当前有效）**：用户先要求「改回第一版」，随后「改回最初的版本，刚才修了两次，现在撤回到没修的版本」
    → v2–v5 的修正全部撤销（外描边环 + 尖端收尖、idle/run 逐帧握点、v3 逐帧双层、v5 握点外移到 x=20..23 与蓄力改举剑）。
    执行方式：从历史复原 v1 的 `sword.py`（L=14.0 / HALF_W=2.2 / 内描边 / alpha 阈值 110）与 v1 握点表，重放生成，
    与首次交付的 md5 **逐条一致（10/10）** 后覆盖入库；由此恢复的三个已知观感问题（剑尖平头、idle/run 剑静止、
    run f5/f6 与蓄力帧被手/头盔压住）已如实标明，随后按用户要求**逐项**修：第 13 条剑尖收尖、第 14 条 idle/run 跟随动作；
    剩下 run f5/f6 与蓄力帧的可读性仍未处理。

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
| 2026-11-12 | RK-015b 武器层 **v5（整层回到身体之下 + 握点外移 + 蓄力改举剑）** | 用户原话「现在改的所有的动作全部都是剑在上面，覆盖了身体」→ 撤回 v3 的双层/全 front，恢复**单层、剑永远在身体之下**（场景里武器精灵先 `add_child`）。剑的可读性改由几何解决：握点整体外移到身体前缘 x=20..23，单层下每帧可见剑像素 52%–79%（`out/weapon/vis_all.py`）；run f5/f6 改 (21,20,28)/(20,20,28) 修好手盖剑；蓄力帧 attack_1 f1 / attack_2 f1 / attack_3 f1–f2 由「过肩背剑」改「举剑」（21,18,300 / 21,18,300 / 21,17,310 / 22,16,315），可见 60%/59%/63%/63%。10 条条带 md5 全部换新（idle `3801b1c6dc92fbeecb3ee1132aa5d22b`、run `7edb3cedf7ab727855d1ce69ae56c5fe`、attack_1 `3ec9fbacd2a9cffc051eead4964a38c2`、attack_2 `fcd83d61ee0fbad67aa1d8c5f8785ae0`、attack_3 `9db169e4c32ee549b1236630ce348220`、block `b3e44d16bbef645d7612f7294f807d6e`、parry `aa49b10b647e1da3be5c6bd311c3d945`、jump_rise `f37fb1f96be85e1250efcdfe484baca9`、jump_fall `347f5eee8c5fb0e8b22646ce3e72a1f3`、hurt `98855d59ba5d02de9edbd6051c64e34b`）；引擎截图 `out/verify/accept_weapon_*_v5.png` 8 张 |
| 2026-11-12 | RK-015b 武器层 **v6 = 回退到最初版 v1** | 用户先「改回第一版」，随后「改回最初的版本，刚才修了两次，现在撤回到没修的版本」→ v2–v5 修正全部撤销：恢复 `out/weapon/sword.py` 的 v1 版本（L=14.0、HALF_W=2.2、**内描边**、alpha 阈值 110）与 v1 握点表（idle/run 同图复制 18,19,35；jump_rise 18,18,25；jump_fall 18,19,40；hurt 17,19,45；attack_1 14,19,225 / 21,20,0 / 20,19,40；attack_2 15,19,250 / 21,16,340 / 21,20,20；attack_3 18,18,225 / 18,16,268 / 21,17,310 / 21,19,20 / 18,19,35；block 21,19,270 / 22,19,275；parry 21,16,300 / 21,18,330），重放生成并逐条比对首次交付 md5 **10/10 一致**后覆盖入库（idle `ddc88425…`、run `cdd6d73e…`、attack_1 `ecda2ae9…`、attack_2 `efc59679…`、attack_3 `6aac608a…`、block `a6f59228…`、parry `b434287c…`、jump_rise `2f28adb0…`、jump_fall `1ce54a6f…`、hurt `06994821…`）。代价（已知、待用户决定是否再修）：剑尖重回平头、idle/run 剑完全静止、run f5/f6 与蓄力帧被手/头盔压住（可见 20%–82%，`out/weapon/stats_v1.py`）；记录已同步改写 |
| 2026-11-12 | RK-015b 武器层 **剑尖收尖（当前有效，只改刀身末端）** | 用户「先完成剑尖收尖」→ 保持 v1 的握点/角度/层级/idle-run 动作不变，只把矩形刀身末端改为锥形：`TIP_LEN=3.5`、顶点外移 `TIP_OVER=1.5`，刀身拆成 `quad u=1.0..10.5` + 两个三角形 `(10.5,±2.2)->(15.5,0)`，光栅化与内描边流程不变。选型实测（`out/weapon/tip_variants_v6.png`、`tip_zoom_v7..v9.png` 28× 近看）：外描边环虽尖但整剑加粗 1 px（弃）；纯收尖 `over=0` 会缩短 bbox 1–2 px；最终 8 个代表角度 bbox 与 v1 相差 ≤1 px（`out/weapon/cmp_over.py`）。逐帧 bbox 15–20 px、5 色、无越界/裁切（`out/weapon/finalize_tip.py` 逐像素白名单扫描 `PROBLEMS: []`），可见剑像素 31%–87%。10 条条带 md5 换新（idle `0da26113…`、run `43638980…`、attack_1 `e6ee3340…`、attack_2 `5631b7e2…`、attack_3 `bc30a1c6…`、block `69b0145e…`、parry `a9728878…`、jump_rise `b0887970…`、jump_fall `d846727b…`、hurt `1d7b00e9…`），`gen_weapon.py` 的 `EXP` 已同步、重放 `all_match True`；引擎截图 `out/verify/accept_tip_*.png` 6 张 |
| 2026-11-12 | RK-015b 武器层 **idle/run 跟随动作（当前有效，只改这两状态）** | 用户「idle的剑没有跟着身体呼吸起伏而上下起伏，run的剑没有跟随手而晃动，这两个状态剑没有任何动作」→ 只改 `out/weapon/gen_weapon.py` 的 `TABLE` 里 idle 4 帧与 run 6 帧，其它 8 条状态、单层层级、收尖全部不动（重放后 8 条 md5 逐条一致）。先用 `out/weapon/hand_probe.py` 实测身体顶端行与手部质心：idle 顶端 8/9/9/9、hand_cy 18.8/19.7/19.8/19.7；run 顶端 8/7/8/9/8/8、hand_cy 18.8/18.8/18.8/19.8/18.8/20.1。据此 idle 逐帧握点 (18,18)(18,19)(18,19)(18,19)（呼吸 1 px，style-bible §6.6 上限）；run 握点 (18,19)(19,18)(19,18)(18,19)(17,20)(18,19)、角度 35/29/25/30/39/44，剑尖轨迹 (30.7,27.9)→(32.6,25.5)→(33.1,24.6)→(31.4,26.8)→(29.0,29.8)→(29.2,29.8)，逐帧位移 1.0–3.6 px。断言 5 色、bad=0、semi=0、无裁切、剑尖 body x ≤ 33.1（`out/weapon/verify_motion.py`）；条带 md5 仅 idle `0323cda0f2e5a90edcf7a2d2efc49613`、run `2898d8cf6c04ca0ce74d0be40a4e0db9` 变化，`EXP` 已同步、重放 `all_match True`；对照图 `out/weapon/final_idle_run_22x.png`、`run_motion_v8.png` |