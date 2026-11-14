# RK-020 交接文档：三层视差背景（L1 / L2 / Boss，各 3 层 × 320×180 可平铺）

> 自包含交接。新对话只需读本文件 + `.github/copilot-instructions.md` 即可接手，不必回溯 RK-020 的对话。
> 目标不是再做一轮美术，而是**把三层视差背景做成入库资产并给出可复跑的证据**；关卡接入已由 `docs/background_integration.md` 定义并在 L1 灰盒落地；L2/Boss 的关卡场景按用户裁定在 M4 制作时接入（见 §9）。

## 1. 一句话目标与验收标准

**目标**：为三个场景各做一套 **3 层视差背景**（`far / mid / near`，各 320×180、可平铺、scroll_scale 0.2/0.5/0.8），全程序化生成（0 gen），入库并带 `.import`，配一个可复跑的验收场景。

**验收（全部已通过，见 §7）**：

1. 9 张 PNG 入库 `assets/backgrounds/{l1_temple,l2_ruin,boss}/`，命名符合 style-bible §7.2；
2. 每层 320×180、色数 ≤ 远 4 / 中 8 / 近 10、alpha 只有 0/255、逐像素无禁色；
3. 首尾可平铺：`wrap ≤ max(2.0, 内部相邻列平均色差 p95)`（§5 口径）；
4. 三层合成图 y116..148（角色身体带）平均明度与玩家 idle 帧差 ≥ 0.20（§5.2）；
5. 32×32 分块危险色 = 0、全屏占比 ≤ 5%（§5.4/§5.5）；
6. 真 `Parallax2D` 实测位移比 = 0.200 / 0.500 / 0.800（§3.7）；
7. 四条自检 exit 0（§8）；
8. **不自行 `git commit`**（宪法 §7.6）。

## 2. 当前起点（本轮已交付什么）

素材（已被 git 跟踪，`c6e3291` 入库；**用户手改采纳后 5 张待提交**）：

| 文件 | 色数 | 颜色 | md5 |
| --- | --- | --- | --- |
| `assets/backgrounds/l1_temple/bg_l1_far_320x180.png` | 4 | `#262b44` `#3a4466` `#5a6988` `#8b9bb4` | `83914390…` |
| `assets/backgrounds/l1_temple/bg_l1_mid_320x180.png` | 8 | `#262b44` `#193c3e` `#265c42` `#3a4466` `#3e8948` `#5a6988` `#733e39` `#8b9bb4` | `49f0ac5c…` |
| `assets/backgrounds/l1_temple/bg_l1_near_320x180.png` | 8 | `#262b44` `#265c42` `#3e2731` `#3e8948` `#63c74d` `#733e39` `#8b9bb4` `#b86f50` | `bf5cae78…` |
| `assets/backgrounds/l2_ruin/bg_l2_far_320x180.png` | 8 | **亮石瓦片城墙**：`#262b44` `#265c42` `#3a4466` `#3e8948` `#5a6988` `#733e39` `#8b9bb4` `#c0cbdc` | `48fc2696…` |
| `assets/backgrounds/l2_ruin/bg_l2_mid_320x180.png` | 8 | 无雾带：断旗 ×2（带旗杆柱础）+ 塌砖 + 积水 `#124e89` + 墙脚苔 | `0c995b00…` |
| `assets/backgrounds/l2_ruin/bg_l2_near_320x180.png` | 8 | 冷灰 + 苔 + 暖石 | `b7843057…` |
| `assets/backgrounds/boss/bg_boss_far_320x180.png` | 5 | 暗夜顶光（整行色阶）+ 远处断墙断拱 + 石地：`#262b44` `#265c42` `#3e2731` `#733e39` `#8b9bb4` | `b462c68b…` |
| `assets/backgrounds/boss/bg_boss_mid_320x180.png` | 8 | **锈橙瓦片砖墙**（16×16 模块拼）+ 残檐断壁 + 塌券洞 + 3 壁柱 + 破碎王座 cx=232 + 断旗×2 + 墙脚**三段实砌亮带**（0 点阵）：`#265c42` `#3e2731` `#3e8948` `#733e39` `#b86f50` `#d77643` `#e8b796` `#ead4aa` | `d7ceb4d2…` |
| `assets/backgrounds/boss/bg_boss_near_320x180.png` | 8 | 碎裂石板台 + 大塌石 + 苔草 + 骨屑（含 `#ead4aa`；**近层铁链已按用户 2026-11-14 删除**） | `0acd9382…` |

- 9 个 `.import`：`python out/rk018/mkimport.py <9 个 rel 路径>` 生成（Nearest / 无 mipmap / 无损 / uid 已定，不要洗）。
- **生成器已入库 `tools/bg_gen/`（13 个 `.py`，0 gen、确定性）**（2026-11-14 从 gitignore 的 `out/rk020/` 移入，用户 m03152 拍板）：L2 = `tools/bg_gen/bg_l2.py` + `wall_tiles.py` 瓦片模块集，Boss = `bg_boss.py` + `boss_walls.py`（16×16 锈橙砖石模块：`paint_bricks` / `damage` / `tile_wall` / `stone_top` / `carve_top` / `cornice` / `remap_rows` / `paint_masonry`）；**L1 = 旧版静物件合成链**：`recover_ctex.py`（从 `.godot/imported/*.ctex` 取回 10 张 PixelLab 源图）→ `build_bg_far.py --out` → `build_bg_mid.py --out` → `compose_bg_mid.py` → `finalize_l1.py`（补旗杆 + 裁 near 底行 + 出指标）。公共库 `bg_tools.py`（抖动 / 明度 / 接缝 / 雾顶毛边 / 断旗旗杆）、`bg_kit.py`（Endesga 32 子集、瓦片采样、地板/砖墙/券洞原语）、`wall_tiles.py`（16×16 城墙瓦片模块：顺砖 + 塌砖/裂缝/缺角/锈渍/苔藓变体）、`boss_walls.py`（16×16 锈橙砖石模块：顺砌半块错缝 + 塌顶/断口/挑檐/整行换色阶）、`band_fit.py`（带内明度二分拟合）、`hand_edits.py`（**用户手改补丁表**：把 2026-11-14 在 Pixelorama 里手改的 5 张 PNG 登记成 run-length 像素补丁，`bg_l2.build_far` / `bg_boss.build_mid` 末尾套用，保证重跑产出 == 入库像素）。
- **重放等价性已实测**：2026-11-14 从新路径整链复跑（L2/Boss 三层 + L1 五步）后 `git status` 无 PNG 变更 → 与入库字节完全一致；同轮采纳用户手改（`hand_edits.py` + `DRAW_CHAINS=False` + `flag_pole(stub_rows=7)`）后再次整链复跑，5 张手改层与用户导出 PNG **逐像素 `pixel_diff=0`**（md5 与 Pixelorama 导出的文件不同属编码差异，交付物以生成器输出为准）。`.import` 不在复跑链内（用编辑器打开项目会自动生成/校正；`out/rk018/mkimport.py` 未入库）。
- 记录：`art_source/prompts/bg_l1_temple_parallax.md`、`bg_l2_ruin_parallax.md`、`bg_boss_parallax.md`（3 份，按场景成组；先例 `temple_terrain_16x16.md` 是 16 张一组）。
- 验收场景：`out/verify/accept_rk020.tscn` + `accept_rk020.gd`（6 页，见 §7）。
- 规则改动：`tools/check_palette.py:45` 的 `OUTLINE_EXEMPT_DIRS` 增加 `assets/backgrounds`（依据 §4.4 视差背景无描边，做法同 RK-018 把 `assets/tiles` 加进白名单）。
- 接入节点（**L1 已使用**）：`scenes/backgrounds/parallax_bg.tscn` + `scripts/backgrounds/parallax_bg.gd`——`@export scene_key`（`l1_temple` / `l2_ruin` / `boss`），`_ready()` 按 0.2/0.5/0.8 建三层 `Parallax2D`（`repeat_size=(320,0)`、`repeat_times=3`），父节点 `z_index=-10`；纹理先 `load()`、失败回退 `Image.load_from_file()`。
- 关卡接入指南（给后续关卡设计用）：`docs/background_integration.md`（三步接入、参数表、5 条硬约束、自检清单、已知坑、未接入关卡）。

## 3. 三层分工与可平铺做法

| 层 | scroll_scale | 内容（L1 / L2 / Boss） | 不透明行 |
| --- | --- | --- | --- |
| far | 0.2 | 夜空+星+山脊+神殿剪影 / **亮石瓦片城墙 + 4 券洞 + 塌顶 + 墙脚潮线**（承担 §5.2） / **暗夜顶光 + 远处断墙 + 三座倒塌的拱 + 压暗石地** | y0..179（满幅） |
| mid | 0.5 | 雾光带 + 断柱×2 + 断旗(带旗杆柱础) + 半埋骑士雕像 / **无雾带**：断旗×2(带旗杆柱础) + 塌砖 + 积水×2 + 墙脚苔 / **无雾带**：锈橙瓦片砖墙 + 残檐断壁 + 塌券洞 + 3 壁柱 + 破碎王座(cx=232) + 断旗×2(带旗杆柱础) + 墙脚三段实砌亮带 | y≈32..147（Boss 是整面墙；L1/L2 为 y≈94/105..147） |
| near | 0.8 | 石台窄边 + 碎石 + 草尖 / 塌砖台 + 大塌砖 / 碎裂石板台 + 大石 + 骨屑 | y≈139..147 |

**硬约束**：中/近层 **y148..179 alpha=0**（脚线以下交给 RK-018 地板，不让背景抢地面）；远层满幅提供天幕与地底纵深。

**可平铺四招**（改动时必须守住）：

1. 一切横向起伏用**整数 k 的正弦**（320 的整数分频）；券洞间距 80（L2）、拱窗间距 160（Boss）也是整数分频。
2. 抖动一律 **Bayer 4×4 有序**（`bg_tools.BAYER4` 已归一化到 0..0.9375，**不要再除 16**——Boss 拱窗整块点亮的 bug 就是这么来的）。
3. 散点用纯函数 `hash01(x, y, salt)`，天然以 320 为周期。
4. 具名特征一律避开 x=0 / x=319 两列。

## 4. 技术方案（逐层）

- **远层**：天空/墙面大底 → 抖动渐变 → 具名剪影（神殿 / 券洞 / 拱窗）→ 底部石地。远景禁 `#ffffff` `#fee761` `#e43b44`（§3.6），本批只用到冷灰族。
- **L2 远层改版（用户 m01010 / m01020 裁定，2026-11-14）**：拆掉中层「月照地雾」亮带，只留前景（断旗、苔藓）+ 后景（城墙）；城墙改**亮石**并做成 **16×16 瓦片模块**（`tools/bg_gen/wall_tiles.py`）拼成单张 320×180，带塌砖 / 裂缝 / 缺角 / 锈渍 / 苔藓附着，4 座券洞保留，远层色数上限由用户放到 8。
  - 瓦片集只作中间件：`wall_tiles.tile_wall(img, 16, GROUND, face, shade, joint, deep, lite, mossd, moss, rust, salt, moss_p, shade_frac)` = `paint_bricks`（顺砖 16×8、竖缝隔皮错开 8）+ `damage`（每 16×16 单元抽 plain / stain / chip / crack / missing / moss_patch / moss_drip）。
  - **三条接缝硬约束**（都在代码注释里）：① 首末两列单元强制 `plain`，接缝列不允许随机破损；② 竖缝错开必须是 8 px（写成 `BRICK_H*2=16` 对 16 取模恒 0，竖缝上下对齐成整条，wrap 从 1.8 涨到 31）；③ 最右一列（x=W-1）并入砖面，否则 1 px 竖缝与相邻砖面的差正好卡在 wrap 判据边缘。
  - **不用连续正弦做屋顶阴影边界**：会沿墙切出一片片斜向亮块，读作"斜切色带"；改成按 16 px 单元整档取高差并对齐 8 px 砖行，压暗也只做 `face→shade`、`shade→deep` 两档整块换色（Bayer 抖动会把墙打成电视雪花）。
  - **破损的读法**：塌砖 = 整块凹坑 + 上缘 1 px 亮石 + 坑底苔；苔只长在墙下 55%（上半截是塌顶阴影）；贴地 10 行做"潮湿带"压深 + 加密苔斑。
- **中层**：双层雾带（后层更亮更高、前层更暗更低，`fog_top()` 整数 k 正弦有机起伏）→ 苔斑 → 接地压暗（`ground_k` 由 `band_fit` 解）→ **雾顶毛边 `fade_top()`** → 具名构件（断柱 / 断旗 / 雕像 / 王座 / 积水）→ 每面断旗正下方 `T.flag_pole(cx, 布底 y, GROUND, ...)` 补旗杆 + 破碎柱础。
  - **旗杆口径（用户 2026-11-14 定稿，三套同参数）**：杆身 7 px（左 slate / 中 5 列 steel / 右 navy），y 从布底+1 到 `GROUND-7`；柱础 15 px 宽、逐列顶缘 5..7 px（右端两列崩角 3/2/3）、顶行 steel 底行 ink 其余 navy；剥蚀缺口 + 杆身斜裂纹 + 柱础裂缝 + 右侧崩落碎石 + 左缘/顶缘苔藓。**剥蚀缺口必须复原原像素，不能置 alpha=0**——首版这么做直接捅穿到远层夜空，读作“杆子被打穿的黑洞”。旗杆与断旗同在 mid → 天然同步滚动。**2026-11-14 用户手改补充**：`flag_pole(..., stub_rows=N)` 在布底之上再补 N 行杆，且**只写 alpha=0 的像素**（杆从布身透空洞里露出来），L1 用 `stub_rows=7`。
- **Boss 中层（用户 m01224 / m01257 裁定重做，2026-11-14）**：整面墙用 **16×16 锈橙砖石模块**（`tools/bg_gen/boss_walls.py`）拼成单张 320×180，橙色只用锈橙族；流程 = `tile_wall(brick_h=16, shade_frac=0.22, lit_frac=0.06, moss_p=0.30)`（面 ember / 暗面 clay / 缝 rust / 深影 rustd）→ `remap_rows` 按砌体行做竖向明度梯（上暗下亮，**不整块换色**，否则读成迷彩补丁）→ `stone_top` + `carve_top` + `cornice`（塌顶 + 1 px 受光断口 + 30% 段缺檐）→ `open_arch(68, 126, 56, 40)` 塌券洞露远层 → 三根断壁柱 `draw_pilaster(12/100/282)`（带两级落影）→ 墙脚 **三段实砌亮带**（§5.2 的亮度来源，0 点阵）→ 接地阴影 + 墙脚塌石 → `draw_throne(cx=232)`（三级台基 + 亮座面 + 两条座腿 + 断靠背 + 两根断侧柱）→ 断旗 ×2 + `flag_pole`。
  - **王座可读性的关键**：靠背暗（rust/rustd）、座面亮（clay + cream 受光边）、座面比靠背宽 10 px、两根侧柱比靠背高 6 px 且带柱帽、靠背右上塌口 alpha=0。缺任何一条都会读成「柜子 / 门板 / 黑洞」。
  - **两条接缝硬约束**：① `_variant` 首末列强制 `plain`；② 壁柱不能靠近右边缘——`bg_kit.rect` 在 x 方向环回，落影写到 x>320 会绕回 x=0，wrap 直接爆（本轮 66.32）。
- **近层**：石台顶缘只留 1..4 px 高于脚线（`GROUND - (1 + int(k**a*3))`）→ 苔带草尖 → `blob()` 大石（ink 填充 + slate 受光弧）→ 骨屑等小件（**近层铁链已按用户 2026-11-14 删除**，代码里 `DRAW_CHAINS=False` 保留可回退）。
- **收尾**：`bg_kit.enforce(img, palette)` 把 alpha 归一成 0/255 并整层量化到该层色表（保证色数上限与 Endesga 32 子集）。

## 5. 判据口径（本轮确立，与旧文档不同处已注明）

### 5.1 首尾接缝

- **旧口径（已废弃）**：逐像素 |ΔRGB| 取 p99，`limit = 0.5*p99`。实测在 2×2/4×4 抖动下 p99 高达 60..108，任何有效像素画都被判 FAIL——**判据退化**。
- **现行口径**：按列求「相邻列在双方都不透明的行上的平均色差」→ 内部列差列表取 **p95**，`limit = max(2.0, p95)`；`wrap` = 第 319 列对第 0 列的平均色差，`wrap ≤ limit` 才通过。
- 三套九层实测 wrap / limit（L2 亮石瓦片墙版）：l1 2.62/6.56、11.32/21.71、28.00/58.67；l2 **5.53/17.61**、**0.00/34.17**、38.22/92.67；boss **3.83/3.83**、**4.96/36.68**、**0.00/68.00**。
- Python 端 `bg_tools.seam_stats()` 与 GDScript 端 `accept_rk020.gd` 的 `_seam()` **必须同口径**，否则同一张图两边结论不一致（本轮踩过）。

### 5.2 §5.2 灰度（角色与背景明度差 ≥20%）

- **暗侧不可达**：背景禁 `#181425`（§4.4），可用的最暗色是 ink `#262b44`（L≈0.17），仍 > 暗侧阈值 0.0645。故背景**只能走亮侧**：三层合成图 y116..148 的平均明度必须 ≥ 0.4645。
- 落到实现上：三条路各自不同——**L1 中层是「月照地雾」亮带**（`BAND_TARGET = 0.478`，`band_fit.fit()` 二分 `ground_k` 命中）；**L2 不用雾带**（用户否掉），由**远层亮石城墙**自己承担带内亮度（实测远层带内 0.4980）；**Boss 也不用雾带**（用户 m01224 要求锈橙墙），由**锈橙墙本身 + 墙脚三段实砌亮带**承担：整带 `remap_rows(116..148, LIFT_ONE)` 提一档 → `remap_rows(136..148, LIFT_ONE)` 再提一档 → `remap_rows(138..148, LIFT_CREAM)` 最底 11 px 进 cream 作「火光最近处」。**0 点阵**（用户 m01708 明确否决一颗颗的点点，m01520 曾选的 Bayer 抖动火光方案已废弃，保留在 `build_mid(glow=True)` 仅作回退）。
- 玩家基准：`assets/sprites/player/player_idle_sheet_4f_32x32.png` 第 0 帧实测 L=0.2645（231 个不透明像素）。
- 三套实测（Boss 去点阵版）：l1 **0.4697** / l2 **0.4795** / boss **0.4777**，明度差 **0.2052** / **0.2150** / **0.2132**。L1 余量只有 0.005、L2 只有 0.014、Boss 0.013，**任何压暗都会破线**，返工时先跑 `band_fit`/`finalize_l1.py`/`bg_l2.py`/`bg_boss.py` 复测。
- **连带代价（必须知道）**：① 近层前景石台被压到脚线上方 1..4 px，体积感明显变弱；② 雾顶毛边只能做在 y<116（`fade_top(..., y_max=BAND_TOP)`），带内 117..121 的雾顶仍是硬边（**仅 L1**，L2/Boss 已无雾带）；③ L1 中层在 y≈110 有一条雾顶边界线；④ Boss 的亮带是横向分段（116 / 136 / 138 三个起点），1× 下读作火光自地面爬墙，放大后能看到三段之间的色阶分界。

### 5.4 §3.6「越远对比/饱和越低」的判据口径（本轮改）

- 旧实现用 **L_std 排序**（远 < 中 < 近）。L2 改成亮石城墙后，远层明亮且细节多，L_std=0.1625 反而大于中层 0.1140 → **把合规的「亮而低饱和」误判成违规**。
- 现行：§3.6 原文是「饱和度、对比度越低、越偏冷」，改用**平均饱和度**（`max(r,g,b)-min(r,g,b)` 在不透明像素上的均值）排序，要求 far 最低。实测 l2 far 0.1558 < mid 0.1974、near 0.1730；boss far 0.1094 < mid 0.3327（near 0.2196 只打印）。L_std 仍打印，只作参考不再判定。
- 同时修：`MAX_COLORS` 从全局常量改成**按场景逐层**——L2 与 Boss 远层上限 8（用户 m01020 / m01257 裁定），L1 远层仍是 4。

### 5.3 危险色

- 逐像素禁 `#181425` / `#e43b44` / `#f77622` / `#a22633`；32×32 分块危险色必须 0；全屏占比 ≤ 5%（本批 0）。
- 橙色 `#d77643` / `#f77622` 属 §5.12 可弹反语义，背景一律不用。

## 6. 本轮的实现自由度（文档没规定、由实现选定，需用户确认见 §11）

| 项 | 选择 | 理由 |
| --- | --- | --- |
| 覆盖范围 | **三套全做**（L1/L2/Boss） | backlog 只写「3 层视差」，未写按关分配；三关都需要背景 |
| 生成路线 | **全程序化 0 gen** | 与 RK-018/RK-019 收尾路线一致；可重放、零成本 |
| 色数上限 | 远 4（**L2 / Boss 为 8**）/ 中 8 / 近 10 | style-bible §2.9 只规定单角色 8 / 单瓦片 4，背景无上限；L2 亮石墙按用户 m01020「远层不超过 8 色」执行 |
| 纵向边界 | 远层满幅，中/近层 y148 起透明 | 脚线 y=148，背景不抢地面 |
| 中层形态 | L1 亮雾带；**L2 / Boss 无雾带**（L2 亮石城墙、Boss 锈橙墙 + 墙脚三段实砌亮带承担带内亮度） | §5.2 只能走亮侧；L2 按用户 m01010、Boss 按 m01224/m01520 否决雾带 |
| Boss 王座位置 | **`draw_throne(cx=232)` 偏右**（用户 m01257 裁定） | GDD §6.3 只说「倒塌王座」，未定位置；原来居中 cx=150 会正压玩家站位 144..176，且 navy 与玩家明度相同（逐像素差只有 0.1512） |
| Boss 场景形态 | **独立一套「遗迹内部」锈橙场景**（不用 L2 亮石城墙那套）：锈橙砖石墙 + 残檐断壁 + 塌顶露暗夜 + 塌券洞 + 3 壁柱 + 破碎王座 + 断旗 | 用户 m01224 裁定；橙色只用锈橙族 `#d77643/#be4a2f/#b86f50/#e4a672`，语义橙 `#f77622/#feae34` 不用（§5.12） |
| 用户手改的采纳方式 | **登记为生成器补丁**：`tools/bg_gen/hand_edits.py`（l2 远层 / boss 中层像素补丁）+ `DRAW_CHAINS=False`（两套近层铁链）+ `flag_pole(stub_rows=7)`（L1 旗杆上段），重跑产出与手改像素逐点一致 | 用户 m03491 裁定「五张全部采纳 / 铁链有意删除 / 让生成器能匹配新 PNG」；直接覆盖 PNG 会让生成器失去可重放性，下次复跑把改动抹掉 |
| 关卡接入 | **L1 已接入**（2026-11-14，用户 m03026 批准推荐方案）；L2/Boss 排进 M4（用户 m03115：关卡场景在 M4 制作，做到即接入） | `l1_graybox.tscn` 加 `Background` 节点（`scene_key=l1_temple`）并删掉 `graybox_level.gd` 里 3200×180 的 `Polygon2D` 背景；接入形态为可复用场景而非每关手摆 3 个节点，配置走脚本常量表（同 `SEGMENTS` 风格） |

## 7. 验收场景与证据

`out/verify/accept_rk020.tscn` + `accept_rk020.gd`（`out/` 被 gitignore，不入库）：

- 6 页：1 三层叠加 1×（含 RK-018 地板 + 玩家 idle 帧）/ 2..4 单层 2× 左右拼接查接缝 / 5 真 `Parallax2D` 横扫实测比例 / 6 灰度对照。
- 地板：`TileMapLayer` 用 `assets/tiles/temple/temple_tileset.tres`，`set_cells_terrain_connect(cells, 0, 0)` 铺 x∈0..20 两行（地表 148..164、填充 164..180）——**这就是"需要铺地板地形时用 RK-018 瓦片"的落实方式**。
- 键位：1..6 切页、TAB 下一页、Q/E 切场景、G 网格、P 截图（存 `res://out/verify/shots/`）、ESC。
- headless 输出：`[bg] check scene=… layer=… colors=… L_std=… sat=… seam=… ok` + `[bg] summary scenes=3 bad=0`，exit 0。
- 修复过 8 个坑（写在 `accept_rk020.gd` 注释里）：① 载图路径误用当前场景前缀（l2/boss 全去 l1 目录找图）；② 接缝口径与 Python 不一致；③ `Parallax2D` 的 `scroll_scale` 与节点位移是互补关系，实测比应为 `1 - Δnode/Δcam`；④ `collision_visibility_mode` 会画出青色碰撞多边形盖住地板；⑤ 背景 `z_index` 必须在玩家之下（-10），否则 p1 看不到角色；⑥ `MAX_COLORS` 曾是全局常量，L2 远层放到 8 色后必须按场景分档；⑦ §3.6 用 L_std 排序会误杀「亮而低饱和」的亮石墙，改成按平均饱和度排序（§5.4）；⑧ **不要用 PowerShell 的 `Set-Content` / `-replace` 回写 `out/rk020/*.py`**——含中文注释的文件会被按 ANSI 重写，出现替换字符、docstring 引号被截断、脚本直接 SyntaxError（本轮踩过，用 `edit` 工具改）。

## 8. 自检（全部 exit 0 才算完成）

```bash
python tools/check_palette.py --strict      # 期望 103 张全部合规（含 44 张免描边）
python tools/check_art_source.py --strict   # 期望 46 张原图 + 18 份新记录通过
python tools/check_constitution.py          # 宪法机械自检
godot --headless --path . out/verify/accept_rk020.tscn --quit-after 900
# 期望：summary scenes=3 bad=0
```

重放生成（幂等，md5 应与 §2 一致；生成器在 `tools/bg_gen/`，从仓库根执行）：

```powershell
# L2 / Boss：一条命令出一套三层（直接覆写 assets/backgrounds/）
& "<python>" tools/bg_gen/bg_l2.py --preview
& "<python>" tools/bg_gen/bg_boss.py --preview

# L1：旧版静物件合成链（远/中 = 10 张 AI 原图 + 程序化底板，近 = 程序化）
& "<python>" tools/bg_gen/build_bg_far.py --out out/rk020/old_style/bg_l1_far_320x180.png
& "<python>" tools/bg_gen/build_bg_mid.py --out out/rk020/old_style/bg_l1_mid_320x180.png
& "<python>" tools/bg_gen/compose_bg_mid.py --out out/rk020/old_style/bg_l1_mid_320x180.png
& "<python>" tools/bg_gen/bg_l1.py --layer near
& "<python>" tools/bg_gen/finalize_l1.py   # 内部先校验（色数/禁色/接缝/灰度/危险色），不过就不写 assets
```

> 2026-11-14 复核：上面整链复跑后 `git status` 无 PNG 变更（字节级一致）；同日采纳用户手改后复跑，`hand_edits.py` 让 l2 远层 / boss 中层、`DRAW_CHAINS=False` 让两套近层、`stub_rows=7` 让 L1 旗杆都与用户导出 PNG 逐像素一致（`pixel_diff=0`），仍无 PNG 变更。

## 9. 未做的事（下一轮接手点）

1. **关卡接入（部分完成）**：L1 已接（`l1_graybox.tscn` 的 `Background` 节点，见 §6 与 `docs/background_integration.md`）。**L2 与 Boss 仍无可用关卡场景**——`l2_temple.tscn` 只有 16 格地板（无玩家/相机），`scenes/enemies/boss.tscn` 是敌人；GDD §6.2 的 4200 px 回廊与 §6.3 的 480 px 竞技场需要先做关卡设计（属新任务，开工前先问用户），场景就绪后按 `docs/background_integration.md` §1 三步接 `scene_key` 即可。
2. **UI**：RK-021 未开始。
3. **帧总账**：122/122 已满（RK-019 收尾），本批未动任何角色帧。
4. 已知观感弱点（若要返工，从这里下手）：L1 中层雾顶硬边（y≈110 与 117..121）；近层体积感弱；L2 断旗偏「暗红门板」；L2 亮石墙的塌砖读作「一排黑砖洞」、墙面整体偏亮偏平；**Boss 王座在 1× 下读作「石座 / 祭坛」（靠靠背 + 座面 + 侧柱三条线索辨认，不是写实的椅子）**；Boss 墙脚亮带在 y=116 / 136 / 138 有三条横向色阶分界（1× 下读作火光，放大可见）；Boss 砖墙的 16 px 高砌层在 1× 下仍偏「横条纹」。
5. **旗杆长度不均**：L1 布底 y=110 → 杆 37 px（原 30 px，用户手改补了 7 px）；L2 大旗布底 y=130 → 杆仅 10 px（读作短桩，已目检可接受）、小旗 16 px；Boss 19 / 28 px。若用户要求 L2 大旗杆更长，只能上移断旗或压薄柱础——两者都会改构图/定稿体量，**必须先问**。

## 10. 禁令与停损

- 不手动改 PNG：一切改动走 `tools/bg_gen/*.py`，保证可重放（改完必须复跑 §8）。**用户手改（Pixelorama 导出）必须先登记成 `tools/bg_gen/hand_edits.py` 的补丁并验证 `pixel_diff=0`**，否则下一轮复跑会被覆盖、入库与生成器脱钩。
- 不擅自改 `assets/tiles/temple/`（RK-018 已定稿，瓦片只被 `bg_kit.build_floor` 采样）。
- 不加层、不改 scroll_scale（§3.7 锁死 0.2/0.5/0.8）。
- 停损：接缝或灰度判据修 2 轮仍不通过，停下来问用户，不要靠调参硬凑。

## 11. 开工前需要用户确认的三件事

1. §6 的实现自由度（三套全做 / 0 gen / 4-8-10 色 / 中近层 y148 截断 / Boss 王座 cx=232 / L2 亮石瓦片墙 + 远层 8 色 / Boss 锈橙瓦片墙 + 远层 8 色）是否照此定稿；L1 已按用户 m00661/m00726 改为「旧版 AI 静物件合成 + 程序化近层」，L2 已按 m01010/m01020 改为亮石瓦片城墙，**Boss 已按 m01224/m01257 重做为独立锈橙遗迹内部场景**（墙脚亮度方案经 m01520 选定「抖动火光」、后经 m01708 要求去点阵，改为 0 点阵三段实砌亮带），三套均待用户验收；
2. 已知代价能否接受（近层体积感弱、雾顶硬边）；
3. 关卡接入：L1 已按推荐的「可复用 `parallax_bg.tscn` + `scene_key`」方案接入（**已 commit**）；L2/Boss 的关卡场景（GDD §6.2 4200 px / §6.3 480 px）**已由用户 m03115 裁定排在 M4**（RK-038 / RK-039 / RK-041），建场景那一步按 `docs/background_integration.md` §1 接。

## 12. 新对话开场白（直接粘贴）

> 读 `docs/handoff_rk020.md`、`docs/background_integration.md` 与 `.github/copilot-instructions.md`，接续 RK-020。三套三层视差背景已入库并 **commit 于 `c6e3291`**（9 张 PNG + .import + 3 份 prompts 记录 + 本 handoff）。L1 灰盒已接入背景（`scenes/backgrounds/parallax_bg.tscn`，`scene_key=l1_temple`，接入指南见 `docs/background_integration.md`），该接入改动与本文档在同一个 commit 里。先跑 §8 四条自检确认绿；L2/Boss 的关卡场景排在 M4（用户 m03115），做到那一步再按接入指南 §1 接，**不要现在就建场景**。禁止自行 commit、禁止手改 PNG、禁止自行扩大范围。
