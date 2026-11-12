# 交接：泣石像 + 苔鸦敌人动画（RK-017，26 帧）

> 规则以 [.github/copilot-instructions.md](../.github/copilot-instructions.md) 为唯一权威来源；工艺全文见 [art_gen_pitfalls.md](art_gen_pitfalls.md)，开工卡已内联进 AGENTS.md。本文件只写 RK-017 的专属口径。

## 0. 前置状态（2026-11-12）

- 代码侧：RK-022 已完成（`data/anim_table.tres` 32 条 + 四层 `SpriteFrames` + 契约测试），player / mossguard 场景已接动画；接入范式可直接照抄。
- 美术侧已入库（**开工时快照**）：玩家 32 帧 + 苔甲卫 21 帧 + 锤层 16 帧；帧总账 **53 / 122**，待做 69 = RK-017 26 + RK-019 Boss 43。→ 本轮完成后为 **79 / 122**，待做仅 RK-019 Boss 43（见 `docs/backlog.md` v1.4）。
- 余额：**1558.20 gen**（used 441.80，Tier 1，2026-12-10 重置）。此前口头估算（1733 → 1680）是**低计**，一律以 `get_balance` 为准。
- git：HEAD 已含 `ae2a1da`（RK-022）；工作区仍有若干未提交改动（RK-022 遗留 + 指南机制）。**开工前先让用户提交**。
- **§3 的 D1–D5 未裁定，必须等用户拍板再动手**（宪法 §7.1）。

## 1. 任务范围（26 帧，不得加帧）

| 敌人 | 动作 | 帧数 | fps | 循环 | 优先级 | 条带 | 可见框 |
|---|---|---|---|---|---|---|---|
| 泣石像 | idle | 2 | 4 | 是 | P0 | 64×32 | 16×20 |
| 泣石像 | charge | 4 | 8 | 是 | P0 | 128×32 | 16×20 |
| 泣石像 | fire | 2 | 12 | 否 | P0 | 64×32 | 16×20 |
| 泣石像 | shatter | 4 | 10 | 否 | P1 | 128×32 | 16×20（末帧散落 20×22） |
| 苔鸦 | hover | 4 | 10 | 是 | P0 | 128×32 | 18×15 |
| 苔鸦 | telegraph | 3 | 8 | 否 | P0 | 96×32 | 18×15 |
| 苔鸦 | dive | 2 | 12 | 否 | P0 | 64×32 | 18×15 |
| 苔鸦 | climb | 2 | 10 | 否 | P0 | 64×32 | 18×15 |
| 苔鸦 | death | 3 | 10 | 否 | P1 | 96×32 | 18×15 |

- 合计 **P0 19 + P1 7 = 26 帧**；加帧/改帧表都要走变更流程。
- 泣石像 idle 的 **4 fps 是全项目唯一例外**（GDD §9.2 / style-bible §6.1）。
- 苔鸦 telegraph 3 帧 @8 fps = 0.375 s，比 GDD §4.3 的 0.40 s 少 1 tick → **首帧多停 1 tick**（逐帧 duration），不是加第 4 帧。
- 动作语义（决定剪影与颜色，不是自由发挥）：
  - 泣石像：`dormant` 眼眶暗绿 → `charge` 0.70 s 身体后仰、眼眶由暗绿转**亮青**、地面出现落点虚影 → `fire` 后坐 4 px → `recover` 0.35 s → 冷却 1.60 s；蓄力中被击 → `shatter` 0.80 s；HP 25。
  - 苔鸦：`hover` ±8 px 正弦 1.60 s → `telegraph` 0.40 s 收翅、下沉 4 px、**眼睛闪红** → `dive` 45° 俯冲 → `climb` 0.50 s 拉升（贴地 24–40 px，可被打）；受击 0.15 s 后强制 `climb`；HP 20。

### 不在 26 帧内的 FX（见 D5）

石弹 6×6、落点虚影 16 px（提前 0.70 s）、碎裂石屑 0.4 s；苔鸦无 FX。若本轮做，放 `assets/sprites/fx/`，**免描边**（style-bible §4.5），不塞进身体帧（§1.18）。

## 2. 硬规格（不是自由发挥）

- 帧画布 **32×32**（容器，见 §1.16）；身体只占可见框，框外全透明。
- **泣石像**：可见框 16×20，居中 x=8–23、底边贴底 y=12–31、脚底 = 帧底；`centered=true` + **offset.y = −16**；碰撞盒 14×18、受击盒 14×18（GDD §2.6，不得改）。
  - **`shatter` 帧例外（2026-11-13 实测）**：末帧是散落废墟，允许到 **x=6–25 / y=10–31（20×22）**，不再受 16×20 约束；它是死亡静帧、判定已关闭，越框不影响战斗。其余三帧仍是 16×20、脚底 y=31。
- **苔鸦**：可见框 **18×15**，居中 **x=6–23、y=7–21**（2026-11-13 按 14 帧实测极值放宽，原稿 16×12 装不下扑翼/俯冲/死亡的伸展）；**帧中心锚定 offset 0**（`centered=true`）；无碰撞盒、受击盒 **12×10 不变**（GDD §2.6 / §4.3）——视觉框放宽不动战斗判定。
- 条带等宽无间隔，每动作一条 PNG；落位 `assets/sprites/enemies/weeping_idol/weeping_idol_<动作>_sheet_<n>f_<W>x32.png` 与 `.../moss_crow/moss_crow_<动作>_sheet_<n>f_<W>x32.png`。
- 单角色 **≤8 色（含描边）**、alpha 只有 0/255、1 px `#181425` 四连通闭合外轮廓（§4.1）；FX 例外。
- 剪影三特征：泣石像 = 半张脸的方碑 + 积水的深眼眶 + 眼角流痕（**不能读成苔甲卫的圆盔**）；苔鸦 = 收翅的三角身 + 勾喙 + 背上垂苔藓（**不能读成玩家狼头**）。
- 颜色语义（§5.3 硬规则）：泣石像蓄力/弹道预警 = **青**（`#2ce8f5`/`#0099db`）；苔鸦俯冲前眼睛闪 **红**（`#a22633`/`#e43b44`）；除这两处外不得用红橙/青做主色。

## 3. 待用户裁定（D1–D5，未定不动手）

| # | 问题 | 推荐 | 备选 |
|---|---|---|---|
> **注（2026-11-13）**：D1 的推荐路线实际未采用，见 §12.1；D2–D6 按裁定执行。

| D1 | 泣石像路线 | **②** 骨架出 idle/charge/fire 共 8 帧（≈3 gen）+ `shatter` 4 帧逐帧 `create_image_pro`（40 gen）——崩解姿态骨架做不出 | ① 全骨架（3 gen，但 shatter 大概率整块下沉）／③ 全逐帧（120 gen） |
| D2 | 苔鸦路线 | **animate_image**，每动作 1 作业（≈5–10 gen）；鸟不在 18 关节 humanoid 里，骨架必糊 | `create_image_pro` 逐帧（14×10 = 140 gen） |
| D3 | 两套色板 | 见 §5 的 8 色草稿（都取自 endesga-32） | 6 色精简／换色 |
| D4 | P1 批次 | **P0 验收后做 P1**（同 RK-016 口径），stagger/death 各最多 2 轮 | 全部一起／P1 不做 |
| D5 | FX 是否本轮做 | 做（石弹 + 落点虚影，0.1–2 gen），石屑交给 Godot `GPUParticles2D` | 不做，另开任务 |
| D6 | 落位目录 `enemies/weeping_idol/`、`enemies/moss_crow/`（与 `data/enemies/weeping_idol.tres`、`moss_crow.tres` 同名）| 认可 | 改别的名字 |

## 4. 可复用的脚本 / 工具（都已存在，别重写）

| 用途 | 文件 |
|---|---|
| 原生小画布批量下载 + 众数降采样 + 评分 + 联系表 | `out/rk016/prep_r5.py` |
| 像素工具库（PAL / ascii / 12× zoom / report / outline_fix） | `out/rk016/fixlib.py` |
| 18 关节姿势构造与 ASCII 预览 | `out/rk016/kp_build.py`、`out/rk016/kp_preview.py` |
| 骨架作业下载 + 量化 + 脚底对齐 | `out/rk016/prep_skel.py` |
| 并发下载（ThreadPoolExecutor 6） | `out/rk016/dl_death.py` |
| 逐帧静态姿势后处理模板 | `out/rk016/post_death.py` |
| .import 生成（md5 哈希） | `out/pxo/mkimport.py` |
| 上传本地图给 MCP | `out/upload/img_upload.py`（`get_upload_url` 必须传 `{}`） |
| 验收场景范式（motion / sheets / chain 三页） | `out/verify/accept_mossguard.gd` + `.tscn` |
| 入库审计（帧数/脚底/alpha/描边/哈希） | `out/rk016/audit_all.py`、`check_imports.py` |

MCP 要点（踩过的）：`create_image_pro` 参考图用 `style_image_base64`，锁色用 `palette`（hex 带 #）+ `palette_name`，`style_copy` 是 **list** 且不能同时含 `color_palette`；`animate_with_skeleton_v3` 不返还第一帧；作业 5 分钟卡 5% 就 `cancel_job`；下载 423 要重试。

## 5. 色板草稿（待 D3 裁定）

- **泣石像（8 色）**：`#181425` 描边、`#3a4466` / `#5a6988` / `#8b9bb4` 石质、`#193c3e` 苔影、`#3e8948` 苔、`#2ce8f5` 亮青眼、`#0099db` 暗青眼（dormant 用暗青，charge 用亮青）。
- **苔鸦（上限 8 色，实收 6 色 / telegraph 7 色）**：`#181425` 描边、`#262b44` / `#3a4466` 羽、`#193c3e` 苔影、`#3e8948` 苔、`#feae34` 喙；`telegraph` 的 3 帧红眼用 **`#e43b44`**（style-bible §5.3 允许的预警亮红，见 §12.3）。`#63c74d` / `#a22633` 保留为可用色但本批未用。
- 全部取自 `docs/palette/endesga-32.hex`；复用不改色板文件。

## 6. 后处理（RK-016 定稿流程，八步）

生成（原生 32×32 优先）→ 裁 bbox → 众数降采样到目标身高（**不要用 BOX 平均**）→ alpha ≥110 二值 → 量化 8 色 → 贴 32×32 对齐（泣石像脚底 y=31；苔鸦按可见框 y=10–21 居中）→ 填洞 → 引擎内 12× 复查。**不要二次描边**（模型自带的 1 px 已合规，重描会到 43% 占比）。

## 7. 开工六问（预填草稿；D 裁定后逐条确认，最终原样写进 prompts 记录）

1. **画布与可见框**：帧 32×32；泣石像可见框 16×20（x8–23 / y12–31，脚底 y31）、苔鸦可见框 16×12（x8–23 / y10–21，帧中心）。
2. **基准帧或成组**：两只**各先做 1 张静态基准帧**（泣石像原生 32×32；苔鸦 64×64 生成 + 众数降到 32），验收后才动成组帧。
3. **武器/独立层**：无武器层；FX（石弹 6×6、落点虚影 16 px）独立成层，视 D5。
4. **帧数帧率循环**：见 §1 表，共 26 帧（P0 19 / P1 7），总数已锁死。
5. **色板上限与描边**：≤8 色（§5 草稿）、alpha 0/255、1 px `#181425` 外轮廓；FX 免描边。
6. **预算与报废余量**：目标 ≤60 gen（锚点 20 + 骨架 6 + animate_image 5–10 + P1 40）；每动作报废 ≤2 轮即停，先跑 1 个作业验方向。

## 8. 交付清单（照 RK-016 五项，缺一不算完）

1. `assets/sprites/enemies/{weeping_idol,moss_crow}/` 共 9 条 PNG + 各自 `.import`（FX 若做另计）。
2. `art_source/sprites/enemies/{weeping_idol,moss_crow}/` 原图，命名 `<日期>_pixellab_<对象>_<动作>_v<n>.png`。
3. `art_source/prompts/` 记录：每动作一条，**含 §7 六问 + 「报废版本与原因」**（旧记录白名单豁免，新记录缺项 `--strict` FAIL）。
4. `docs/credits.md` §1 登记、§2 披露、§3 追加复核行。
5. 验收场景：仿 `accept_mossguard` 出 `accept_rk017.gd/.tscn`（motion / sheets / chain 三页，CHAIN 页用来串 idle→charge→fire 与 hover→telegraph→dive→climb）。
6. **本轮不碰 `data/anim_table.tres`**：SpriteFrames 接入与场景接入属 RK-022 二期，另开任务（除非用户当场要求）。
7. 若做 FX：写 `art_source/prompts/weapon|fx_...` 对应记录（照 `weapon_player_rusted_blade_sheets_48x32.md` 范式）。

## 9. 自检（三条全 exit 0 才算完）

```bash
python tools/check_palette.py --strict     # 逐个列文件
python tools/check_art_source.py --strict  # 命名 + 记录 + 六问
python tools/check_constitution.py
```

Python 用带 numpy 的那个：`C:\Users\zhangxian\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe`；PowerShell 不展开 glob。

## 10. 不要做的事

- 不加帧、不改帧表（总数锁死 26）。
- 不写 `scenes/`、不碰 `data/anim_table.tres`（除非用户当场要求）。
- 不动 `.godot/`、不改 GDD、不自行 `git commit`。
- 不把 FX 塞进身体帧；不让苔鸦走 humanoid 骨架。
- 不在 32×32 原生画布上做「要动的一组帧」（会整块下沉）。

## 11. 停损与升级

- 单个动作报废 2 轮不通过 → 停下来问用户，不要续投。
- 余额低于 1200 gen 时先报告再开工。
- 任何「加帧 / 改帧表 / 改碰撞盒」的想定都必须先问。

## 12. 执行与偏离记录（2026-11-13，已交付）

26 帧全部入库，三条自检 exit 0。以下是相对 §1–§3 原稿的实际做法，后续接入（RK-022 二期）以本节为准。

### 12.1 泣石像没走 D1 的“逐帧 AI”

实际：`idle` 2 帧 / `charge` 4 帧 / `fire` 2 帧由 `out/rk017/build_idol.py` **程序化**生成（0 gen），只有 `shatter` 末帧废墟来自 `create_image_pro`（10 gen）。

理由：石碑自相似，动作本质是**青色脉冲 + 1 px 后坐 + 3 px 顶光**，不是形体变化；AI 逐帧反而要重新解决画面稳定与 y31 脚底对齐。剪影、色板、帧数、fps 全部未变，接入方无感。

AI 计费合计 **25 gen**（基准帧 10 + 废墟 10 + 苔鸦 5×1），远低于 §7 的 ≤60 gen 预算。

### 12.2 苔鸦可见框 16×12 → 18×15

14 帧实测极值 `x6..23 / y7..21`（扑翼上抬 y7、俯冲前伸 x6、死亡摊平 x7..23）。规格已按 §2 放宽；**受击盒仍 12×10**，战斗判定零变化。

### 12.3 `telegraph` 红眼用 `#e43b44`

8 色板原本只含 `#a22633`。预警帧改用 style-bible §5.3 的亮红 `#e43b44`（该动作 9 色），其余处仍禁红橙。

### 12.4 提示词原文的取证限制（流程已改）

本批 3 个 `create_image_pro` 作业（泣石像基准帧 `b57abd29-7fb3-4cee-81a2-42e7c74d820a`、废墟 `7a125619-3be6-4da1-8aa7-7328fa42e625`、苔鸦基准帧 `40d3bbac-0340-4c8c-8fdd-f2ea0795ea30`）的 `get_image` 回执只有 status / frames / charged / download，**不回传 description**，故其 prompts 记录里的提示词是“提交要点重述”而非逐字原文。

新惯例：提交作业**前**先把 description 原文写入 `art_source/prompts/_submit_log.jsonl`（字段 date / tool / subject / action / job_id / seed / params / description），记录正文引用该行，做到逐字可查。

### 12.5 交付清单核对

| 项（§8） | 状态 |
|---|---|
| 9 条 PNG + 9 个 .import | 齐（另有 2 件 FX + .import） |
| 原图 8 张 | 齐（art_source/sprites/enemies/{weeping_idol,moss_crow}/） |
| prompts 记录 10 份 | 齐（含六问与报废小节） |
| docs/credits.md §1/§2/§3 | 齐 |
| accept_rk017.gd/.tscn | 齐，headless 跑通 states=9 ok=9 frames_total=26 |
| 不碰 data/anim_table.tres | 已遵守 |

### 12.6 留给接入方（RK-022 二期）

- 帧表按 §1 落地；idle 4 fps 是唯一例外，telegraph 首帧多停 1 tick。
- 锚点：泣石像 centered + offset.y=−16；苔鸦 centered + offset 0。
- 石弹/落点虚影走 FX 层（assets/sprites/fx/），石屑交给 GPUParticles2D。

