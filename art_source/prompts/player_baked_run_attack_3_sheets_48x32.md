# player_run / player_attack_3 烘焙条带（48×32，身体+短剑单层）

- 入库文件名：`assets/sprites/player/player_run_baked_sheet_6f_48x32.png`（288×32，6 帧×48）、`assets/sprites/player/player_attack_3_baked_sheet_5f_48x32.png`（240×32，5 帧×48）
- 生成日期：2026-11-12
- 工具 / 模型 / 版本：上游像素 PixelLab 生成（pixelart 系列，`create_character` / `create_image_pro`，作业号见「武器」记录与本文件 §7）→ Pixelorama 人工编辑 → 本批 v10 烘焙入库
- 种子：不适用（人工编辑稿，无新增生成）；上游 PixelLab 作业号见 `weapon_player_rusted_blade_sheets_48x32.md`
- 提示词：本批无新增提示词——不是重新生成，而是用户对既有合成图的手工修正。上游生成提示词逐字见下列记录：

```text
（非本批新增）上游提示词见：
  art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md
  art_source/prompts/player_run_sheet_6f_32x32.md
  art_source/prompts/player_attack_3_sheet_5f_32x32.md
```

- 原图：`art_source/sprites/player/20261112_pixelorama_player_run_v2.png`（288×32）、`art_source/sprites/player/20261112_pixelorama_player_attack_3_v2.png`（240×32），均为用户 Pixelorama 导出结果，未做像素改动
- 人工实质修改说明：剑的最终位置/朝向由用户在 Pixelorama 手工调整（attack_3 f3/f4 剑下压、run f5/f6 与手部衔接处补笔等）；我负责解码 `.pxo`、还原画布、写资产与 `.import`、切换验收场景、取证与文档。原图留档 `art_source/sprites/player/20261112_pixelorama_player_run_v2.png`、`..._attack_3_v2.png`（未做像素改动）
- 对应状态：run（10 fps，循环）、attack_3（8 fps，不循环）

## 1. 为什么烘焙成单层

原管线是「身体层（32×32）+ 短剑层（48×32，永远压在身体之下）」。用户在 Pixelorama 里直接改
**场景合成图**（= 身体压在剑上的最终观感），把剑挪到新的位置，其中：

| 状态 | 改动像素（f1→fN） | 落在身体轮廓内的改动 |
|---|---|---|
| run | 2 / 0 / 8 / 2 / 5 / 9 | f5 5 px、f6 9 px |
| attack_3 | 2 / 14 / **99** / **127** / 0 | f3 25 px、f4 38 px |

落在身体轮廓内的那部分既可能是剑扫到身体前面，也可能是肩甲/手臂的补笔，**像素层面无法无损判断归属**。
用户裁定 **方案 A**：run 与 attack_3 放弃层分离，直接以 48 宽单层条带入库，保证游戏内观感与手工稿逐像素一致。

## 2. 与 style-bible 1.18 的豁免

style-bible §1.18「身体帧只画身体（剑/刀光独立精灵）」在这两个状态上**豁免**，理由：

1. 用户手工稿是单层合成图，拆层必然丢失 25–38 px 的可视像素（或被迫把剑画到身体之上，破坏全局层级规则）；
2. 这两个状态的剑与身体动作强耦合（attack_3 的剑在挥砍轨迹上穿过身体轮廓），分层的收益低于误差；
3. 帧表（GDD:636–637）的帧数、画布宽度、fps 均未改变，只是层的组织方式变化。

其余 9 个状态**仍是分层**，不受影响。刀光 `fx_slash_3` 依旧独立，仍按原样叠在最上层。

## 3. 画布与可见框

帧画布 48×32（剑层原本就是这个尺寸），身体仍画在 x8–39 区间内、脚底贴 y31。

| 帧 | 可见框 | 尺寸 | 色数 | 最低点 |
|---|---|---|---|---|
| run f1 | x18–37 y8–31 | 20×24 | 8 | 31 |
| run f2 | x17–38 y7–31 | 22×25 | 8 | 31 |
| run f3 | x16–36 y8–31 | 21×24 | 8 | 31 |
| run f4 | x18–35 y9–31 | 18×23 | 8 | 31 |
| run f5 | x18–37 y8–31 | 20×24 | 8 | 31 |
| run f6 | x16–38 y8–31 | 23×24 | 8 | 31 |
| attack_3 f1 | x15–31 y7–31 | 17×25 | 8 | 31 |
| attack_3 f2 | x17–29 y1–31 | 13×31 | 8 | 31 |
| attack_3 f3 | x16–39 y10–31 | 24×22 | 8 | 31 |
| attack_3 f4 | x16–40 y10–31 | 25×22 | 8 | 31 |
| attack_3 f5 | x18–37 y8–31 | 20×24 | 8 | 31 |

- 所有帧最低点均为 **y31**，offset.y = −16（style-bible §1.20/§1.21）。
- attack_3 f2 可见框到 y1（举剑过顶），仍在画布内，符合「画布外必须全透明」（§1.17）。
- 每帧色数 8（palette 完整：`#181425 #3a4466 #3e2731 #5a6988 #733e39 #8b9bb4 #c28569 #ead4aa`），alpha 只有 0/255 两值。
- 可见框超过 style-bible §1.2 的 16×24 身体框是**预期**的：剑本来就画在 48 宽画布内，身体仍在 32 宽区间。

## 4. 后处理（本批新增第 8 步）

1. 解析 `.pxo`（Pixelorama 工程，zip）：`data.json` 给出 cel 的 `image_size` 与 `offset`，
   `image_data/frames/1/layer_1` 是**原始 RGBA 字节流**（本批 run 261×25、attack_3 215×31）。
2. 按 offset 把 cel 贴回 48×n × 32 画布（run 288×32、attack_3 240×32），得到用户保存的完整画面。
3. 与旧合成图逐像素比对，统计改动量（见 §1 表）。
4. 不做量化/缩放/填洞：色数 8、alpha 二值、脚底行都由用户保证。唯一的像素修改是**补 2 px 描边**：
   attack_3 f3 的 (124,21) 与 (123,26)（48 宽条带内的绝对坐标；第三帧内为 (28,21)/(27,26)）是深蓝
   `#3a4466` 且直接贴着透明像素，违反「所有不透明像素外缘必须是 `#181425` 描边」→ 改成描边色。
   这是为了让 `tools/check_palette.py --strict` 通过；用户导出的原始版本不做改动地留在 art_source。
5. 原样复制为资产并留一份到 `art_source/sprites/player/`（不裁不改）。
6. 生成 `.import`（uid 由 `ResourceUID.create_id()` 生成；dest_files 的哈希取 md5("res://<路径>")）。
7. 引擎内实播取证：`out/verify/accept_weapon.tscn` 的 `FLAT` 表把 run / attack_3 指向烘焙条带，
   `capture_flat()` 逐帧存图 `out/verify/flat_run_f1..f6.png`、`flat_attack_3_f1..f5.png`。

## 5. 人工实质修改说明

- 全部像素修改由**用户**在 Pixelorama 完成（剑的握点/朝向、attack_3 f3/f4 剑下压、f5/f6 与手部衔接处的补笔）。
- 我做的事：解码工程文件、还原画布、写资产与 `.import`、把验收场景切到烘焙路径、取证与文档；
  并把 attack_3 f3 的 2 px 深蓝改成描边色（见 §4 第 4 步），除此之外没有动用户的像素。
- 旧的分层文件 `player_run_sheet_6f_32x32.png`（32 宽身体）与 `weapon_player_run_sheet_6f_48x32.png`
  仍保留在仓库：前者仍被「body only」对照视图使用，后者已不再被场景加载，留作将来重做分层时的参考。

## 6. 验收

| 检查项 | run | attack_3 |
|---|---|---|
| 画布 | 288×32（6×48） | 240×32（5×48） |
| 脚底 | 全帧 y31 | 全帧 y31 |
| 色数 | 8/8/8/8/8/8 | 8/8/8/8/8 |
| alpha | 仅 0/255 | 仅 0/255 |
| `tools/check_palette.py --strict` | PASS | PASS |
| md5 | `24d259f61cc80b25cf6134e74c40aaa7` | `14c33d5874809ef4dd3238468098c4ce`（补描边后；用户原稿 `e205932075f8716f28527ba78d4b17d9`） |
| 引擎内实播 | `out/verify/flat_run_f1..f6.png` | `out/verify/flat_attack_3_f1..f5.png` |
| 用户验收 | 待确认 | 待确认 |

## 7. 迭代记录

| 版本 | 来源 | 问题 | 结论 |
|---|---|---|---|
| v8 | 程序生成握点表 | run 剑与手滑动、attack_2 f1 剑位置错、attack_3 f3 手剑不匹配 | 握点锁死到手 + 角度重算，进入 v8 表 |
| v9 | 程序生成 | attack_2 f3 与 attack_3 f1 剑位置不一致 | attack_2 f3 直接复用 attack_3 f1 参数（像素同源） |
| v10 | 用户 Pixelorama 手工调整 | 剑位置按美术意图重新摆放，剑跨到身体前面 | run / attack_3 改烘焙单层（方案 A），本文件入库 |

## 8. 附录 A｜十二问自检

1. 画布尺寸正确？是，288×32 / 240×32，等宽 48/帧（style-bible §6.5）。
2. 帧数与帧表一致？是，run 6、attack_3 5（GDD:636–637）。
3. fps 与帧表一致？是，10 / 8。
4. 脚底同一行？是，全部 y31。
5. 画布外全透明？是，alpha 只有 0/255 且在画布内。
6. 色数 ≤8？是，每帧 8。
7. 调色板一致？是，与 kit.py 的 8 色完全相同。
8. 有半透明？无。
9. 有烘焙白闪/刀光？无（刀光仍是独立 `fx_slash_3`）。
10. 武器是否独立精灵？**这两个状态豁免**，见 §2。
11. 是否改动场景/帧表/引擎脚本？没有动 `scenes/` 与 `project.godot`；只改 `out/verify/` 的验收场景。
12. 是否有 `.import` 与 uid？有。

## 9. AI 生成披露

身体与短剑的**基础像素**由 PixelLab（pixelart 系列模型）生成，链路见
`weapon_player_rusted_blade_sheets_48x32.md`、`player_run_sheet_6f_32x32.md`、`player_attack_3_sheet_5f_32x32.md`；
本批的剑位置与局部补笔为**人工编辑**（Pixelorama）。未经 PixelLab 二次生成。
商用条款沿用 PixelLab ToS（见 `docs/credits.md` §2）。

## 10. 交接

- 验收场景：`F6` 打开 `out/verify/accept_weapon.tscn`，LEFT/RIGHT 切到 run 或 attack_3。
  这两个状态标题行会显示 `sword=flat baked (user edit)`，T 键（切剑层）对它们无效。
- 游戏侧若要接 SpriteFrames（RK-022）：run / attack_3 直接用作 48 宽的单层动画，
  不要再叠 `weapon_player_run_sheet_6f_48x32.png` / `weapon_player_attack_3_sheet_5f_48x32.png`。
- 待办：`fx_slash_3` 的弧线是按「剑尖朝上前方」画的，attack_3 f3/f4 剑改成前下方后需要复核（未改）。