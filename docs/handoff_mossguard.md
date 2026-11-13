# 交接：苔甲卫敌人动画（RK-016，21 帧）

> **状态：已归档（2026-11-12）。RK-016 收口于 `ebe67ee`，SpriteFrames 接入收口于 `ae2a1da`；本文仅作历史记录，不是当前任务说明。**
> 正文有三处已过期，读时自行替换：§0「代码工作尚未开始」→ RK-022 已完成，`scenes/player.tscn` 已接 SpriteFrames；§0「未提交改动 13 个」→ 已随 `d93b283` 提交；§0「余额 1733.40」→ 历史值，开工前必须 `get_balance` 复核。

> 本文件是给"新对话从零开工"用的独立上下文包。读本文 + 下列 4 份文件即可开工，**不要重读历史对话**。
> 必读：`docs/GDD.md` §2.6（:128-137 尺寸表）、§4.1（:208-240 苔甲卫行为与状态机）、:638-643（帧表）；
> `docs/style-bible.md` §1.2（:78 画布表）、§1.18-1.19（:89-90 武器独立）、§4.1（:215 描边）、§4.8（:222 视觉≥判定+2）、§5.1（:228 剪影）、§6.2（:270-275 帧表）、§9.2（:426-437 sweep 提示词）、§9.3（:439-446 后处理六步）。

## 0. 前置状态（2026-11-12）

- **代码工作尚未开始**：当前阶段只做美术资产。`scenes/player.tscn`、SpriteFrames 接入属 RK-022，**不要碰**。
- 玩家侧美术已收尾：11 个状态 32 帧全部入库并通过检查（含 RK-015 hurt/death、短剑武器层、run/attack_3 单层烘焙）。
- **未提交改动 13 个**（4 张武器 PNG、2 条烘焙条带、2 张 art_source 原图、2 份记录、credits 等）。开工前先让用户提交——按宪法 §7.6 代理不得自行 commit。本地存档点 `8304c02`、`4d02174`；仓库无 remote。
- PixelLab 余额：`generations_remaining: 1733.40`（Tier 1，2026-11-12 实测）。计费参考：`animate_with_skeleton_v3` 3 帧=2 gen、4–14 帧=3 gen、15 帧=4 gen；`create_image_pro` **10 gen/次**（返回 4 张候选）；`create_image_pro_flash` 长边 ≤96px=5 / 100–208=6 / 212–256=9 gen；`edit_image` 10 gen。开工前用 `get_balance` 复核。

## 1. 任务范围

21 帧 = P0 15 帧 + P1 6 帧，是总账 122 帧的一部分，**不得加帧**：

| 状态 | 帧数 | fps | 循环 | 优先级 | 条带宽度 |
| --- | --- | --- | --- | --- | --- |
| idle | 4 | 6 | 是 | P0 | 128×32 |
| walk | 6 | 10 | 是 | P0 | 192×32 |
| windup | 3 | 6 | 否 | P0 | 96×32 |
| sweep | 2 | 12 | 否 | P0 | 64×32 |
| stagger | 1 | — | 否 | P1 | 32×32 |
| death | 5 | 10 | 否 | P1 | 160×32 |

P1 六帧按 backlog 原文「可延后」，做不做由用户裁（见 §3 D2）。

## 2. 硬规格（不是自由发挥）

- **帧画布 32×32，身体可见框 24×24**，居中 x=4~27，脚底贴帧底（最低点 y=31，即高位 y=8）。`offset.y = -16`（style-bible:78；通式 §1.20 = 帧高/2 − 脚底行号，与玩家一致）。
- 条带等宽无间隔、帧数 × 32 宽，画布外全透明（§1.17、§6.5）。
- **锤子是独立精灵**（§1.18）：身体帧里不许出现超出身体的锤子。windup 的「锤头由灰变橙」`#b86f50 → #f77622`（§9.2:434）只作用在锤子层。
- **视觉锤宽 ≥ 判定盒 + 2 px**（§4.8）：sweep 判定盒 26×20，所以锤子视觉横扫范围 ≥ 28 px。
- **windup 时长靠 hold 补齐**：3f@6 = 0.50 s < GDD 0.55 s 前摇 → 末帧（锤头已橙）hold **0.05 s**，由代码做，不加帧、不改 fps（style-bible §6.3/§6.9）。锤头橙 = 可弹反的伤害体（§5.12），与 Boss 横扫同一套颜色语言。
- 剪影测试（§5.1）：填黑缩到 24×24 后，2 秒内能与玩家、Boss、泣石像、苔鸦区分开。苔甲卫特征 = 宽肩 + 垂手大锤 + 苔藓垂条。
- 不动的数据：碰撞盒 14×20、受击盒 16×22、锚点脚底中心（GDD:133）。**不要为了好看改判定**。

## 3. 开工前要先问用户的决策（本文未裁定，必须问）

- **D1 锤子怎么产出**
  - A（推荐）独立锤子条带，**程序化绘制**（照 `out/weapon/sword.py` 的做法，5–6 色、6 个角度、矢量），0 生成预算；windup 变色只改锤子层
  - B 烘进身体帧（需 style-bible §1.18 豁免）——玩家在 run/attack_3 上试过单层烘焙，代价是层分离与逐帧层级全放弃
- **D2 P1 的 6 帧（stagger 1 + death 5）同批做还是延后**
- **D3 身体 8 色子集**（提议）：`#181425` 描边 / `#3a4466` `#5a6988` `#8b9bb4` 铠甲与石肤 / `#193c3e` `#3e8948` `#63c74d` 苔藓与树根 / `#f77622` 眼部亮橙光（GDD:217 alert 亮橙）。锤子层另算（含 `#b86f50`）。
- **D4 生成路线**：A 先试骨架 `animate_with_skeleton_v3`（idle+walk 一次、windup+sweep 一次，约 6–9 gen）B 直接逐帧 `create_image_pro`（10 gen/帧，P0 15 帧 = 150 gen）

## 4. 可复用的脚本 / 工具（都已存在，别重写）

| 文件 | 用途 |
| --- | --- |
| `out/hurtdeath/post_lib.py` | 核心后处理函数：`downscale`(BOX + alpha≥110 二值化)、`quantize_to`(权重 0.30/0.59/0.11 最近邻到 8 色)、`fill_holes`(边界 BFS 填洞)、`place`(贴进 32×32 并对齐)、`edge_outline`(1 px 描边)。注意 import 它不要 import `post_hd.py`（后者有模块级副作用） |
| `out/hurtdeath/prep.py` | 骨架工具：`IDLE` 18 关节常量、`ORDER`/`Z` 关节名与遮挡顺序、`lerp`/`bbox`/`shift`/`conv`/`ascii_pose`（ASCII 预览姿势，画之前必看） |
| `out/hurtdeath/dl5_urls.py` | 下载 PixelLab 结果（urllib + User-Agent，HTTP 423 自动重试；帧 0 最慢要轮询） |
| `out/upload/img_upload.py` | 手工 multipart 上传（本机 curl schannel 报 SEC_E_NO_CREDENTIALS，Passthrough 用这个）+ 喂 `save_to_asset(target="gallery:new")` |
| `out/weapon/sword.py` + `gen_weapon.py` + `table.py` | 程序化武器的范式：`table.py` 存唯一真相（握点/角度），`sword.py` 画矢量剑，改画锤子从这里起步 |
| `out/rk015/genuid.gd` | `godot_run_headless --script` 生成 `uid://`（`ResourceUID.create_id()` + `id_to_text()`） |
| `out/pxo/mkimport.py` | 生成 `.import`：`[params]` 抄同目录 idle 的 `.import`，`dest_files` 哈希 = `md5("res://<路径>")` |
| `out/hurtdeath/zoom.py` | 12× 放大复查（验收前必看，32 px 下的糊块只有放大才看得见） |
| `out/verify/accept_weapon.gd/.tscn` | 预览/验收场景范式（逐帧 + 2× 放大 + 引导框 + 键位），敌人可照抄成 `accept_mossguard` |

## 5. 色板与后处理

- 单角色 ≤8 色（§2.9），全部取自 Endesga 32（`docs/palette/endesga-32.hex`），alpha 只有 0/255，外轮廓 1 px `#181425` 闭合。
- 后处理顺序（照 `player_baked_run_attack_3_sheets_48x32.md` 的八步）：生成 128×128 → 裁艺术 bbox → **BOX 缩放到目标身高**（不是固定 4×）→ alpha≥110 二值 → 量化到 8 色 → 贴进 32×32 并对齐脚底 → 填洞 → 重描 1 px 外轮廓 → 引擎内 12× 复查。

## 6. 生成与工艺的坑（RK-014/015 踩过，别重复）

- **32 px 下的骨架工具只会"整块下沉"**：终帧一旦接近水平、或相邻帧高度差 <3 px，降采样后就变成一坨肉堆（death v1–v5 全部因此被否）。姿势要靠**站立/屈身/跪的竖向量**拉开，不要靠横向铺开。
- **description 里绝对不要写披风/斗篷**：模型会画一大团覆盖腿部，32 px 下腿就没了。只写具体名词（铠甲、头盔、护腿、靴）。
- PixelLab 参数名易错：`create_image_pro` 的参考图是 `style_image_base64`（不是 `style_image`）；锁定色板用 `palette=["181425",...]` + `palette_name`；`create_image_pro_flash` 不接受 `n_directions`；参考图尺寸必须 ≤ 画布。
- pro 系列有卡在 5%、20 分钟不动的前例 → 超过 5 分钟就 `cancel_job`，别死等。
- 下载：urllib + User-Agent；HTTP 423 表示还在生成，sleep 重试；帧 0 往往最后才出。
- **Godot 一律走 `godot_*` 工具**，用 pwsh 起 `godot --headless` 会因沙箱拦 user:// 写入而 signal 11 崩溃。
- `godot_command eval` 里写多行 GDScript 局部变量会报 `Failed to compile GDScript (error 43)` → 先在 `.gd` 里加方法再 eval 调用；改 `.gd` 后必须 `godot_stop_project` + `godot_run_project` 重启才重载。
- 临时目录常被沙箱拒绝 → 一律写 `out/…`。
- Python 必须用带库那个：`C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`（有 numpy/Pillow）。`.py` 先落盘再执行，**不要** `python -c` 内联。
- PowerShell 不展开 glob → `check_palette.py` 要显式列文件，或用 `(Get-ChildItem ...)`。

## 7. 交付清单（照 RK-015 五项，缺一项不算完）

1. `assets/sprites/enemies/` 下 6 条 PNG（+ 各自的 `.import`；锤子条带放 `assets/sprites/weapon/` 或 `assets/sprites/enemies/`，与用户确认）
2. 原图留档 `art_source/sprites/enemies/mossguard/20261112_pixellab_mossguard_<动作>_v<n>.png`（不裁不改；命名正则 `^\d{8}_(?P<tool>[a-z][a-z0-9]*)_(?P<middle>[a-z][a-z0-9_]*)_v(\d+)$`，middle 必须以所在目录名 `mossguard_` 开头，否则 obj 与目录不符会失败）
3. `art_source/prompts/` 记录（六必填字段：入库文件名 / 生成日期 / 工具 / 模型 / 版本 / 种子 / 提示词 / 人工实质修改说明）
4. `docs/credits.md` 三处行：§1 素材登记、§2 AI 披露、§3 复核记录
5. 若做了锤子层，另写一条武器记录（照 `weapon_player_rusted_blade_sheets_48x32.md`）

## 8. 自检（三条全 exit 0 才算完）

```powershell
# 用带 numpy 的 python，且 PowerShell 不展开 glob
& "C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe" `
  tools/check_palette.py --strict assets/sprites/enemies/mossguard_idle_sheet_4f_32x32.png ...（逐个列全）
python tools/check_art_source.py --strict
python tools/check_constitution.py
```

- `check_palette.py --strict`：色 ⊆ Endesga 32、alpha 二值、1 px `#181425` 外轮廓无缺口、非空。
- `check_art_source.py --strict`：命名/日期/对象=目录；记录六字段非空非占位；**每张原图必须被某份 prompts 记录写到文件名**（否则 WARN 在 --strict 计失败）。
- `check_constitution.py`：宪法 8 项。

## 9. 不要做的事

- 不加帧、不改帧表（总账 122）；不顺手做 Boss（RK-019）、泣石像/苔鸦（RK-017）。
- 不写 `scenes/` 与 SpriteFrames、不写敌人 AI（RK-022 及之后）。
- 不动 `.godot/`；改 `project.godot` 前先提醒关编辑器。
- 不自行 `git commit` / `push`。
- 武器/FX 不塞进身体帧（除用户明确裁定豁免）。

## 10. 格式范本（照抄结构）

- 记录：`art_source/prompts/player_hurt_sheet_1f_32x32.md`（156 行，含骨架表/迭代表/验收表/附录 A 十二问/AI 披露）
- 记录（多帧 + 手工编辑 + 八步后处理）：`art_source/prompts/player_baked_run_attack_3_sheets_48x32.md`
- 武器记录：`art_source/prompts/weapon_player_rusted_blade_sheets_48x32.md`
- credits 行格式：`docs/credits.md` §1/§2/§3（玩家那 10 余行即范本）

> 本任务已实际完成（21 帧 + 战锤层入库），本文保留作流程与规格参照。开工前请连同 `docs/art_gen_pitfalls.md`（通用：像素动画资产生成的坑与效率）与 `docs/verify_scene.md`（验收场景）一起读。
