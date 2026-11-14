# 残誓之王·奥德里克 phase_shift 8f + death 8f（P1 16 帧）

- 入库文件名：身体 `boss_phase_shift_sheet_8f_64x64.png` / `boss_death_sheet_8f_64x64.png`（512×64 各 1 条）+ 剑层 `weapon_enemy_boss_phase_shift_sheet_8f_192x64.png` / `weapon_enemy_boss_death_sheet_8f_192x64.png`（1536×64 各 1 条），共 4 个 PNG 与 4 个 .import；`data/sprite_frames/boss_body_frames.tres` 与 `boss_weapon_frames.tres` 由 6 条动画扩到 8 条
- 生成日期：2026-11-14
- 工具 / 模型 / 版本：**最终入库 = 自写 Python 3 程序化 rig**（numpy 2.3.5 + Pillow 12.3.0），脚本 `out/rk019/p1_anim.py`（16 帧姿势表 + 剑层角度表）、`export_p1.py`（条带导出），复用 `boss_art.py` / `boss_body.py` / `boss_sword.py`；**未调用任何生图模型**。AI 试作 = PixelLab MCP `animate_with_skeleton_v3`（骨骼驱动）与 `animate_image`（整段图生动画），两版共 4 个作业、11.1 generation，**全部报废未入库**，v1 即入库首版
- 种子：无——入库管线确定性，无随机源；同参数重跑 4 条条带 md5 一致
- 提示词：AI 试作（已报废）用过的 description / action 原文如下，保留供复核；入库版本无提示词，意图由姿势表与剑角表表达。

```text
# phase_shift r1（animate_with_skeleton_v3, 3 gen, 报废）
action: "king collapses to one knee, sword planted in ground, then rises and slams"
description: "oathbroken king Aldric, rusty armor, broken sword in right hand, kneeling then rising"

# phase_shift r2（animate_with_skeleton_v3, 3 gen, 报废）
action: "empty hands, no weapon: sink to one knee, head bowed, then rise and slam ground"
description: "rusty armored king kneeling then rising, empty hands, no weapon"

# death r1（animate_image, 1 gen, 报废）
action: "king staggers, drops to knees, falls forward, dies"

# death r2（animate_image, 1 gen, 报废）
action: "no weapon: stagger, drop to both knees, fall forward, lie flat, lie still"
```

- 人工实质修改说明：入库版本不是「修改模型输出」，而是 100% 人工编写姿势：16 帧全部由 `Pose` 关节坐标（`head/neck/chest/hip/sh_*/el_*/hd_*/kn_*/an_*`）逐帧给定，`lower(p, dy)` 控制躯干下压，腿由调用方按跪姿/塌姿另给；剑层 pivot 直接取该帧 `hd_n`（`(BODY_X + hd_n.x, hd_n.y)`），因此握持对齐不依赖人工目测。death f5 起剑脱手，pivot 改为地面绝对坐标 `(BODY_X + 52 + Δ, 61)` 并把角度压到 0/-3/-5°、长度 46（读作「掉在尸体右侧的断剑」）。AI 两轮的失败点与判定数据见「报废记录」。

## 需求与依据

- 任务：RK-019 Boss P1 16 帧（交接文档 `docs/handoff_rk019_boss.md` §1–§5 与 `docs/handoff_rk019_boss_p1.md`），帧表锁死见 `docs/GDD.md:653-660`：phase_shift 8f@6 非循环（512×64）、death 8f@6 非循环（512×64），不得加帧。
- GDD 叙事（`docs/GDD.md:531-560` + 阶段二段）：跪地 → 拔剑 → 震地（1.60 s）。8 帧 @6 fps = 1.333 s，末帧 hold 0.267 s 补足 1.60 s（hold 由 `AnimatedSprite2D` 播完后停帧承担，不额外加帧）。
- 几何（`docs/style-bible.md` §1.2 / §1.21）：帧画布 64×64；可见框 48×64，x=8..55，脚底贴 y=63；同套动画脚底同一行；`offset=(0,-32)` 由节点承担。
- 色板与描边（§2.9 / §4.1 / §4.2）：单角色 ≤8 色（含描边），全部取自 `docs/palette/endesga-32.hex`；1 px `#181425` 四连通闭合外轮廓；alpha 只 0/255；`#e43b44` 留给阶段二（本批未用，实测 0 像素）。
- 剑层独立成层：阶段二视觉长度 74 px（判定 72），阶段一 ≥58 px（判定 56）；剑层帧宽 192，身体恒在 x=64..127。
- 招式判定（GDD）：阶段二震地属于近身范围技能，视觉不得小于判定盒（style-bible §4.8）；剑尖在 f7/f8 达 72.1 / 75.9 px，覆盖 74 px 视觉要求。

## 开工六问

- 画布与可见框：帧画布 64×64（剑层 192×64）；身体可见框 48×64、x=8..55、脚底 y=63。实测逐帧 bbox：phase_shift `(9,0,53,63) (9,1,53,63) (8,7,51,63) (8,9,51,63) (8,6,52,63) (9,0,55,63) (9,0,54,63) (8,0,53,63)`；death `(9,0,53,63) (9,0,53,63) (8,4,51,63) (8,9,50,63) (8,15,50,63) (8,21,50,63) (8,27,50,63) (8,30,50,63)`——宽度全部 ≤ 55，底行全部 63。
- 基准帧或成组：**成组动画**（2 套各 8 帧）。不走生成路线 → 画布直接等于目标 64×64，没有降采样损失；AI 试作阶段用 128×128 生成再 2×2 众数降采样（`out/rk019/p1_post.py`），该路径随报废记录一并停用。
- 武器/独立层：**剑层独立**（每条 8 帧、帧宽 192）；身体帧不含剑（AI 试作把剑画进身体帧正是报废原因之一）。刀光弧、震波、落点虚影属 FX 层，本批 0 件，后续用 `assets/sprites/fx/` 单独做。
- 帧数帧率循环：16 帧、不多不少（phase_shift 8f@6 非循环、death 8f@6 非循环）；死亡末帧 0.267 s hold 已计入节奏，未额外加帧；未改 fps、未合并动画。
- 色板上限与描边：身体 2 条各 8 色；剑层 phase_shift 7 色（含 `#f77622` glow）、death 6 色；4 条半透明像素 0（alpha 只 0/255）；1 px 四连通 `#181425` 闭合外轮廓（`check_palette.py --strict` 零缺口）。
- 预算与报废余量：交接文档给定 ≤60 gen；实际用 11.1 gen（0.1 骨架估计 + 2 假作业 + 3 phase_shift r1 + 1 animate_image 探针 + 1 death r1 + 3 phase_shift r2 + 1 death r2），其余 0 gen；停损点 = 两条 AI 路线各给 2 轮，2 轮都达不到「单膝跪可读 + 尸身在框内」即回退程序化 rig——已触发并执行。

## 报废记录（AI 两轮 + 本地三轮，全部未入库）

> AI 试作产物只存在 `out/rk019/raw/{phase_shift,death}` 与 `out/rk019/preview/`，从未进入 `assets/`。

- **A1 phase_shift 第 1 轮（`animate_with_skeleton_v3`，job `4c4e52c2-b8e4-4d23-8059-73724afc05c2`，3 gen，128×128）**：① description 里写了 "broken sword in right hand" → **AI 把剑画进了身体帧**，与独立剑层重复；② 跪姿实测头顶只降 13 px（逐帧 bbox top = 0,1,8,13,9,1,0,2），读不出「单膝跪地」。判定不合格。
- **A2 phase_shift 第 2 轮（job `0e18fabe-878e-4b9f-9b32-6898a35bb996`，3 gen）**：description 改为 `empty hands, no weapon`、关键点把髋部压到 y=51 → 跪姿只降 17 px（top = 0,2,13,17,9,2,0,2），f5 头顶出现杂点；与程序化剑层合成后握持位置对不上（手部锚点逐帧漂移 3–8 px）。判定不合格。
- **A3 death 第 1 轮（`animate_image`，job `0b1ae788-8dfb-4768-85b7-e16496d66d8a`，1 gen，64×64）**：高度阶梯 62→23 px 尚可，但 5–8 帧是「蜷缩堆」而不是倒地，末帧读不出死亡。判定不合格。
- **A4 death 第 2 轮（job `2579d1bc-a205-4856-922d-9bcbeb390254`，1 gen）**：高度阶梯 62→33 px 可读，但**末三帧尸体宽 55–56 px > 可见框 48 px**（`p1_post.snap()` 只在超宽时无法修正），违 style-bible §1.2。判定不合格。
- **B1 本地跪姿 1（`out/rk019/p1_rig_kneel.py`）**：只把躯干下压 6–8 px，读作「蹲」而不是「跪」。修法：躯干下压 8–9 px + 前腿前伸（`kn_n=(32,57) an_n=(37,61)`）+ 后膝落地（`kn_f=(30,59) an_f=(25,61)`），并把剑改为贴地拖拽（角度 10°/8°、刃长 58/60）——最初给的 62°/66° 短刃在 4× 预览里读作「膝盖上一块金属」。
- **B2 本地死亡 1**：躯干虽逐拍下降，但披风不散、剑仍握在手里 → 读作「站着被压扁」。修法：披风 `cape` 3→4→5、王冠 `crown_drop` 1→3 逐拍下滑、f5 起剑脱手落地。
- **B3 预演合成错位 64 px**：`p1_anim.py` 与 `p1_preview.py` 把身体贴在 cell x=0、剑层裁切段贴在 x=+64 → 预览里剑悬在身体左侧。修法：两者都锚在 cell 左端（裁切段 `Rect2(64,0,128,64)` 与原身体坐标本就对齐）。同源错误在验收场景页 5/6 复现过一次（贴到 `origin - (64,0)`），已改回 `origin`。

## 验收自检

| 项 | 实测 | 结论 |
|---|---|---|
| 条带尺寸 | 身体 512×64 ×2；剑层 1536×64 ×2 | 8 帧 × 帧宽一致 |
| 色数 | 身体 8/8；剑层 7/6 | ≤8 ✓ |
| alpha | 4 条半透明像素 0 | 只 0/255 ✓ |
| 可见框 | 16 帧 bbox x∈[8,55] | 48×64 ✓ |
| 脚底 | 16 帧底行全部 y=63 | 同套动画同脚底线 ✓ |
| 剑层视觉长度 | phase_shift 63.6 / 51.1 / 59.7 / 61.8 / 24.8 / 45.5 / 72.1 / 75.9 px | 站立帧 ≥58、f7/f8 达 74 ✓（f5 是拔剑过渡帧的刻意缩短） |
| 剑层握持 | pivot = 该帧 `hd_n`（f1..f4 与 f6..f8）；death f5 起为地面绝对坐标 | 黄圈与拳心重合（页 2） ✓ |
| .tres | body/weapon 各 8 条动画、43 个 AtlasTexture、8 个 ext_resource；phase_shift/death speed 6、loop 0 | headless `tres key=body anims=8 regions=43` ✓ |
| headless 验收 | `summary body=8 weapon=8 silhouette=5 bad=0`，exit 0 | 86 帧逐帧 verdict=ok ✓ |
| 色板 / 命名 | `check_palette.py --strict` 94 张 bad=0；`audit_names.py` 94 通过 0 不通过 | ✓ |
| .import | `out/rk019/check_boss_imports.py` 16/16 ok（uid 唯一） | ✓ |

## AI 生成披露

- 本批**入库资产不含 AI 生成内容**：4 个 PNG 全部由 `out/rk019/p1_anim.py` 程序化光栅化，可复跑、md5 确定。
- 曾用 PixelLab MCP 试作 2 轮 × 2 套动画（共 4 个作业、11.1 generation），判定不合格后全部报废，未写入 `assets/`；提示词与作业号见本文件上方「提示词」代码块与「报废记录」A1–A4。
- 因入库文件非 AI 生成，`docs/credits.md` §1/§2 仍按「程序化绘制，非 AI」登记；§3 复核记录追加一行说明 AI 通道试作与路线回退。
- 若日后要用 AI 重刷 P1，需重新走 `art_source/prompts/` 新记录并补 PixelLab ToS 与商用条款。

## 交接

- 复跑：`python out/rk019/p1_anim.py`（预览 + 逐帧 bbox）→ `python out/rk019/export_p1.py`（写 4 条 PNG）→ `python out/rk019/gen_tres.py`（重写两个 .tres，uid 取自 .import）→ `python out/rk019/p1_blade.py`（剑层视觉长度）。
- 验收：`godot_run_headless scene=out/verify/accept_rk019_boss.tscn quit_after=6` 期望 `summary body=8 weapon=8 silhouette=5 bad=0`；有窗页 5（phase_shift）/页 6（death）逐帧、页 2 选 P1 动画看 2× 合成对齐。
- 未完：FX 层（刀光弧 / 震波 / 落点虚影）0 件；阶段二 `#e43b44` 血光与本批无关。存档：随提交 `36ab328` 入库。
- **验收（2026-11-14，收尾）**：用户确认「美术验收通过」，本批 16 帧随整批 43 帧按原样通过、无返工；可选微调（刃根 3.5→2.6）未采纳。收尾结论见 `docs/handoff_rk019_boss.md` §13。
