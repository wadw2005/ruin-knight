# RK-019 交接文档：残誓之王·奥德里克（Boss 43 帧 · 64×64 · 混合路线）

> 自包含交接。新对话只需读本文件 + `.github/copilot-instructions.md` + `docs/art_gen_pitfalls.md` §开工卡即可开工，不必回溯上一轮的对话。
> **本文件不含任何"待确认"项**：需要拍板的地方已在 2026-11-13 用弹窗向用户问完并锁定（见 §11）。开工时不要再问一遍，也不要留 TODO。
>
> **状态（2026-11-14）：已收尾**——43 帧（P0 27 + P1 16）全部交付并经用户验收通过，见 §13；本文档转为施工/验收存档，§12 的开场白仅作历史参考、不再执行。

## 1. 一句话目标与验收标准

**目标**：为 Boss「残誓之王·奥德里克」（Oathbroken King Aldric，GDD §5.1）产出 43 帧像素动画（P0 27 帧先做 + P1 16 帧），画布 64×64、身体 48×64，风格与既有敌人一致，并接进 Godot 的 SpriteFrames。

**验收**：

1. 8 套动画的帧数与 fps 与 `docs/GDD.md:653-660` 完全一致，**不多一帧不少一帧**；
2. 每帧 64×64，脚底贴 y=63，1 px `#181425` 外轮廓 4 连通闭合，颜色 ⊆ `docs/palette/endesga-32.hex`，alpha 只有 0/255；
3. 剑独立成层，阶段一视觉 ≥58 px、阶段二 74 px（判定 56→72，规则 4.8 要求视觉 ≥ 判定+2）；
4. 5 个角色剪影并排时 Boss 可辨（style-bible 规则 5.1，`docs/style-bible.md:228`）；
5. 帧条带 + 两个 `.tres` 能被场景加载（headless 验收场景 exit 0）；
6. 五条自检脚本 exit 0（§8）；
7. **不自行 `git commit`**（宪法 §7.6）。

## 2. 当前起点（已交付什么）

- 帧总账 `docs/backlog.md:232`：角色动画 **79 / 122**，待做 43 = Boss。玩家全套、苔甲卫、泣石像、苔鸦已入库。
- 地形瓦片与 FX：RK-018 已交付（16 块 Terrain 瓦片 + 8 张命名瓦片 + 3 件 FX），HEAD `578ec39`。
- 格式参照（**不改动**，只读）：
  - 敌人条带 `assets/sprites/enemies/mossguard/mossguard_idle_sheet_4f_32x32.png`（**实际 128×32**）；敌人目录前缀规则要求 `<目录名>_`；
  - 武器层 `assets/sprites/weapon/weapon_enemy_mossguard_idle_sheet_4f_96x32.png`（`weapon_` 前缀强制）。
- 工作区有 1 个未提交改动：`assets/tiles/temple/temple_tileset.tres`（uid 对齐，用户裁定保留，见 §10）。

## 3. 硬规格

### 3.1 帧表（锁死，`docs/GDD.md:653-660`）

| 动画 | 帧数 | fps | 循环 | 优先级 | 条带尺寸 | GDD 对应动作 |
| --- | --- | --- | --- | --- | --- | --- |
| idle | 4 | 6 | 是 | P0 | 256×64 | §5.4 站立呼吸 |
| walk | 4 | 8 | 是 | P0 | 256×64 | 移速 40（阶段二 52） |
| sweep | 5 | 10 | 否 | P0 | 320×64 | 低姿横扫：0.55 s 前摇 / 0.10 s 判定 / 56×14 px |
| stomp | 6 | 10 | 否 | P0 | 384×64 | 锈足践踏：0.55 / 0.12 / 48×24 + 双向震波 |
| leap | 4 | 12 | 否 | P0 | 256×64 | 王座跃击：0.70 屈膝 + 0.35 滞空 + 0.80 硬直 |
| throw | 4 | 10 | 否 | P0 | 256×64 | 碎冠投掷：0.60 前摇 / 抛物线 140 px/s |
| phase_shift | 8 | 6 | 否 | P1 | 512×64 | §5.3 跪地→拔剑→震地（1.60 s） |
| death | 8 | 6 | 否 | P1 | 512×64 | 8 帧死亡 |
| **合计** | **43** | | | | | P0 27 + P1 16 |

帧表之外**不许自加帧**。前摇时长不足的部分按规则 6.8 / 6.9（`docs/style-bible.md` §6.1）用**预警帧 hold + 颜色变化**表达，不加帧率。**实测定稿（2026-11-14 sweep 重做）**：5f@10 = 0.50 s，第 2 帧（满蓄力、整刃亮橙）hold **0.35 s**，前摇 0.10+0.45 = 0.55 s；阶段二 0.45 s → hold 0.25 s。完整时间轴与「橙色=可弹反」语义见 `docs/GDD.md` §5.2 对齐口径与 `docs/style-bible.md` §5.12 / §6.9。

### 3.2 几何与像素规则

| 项 | 规格 | 出处 |
| --- | --- | --- |
| 画布 | 64×64 固定（不可裁到 48×64） | style-bible:81 |
| 身体可见框 | 48×64，居中 x=8..55，脚底贴 y=63 | style-bible:81 |
| 锚点 / offset | 帧底中心；`offset.y = -32`（**负数**，别写成 +32） | style-bible:83 |
| 外轮廓 | 1 px `#181425`，4 连通闭合 | 规则 4.1（:215） |
| 色板 | ⊆ `docs/palette/endesga-32.hex`（32 色，文件里是裸 hex 无 #） | 宪法 §3 |
| alpha | 只有 0 / 255 | 规则 4.2 |
| 危险色 | `#e43b44` 只用于阶段二强调，占比 ≤5%；前摇亮橙用 `#f77622` / `#feae34` | :146 / :253 |
| 剑视觉长度 | 阶段一 ≥58 px（判定 56），阶段二 74 px（判定 72） | 规则 4.8（:222） |
| 碰撞盒 | 40×56（与 48×64 身体不同，帧内不画碰撞） | GDD §5.1 |

### 3.3 文件名（`out/rk018/audit_names.py` 会逐条校验）

- 身体：`assets/sprites/enemies/boss/boss_<anim>_sheet_<n>f_64x64.png`
  - 正则 `^(?P<base>.+)_sheet_(?P<n>\d+)f_(?P<w>\d+)x(?P<h>\d+)$` 校验 `n*w == 总宽`、`h == 实际高`、`W//n == w`。
  - **后缀写帧尺寸 64x64，不是条带宽度 256x64**。
- 剑层：`assets/sprites/weapon/weapon_enemy_boss_<anim>_sheet_<n>f_96x64.png`（`weapon_` 前缀强制；帧宽取 96，与苔甲卫 96×32 同口径；若构图确实要 128 宽，改名 `..._f_128x64` 即可）。
- 禁令：禁版本号 `v\d+`、`final`、`copy`、日期；全 snake_case。
- `.import`：用 `out/rk018/mkimport.py <相对路径>...`（dest 哈希 = `md5("res://"+相对路径)`；**已有 .import 默认 skip 防洗 uid**，要重写才加 `--force`）。

## 4. 技术方案（混合路线：身体 AI + 剑/FX 脚本）

### 4.1 身体 6 套（+P1 两套）：AI 生成 → 降采样

1. **生成分辨率 128×128**（身体最大边 64 的 2×），最近邻降到 64×64。理由：64×64 原生生成会把 1 px 关节位移量化成 0，两帧一模一样（art_gen_pitfalls 第 2 条高频翻车）。
2. **单方向**（面向右），朝左交给运行时 `flip_h`；每套一次性出整套 4–8 帧，**一帧不多**。
3. **先跑 idle 4 帧一套**验证体型/比例/轮廓，方向对了再批量开其余 5 套（整批报废几乎都是方向错）。
4. stomp 6 帧最长，若关节读数不清可单独提到 160×128 生成再降到 64×64。
5. 生成后统一后处理：最近邻降采样 → 量化到 endesga-32 → alpha 二值化 → 补 1 px `#181425` 外轮廓 → 脚底对齐 y=63 → 拼条带。

### 4.2 剑：脚本 0 gen

- `out/rk019/build_boss_sword.py`：按每帧的持械角度程序化画剑（柄 / 护手 / 剑身 / 锈斑），输出与身体同帧数、同 64 高的独立条带。
- 前摇帧把剑身整体换到 `#f77622`/`#feae34` 亮橙（规则 6.8 的"颜色变化"只改剑层，身体不动）。
- 视觉长度用像素尺量：阶段一条带量得 ≥58 px，阶段二 ≥74 px；不够就加长剑身。

### 4.3 王冠碎片 / 断旗落石 / 震波：脚本 0 gen

- 优先级最低，可与身体并行。投掷物可先复用 `assets/sprites/fx/` 现有 fx 家族；若要新增，命名 `fx_<name>_<w>x<h>.png` 并另开 prompts 记录。
- 落石虚影（26 px）与跃击落点虚影（48 px）是**纯几何**，脚本画框 + 半透明填充即可（alpha 规则对 FX 同样适用：0/255）。

### 4.4 接入 Godot

- `data/sprite_frames/boss_body_frames.tres`、`data/sprite_frames/boss_weapon_frames.tres`：`SpriteFrames` + `Animation`，每帧 `offset = Vector2(0, -32)`、`fps` 照帧表、循环照帧表。
- 写 tres 的坑：脚本 `ResourceSaver.save()` 会洗掉编辑器给的 uid，存盘前读旧文本、存后用 RegEx 把 `[gd_resource ... uid="..."]` 与 `[ext_resource ... uid="..."]` 贴回（RK-018 的 `out/rk018/make_tileset.gd` 里有现成实现 `_restore_uids` / `_fill_missing_uids`）。
- 新 PNG 的 `.ctex` 未生成时 `load()` 返回 null（`ERROR: Parse Error: [ext_resource] referenced non-existent resource`）：验收脚本用 `Image.load_from_file(ProjectSettings.globalize_path(path))` + `ImageTexture.create_from_image` 兜底，并在日志里写明 `source=code_fallback`；**不得手写 `.godot/`**（宪法 §8），用户开一次编辑器即补齐。

## 5. 分步计划（照此执行，不要自行扩大范围）

| 步 | 内容 | 完成判据 |
| --- | --- | --- |
| D1 | 试水一套：idle 4 帧 @128×128 生成 → 降采样 → 后处理 → 条带 | 64×64×4 条带进 `out/rk019/preview/`，4× 放大图可读 |
| D2 | 目检 D1：1× / 4× / 与苔甲卫并排 / 剪影测试 | 体型与既有敌人一致，脚底齐 y=63，轮廓闭合；不合就改，**这一套最多 2 轮** |
| D3 | walk / sweep / stomp / leap / throw 逐套生成（每套先 1 个作业） | 5 条条带，帧数照 §3.1 |
| D4 | 剑层 6 条（脚本）+ 亮橙前摇帧 | 剑长 58 px 达标，条带与身体对齐 |
| D5 | 两个 `.tres` + `out/verify/accept_rk019_boss.tscn` | 页 1 八套循环播放、页 2 单帧 4× 放大、页 3 五角色剪影并排；headless exit 0；有窗 3 张截图 |
| D6 | `art_source/prompts/boss_aldric_p0.md` | 开工六问 + 报废小节 + 6 个必填字段；`check_art_source.py --strict` exit 0 |
| D7 | `docs/credits.md` §1/§2/§3、`docs/backlog.md` 帧总账与 RK-019 完成行 | 五条自检全 exit 0 |

停损：**每套动画最多 2 轮报废；全部作业总量 ≤150 gen**；任一条件触线就停下问用户（§11-⑤）。

## 6. 关键路径与工具约定

- Python：`C:/Users/zhangxian/.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/python/python.exe`（numpy + Pillow 12）。
- **Godot 4.7.2 mono 必须走 `godot_*` 工具**，严禁用 pwsh 跑 `godot`（文件沙箱拦 `user://` 写 → signal 11 崩溃）。
- headless 验收：`godot_run_headless({project_path:"C:/Users/zhangxian/Documents/ruin-knight", scene:"out/verify/accept_rk019_boss.tscn", quit_after:6})`。
- 有窗截图四步：`godot_run_project` → `godot_command({command:"key_press", params:{key:"1"|"2"|"3"}})` → `godot_command({command:"screenshot"})` 取 base64 写盘 → `godot_stop_project({})`（两个工具都必须传参数对象，空参也会报 binding 错）。
- 验收脚本任何"找不到资源/图块"的分支**必须 `push_warning`**，不许静默 return（RK-018 踩过 `_draw_montage()` 静默跳过）。
- PixelLab MCP 工具在本会话**不可调用**（`tools.mcp__pixellab__get_balance is not a function`）：余额请用户自查；若生成作业确实调用失败，立刻报阻塞，不要凭猜编造图。
- PowerShell 不展开 glob、控制台 GBK：中文输出会乱码，看 exit code 为主。

## 7. 交付清单

- 6 条身体条带（256/256/320/384/256/256 ×64）+ 6 条剑层条带 + 各自 `.import`；
- `data/sprite_frames/boss_body_frames.tres`、`boss_weapon_frames.tres`；
- `out/verify/accept_rk019_boss.gd` / `.tscn` + 3 张截图；
- `art_source/prompts/boss_aldric_p0.md`；
- `docs/credits.md` §1/§2/§3 三行、`docs/backlog.md` 帧总账 79→106（P0 27）与 RK-019 完成行。

**不做**：P1 16 帧（另开一轮）、Boss 行为脚本 / 招式时序 / 场地与弹幕（属关卡与 actor 任务）、`project.godot` 改动、`data/anim_table.tres` 之外的数值表、灰盒关卡改造。

## 8. 自检（全部 exit 0 才算完成）

```bash
python tools/check_constitution.py
python tools/check_palette.py --strict      # 角色帧不豁免描边，缺 #181425 轮廓会 FAIL
python tools/check_art_source.py --strict   # 新记录须含六问 + 报废小节 + 6 字段
python out/rk018/check_imports.py           # 打印 checked N imports; mismatches: 0
python out/rk018/audit_names.py             # 打印 assets 通过 N，不通过 0
```

## 9. 禁令与停损

- 不加帧、不改 fps、不合并动画（帧表锁死）；
- 预览图只写 `out/rk019/preview/`，**不得进 `assets/`**（`check_palette` 会扫到）；
- 不改无关文件（玩家 / 敌人 / 瓦片 / FX 既有资产一律不动）；
- 存盘 `.tres` 必回填 uid，否则编辑器报警告；
- 拼贴/缩放只用最近邻，禁止双线性降采样（会引入半透明边）；
- 不自 `git commit`。

## 10. 当前未提交的改动（提交时注意）

```
 M assets/tiles/temple/temple_tileset.tres
```

用户 2026-11-13 裁定**保留**（m00953）：编辑器把图集 `ext_resource` 的 uid 从 `uid://1t8zzbnizei0m`（mkimport 合成值）改成实际导入分配值 `uid://dnssgx40l6ag1`，消除 `WARNING: ext_resource, invalid UID`。建议单独一条：

```
fix(tiles): temple_tileset 图集 ext_resource uid 对齐编辑器实际分配值
```

## 11. 已锁定的五项决策（2026-11-13 弹窗确认，**不要再问**）

| # | 决策点 | 选择 | 影响 |
| --- | --- | --- | --- |
| ① | 生成路线 | **混合**：身体 AI（`animate_image`）+ 剑 / 王冠碎片 / 落石 / 震波 脚本 0 gen | 全身重画受限于模型姿态质量；剑长与亮橙前摇完全可控 |
| ② | 范围批次 | **先 P0 27 帧**，P1 16 帧另开一轮 | 先用最少成本验证 64×64 新尺寸；P1 复用同一套流程 |
| ③ | 剑层 | **独立成层**（同苔甲卫锤层结构） | 前摇亮橙只改剑层、74 px 视觉不动身体，但需两套条带同步 |
| ④ | 生成画布 | **128×128 生成 → 最近邻降采样 64×64** | 关节位移 ≥1 px；色数与描边规则在降采样后统一修正 |
| ⑤ | 预算与停损 | **总量 ≤150 gen；每套动画最多 2 轮报废**，触线即停下问用户 | 8 套 × 1–2 作业的上限；不设"不计成本" |

未锁定的细节（体型细节、姿势幅度、锈蚀密度）**由执行方按 GDD §5 与 style-bible 自行决定**，不再逐条询问；有分歧以 GDD 数值与规则 4.x 为准。

## 12. 新对话开场白（直接粘贴）

> 读 `AGENTS.md`、`.github/copilot-instructions.md`、`docs/handoff_rk019_boss.md`、`docs/art_gen_pitfalls.md`。
> 按 §5 从 D1 开工：先只做 idle 4 帧（128×128 生成 → 最近邻降采样 64×64 → 量化 endesga-32 → 补 1 px `#181425` 轮廓 → 脚底贴 y=63 → 拼 `boss_idle_sheet_4f_64x64.png`），出 4× 预览与剪影对照图，自检后再往下。
> 全部决策已在 §11 锁定，不要重复询问；预算 ≤150 gen、每套最多 2 轮报废；不自行 commit。

## 13. 收尾记录（2026-11-14 用户验收通过）

| 项 | 结论 |
| --- | --- |
| 交付范围 | **43 / 43 帧**（P0 27 + P1 16）：身体 8 条 + 剑层 8 条；条带尺寸与 `docs/GDD.md:653-660` 逐项一致 |
| 帧表符合 | 帧数 4/4/5/6/4/4 + 8/8、fps 6/8/10/10/12/10 + 6/6、loop 仅 idle+walk；**未加帧、未改 fps** |
| 像素规则 | 每帧 64×64、可见框 x∈[8,55]、脚底 y=63、≤8 色 ⊆ endesga-32、alpha 仅 0/255、1 px `#181425` 描边零缺口 |
| 剑层 | 独立成层、192×64/帧；阶段一视觉 63.6–64.1 px（判定 56）、阶段二 63.6–75.9 px（判定 72） |
| 接入 | `data/sprite_frames/boss_{body,weapon}_frames.tres`（8 动画 / 43 region / 8 ext）；`AnimatedSprite2D` 用 `offset=(0,-32)`；`scenes/enemies/boss.tscn` 只是动画预览，**不是战斗场景** |
| 自检 | 六条全 exit 0：`check_constitution`、`check_palette --strict`（94 张 bad=0）、`check_art_source --strict`、`audit_names`（94/0）、`check_imports`（29/0）、`check_boss_imports`（16/16）；headless `body=8 weapon=8 silhouette=5 bad=0` |
| 验收 | **用户验收通过（2026-11-14）**：按原样通过、无返工 |
| 未采纳的可选项 | 刃根半宽 3.5→2.6（让握持更轻）；未做，不影响验收，后续想改属 0 gen 参数改动 |
| 路线偏离（已披露） | 身体帧为本地程序化绘制（**0 gen**），未走 §4.1 的 AI 降采样；P1 曾用 PixelLab 试作两轮 11.1 gen，四条作业全报废（见 `art_source/prompts/boss_aldric_p1.md`） |
| 存档 | `36ab328`（资产 + 记录）、`9d6e5bb`（规则文档 + 既有改动）；本文档随 `9d6e5bb` 入库 |
| 后续（不属本文件） | 战斗实现归 M5：`docs/backlog.md` RK-041（骨架/场地/阶段一 4 招）、RK-042（阶段切换）、RK-043（阶段二）、RK-044（权重）；横扫 0.55 s 前摇须由代码 hold 第 2 帧 **0.35 s**（style-bible §6.9 / GDD §5.2） |
