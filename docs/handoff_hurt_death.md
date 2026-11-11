# 交接：玩家受击 / 死亡动画（hurt / death）· RK-015 P1 剩余

> 本文件是给"新对话从零开工"用的独立上下文包。续做 RK-015 的 P1 部分，**不要重读历史对话**，照本文 + 三份已入库记录即可开工。
> 上游依据：`docs/GDD.md` §2.5 / §3.2 / §9.2、`docs/specs/player-combat.md` §1.2、`docs/style-bible.md` §1.2 / §5.7 / §6.2。
> 前置批次（已入库，可直接抄写法）：`art_source/prompts/player_block_sheet_2f_32x32.md`、`player_parry_sheet_2f_32x32.md`、`player_attack_3_sheet_5f_32x32.md`、`player_jump_rise_sheet_1f_32x32.md`（单帧记录的最新样板）。

## 0. 前置状态（2026-11-12 更新，开工前先看）

- **jump_rise / jump_fall 已补齐入库**（v5 重做版，128×128 生成 → 4× BOX 降采样）：
  `player_jump_rise_sheet_1f_32x32.png`（32×32，md5 `6a90158fa45deaf13ea7d4e22c55c185`）、
  `player_jump_fall_sheet_1f_32x32.png`（32×32，md5 `6426a289552ddfbaa446d03aef88723e`），
  各 8 色、可见框 **14×24**（x9–22 / y8–31）、脚底 y31、对称度 **0.805 / 0.816**（≥0.80，无需豁免）；
  记录见 `art_source/prompts/player_jump_rise_sheet_1f_32x32.md` 与 `..._jump_fall_...md`；
  **2026-11-12 用户人工验收通过**（原话「人工验收通过」），两份记录的附录 A 十二问逐条全「是」，
  引擎内实播 `out/verify/preview_jump.tscn` PASS（`apex t=0.367 feet_y=64.0 -> fall`、`land t=0.700 back to idle`）。
- **`.ctex` 已齐**：27 帧条带的 `.godot/imported/*.ctex` 全部存在（jump 两帧为 `...11d385468358bd43963fb53985bfd2a7.ctex` / `...49e2e696af8bf50be56e729bf1bc05dc.ctex`），`load()` 正常；
  新做的 hurt/death 仍要「写好 `.import` → 开一次编辑器（或让引擎跑一次）→ `.ctex` 生成」。
- **引擎侧接入尚未开始（RK-022）**：`scripts/` 里 0 处引用任何 `player_*_sheet`，`scenes/player.tscn` 还没建 SpriteFrames。
  换句话说这 27 帧目前是"资产已入库、引擎里还没接线"，hurt/death 做完后统一在 RK-022 接。
  **v5 教训（做 hurt/death 直接受益）**：
  ① **在 128×128 上生成再 4× BOX 降采样**——32×32 直出时横向手臂只有 2 px，描边后成"镂空环/被砍一块"（v1–v4 全报废）；
     放大作画让手臂 8–12 px 厚，降采样后 2–3 px 实体。**费用只按帧数（3 帧 = 2 generations），与画布无关。**
  ② 不能靠整体上移骨架表达"离地"——头盔高 5 px、脚低 1 px，可见框会涨到 29 px 撑破 16×24；
  ③ 手放到肩线以上会被模型画成"举手投降"；拳收到腹前会与同色躯干糊成一片（v4）；
  ④ 降采样后**必须** `fill_holes`（填不与画布边界连通的透明洞）+ 重描 1 px 外轮廓，缺口才会是 0。
- 玩家帧表 32 帧现状：已入库 27 帧（idle 4 / run 6 / jump_rise 1 / jump_fall 1 / attack_1 3 / attack_2 3 / attack_3 5 / block 2 / parry 2），
  **本包要做的 hurt 1 + death 4 = 剩余 5 帧**，做完即满 32 帧。
- PixelLab 余额：**1831.40 generations**（Tier 1，2026-12-10 重置；2026-11-12 实测）。单次 `animate_with_skeleton_v3` 走 3 帧档 = **2 gen/次**；
  jump 批共用了 6 次（v1–v5 逐版重做，其中 v5 采用）。hurt/death 若要 4 帧，按 4–14 帧档 = 3 gen/次。

## 1. 任务范围

| 动画 | 帧数 | 帧率 | 循环 | 条带 | 入库文件 |
| --- | ---: | ---: | :--: | --- | --- |
| hurt | 1 | — | 否 | 32×32 | `assets/sprites/player/player_hurt_sheet_1f_32x32.png` |
| death | 4 | 8 fps | 否 | 128×32 | `assets/sprites/player/player_death_sheet_4f_32x32.png` |

- 共 **5 帧**，P1（backlog `docs/backlog.md:64` RK-015 原文："hurt/death（P1）可延后"）。
- 帧画布 32×32、身体可见框 16×24、水平居中 x8–23、脚底 y31（style-bible §1.2 / §1.20）。
- **帧表里已有这 5 帧**（GDD :636–637），所以做它们**不增加总账 122**；反过来说，绝不允许一帧拆成两帧。
- 命名注意：帧表叫 `death`，状态机叫 `dead`（GDD :162 状态列表）。**文件名用 death**（与帧表、与 `player_idle_sheet_4f_32x32` 命名法一致），记录里写一句对应关系。

## 2. 时长推导（都是硬约束，不是自由发挥）

| 数值 | 值 | 出处 | 对动画的影响 |
| --- | --- | --- | --- |
| 受击硬直 | 0.22 s | GDD :124 | hurt 是**单帧静态图**，播多久由状态机定，不含时间信息 |
| 受击无敌 | 0.90 s | GDD :123 | 闪烁用运行时 `modulate.a`，**不要烘焙进帧**（style-bible §2.3） |
| 受击白闪 | ≤2 帧 | style-bible §5.7 / §2.6 | 优先运行时 Shader/modulate；确需烘焙时该帧豁免 §2.5 纯白面积上限 |
| 死亡演出 | 1.20 s | GDD :126 | death 4f@8fps = **0.500 s**，剩下 0.70 s 靠**末帧 hold**（§6.3 同款截断，先例见 parry f2 只播 17 ms） |
| 重生 | 0.80 s | GDD :126 | 与动画无关；不要为它做帧 |
| player_death 音效 | 0.60 s | GDD :676 | 死亡演出开场触发，与 f1 对齐 |
| 碰撞/受击盒 | 8×14 / 10×16（上浮 2 px） | GDD :132 | 死亡动画不许改碰撞盒，倒地帧也只改视觉 |

## 3. 开工前先回答的三个决策（用户裁定后才动手画）

**D1 · hurt 的 1 帧怎么表达"被打了"**
- A：纯姿态（后仰 + 头部后甩 + 手臂失位），位置变化全交给代码（GDD 没有给玩家受击击退值，只有格挡 60 px/s）。
- B：帧内烘焙 2 px 后仰（像 parry f1 那样），代码不再位移。
- 建议 A：单帧烘焙位移会在循环/结束切回 idle 时"跳一下"，且 RK-022 的锚点校准会更麻烦。

**D2 · death 4 帧的叙事节拍**
- A：站立受创 → 跪落 → 侧倒 → 伏地（4 帧讲完一个过程，末帧伏地最适合 hold 0.70 s）。
- B：一击跪倒 + 3 帧抽搐（更"游戏"，但末帧静止时像还没死）。
- 建议 A；同时确认**末帧是否要保留头盔/武器**——body frame 一律不含武器（style-bible §1.18），倒地时更不能出现刀。

**D3 · 要不要配 FX / 白闪**
- FX：项目**没有血**、玩家色板里没有危险红（§5.3 危险色只给敌人攻击）。若加，只能做"尘土"（`fx_death_dust_sheet_2f_48x32.png`，色板取 `#8b9bb4`/`#5a6988`/`#3a4466` 的灰蓝，§4.5 无描边）。
- 白闪：建议**不烘焙**，运行时 modulate（§2.6 明文优先运行时）。
- 请用户明确：0 个 FX（纯身体帧）还是 1 个尘土 FX 2 帧。

## 4. 可复用的脚本 / 工具（都已存在，别重写）

| 路径 | 能力 |
| --- | --- |
| `tools/pixelize.py` | 伪像素→真像素后处理。**已加** `--snap-feet`（脚底贴帧底）、`--require-body 16x24`（身体框超限直接失败）、`--sheet out/xxx.png`（多帧拼条带 + `_x8.png` + 含 `feet_rows` 的报告）。13 条单测在 `tests/test_pixelize.py`（`python -m unittest tests.test_pixelize`，OK） |
| `tools/check_palette.py` | 色板/alpha/外轮廓验收；`--strict` 把轮廓缺口也算失败（身体条带必须 gaps=0） |
| `tools/check_art_source.py` | 原图命名正则 + prompts 六字段校验 |
| `tools/check_constitution.py` | 提交前宪法自检（必须 exit 0） |
| `out/attack1/kit.py` | 8 色 `PAL`、`load_sheet`、`to_ascii`、`check`（bbox/feet/colors/gaps/semi）、`symmetry`（剪影 IoU）、`compose` |
| `out/attack2/post2.py` | `quantize_to`（最近邻到 idle 8 色）、`clamp_box`、`edge_outline`、`run()` 一把梭 |
| `out/rk015/prep.py` | 骨架 keypoints 构造（18 关节 + Z 表 + 像素/32 换算），改 `IDLE` 常量即可出新姿势 |
| `out/jump/prep_jump5.py` + `out/jump/post5.py` | **v5 高分辨率路线样板**：`ref_idle_x4_128.png`（idle 4× nearest 当参考图）+ 128×128 关键点 → `downscale`（BOX 4×，alpha 阈值 110）→ `quantize_to` → `fill_holes` → `snap_feet` → `clamp_box` → `edge_outline`。做 hurt/death 建议直接复制这条链路 |
| `out/rk015/fx.py` | 程序化火花（`burst()`：核心 + 四向星芒 + 碎屑），可改成尘土 |
| `out/rk015/mkimport.py` | 生成 PNG 的 `.import`（含正确 `dest_files` 哈希与 uid）——**必须用**，见 §6 |
| `out/rk015/accept.py` / `sym_baseline.py` | 量 PNG（bbox/脚底/色数/缺口/对称度）；全仓对称度基线 |
| `out/verify/preview_guard.tscn` + `preview_guard.gd` | 引擎内实播模板：改 `const *_SHEET`、帧数、fps 即可预览 hurt/death（含"状态机模拟"列与 16×24 绿框） |
| `out/verify/preview_jump.tscn` + `preview_jump.gd` | 跳跃验收模板：左三列静帧对照 + 右列按 GDD 物理参数跑的抛物线循环；内含 `_tex()`（`load()` 失败时直接从 PNG 解图，绕过缺失的 `.ctex`；jump 的 `.ctex` 现已生成，但新资产首跑仍用得上） |

## 5. 色板（8 色，单角色 ≤8 色，style-bible §2.9）

`0 #181425` 描边 · `1 #3a4466` 深钢 · `2 #3e2731` 深棕 · `3 #5a6988` 中钢 · `4 #733e39` 棕 · `5 #8b9bb4` 亮钢 · `6 #c28569` 肤色 · `7 #ead4aa` 高光

`#ffffff` 与 `#f6757a` **不在玩家 8 色内**：白闪/晕红一律运行时做，别画进帧。

## 6. 生成与工艺的坑（RK-014/015 踩过，别重复）

**PixelLab**
- 余额 **1831.40 generations**（Tier 1，2026-12-10 重置）；`animate_with_skeleton_v3` 按帧数档计费（3 帧=2 gen、4–14=3），`estimate_skeleton` 0.1 gen。
- 必填：`first_frame_base64` + `first_frame_keypoints` + `direction="east"` + `view="side"` + `no_background=true`；`action` **100 字符硬上限**。
- 提示词禁令要**具体名词**：`no sword, empty hands` 有效；`flat 5-colour sprite` 这类抽象词无效。写 `torso twists` 会让角色转向镜头，剪影对称度掉到 0.71 即报废。
- 下载用 Python `urllib.request` 带 User-Agent（`Invoke-WebRequest` 会报"基础连接已关闭"）；临时目录被沙箱拒绝，一律写 `out/`。
- **32 px 分辨率下手臂抬到胸口会被同色躯干吞掉**（block f1 第一次就栽在这），姿态必须夸张到**破坏轮廓**才读得出来。
- **小尺寸画不出细肢体时，改在 128×128 生成再 4× BOX 降采样**（jump v5 的做法，费用不变）。hurt/death 的倒地手臂、跪姿小腿建议直接用这条路。

**环境**
- 带库 Python：`C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`（Pillow + numpy）。
- 必须先把 `.py` 写到 `out/` 再 `& <python.exe> out/xxx.py` 执行；**禁止** `python -c` 内联（PowerShell 转义会炸）。
- 脚本别叫 `inspect.py`（撞标准库，`ImportError`）。

**`.import`（关键，否则 load() 直接报 "No loader found for resource"）**
- 运行时模式**不会**导入新资源（`--headless --quit-after` 跑完什么都不生成）；`godot_*` 工具也没暴露 `--import`。
- 手写 `.import` 的两条可算事实：① `dest_files` 文件名 = `<basename>-md5("res://<路径>").ctex`；② uid 用 GDScript `ResourceUID.create_id()` + `id_to_text()` 生成。
- `[params]` 整段抄同目录 `player_idle_sheet_4f_32x32.png.import`（`compress/mode=0`、`fix_alpha_border=true`、`mipmaps/generate=false`）。
- `.import` 就位后跑一次引擎会自动补 `.ctex`（实测与我手算的哈希逐字符一致）；验证脚本 `out/rk015/probe_load.gd`。

**引擎内预览**
- 项目已配 `window/stretch/mode="canvas_items"` + 1280×720 override（320×180 自动 4×）。**不要再给根节点 `scale`**，否则 16× 全黑（我踩过，浪费两轮截图）。
- FX 条带是 48×32 的多帧：必须用 `AtlasTexture` 按 48 宽取帧，**不能**把身体帧纹理塞给 FX 精灵（会"火花永远不显示"）。
- 玩家精灵 `offset=(0,-16)` 才会脚底贴 `FEET_Y`。

**对称度**
- `kit.symmetry` = 剪影与水平翻转的 IoU。全仓实测：idle 0.833–0.842（唯一稳定 ≥0.80），run 0.743–0.863，attack_1~3 0.689–0.897，block 0.738/0.705，parry 0.746/0.841。
- 结论已写进 RK-015 两份记录：**0.80 是"站立姿态门槛"，动作帧逐帧豁免**，但要在记录里写清依据（照抄 `player_block_sheet_2f_32x32.md` 的"镜像对称 ≥0.80 的豁免依据"小节）。

## 7. 交付清单（照 RK-015 五项，缺一项不算完）

1. 两条带 PNG（`assets/sprites/player/`）+ 配套 `.import`（用 `out/rk015/mkimport.py` 生成）。
2. 两张模型原图 `art_source/sprites/player/2026<日期8位>_pixellab_player_hurt_v1.png` / `_death_v1.png`（**别裁别改**，原样留档）。
3. 两份记录 `art_source/prompts/player_hurt_sheet_1f_32x32.md` / `player_death_sheet_4f_32x32.md`：六必填字段（值必须**内联非空**，写成"- 字段："换行会 FAIL）+ AI 生成披露 + 逐帧骨架表 + 后处理步骤 + 验收表（含 md5 / 对称度 / 引擎内实播 / 用户验收）+ 豁免依据（如需要）。
4. `docs/credits.md`：§1 素材登记 3 列行、§2 AI 披露行、§3 复核行（格式照 RK-015 那几行）。
5. 若 D3 选做 FX：`assets/sprites/fx/fx_death_dust_sheet_2f_48x32.png` + `.import` + 在 parry 记录里同款的"火花节"（改成尘土：非 AI、色数、撞击/落地位置、与身体帧同帧对齐）。

## 8. 自检（三条全 exit 0 才算完）

```bash
python tools/check_palette.py --strict assets/sprites/player/player_hurt_sheet_1f_32x32.png assets/sprites/player/player_death_sheet_4f_32x32.png
python tools/check_art_source.py --strict
python tools/check_constitution.py
```

- `check_palette.py` 的 glob **不会被 PowerShell 展开**，必须显式列出文件。
- 改图后要在引擎里跑一次让 `.ctex` 补齐（Godot 一律走 `godot_*` 工具，**禁止** pwsh 起 Godot：沙箱会 signal 11）。

## 9. 不要做的事

- 不要加帧（GDD 总账 122 帧，hurt/death 已在内）。
- jump_rise / jump_fall **已完成入库**（v5），不要重做；也不要动它们的记录与 `.import`（uid 已固定）。
- 不要做 block_recover / 敌人帧 / Boss 帧。
- 不要写 `scenes/player.tscn`、SpriteFrames 接入或战斗逻辑（RK-022 / RK-024 未轮到）。
- 不要烘焙白闪（除用户明确要求）。
- 不要自行 `git commit`（宪法 §7.6，等用户说"提交"）。

## 10. RK-015 已入库事实（对照用）

| 文件 | 尺寸 | md5 | uid |
| --- | --- | --- | --- |
| player_block_sheet_2f_32x32.png | 64×32 | `c9ed8387ea8b337eb99ff0f8038f28d8` | `uid://dn05o1f0gff3s` |
| player_parry_sheet_2f_32x32.png | 64×32 | `290451592262b3dd853f0059bec1733e` | `uid://c224vutt6p3nn` |
| fx_guard_parry_sheet_2f_48x32.png | 96×32 | `9def64a6cdb509579a5de48a6ca6f19e` | `uid://bbktu76e2tjn2` |
| player_jump_rise_sheet_1f_32x32.png | 32×32 | `6a90158fa45deaf13ea7d4e22c55c185` | `uid://choeyanwrei2u` |
| player_jump_fall_sheet_1f_32x32.png | 32×32 | `6426a289552ddfbaa446d03aef88723e` | `uid://6kayc3bd5gp8` |

- 已提交：`aad0d95`（RK-015 block/parry 批次）、`22846a7`（pixelize 工具增强）、`4d6818d`（RK-014 jump 两帧 + 验收记录）。

- 玩家帧进度：idle 4 / run 6 / jump 2 / attack 11 / block 2 / parry 2 = **27 帧已入库**；**缺 hurt 1 / death 4 = 5 帧**（对应 GDD 玩家 32 帧，本包做完即满）。
