# RK-019 P1 设计方案：phase_shift 8f + death 8f（PixelLab 通道已开放）

> 状态：**已完成并验收**（2026-11-14，16 帧入库；四条决策见 §5）。P0 27 帧同样已入库并验收，见 `docs/handoff_rk019_boss.md` §13。
> 本文件只覆盖 P1 的 16 帧；P0 的 12 条条带、两个 `.tres`、验收场景**一律不动**（除非 §5-D2 选 β）。

## 1 目标与验收

1. 产出 `phase_shift` 8 帧 + `death` 8 帧身体条带（各 512×64），以及对应剑层条带；
2. 帧数/帧率与 `docs/GDD.md:659-660`（8 帧 @6 fps，非循环）**完全一致，不多一帧**；
3. 每帧仍满足：64×64、脚底 y=63、可见框 x=8..55、≤8 色 ⊆ endesga-32、alpha 只 0/255、1 px `#181425` 4 连通闭合描边；
4. `.tres` 从 6 动画扩到 8 动画，headless 验收 `summary body=8 weapon=8 silhouette=5 bad=0`；
5. 帧总账 106 → **122 / 122**（`docs/backlog.md`）；
6. 五条自检 + headless 全 exit 0；**不自行 git commit**。

## 2 现状基线（P0，勿动）

| 项 | 值 |
| --- | --- |
| 身体 6 条 | `assets/sprites/enemies/boss/boss_{idle,walk,sweep,stomp,leap,throw}_sheet_{4,4,5,6,4,4}f_64x64.png`（8 色，程序化 0 gen） |
| 剑层 6 条 | `assets/sprites/weapon/weapon_enemy_boss_<anim>_sheet_<n>f_192x64.png`（6–7 色，`BODY_X=64`、`PIVOT=(112, 40)`、`BLADE_LEN=62.0`） |
| `.tres` | `data/sprite_frames/boss_body_frames.tres`、`boss_weapon_frames.tres`（各 6 动画 / 27 帧 / 27 AtlasTexture） |
| 验收场景 | `out/verify/accept_rk019_boss.tscn` + `.gd`，**7 页**（默认页 = 单套动画 2× 播放），headless `bad=0` |
| 记录 | `art_source/prompts/boss_aldric_p0.md`（12 条 md5 全在内） |
| 已知欠账 | **阶段二 74 px 剑长未落地**（当前所有条带 62 px，见 §5-D2） |

## 3 硬规格（P1）

| 项 | phase_shift | death |
| --- | --- | --- |
| 帧数 @ fps | 8 @ 6 | 8 @ 6 |
| 循环 | 否 | 否 |
| 条带 | 512×64 | 512×64 |
| 时长 | 8/6 = 1.333 s，GDD §5.3 演出 **1.60 s** → 末帧 hold 0.267 s（规则 6.3，不加速不加帧） | 1.333 s；尸体停留交给代码（末帧 hold） |
| 危险色 `#e43b44` | **允许**（阶段二强调，占比 ≤5%：眼缝 / 剑脊 / 地面裂纹） | 不允许（死亡不是阶段二攻击） |
| 前摇颜色变化 | 规则 6.8：f5–f6 用 `#f77622`/`#feae34` 橙 | 无前摇，不需要 |
| 剑层 | **需要**：8 帧，剑从拄地 62 px 拔出到 74 px | **需要**（推荐）：松手→插地→消失 8 帧，0 gen 程序化 |

### 3.1 叙事节拍（每拍竖向差 ≥3 px，避免降采样后糊成一坨——RK-016 death v1–v5 的教训）

| 帧 | phase_shift（跪→拔→起→震） | death（受击→跪→伏→残骸） |
| --- | --- | --- |
| f1 | 站立持剑（≈ idle f1，可复用现役几何） | 受击后仰 2 px、肩甲歪 |
| f2 | 头低、双膝微屈（躯干 dy +2） | 屈膝失衡、剑拖地 |
| f3 | **单膝跪地**、剑拄地（躯干 dy +6） | 单膝跪落（dy +5） |
| f4 | 跪地低头、王冠前倾（dy +6，唯一静止拍） | 跪伏前倾、**剑脱手**（dy +6） |
| f5 | 拔出：剑身橙线 + 眼缝转 `#e43b44`（颜色变化帧） | 前倾倒地开始（dy +8，头 y +3） |
| f6 | 起身、剑长显 74 px（dy +1） | 侧倒、铠甲错位（横向 +3 px） |
| f7 | 站直、剑尖指地（dy 归位） | 伏地（可见框内高度落到 ~24 px） |
| f8 | 震地：屈膝下压 dy +2、脚下裂纹（FX 由代码） | 静止残骸（最矮一帧，末帧 hold） |

竖向姿态阶梯必须**单调**：death 的可见高度 60 → 52 → 44 → 34 → 26 → 20 → 16 → 12 px，每拍至少降 3–5 px；phase_shift 只在中段下压、末段回升。

## 4 技术方案：PixelLab 三档路线

| 路线 | 工具 | 帧数档与成本 | 优点 | 风险 | 历史证据 |
| --- | --- | --- | --- | --- | --- |
| **A 骨架驱动** | `estimate_skeleton`(0.1 gen) + `animate_with_skeleton_v3` | 4–14 帧 = **3 gen/套**（8 帧落此档），~3–6 min | 每帧姿势由我给的 18 关节决定，**能拿到手部坐标 → 剑层 pivot 精确对齐**；动作可复现 | 每帧重画，64 px 上容易丢细节；`get_image` 不回传首帧 | RK-015 玩家 death 的 v1–v8 骨架路线**全部报废**（32 px），64 px 未验证 |
| **B 逐帧静态** | `create_image_pro_flash`（`style_image` + `palette`） | 64×64 = **5 gen/帧** → 8 帧 40 gen/套 | 每帧单独可控、可逐帧返工；mossguard / player death 都是这条路验收通过 | 贵；手位逐帧漂移，剑层要逐帧量 | RK-016 death（64×64 / 16 候选）与 RK-015 death v9 均验收通过 |
| **C 单作业整段** | `animate_image`（可 `last_frame_base64` 钉末帧） | 64×64×8 = **1 gen/套**（像素预算 524288 远未满） | 最便宜；返回 8+1 帧；首帧原样回传 | 叙事节拍不一定给对；8 帧里常有个别帧走形 | RK-017 苔鸦 5 套 ×1 gen 验收通过 |

推荐组合（§5-D1 待定）：

- **phase_shift → A**：要「跪→拔→站→震」的连续变性，自动作可控 + 手部坐标；
- **death → C 试跑，只对最差的 1–2 帧用 B 补**（1 gen + 10 gen 以内）；
- 两套都**必须**过本地后处理（§6）才可能通过 `check_palette --strict`。

## 5 决策点（需拍板）

| # | 决策点 | 选项 | 推荐 | 影响 |
| --- | --- | --- | --- | --- |
| **D1** | P1 走哪条生成路线 | A 骨架 / C 整段 / B 逐帧 | A 跑 phase_shift、C 跑 death，失败再退 B | 成本 4–10 gen vs 80 gen；A 失手则返工 3 gen 无损 |
| **D2** | 阶段二 74 px 剑长怎么落地 | ①α 只在 phase_shift 里显 74、其余招式仍 62 并记欠账；②β 6 条剑层重出 74 版（+6 资产，帧表不变）；③γ 用 `fx_sword_arc` 刀光把视觉补到 74（规则 1.19 允许 FX 超出身体帧） | **γ**（最省，且不推翻 P0 已验收的 6 条剑层） | α 违规则 4.8；β 是 6 条条带重导出 + 6 个 md5 失效 |
| **D3** | death 是否带剑层 | 带（程序化）/ 不带（f3 后剑消失由 FX 处理） | **带**，0 gen | 带则多 1 条 PNG + 1 个 `.import` + death 剑层角度表 |
| **D4** | P1 预算上限 | — | **≤60 gen**，每套 ≤2 轮报废（沿用 §11-⑤） | 当前余额 1503.2 gen，触限即停问 |

## 6 本地后处理管线（`out/rk019/p1_post.py`，0 gen，必经）

`decode → alpha≥110 二值 → 8 色量化（**np.float32**，np.int16 会 255²×3 溢出、整帧变橙——RK-016 踩过）→ close_outline(tools/pixelize.py) → snap_feet y=63 → clamp_box x=8..55 → 填洞 → 拼条带 → 打印 md5`

- 量化色表固定 8 色：`#181425 #3a4466 #5a6988 #8b9bb4 #be4a2f #d77643 #3e8948 #f77622`；phase_shift 额外允许 `#e43b44`（占 ≤5%），则量化表临时换 9 色但记录里要写明「危险色 5% 豁免」。
- 若 AI 输出色数压不住，再叠一次 `reduce_colors`（0.1 gen，一次可覆盖 16 帧 64×64）。

## 7 剑层：扩展现有程序化 `boss_sword.py`（0 gen）

- phase_shift 8 帧角度/长度表：`(200°,62,拄地) → (180°,62) → (150°,62) → (120°,62) → (60°,66) → (30°,70) → (24°,74) → (20°,74)`；f5 起刃口加 1 px `M_GLOW`，f5–f6 眼缝/剑脊用 `#e43b44`。
- death 8 帧：`(22°,62) → (30°,62) → (48°,62,手松) → (72°,62) → (90°,62) → (110°,58) → (130°,40,出框前) → 空`。
- **pivot 对齐**：骨架路线直接取我给的 `hd_n` 关节 → `pivot=(64+hd_n.x, hd_n.y)`；逐帧静态路线用脚本找锈色（`#be4a2f` 附近）拳块 bbox 中心。

## 8 接入与验收

1. `out/rk019/gen_tres.py` 加两条动画（帧宽 64、8 帧、`speed=6.0`、`loop=0`）→ 重生成两个 `.tres`（**必须回填 uid**，正则贴回 `[gd_resource uid]` 与 `[ext_resource uid]`）；
2. `.import`：`out/rk018/mkimport.py assets/sprites/enemies/boss/boss_phase_shift_sheet_8f_64x64.png …`（默认 skip 防洗 uid）；
3. 验收场景加 **page5**（phase_shift 1× 8 帧 + 4× 头/剑局部）与 **page6**（death 1× 8 帧 + 高度阶梯标注），page4 剪影不变；
4. headless 期望：`summary body=8 weapon=8 silhouette=5 bad=0`；
5. 有窗截图 2 张：`out/verify/accept_rk019_boss_page6_phase.png`、`accept_rk019_boss_page7_death.png`。

## 9 分步计划

| 步 | 内容 | 判据 | gen 上限 |
| --- | --- | --- | --- |
| P1-D1 | `estimate_skeleton` 估现役 idle f1 骨架；写 8 帧关节表（先 phase_shift） | 打印 18 关节坐标表，可读 | 0.1 |
| P1-D2 | `animate_with_skeleton_v3` 跑 phase_shift 8 帧 → 后处理 → 4× 预览 | 站/跪/起三段可读，脚底齐 y=63 | 3 |
| P1-D3 | 目检 + 与 P0 idle 并排；不行改关节表重跑（≤2 轮） | 体型一致、描边闭合、跪姿不糊 | 3/轮 |
| P1-D4 | death 8 帧：先 `animate_image` 整段（1 gen），最差 1–2 帧再用 `create_image_pro_flash` 补 | 高度阶梯单调 60→12 px | 1 + 5n |
| P1-D5 | 剑层 phase_shift + death（程序化） | 剑长 62→74 可见；pivot 落拳心；`out/rk019/check_blade.py` 阶段二量到 ≥74 | 0 |
| P1-D6 | 两个 `.tres` 扩到 8 动画 + 验收场景 page5/6 | headless `bad=0`；有窗 2 张截图 | 0 |
| P1-D7 | 记录 `art_source/prompts/boss_aldric_p1.md` + `docs/credits.md` §1/§2/§3 + `docs/backlog.md` 106→122 | 七条自检全 exit 0 | 0 |

## 10 自检（全 exit 0）

```bash
python tools/check_constitution.py
python tools/check_palette.py --strict
python tools/check_art_source.py --strict
python out/rk018/check_imports.py
python out/rk018/audit_names.py
python out/rk019/check_boss_imports.py
```

外加 headless 验收 exit 0。

## 11 预算账

| 项 | 单位 | 数量 | gen |
| --- | --- | --- | --- |
| 骨架估计 | 1 次 | 1 | 0.1 |
| phase_shift（A，8 帧） | 3 gen/套 | 1–2 轮 | 3–6 |
| death（C，8 帧） | 1 gen/套 | 1–2 轮 | 1–2 |
| death 补帧（B） | 5 gen/帧 | ≤2 帧 | ≤10 |
| 色数统一（`reduce_colors`） | 0.1/次 | ≤4 | 0.4 |
| 剑层 / `.tres` / 场景 / 文档 | — | — | 0 |
| **合计** | | | **≈5–20 gen**（上限 60） |

## 12 风险与回退

| 风险 | 症状 | 回退 |
| --- | --- | --- |
| 骨架在 64 px 糊成一坨 | 跪姿/伏地帧缺少结构 | 该套立即停，改 B 逐帧静态（RK-016 验证过） |
| AI 输出 8 色/描边不达标 | `check_palette --strict` FAIL | 后处理强制量化 + `close_outline`；仍不行则 `reduce_colors` |
| 脚底漂移 | 帧底空白或越界 | `snap_feet` y=63 + `clamp_box` |
| 手位漂移导致剑层错位 | 护手悬空 | 骨架路线用关节坐标；静态路线逐帧量拳块中心 |
| 帧间跳变 | 相邻帧差 >400 px | 从上一帧延续而非按基准重建（pitfalls 第 5 条） |
| `.ctex` 缺失 | 验收 `load()` 返回 null | 沿用 RK-018 的 `_ctex_ready()` + `Image.load_from_file` 兜底 |

## 13 交付清单

- 身体：`boss_phase_shift_sheet_8f_64x64.png`、`boss_death_sheet_8f_64x64.png`（各 512×64）+ `.import`；
- 剑层：`weapon_enemy_boss_phase_shift_sheet_8f_192x64.png`、`weapon_enemy_boss_death_sheet_8f_192x64.png` + `.import`；
- `.tres` 两处扩到 8 动画；验收场景 page5/6 + 2 张截图；游戏侧场景 `scenes/enemies/boss.tscn`（预览用，镜像 `scenes/enemies/mossguard.tscn`）；
- `art_source/prompts/boss_aldric_p1.md`；`docs/credits.md` 三节；`docs/backlog.md` 106→122 与 RK-019 P1 完成行。

## 14 禁区

- 不加帧、不改 P0 已验收条带（除 D2 选 β）；
- 预览只写 `out/rk019/preview/`；
- 只用最近邻/量化，不双线性；
- 不改无关文件；
- 不自 `git commit`。

## 15 人工验收（两条路）

1. **无需导入，立刻能跑**：编辑器 F6 运行 `out/verify/accept_rk019_boss.tscn`（320×180 画布，窗口 1280×720 即 4×）。
   键位：`1`–`7`/`TAB` 翻页、`←`/`→` 换动画、`SPACE` 播放/暂停、`↑`/`↓` 单帧步进、`A` 自动逐套演示、`G` 网格、`W` 叠加剑层、`P` 截图、`ESC` 退出。
   页 1 = **单套动画 2× 播放**（顶部 8 个动画 chip，默认页，剑层自动叠加）；页 2 = 六套 P0 1× 总览（可见框 + 脚底线）；页 3 = 身体/剑层 2× 对齐（黄圈 = 手锚点 `(48,40)`）；页 4 = 头冠与握柄 4×；页 5 = 五角色剪影；页 6 = phase_shift 8 帧；页 7 = death 8 帧。
   该场景用 `Image.load_from_file` 直读 PNG，不依赖 `.godot/imported`，所以**新 PNG 未导入也能看**。
2. **游戏内场景**：编辑器打开 `scenes/enemies/boss.tscn` 按 F6（首次打开编辑器会自动导入 P1 的 4 张 PNG）。
   键位：`←`/`→` 换 8 套动画、`SPACE` 播放/暂停、`↑`/`↓` 单帧；身体与剑层同名动画自动同步，缺动画时剑层自动隐藏。
   日志：`[anim_preview] state=<name> frames=N fps=N loop=bool weapon=on|missing`。

> 注意：P0+P1 的 16 张 PNG 现已全部导入（`.godot/imported` 里有 16 个 `.ctex`），`boss.tscn` 实测日志 `[anim_preview] state=idle frames=4 fps=6 loop=true weapon=on`，8 套动画全在。若换机器/清 `.godot` 后未导入会报 `body_missing`（`.tres` 依赖未导入纹理 → 整个资源加载失败），开一次编辑器即可，不是资产问题。
>
> 输入提示：游戏窗口需先点一下拿到焦点，否则编辑器自身吃掉按键。