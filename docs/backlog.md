# Ruin Knight 开发 Backlog

> 版本 **v1.24** · 2026-12-05 · 依据 `docs/GDD.md` v1.4、`docs/style-bible.md` v0.5（v1.1 对齐阶段命名、阶段映射、帧数、坐标、UI 与红线；v1.2 追加第 12 节完成记录，M1 标记已完成；v1.3 同步 attack_3 改 5 帧 / 总 122 帧 / 伤害 8-9-18 与「重击」命名；v1.4 登记 RK-017 完成、帧总账 53→79 / 122；v1.5 登记 RK-019 Boss P0 27 帧完成、帧总账 79→106 / 122；v1.6 登记 RK-019 Boss P1 16 帧完成、帧总账 106→122 / 122（全角色帧数已满，待做仅剩背景与 UI）；**v1.7 登记 RK-019 Boss 43 帧用户验收通过（2026-11-14），美术侧收尾完成，M2 仅剩背景与 UI；v1.8 登记 RK-020 三套三层视差背景交付（2026-11-14，程序化 0 gen，待用户验收）；v1.9 登记 RK-020 按用户裁定返工（2026-11-14：L1 改回上一轮 PixelLab 静物件合成 + 程序化近层、三套断旗补旗杆与破碎柱础、近层底行裁切），M2 仅剩 UI，仍待用户验收；v1.10 登记 RK-020 L2 按用户裁定改版（2026-11-14：拆掉中层亮雾带，城墙改亮石 + 16×16 瓦片模块拼贴，带塌砖/裂缝/缺角/锈渍/苔藓，4 座券洞保留，远层色数上限放到 8；验收判据同步改为「远层色数按场景分档」+「§3.6 用平均饱和度排序」），仍待用户验收；v1.11 登记 RK-020 Boss 按用户裁定重做（2026-11-14：独立一套锈橙遗迹内部场景——16×16 锈橙砖石瓦片墙 + 残檐断壁 + 塌顶露暗夜 + 塌券洞 + 3 断壁柱 + 破碎王座 cx=232 + 断旗×2，远层上限 8 色，验收 `MAX_COLORS` boss far 同步改 8）；v1.12 登记 RK-020 Boss 去点阵（2026-11-14 用户 m01708：背景不要一颗颗的点点 → 拆掉全部 Bayer 抖动，中层墙脚改「三段实砌亮带」（116/136/138 三个起点，最底 11 px 进 cream）、远层暗夜与石地改整行色阶，band_L 0.4834→0.4774），仍待用户验收；v1.13 登记 RK-020 关卡接入（2026-11-14 用户 m03026 批准推荐方案：新增可复用背景节点 `scenes/backgrounds/parallax_bg.tscn` + `scripts/backgrounds/parallax_bg.gd`（`@export scene_key`，三层 0.2/0.5/0.8 由脚本建，`z_index=-10`，纹理 load 失败回退 Image），L1 灰盒 `scenes/levels/l1_graybox.tscn` 加 `Background` 节点并删掉 `graybox_level.gd` 的 3200×180 `Polygon2D` 背景；新增 `docs/background_integration.md` 供后续关卡设计读取；L2/Boss 待关卡场景；v1.14 把关卡接入文档写进开工前置——§0 新增第 4 条硬规则、§4 M4 关卡加「开工前必读」引言，用户 m03071/m03073 要求开工时自动读取防遗忘；v1.15 记录排期裁定——用户 m03115：L2/Boss 的关卡场景在 M4 制作（RK-038/RK-039/RK-041）并就地接入，本轮不建；v1.16 把 RK-020 生成器入库 `tools/bg_gen/`（13 个 `.py`，用户 m03152 拍板；整链复跑后 9 张 PNG 字节不变），并修正两处过期接缝 limit（L2 mid 0.00/34.17、Boss near 0.00/60.67）；v1.17 采纳用户手改的 5 张背景 PNG（2026-11-14 用户 m03491 裁定：L1 中层旗杆上段补 7 px、L2 远层重上色 105 px、L2/Boss 近层铁链删除、Boss 中层拱洞附近改 157 px），并把改动登记进生成器 `tools/bg_gen/hand_edits.py` + `DRAW_CHAINS=False` + `flag_pole(stub_rows=7)`，重跑与用户导出 PNG 逐像素一致）；v1.18 登记 RK-023 完成（2026-11-15：`tools/` 新增 `run_checks.py` 等 7 个检查脚本（命名 / 导入 / 附录 A / 附录 B / 汇总入口 / 依赖清单）、`check_palette` 缺 numpy 友好退出、credits 补登 15 个文件、L1/L2 统一 temple 图集（冷色 2 图集 + `temple_cold_tileset.tres`，Boss 关保留暖橙）、60 FPS 实测 `fps_min=60 goal=true`、审计落档 `docs/rk023_audit.md`、CI 改跑 `run_checks --fast`、新克隆实证 exit 0）；v1.19 门禁可信化 + 事实回填（2026-11-15，bug 清单 A 组 BUG-01..13：`--fast` 与 `FAST_SKIP` 删除、CI 改全量、run_checks 三态 0/1/2（2=ENV 不再算 FAIL）、空集扫描一律 exit 2、M2/M3 缺图即 FAIL 且默认读入库截图 `docs/evidence/rk023_l1_art_320x180.png`、M10 改 BLOCKED 未验证、M11 改机器判据、M12 读 `tools/human_signoff.txt`、附录 A 的 na 名单抽成 `tools/appendix_a_na.txt`、`sprite_frames_builder` 默认 dry-run（`RK_BUILD_WRITE=1` 才写盘并保留 uid）、constitution 新增 autoload 注册检查并把 `tools/` 纳入扫描、204 处人工签核按用户裁定整体签收）；v1.20 D 组文档对账（2026-11-16，BUG-031..041 + 074：`docs/credits.md` 生成脚本口径拆成「已入库 `tools/` / 未入库 `out/`」并新增 §0 口径表、`docs/tools.md` 脚本清单重排为「门禁 10 / 工作流 8 / 美术生成器 16」共 34 个、`docs/verify_scene.md` §1 不再指向 `out/verify/` 的不存在副本、`docs/audit-2026-11-12.md` 加勘误 E1/E2（Boss 43 帧未进 anim_table）、`data/anim_table.tres` 17 条 GDD §9.2 行号 +10 修正、本节计数口径改「58 项 + 1 泳道（59 个编号）」）；v1.21 B 组数据契约（2026-11-16，BUG-004/014..022/085：`data/player_tuning.tres` 落 14 值、`prop_def`/`level_segment`/`level_zone`/`level_layout` 默认值清零并加 `## @required` + `missing_fields()`、`l1_layout` 补 6 色（含新增 `debug_pit`/`debug_backdrop`）、Boss 16 条入 `data/anim_table.tres`（body 8 + weapon 8，`anim_contract_test` 扩 6 层与 `boss.tscn` 双节点守卫）、`test_room` 改读 layout 且坑改真坑、删调参快照、`checkpoint` 点亮加 `light_fps<=0` 守卫；新增门禁 `tools/check_data_contract.py`（`run_checks` 7 项→8 项）；`docs/tools.md` 脚本 34→35；v1.22 JSON 基线绑定源版本 + C/F 收口（2026-11-28，BUG-104/105 与 C 批 11 条：`tools/compare_golden.py` 写 `captured_commit` / `captured_dirty` / `captured_at` 并 fail-closed、`checkpoint_keep` 加 `state=kept`、C 批 11 条运行时修复；golden 516→528→529，门禁 9 行 = 8 静态 + `runtime_probes`（无 Godot 时 SKIP）；同日 F 批 BUG-076 / 087 / 106 / 107（`a8b3404`）修完、基线 `c3bc1de`）；v1.23 重生落点与关卡数据几何校验（2026-11-29，CAND-2-03 / CAND-3-01 / CAND-2-01 与 G-09：新增 `scripts/shared/level_geometry.gd` 做重生落点回退、`tools/level_data_check.gd` 加静态几何判据与 `data/levels` 目录扫描 fail-closed、`prop_def` 加 behavior 白名单、hole 段 dump 与不参与站立，新增 `tests/respawn_fallback_test.gd` 探针并接入 `tools/run_checks.py`；golden 529 → 539 重采，台账与工具文档同步；同日 `94dc395` 把 6 个门禁自检并入 CI；数值以工具输出为准；v1.24 登记 M3 战斗完成（2026-12-05）：见 docs/m3_exit_record.md E-01..E-05，M3-39..M3-56 为文档/交接项，不阻塞出口）**）
> **前置（第 01–04 课已完成）**：环境搭建、GDD、项目宪法、风格圣经——本仓库四者均已存在，故本清单从**第 05 课**起编号，不虚构前四课的任务。
> 全部 **58 项** + 1 项可选泳道（表内编号 `RK-001`..`RK-059` 共 59 个：58 项属 M1–M6，另 1 项是可选泳道 `RK-058`，P2、不计入）。优先级统计见 **§11 统计** 的合计行（58 项内 P0 51 / P1 6 / P2 1）。改动优先级只需改「优先级」列，编号不复用。

## 0. 怎么用这份清单

| 列 | 含义 |
|---|---|
| 编号 | `RK-3位数字`，连续不复用；砍掉的项留号并标注「已砍」 |
| 任务 | 一节课内可完成的动作，动词开头 |
| 优先级 | **P0** 不做就无法交付或无法验收 / **P1** 该里程碑内应完成，可用降级方案 / **P2** 有余力再做，砍掉不影响验收 |
| 里程碑 | M1–M6 任务编号；与 GDD §10 阶段 0–3 的映射见下表 |
| 课次 | 课程序号；标「提前」或「课外」的项不占该课时间 |
| 验收标准 | **可观察、可复现**的一句话；不写「手感好」这类主观词 |

**GDD 阶段与 backlog 里程碑的映射**

> 映射按功能覆盖，不表示课程顺序；GDD 阶段工期按功能估算，不按课次换算。

| GDD 阶段 | backlog | 说明 |
| --- | --- | --- |
| 阶段 0 可玩原型 | M1 + M3（攻击/受击）+ M4（苔甲卫 AI、死亡重生） | 灰盒与主循环、首个敌人 |
| 阶段 1 垂直切片 | M2 + M3（格挡/弹反）+ M4（L1 其余）+ M5（关键音效） | 美术管线、完整战斗、L1 完整 |
| 阶段 2 内容完成 | M4（L2 部分）+ M5 | L2、Boss、流程/UI/存档/音频 |
| 阶段 3 打磨发布 | M6 | 导出、QA、发布 |

四条硬规则：

1. **P0/P1 不得出现第 7 节「范围外红线」里的任何内容。**
2. 每项验收不过，**不进入下一项**（宪法 §7 小步原则）。
3. 涉及 `project.godot` 的项（RK-001、RK-002）执行前**先关闭 Godot 编辑器**（宪法 §8）。
4. **关卡类任务（M4 第 10 课、M5 场地 RK-041）开工前读 [`docs/background_integration.md`](background_integration.md)**：三层视差背景怎么接、地板地形怎么铺、哪些做法会破合规判据，全在那份文档里；读它再动手，别自己画整屏背景或抬地板盖住 y116–148。

---

## 1. M1 灰盒 · 第 05–06 课（12 项）

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-001 | 工程基线：320×180 / 1280×720 / `canvas_items` + 整数缩放 / 纹理 Nearest | P0 | M1 | 05 | 四项写进 `project.godot`；截图 320×180；4× 下无 3px 混排；改前已关编辑器 |
| RK-002 | 输入映射 7 动作（键鼠+手柄）与 8 个碰撞层命名 | P0 | M1 | 05 | Input Map 7 项均可触发；`layer_names` 8 行（world/player/player_attack/enemy/enemy_attack/projectile/trigger/one_way，见 GDD §2.7）；玩家物理移动与 world 及 one_way 碰（受击检测另计） |
| RK-003 | 玩家骨架：CharacterBody2D + 16×24 色块 + 8×14 碰撞盒 + `offset.y=+16`（旧值，符号已作废：脚底锚点应为 `-16`，见 `docs/style-bible.md` §1.2 规则 1.20） | P0 | M1 | 05 | 碰撞盒 8×14；身体可见框 16×24；脚底贴瓦片 |
| RK-004 | 地面移动：90 px/s、加速度 900、摩擦 1200 | P0 | M1 | 05 | S01/S02 通过；`[player] accel_to_max speed=90.0` |
| RK-005 | 跳跃曲线：v0=320、g_up=914.29、g_down=1462.86 | P0 | M1 | 05 | S03–S05 通过；`apex frames=21`、高度 56±3；`land vy≈405` |
| RK-006 | 跳跃距离 + 摄像机：满速 56.4 px；死区 ±16、垂直锁定 | P0 | M1 | 05 | S06 过 3 格坑；S07 掉进 4 格坑；相机不越出房间 |
| RK-007 | 土狼时间 0.10 s | P0 | M1 | 06 | S08/S09 通过；`jump_coyote elapsed=0.090` |
| RK-008 | 跳跃缓冲 0.10 s | P0 | M1 | 06 | S10/S11 通过；`jump_buffered elapsed=0.067` |
| RK-009 | 单段跳上限 + 拐角修正 3 px | P0 | M1 | 06 | S12 二段跳无效；顶头横向差 ≤3 px 自动推出 |
| RK-010 | 灰盒测试房（16×16 色块、3 格坑、台阶）+ 帧率自检 | P0 | M1 | 06 | 房间可跑通；监视器 ≥58；`[debug] fps=60` |
| RK-011 | L1 灰盒 S0–S4（0–1800：移动/跳跃/战斗 A/检查点①/双层高台） | P0 | M1 | 06 | 段长与 GDD §6.1 一致；地面 y=148/132/116 |
| RK-012 | L1 灰盒 S5–S8（1800–3200：低穹顶 48 px/战斗 B/C/终点） | P0 | M1 | 06 | 净高 48 px 处可走可跳；终点门可触发 |

**M1 退出标准**：`player-movement.md` 的 S01–S12 全部可复现；L1 灰盒从起点跑到终点不掉出世界；60 FPS 稳定；`python tools/check_constitution.py` 退出 0。

---

## 2. M2 美术 · 第 07–08 课（12 项）

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-013 | 像素管线：`tools/check_palette.py` + 导入 Nearest/Lossless/无 Mipmap | P0 | M2 | 07 | 占位图跑出 `bad=0`；导入面板三项正确 |
| RK-014 | 玩家身体帧 idle 4 / run 6 / jump 2（12 帧） | P0 | M2 | 07 | 条带 128×32、192×32、32×32；脚底同一行 |
| RK-015 | 玩家攻击与防御帧：attack 3+3+5 / block 2 / parry 2（15 帧） | P0 | M2 | 07 | 帧率 12/12/12/8/12；前摇有颜色变化；attack_3 为 5 帧重击条带 160×32；hurt/death（P1）可延后 |
| RK-016 | 苔甲卫 21 帧（idle/walk/windup/sweep + stagger/death） | P0 | M2 | 07 | 6/10/6/12 fps；windup 锤头由灰变橙；stagger/death 可延后 |
| RK-017 | 泣石像 12 帧 + 苔鸦 14 帧 | P0 | M2 | 07 | 泣石像 idle 4 fps 为唯一例外；苔鸦 telegraph 首帧多停 1 tick 补足 0.40 s |
| RK-018 | 瓦片集 temple（16×16、无描边、顶行高光）+ FX（石弹 6×6 / 落石 12×12 / 虚影） | P0 | M2 | 07 | 单瓦片 ≤4 色；FX alpha 0/255、无描边、覆盖判定盒最远边 |
| RK-019 | Boss 43 帧（画布 64×64、身体 48×64、`offset.y=-32`） | P0 | M2 | 08 | 8 套动画帧数/帧率与表一致；脚底贴帧底 |
| RK-020 | 三层视差背景 0.2/0.5/0.8（各 320×180 可平铺） | P0 | M2 | 08 | 首尾无接缝；远层降饱和、无危险色、无描边 |
| RK-021 | UI 素材：玩家血条 60×4、Boss 血条 200×5、8×8 字模 | P0 | M2 | 08 | 尺寸与 (8,8)/(60,160) 对；字色 `#ead4aa` + 1 px `#181425` |
| RK-022 | SpriteFrames 接入 + `offset.y` 校准（通式 `帧高/2 − 脚底行号`，贴底帧为负）+ 身体/FX 同帧对齐 | P0 | M2 | 08 | 4 个落地角色脚底落同一行（`get_rect().end.y == 0`）；苔鸦按帧中心锚定；动画与判定帧同 physics frame 起止 |
| RK-023 | 第 07 课初值校准 + 入库检查（12 问 / 命名正则 / prompts 记录） | P0 | M2 | 08 | 12 问全「是」；命名检查无输出；`art_source/prompts/` 有记录；`docs/credits.md` 已建并登记 Endesga 32 来源。**✅ 2026-11-15 完成**：机器项 126 张 0「否」、204 处人工签核已于 2026-11-15 整体签收（`tools/human_signoff.txt`），证据见 §12 RK-023 行与 `docs/rk023_audit.md` |
| RK-059 | 场景道具 props 全套（0 gen 程序化）：检查点柱 3f 16×40、SAVE 标记 8×16、石碑 12×28、终点门关/开 32×64、石柱 24×64、碎石平台 48×8、回血泉 24×24、崩塌石台 3f 16×8、尖刺 16×16；残留 FX 5 件（跃击虚影 48×48 / 投掷虚影 24×24 / 震波 16×10 / 践踏裂纹 48×8 / 碎冠 8×8） | P0 | M2 | 08 | 尺寸对齐 style-bible §1.3；props 1 px `#181425` 闭合描边（尖刺按 §4.10 无描边）；色板 Endesga 32、alpha 仅 0/255；命名 `props_` / `fx_` / `temple_` 前缀通过；L1 灰盒 `art_skin=true` 用上检查点柱/SAVE/石碑/终点门；`accept_rk059_props.tscn` headless `bad=0` |

**M2 退出标准（2026-11-15 逐条给了证据，见 `docs/rk023_audit.md` §2–§4）**：5 个角色按 P0/P1 分批入库——P0 88 帧全部入库并通过 12 问检查，P1 34 帧（含 hurt/death/stagger 等）可延后；总表口径为 122 帧；`bad=0`；灰盒全部换成正式素材后仍 60 FPS；`docs/credits.md` 建好（Endesga 32 来源已记录）。
> 逐条证据：`bad=0` → `check_palette --strict` 126 张 PASS、附录 A 机器项 0「否」；**60 FPS** → `tests/art_full_test.gd` 窗口实测 `fps_min=60 fps_avg=60.0 goal=true`（L1 全正式素材）；credits → 126/126 张有来源（credits 106 + prompts 20）。**204 处人工签核**（Q5/Q6/Q9/Q10）已于 2026-11-15 整体签收，落 `tools/human_signoff.txt`，脚本按问题号与张数对账；M2 侧不再有未闭环项，敌人场景接入 / L2 内容化 / 音效均属 M3–M4 范围。

---

## 3. M3 战斗 · 第 09 课（7 项）

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-024 | 玩家 13 状态骨架 + 迁移表 | P0 | M3 | 09 | 13 状态齐全；`[player] state event=enter state=block_recover` 可见；单向平台四态（上方落下站住 / 下方上跳穿过 / 下+跳穿下 / 穿下后恢复碰撞）各 1 条用例 |
| RK-025 | 三段攻击：8/9/18、0.30/0.30/0.42、窗口 0.20、后摇锁定、缓冲 0.08 | P0 | M3 | 09 | C01 40→32→23→5；C02、C03 通过 |
| RK-026 | 受击链路：`take_hit()` 单一入口、无敌 0.90、硬直 0.22、闪烁 | P0 | M3 | 09 | C04；0.50 s 内不重复扣血；敌人不判断玩家状态 |
| RK-027 | 格挡：进入 0.06、减伤 ×0.20（floor）、慢走 31.5、硬直 0.18 + 击退 60 | P0 | M3 | 09 | C05–C11 通过；18 → 3、22 → 4、26 → 5 |
| RK-028 | 弹反：窗口 0.15、敌人硬直 1.10、收招 0.10 | P0 | M3 | 09 | C12–C14 通过；0.16 s 后不得触发。可弹反招前摇须 ≥0.31 s（player-combat Q6），Boss 横扫靠第 2 帧 hold 0.35 s 补齐 0.55 s 前摇（GDD §5.2 对齐口径） |
| RK-029 | 攻击种类 `kind`（horizontal/vertical/projectile，仅敌人侧；玩家攻击 kind 留 M4 敌人可格挡时） | P0 | M3 | 09 | C15/C16 通过；每个判定必带 kind，无默认值（允许集白名单，不接受只判非空） |
| RK-030 | GUT 单测 ≥10 条（伤害取整 / 连段窗口 / parry 窗口 / 土狼 / 缓冲 / 13 态非法迁移） | P1 | M3 | 09 | `gut` 本机与 CI 均退出 0；18→3、22→4、26→5 各 1 条用例；非法状态迁移必判失败 |

**M3 退出标准**：`player-combat.md` 的 C01–C16 全部可复现；GUT 全绿；战斗参数探针 100% 通过（A1 数据驱动证明：只改 .tres 数值、断言必须跟随，脚本零硬编码）；弹反窗口在 spec 容差内可复现（±1 帧，player-combat 时间容差口径）；用户试玩签收一次（A3/U-02 口径：签收记录写日期、版本、HEAD、试玩内容、结论、签字人，签收人为用户本人）；golden 收口重采授权点（B7-c）：重采须走 A8 授权，「重采」与「授权」记录同段入档。原「四拍击杀苔甲卫」移 M4 首课（第 10 课 RK-031 苔甲卫 AI 验收，含 HP 40、4 刀死）；「连按 10 次成功率」由弹反窗口容差复现替代。

### M3 作业守则（2026-12-01 批 0 增补，MF-03 落地；不另立新文档）

**A1 敌人桩（方案甲）**：M3 验收所需的敌人内容由无 AI 最小敌人桩提供，5 子项=受击接口（HP 40）/ 横扫（0.55 s 前摇、18 点）/ 锈足震波（20 点）/ 石弹（12 点）/ 普通受击硬直 0.12 s + 击退 40 px/s（弹反硬直 1.10 s 见 RK-028），另加弹反窗口与战斗参数探针挂钩，不含 AI 状态机（估 0.5–1 个 RK 条目）。所有数值只来自 data/*.tres（建议 data/enemies/mossguard_stats.tres，最小字段 max_hp=40、sweep_damage=18、sweep_windup=0.55、shockwave_damage=20、stone_damage=12、hurt_stun=0.12、knockback=40、sweep_kind=horizontal、hurtbox_size=16×22），脚本禁止硬编码；M4 苔甲卫 AI 复用同一 .tres，只加行为，不新建第二套数值表。批 6 修注记（2026-12-04）：硬直 0.12 s 已由 `_can_attack()` 消费并在 GUT 可测（M3-26／BUG-127）；击退 40 px/s 因敌人当前为 Node2D、无物理体，M3 只落数据，行为随 M4（M3-27）。

**作业守则三条（F2/F3/F4 前清）**：

- S0 批出口第 0 步：`autoload/mcp_interaction_server.gd` 由 DSH godot 插件托管，**禁止提交其改动**（godot_run_project 启动时会把它覆盖成 vendored 版，连带 check_constitution 三项 FAIL）。每次窗口跑之后、跑检查/盖章/commit 之前先复原：`git restore --source=HEAD --staged --worktree -- autoload/mcp_interaction_server.gd`（不要用 `git checkout .`，会误伤在途改动）；如需改 fork，先提交再跑窗口。`tools/run_checks.py` 与 `tools/batch_exit_check.py` 已内置 preflight 拦这条；2026-12-06（M3-02 route A）起本机另有一层缓解：给 DSH 插件打 marker 补丁后窗口跑会保留 fork（`py -3.12 tools/apply_plugin_autoload_patch.py --apply`，机制与失效语义见 `docs/tools.md` §2.5）——**每次 DSH 升级或插件重装后先跑 `--check`**，补丁失效就重打或回到本条的 `git restore`；
- F3 本机 GUT 必须用 gut_runner.tscn 跑，门禁以 CI [gut] 断言为准；
- F4 运行时证据只用 godot_* 工具输出（如 godot_run_headless 的 fails=0）或 CI run 链接；本机 run_checks 运行时「未验证」行不得当证据；
- F2 RK-027 开工说明引用 scripts/player/player.gd:396-449「增量实现」：战斗动画层只做键位→动画灰盒换皮，数值全取 .tres，脚本内不写死数值，伤害/判定/受击/弹反由 RK-024/025 接管。

**golden 策略（B7 四条）**：a) 期间容忍 stale；b) --allow-stale 只许排查，其输出不得进汇报；c) 收口重采必须走授权点（A8），「重采」与「授权」记录同段入档；d) 重采后以 new_metrics=0 复跑比对。

**桥命令基线清单（A6/C3）**：M3 开工时记录当前调试桥命令清单；M3 内新增桥命令必须登记（C3 登记义务）；收口按开工基线清单 diff 断言，别名=新命令名；导出包必须排除桥；探针容忍桥噪声、不得依赖桥命令。

**时间盒**：修复窗口批数上限 8；发现速率作软指标，不作 blocker。

---

## 4. M4 关卡 · 第 10 课（7 项课内 + 3 项课后）

> **开工前必读：[`docs/background_integration.md`](background_integration.md)**（三层视差背景接入指南）。
> 里面写着：接入三步与可粘贴片段、三套背景对照表、参数表、**5 条硬约束**（别自己画整屏背景 / 别抬地板盖住 y116–148 / 地板用 RK-018 `temple_tileset.tres` 的 Terrain 笔刷 / 别混用旧式 `ParallaxBackground`+`ParallaxLayer` / 别手改 PNG）、自检清单与 6 类已知坑。
> 现状：L1 灰盒（`scenes/levels/l1_graybox.tscn`）已挂 `scenes/backgrounds/parallax_bg.tscn`（`scene_key="l1_temple"`）；**L2 与 Boss 尚未有成品关卡场景——用户 m03115 裁定这两个场景在 M4 制作（RK-038 / RK-039 / RK-041），做到那一步先建场景再接**（开工前读该文档 §1 与 §9）。

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-031 | 苔甲卫 AI：patrol/alert/chase/windup/active/recover/stagger | P0 | M4 | 10 | 前摇 0.55 s 变色；伤害 18；HP 40、4 刀死；格挡吃 3、弹反硬直 1.10。windup 3f@6 = 0.50 s，末帧 hold 0.05 s（style-bible §6.9）；锤头橙 = 可弹反（§5.12） |
| RK-032 | 泣石像 AI：蓄力 0.70、石弹 150 px/s、落点虚影、shatter 0.80 | P0 | M4 | 10 | 同屏 ≤2 弹；三刀死；蓄力被击中断 0.80 s |
| RK-033 | 苔鸦 AI：hover 1.60 / telegraph 0.40 / dive 180@45° / climb 0.50 | P0 | M4 | 10 | 落点虚影 0.40 s；climb 段可被跳跃挥击命中 |
| RK-034 | 检查点 / 回血泉 / 死亡重生流转 | P0 | M4 | 10 | 48 px 自动激活、0.30 s 亮起；重生满血 + 1.00 s 无敌；敌人满血复位 |
| RK-035 | L1 成品 S0–S4（0–1800：教学、战斗 A、检查点①、泣石像高台） | P0 | M4 | 10 | 前 4 场可清；到检查点① ≤2:30；地形由 `temple_tileset.tres` 的 Terrain 笔刷整块刷出（不逐块贴图） |
| RK-036 | L1 成品 S5–S8（1800–3200：低穹顶、战斗 B/C、终点） | P0 | M4 | 10 | 全程可通；首次通关 4–7 分钟；2 个检查点 |
| RK-037 | 玩家血条 HUD（60×4、常驻 (8,8)） | P0 | M4 | 10 | 受伤 1 帧内掉格；无伤害数字、无连击数、无敌人血条 |
| RK-038 | L2 成品 S0–S4（0–2200：崩塌石台、战斗 A/B） | P1 | M4 | 10（课后） | 石台踩上 0.60 s 塌；跨 184 px 坑不摔；上下同压可清 |
| RK-039 | L2 成品 S5–S9（2200–4200：弹幕走廊、战斗 C/D、终点） | P1 | M4 | 10（课后） | 17 敌可清；3 个检查点可激活；平台挑战②与战斗 D 允许最后做；平台挑战②的单向平台用 source 1 的 `platform_thin` 手放（顶 4 px 碰撞、`one_way`） |
| RK-040 | 血条损失残影（延迟 0.40 s 追平） | P2 | M4 | 10（课后） | 受伤后残影 0.40 s 内追平；不挡视线 |

**M4 退出标准**：L1 全程可通且 2 个检查点生效；三种敌人 AI 均可单独验收；死亡→重生链路无状态残留（已拾取不回滚、连击清零、敌人复位）。

---

## 5. M5 完整流程 · 第 11–12 课（9 项）

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-041 | Boss 骨架 + 场地（320×180、y=148、石柱 24×64）+ 阶段一 4 招 | P0 | M5 | 11 | 4 招前摇/伤害/冷却与 §5.2 一致（含横扫第 2 帧 hold 0.35 s 的对齐口径）；1.00 s 起身无敌 |
| RK-042 | 阶段切换：1.60 s 无敌演出、清空弹丸/震波、碎石平台、×0.85/×0.75/×1.30 | P0 | M5 | 11 | `hp<=800` 只触发一次且不回退；演出期间玩家可动、不可造成伤害 |
| RK-043 | 阶段二：断旗落石、双段横扫 + 三招强化 | P0 | M5 | 11 | 落石 3 处 x=90/160/230；双段 22+22；弹反第一段可打断第二段。横扫前摇 0.45 s → 第 2 帧 hold 0.25 s；落石伤害体用灰白虚影、不用橙（GDD §5.2 / style-bible §5.12） |
| RK-044 | 招式权重表 + 4 个距离池 + 6 条硬约束 | P0 | M5 | 11 | 同招不连 3 次；dist>160 不选践踏；全冷却进 APPROACH 0.80 s |
| RK-045 | 主菜单 / 暂停 / 死亡 / 通关 四界面 + Boss 血条 | P0 | M5 | 11 | 四界面可进出；Esc 冻结逻辑、无滤镜；Boss 血条 (60,160)、阶段二变红 |
| RK-046 | 三关串联 + 关间转场 + 检查点跨关持久 | P0 | M5 | 12 | L1→L2→L3 连续可通；只有检查点、无手动存档 |
| RK-047 | 18 条音效接入（重点 `block_hit`、`parry_success`） | P0 | M5 | 12 | 每条触发点与 §9.3 一致；战斗音 −6 dB |
| RK-048 | 4 首 BGM + 环境层 −18 dB | P0 | M5 | 12 | L1/L2/Boss 两阶段各一首；阶段切换切轨；菜单与死亡仅环境音 |
| RK-049 | 全流程验收：12–20 分钟、Boss 理论 75–90 秒（实战 65–90） | P0 | M5 | 12 | `[flow] run_time=…` 落在区间；Boss 战 65–90 s |

**M5 退出标准**：从主菜单到通关无断点，全程 12–20 分钟；Boss 两阶段均可见且只切一次；`check_constitution.py` 退出 0。

---

## 6. M6 发布 · 第 13 课（8 项）

> 定位：**首个独立练习项目**。目标是「解压双击就能玩、发给任何人都能跑」，不做商用发行。

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-050 | 导出链路冒烟（只验 exe 能起来，不写内容） | P0 | M6 | 06（提前） | 导出 exe 双击后空场景 5 秒内启动、无残留控制台窗口；坑记入第 10 节 |
| RK-051 | Windows 独立包导出 | P0 | M6 | 13 | 3 台机器（含 1 台无 Godot）解压双击即进主菜单并通 L1；默认 1280×720 整数缩放不糊；Alt+Enter 全屏往返正常 |
| RK-052 | Web 版导出（发链接即玩） | P1 | M6 | 13 | Chrome/Edge 内像素清晰、7 动作正常、Boss 战 60 FPS；体积 ≤ 30 MB |
| RK-053 | 首次引导 + 版本号 + 暂停菜单 | P0 | M6 | 13 | 主菜单显示版本号；L1 开场按键提示可立即跳过；暂停菜单含继续/重新开始本关/返回主菜单 |
| RK-054 | 交付包结构 + README + credits | P0 | M6 | 13 | zip 根目录含 exe、README.txt（运行环境/操作/已知问题）、credits.txt（由 docs/credits.md 生成）；主菜单可进 credits；Endesga 32 与全部音效来源逐条列明；`check_constitution.py` 退出 0 |
| RK-055 | 数值微调：击杀 2–4 刀、单关承受 ≤75% | P1 | M6 | 13 | 3 次完整试玩数据；无「必须无伤」的关卡 |
| RK-056 | 稳定性与兼容性 | P0 | M6 | 13 | 连续通关 3 次无崩溃/卡死/ERROR；Alt+Tab、最小化切回不丢输入；30 分钟内存不持续增长 |
| RK-057 | 手柄全流程可通（7 动作映射） | P1 | M6 | 13（课外） | 手柄通关 L1+L2+Boss；插拔热切换不崩；无键位冲突 |

**M6 退出标准**：发给 1 位不懂 Godot 的人 → 解压双击即玩，全程无需安装、无需联网、无需命令行；主菜单可见版本号、credits 可查；连续 3 局不崩。**明确不要求**：商店上架、支付、版号/ESRB、多语言、macOS/Linux 包。

---

## 7. 范围外红线（P0/P1 不得出现）

| 类别 | 内容 | 出处 |
|---|---|---|
| 移动 | 斜坡、冰面、传送带、二段跳、冲刺、墙跳 | `player-movement.md` 范围外 |
| 战斗 | 手柄震动 | `player-combat.md` 范围外 |
| 系统 | 手动存档、物品栏、小地图、伤害数字、连击计数、敌人血条、格挡计量条 | GDD §8 / §7 |
| 呈现 | 模糊、景深、泛光、色差、非整数缩放、旋转 | `style-bible.md` |
| 发行 | 商店上架、支付、版号、多语言、成就 | 第 6 节 M6 定位 |

---

## 8. 冰箱（暂不排期）

| 想法 | 为什么先不做 |
|---|---|
| 弹跳蘑菇机关（跳起 96 px = 6 格） | 与跳跃手感参数耦合，会连锁改动 S03–S06；先冻结手感 |
| 第 4 关 | 三关已达 12–20 分钟目标，加关不增教学价值 |
| 成就 | 无平台账号体系，自建无意义 |
| 手柄震动 | 与键盘手感不一致，且需逐招调参数 |
| 关卡内计分 | 与「无伤害数字/无连击计数」的干净 HUD 冲突 |
| 遗迹徽记（收集品） | 会牵出物品栏与存档，超出本作范围 |
| 死亡热力图 | 单人开发无遥测样本，收益低于成本 |
| 音量设置界面 | GDD 砍单顺序第 1 名，最先被砍；改配置文件或用系统音量 |

---

## 9. 可选泳道：商业流程学习（不计入里程碑）

| 编号 | 任务 | 优先级 | 里程碑 | 课次 | 验收标准 |
|---|---|---|---|---|---|
| RK-058 | 上架流程文档 + 商店素材包 | P2 | —（泳道） | 13 之后 | 产出 `docs/release-plan.md`：商店页截图 5 张 + 1 段 GIF、定价与地区、itch.io/Steam 上架步骤、愿望单节奏、EULA/隐私与素材授权备忘；**不实际付费上架** |

---

## 10. 导出备注与风险前置

1. **只出 Windows + Web。** macOS 未签名会被 Gatekeeper 拦截（需右键「打开」），Linux 周边无人使用；两者都不做。
2. **导出链路提前到第 06 课冒烟（RK-050）。** 导出预设、图标、`gl_compatibility` 渲染器的问题往往在最后一课才暴露，提前十分钟省一轮返工。
3. **Web 版与 Windows 包必须同一 commit。** 否则「网页版 BUG」无法复现。
4. **zip 里不要放 `art_source/`**（37 MB 源文件），只放运行时资源。

---

## 11. 统计

| 里程碑 | 课次 | 项数 | P0 | P1 | P2 |
|---|---|---|---|---|---|
| M1 灰盒 | 05–06 | 12 | 12 | 0 | 0 |
| M2 美术 | 07–08 | 12 | 12 | 0 | 0 |
| M3 战斗 | 09 | 7 | 6 | 1 | 0 |
| M4 关卡 | 10 | 10 | 7 | 2 | 1 |
| M5 完整流程 | 11–12 | 9 | 9 | 0 | 0 |
| M6 发布 | 13 | 8 | 5 | 3 | 0 |
| **合计** | — | **58** | **51** | **6** | **1** |

另：可选泳道 1 项（RK-058，P2，不计入）。

---

## 12. 完成记录

> 规则：每完成一个里程碑，在此追加一行；**「已完成」= 该节「退出标准」全部满足，且下表证据可复跑通过**（宪法 §7：验收不过不进下一项）。

| 里程碑 | 状态 | 完成日期 | 验收证据 |
|---|---|---|---|
| M1 灰盒 | ✅ **已完成** | 2026-11-09 | 见下 |
| M2 美术 | ✅（M2，2026-11-15 完成）（玩家全套 / 苔甲卫 / 泣石像 / 苔鸦 / RK-018 瓦片与 FX / RK-019 Boss 43 帧已全并验收（2026-11-14）；RK-020 三套三层视差背景已交付并按用户要求两轮返工：L1 改回上一轮 PixelLab 静物件合成 + 程序化近层、三套断旗补旗杆与破碎柱础、L2 拆掉中层亮雾带改亮石 16×16 瓦片城墙、Boss 整体重做为独立锈橙遗迹内部场景（16×16 锈橙砖石墙 + 残檐断壁 + 塌顶暗夜 + 塌券洞 + 3 断壁柱 + 破碎王座 cx=232 + 断旗×2 + 墙脚抖动火光，2026-11-14，已通过用户验收并 commit 于 `c6e3291`）；**L1 灰盒已接入背景**（`scenes/backgrounds/parallax_bg.tscn` + `scene_key=l1_temple`，2026-11-14，未 commit；L2/Boss 待关卡场景）；**RK-021 UI 素材（血条 + 8×8 字模）已于 2026-11-14 交付并通过用户验收**，HUD 接口实现属后续任务，见 RK-037/RK-045）；**RK-059 场景道具 props 全套** 于 2026-11-15 开工并已完成 S1–S6：S1 规则/生成器、S2 五件机关道具（`f94c2db`）、S3 L1 灰盒接入（`7cf4088`）、S4 Boss 场地三件（`6d2e998`）、S5 残留 FX 5 件（`c057d18`）、S6 L2 机关两件（`ba12f39`），15 个文件全部入库（props 9 + 瓦片 1 + FX 5，0 gen） | 2026-11-15 | 见下「M2 进度」 |
| M3 战斗 | ✅ **已完成** | 2026-12-05 | 见 docs/m3_exit_record.md E-01..E-05：19 场景 headless exit 0；compare_golden checked=559、diffs=[]、new_metrics=0、new_scenes=0；run_checks 9 PASS；GUT 62 测试 pass=304 fail=0；CI run 47519048470（dee9eb1）success（16/16 步；此前 47495813621/414ff07 亦 success）；文档追记 bc61696 的 run 47519783754 亦 16/16；M3-39..M3-56 为文档/交接项，不阻塞出口 |
| M4 关卡 | ⬜ 未开始 | — | — |
| M5 完整流程 | ⬜ 未开始 | — | — |
| M6 发布 | ⬜ 未开始 | — | — |

### M2 进度（2026-11-13）

> M2 已完成（**RK-023 于 2026-11-15 完成**：5 项退出标准逐条给证据、204 处人工签核于 2026-11-15 签收，见 §2 末尾与 `docs/rk023_audit.md`；RK-021 UI 素材已于 2026-11-14 交付并通过用户验收（用户明确「做接口是后面的任务」），RK-020 背景已于 2026-11-14 交付并入库（`c6e3291`）、L1 灰盒已接入背景；RK-017 泣石像 + 苔鸦、RK-018 瓦片集 + FX、RK-019 Boss **P0 27 帧** 已于 2026-11-13 完成，RK-019 Boss **P1 16 帧** 已于 2026-11-14 完成，RK-022 SpriteFrames 接入已于 2026-11-12 完成，**RK-019 全部 43 帧已于 2026-11-14 用户验收通过**），此处只登记已完成项，便于复跑与交接。

| 项 | 状态 | 证据 |
|---|---|---|
| RK-014 玩家身体帧 idle 4 / run 6 / jump 2 | ✅ **已完成** | 条带 `player_idle_sheet_4f_32x32.png`(128×32)、`player_run_sheet_6f_32x32.png`(192×32)、`player_jump_rise_sheet_1f_32x32.png`+`player_jump_fall_sheet_1f_32x32.png`(各 32×32)；脚底全部 y31；jump 两帧 8 色、14×24 框、对称度 0.805/0.816；用户人工验收通过（2026-11-12） |
| RK-015 玩家攻击与防御帧 attack 11 / block 2 / parry 2（+FX） | ✅ **已完成（身体帧）** | `attack_1/2/3`(96/96/160×32)、`block`/`parry`(64×32)、`fx_slash_1/2/3`+`fx_guard_parry`；帧率 12/12/12/8/12 与 GDD §6.2 一致；记录在 `art_source/prompts/`；hurt/death（P1）留待下批 |
| 玩家帧总账 | 32 / 32 帧 | ✅ 全套入库（RK-014/015/015b），27 帧另加 hurt/death 5 帧 |
| 帧总账（全角色） | **122 / 122 帧** | ✅ 已入库 = 玩家 32 + 苔甲卫 21 + 泣石像 12 + 苔鸦 14 + **Boss 43**（P0 27 + P1 16）；**待做 0 帧**——GDD 帧表已全部落地，**M2 全部任务已完成**（RK-023 于 2026-11-15 完成，证据见 §12 RK-023 行；RK-021 UI 素材已交付并验收，HUD 接口属后续任务）；背景 RK-020 已交付入库（`c6e3291`）并接入 L1 灰盒，L2/Boss 待关卡场景 |
| RK-016 苔甲卫 **21 帧** + 锤层 16 帧 | ✅ **已完成** | 身体 6 条条带 `assets/sprites/enemies/mossguard/mossguard_{idle 4f/walk 6f/windup 3f/sweep 2f/stagger 1f/death 5f}_32x32.png`（128/192/96/64/32/160×32，全部脚底 y31、可见框 ≤24×24、7 色、描边环 gaps=0）；锤子层 5 条 `assets/sprites/weapon/weapon_enemy_mossguard_*_96x32.png`（16 帧，身体恒在 x32..63，`centered` + `offset.y=-16` 零运行时偏移）；11 个 `.import` 哈希/uid 校验通过；7 张原图 + 7 份 prompts 记录；credits §1/§2/§3 已登记；`out/verify/accept_mossguard.tscn` 实跑 `ok=6/6 frames_total=21`，第 3 页 CHAIN 串联 idle 1f → windup 3f@6fps → sweep 2f@12fps → hold 333ms = 1250ms；三条自检 exit 0（`check_palette --strict` 38 张 PASS，含 FX 免描边修订）。**攻击 v2 与 CHAIN 已由用户验收通过（2026-11-12）** |
| RK-017 泣石像 **12 帧** + 苔鸦 **14 帧**（+2 件 FX） | ✅ **已完成** | 9 条条带 `assets/sprites/enemies/{weeping_idol,moss_crow}/`（32×32/帧，W=64/96/128）+ 11 个 `.import`；泣石像 idle 2f@4 / charge 4f@8 / fire 2f@12 / shatter 4f@10，苔鸦 hover 4f@10 / telegraph 3f@8 / dive 2f@12 / climb 2f@10 / death 3f@10；FX 2 件 `assets/sprites/fx/weeping_idol_{stone_bullet_6x6,telegraph_mark_16x16}.png`（程序化，0 gen）。8 张原图 + 10 份 prompts 记录 + `_submit_log.jsonl`；credits §1/§2/§3 已登记。偏离原稿三处已披露（泣石像 idle/charge/fire 走程序化 0 gen、苔鸦可见框 16×12→18×15、telegraph 红眼用亮红 `#e43b44`），详见 handoff_rk017（2026-11-16 退役）§12。AI 计费合计 25 gen。`out/verify/accept_rk017.tscn` 实跑 `states=9 ok=9 missing=0 frames_total=26 out_of_box=0`；三条自检 exit 0（`check_palette --strict` 49 张、`check_art_source --strict` 36 张）。**用户验收通过（2026-11-13）**，提交 `412e6e6` |
| RK-018 temple 瓦片集 **8 张** + **3 件 FX**（附 Terrain 延伸） | ✅ **已完成** | 瓦片 `assets/tiles/temple/temple_{floor_top_a,floor_top_b,floor_moss_a,fill_stone,fill_moss,wall_side,platform_thin,ceiling_under}_16x16.png`（全 16×16、单张 ≤4 色、无 `#181425`、无描边）+ FX 3 件 `assets/sprites/fx/fx_{falling_rock_12x12,rock_debris_4x4,telegraph_mark_26x26}.png`（程序化，**0 gen**，全程序化）；2 份记录 `art_source/prompts/{temple_tileset_16x16,fx_falling_rock_debris}.md`；credits §1/§2/§3 已登记；`out/verify/accept_rk018.tscn` 三页（tiles/fx/montage）。**附 Terrain 延伸（0 gen）**：`temple_ground_{0000..1111}_16x16.png` 16 块 + `temple_ground_atlas_4x4_64x64.png` + `assets/tiles/temple/temple_tileset.tres`（Match Sides、1 terrain `temple_ground`、逐格 peering bit 与 mask 一一对应、物理层 0 = `world` 整格 16×16、Mask 空）；`scenes/levels/l2_temple.tscn` 手绘 52 格，`out/rk018/probe_l2_final.gd` 实测 `cells=52 missing_polygon=0 physics_layers=1 collision_layer=1`，`out/verify/probe_physics.tscn` 落体实测 `y=95.99 expect=96.00 on_floor=true`；Terrain 验收场景为 `out/verify/accept_rk018_terrain.tscn`。五条自检全 exit 0（`check_palette --strict` 77 张、`check_art_source --strict` 36 原图、`check_constitution`、`check_imports` 28/0、`audit_names` 77/0）。**碰撞体收尾（2026-11-13）**：8 张命名瓦片并入 `temple_tileset.tres` 的 source 1（图集 `temple_named_atlas_4x2_64x32.png`，4×2；md5 `4a5d39af…`），7 块整格碰撞 + `platform_thin` 顶 4 px 单向（`one_way = true`，视觉 y0–y5 有像素）；`out/verify/probe_platform.gd` 实测 `fall 91.99/92`、`rise 穿过`、`solid 被挡`；`drop-through` 属运行时行为，移交 M3 玩家脚本。**用户验收通过（2026-11-13）**，提交 `227f6b6` |
| RK-019 Boss **43 帧**（身体 8 条 + 剑层 8 条，P0 27 + P1 16） | ✅ **已完成（P0+P1，2026-11-14 用户验收通过）** | 身体 `assets/sprites/enemies/boss/boss_{idle,walk,sweep,stomp,leap,throw}_sheet_{4,4,5,6,4,4}f_64x64.png`（256/256/320/384/256/256×64）+ 剑层 `assets/sprites/weapon/weapon_enemy_boss_*_sheet_*f_192x64.png`（768/768/960/1152/768/768×64，身体恒在 x64..127，剑长 62 px）；帧率 6/8/10/10/12/10、loop 仅 idle+walk，与 `docs/GDD.md:653-660` 一致；27 帧逐帧可见框 x∈[8,55] / y∈[0,63]、脚底全 y=63、每条 8 色（剑层 5–7 色）、alpha 仅 0/255、描边 0 缺口；剑视觉长度实测 ≥63.5 px（规格 ≥58）。两个 SpriteFrames `data/sprite_frames/boss_{body,weapon}_frames.tres`（6 动画 / 27 region / ext 6）；`offset=(0,-32)` 由 AnimatedSprite2D 节点承担（Godot 4 的 SpriteFrames 无逐帧 offset）。12 个 `.import` 由 `out/rk018/mkimport.py` 生成；记录 `art_source/prompts/boss_aldric_p0.md`；credits §1/§2/§3 已登记。验收场景 `out/verify/accept_rk019_boss.tscn`（6 页：6 套 P0 1× / 剑层 2× 对齐 / 头冠与握柄 4× / 五角色剪影 / **页 5 phase_shift 8 帧** / **页 6 death 8 帧**，W 键叠剑层）headless `summary body=8 weapon=8 silhouette=5 bad=0` exit 0，有窗截图 `out/verify/accept_rk019_boss_page{1_play,2_overview,3_align,4_detail,5_silhouette,6_phase,7_death}.png` + `accept_rk019_boss_page6_phase.png`。**sweep 前摇重做（2026-11-14）**：低姿横扫的 f0/f1 改为「沉胯后坐 + 举剑过肩 + 整刃亮橙」的强前摇（新增 `hot` 整刃橙模式，剑层 6→7 色），命中帧取消透视缩短改满长横扫；身体 md5 `30248af2…`、剑层 md5 `d71356b1…`，剑长 63.6–64.1 px 全帧。**注意**：帧表锁死 5f@10 = 0.5 s，GDD 要的 0.55 s 前摇需 gameplay 冻结 f1 补齐。**P1 16 帧（2026-11-14）**：身体 `boss_{phase_shift,death}_sheet_8f_64x64.png`（各 512×64、8 色）+ 剑层 `weapon_enemy_boss_{phase_shift,death}_sheet_8f_192x64.png`（各 1536×64、7/6 色）；帧率 6/6、loop 0；逐帧可见框 x∈[8,55]、底行全 63、alpha 仅 0/255、描边 0 缺口；剑视觉长度 63.6…75.9 px（阶段二要求 74）；`.tres` 扩到 8 动画 / 43 region / 8 ext。P1 先用 PixelLab 试作两轮 11.1 gen **全部报废**（跪姿读不出、death 尸体宽 55–56 > 48、AI 帧内画剑且手部锚点漂移 3–8 px），改回与 P0 同一套程序化 rig（`out/rk019/p1_anim.py`，0 gen，剑层 pivot 取该帧 `hd_n`），报废记录见 `art_source/prompts/boss_aldric_p1.md`。六条自检全 exit 0。**路线偏离**：身体帧改为本地程序化绘制（0 gen，无生图通道），详见 `art_source/prompts/boss_aldric_p0.md` 与 credits §3。**用户验收通过（2026-11-14）**：43 帧按原样通过、无返工；可选微调（刃根半宽 3.5→2.6）**未采纳**；提交 `36ab328`（资产 + 记录）、`9d6e5bb`（规则文档）。 |

| RK-020 三层视差背景 **三套 × 3 层**（L1 苔痕前庭 / L2 断旗回廊 / Boss 锈王座厅） | ✅ **已交付 + 用户验收通过（commit `c6e3291`）** | 背景 `assets/backgrounds/{l1_temple,l2_ruin,boss}/bg_{l1\|l2\|boss}_{far,mid,near}_320x180.png` 共 9 张（320×180、可平铺、alpha 仅 0/255）+ 9 个 `.import`（`out/rk018/mkimport.py`，Nearest/无 mipmap/无损）；色数 远4（**L2 为 8、Boss 为 5**）/中7..8/近8..9（上限 L1/Boss 4/8/10、L2 8/8/10，按场景分档），逐像素禁色 0 次、32×32 分块危险色 0、全屏占比 0%；接缝 wrap/limit：l1 2.62/6.56、11.32/21.71、28.00/58.67；l2 **5.53/17.61、0.00/34.17**、38.22/92.67；boss **3.83/3.83、4.96/36.68、0.00/68.00**（判据改「按列平均色差 p95」，旧 p99 口径已废弃并说明）；§5.2 合成带 y116..148 均明度 l1 0.4697 / l2 **0.4795** / boss **0.4777**，对玩家 idle L=0.2645 的差 0.2052/**0.2150**/**0.2132** ≥ 0.20；**0 gen**（L2/Boss 全程序化 `out/rk020/bg_{l2,boss}.py`，L2 的远层城墙由 16×16 瓦片模块 `tools/bg_gen/wall_tiles.py` 拼成单张 320×180、Boss 的中层砖墙由 16×16 锈橙砖石模块 `tools/bg_gen/boss_walls.py` 拼成单张 320×180；L1 按用户裁定用上一轮 10 张 PixelLab 静物件原图（从 `.godot/imported/*.ctex` 无损取回，未新消耗生成额度）+ 程序化近层，链 `recover_ctex.py`→`build_bg_far.py`→`build_bg_mid.py`→`compose_bg_mid.py`→`finalize_l1.py`；公共 `bg_tools.py`/`bg_kit.py`/`band_fit.py`，重放像素级一致）；3 份记录 `art_source/prompts/bg_{l1_temple,l2_ruin,boss}_parallax.md`；`tools/check_palette.py` 的 `OUTLINE_EXEMPT_DIRS` 增 `assets/backgrounds`（§4.4 背景无描边）；验收场景 `out/verify/accept_rk020.tscn`（6 页：三层叠加+**RK-018 地板 + 玩家 idle** / 单层 2× 拼接 / 真 `Parallax2D` 横扫实测 **0.200/0.500/0.800** / 灰度对照），headless `summary scenes=3 bad=0` exit 0；**L2 按用户 m01010/m01020 改版**：拆掉中层亮雾带（只留前景断旗/苔藓 + 后景城墙），城墙改亮石 + 16×16 瓦片模块拼贴，带塌砖/裂缝/缺角/锈渍/苔藓附着（苔只长墙下 55%，贴地 10 行潮湿带），4 座券洞保留，远层 8 色；验收判据同步改两处——`MAX_COLORS` 按场景逐层（L2 远层上限 8）、§3.6「越远对比/饱和越低」由 L_std 排序改为**平均饱和度**排序（L2 实测远 0.1558 < 中 0.1974、远 0.1558 < 近 0.1730，远层最低成立；L_std 仍打印仅供参考）；四条自检 exit 0（`check_palette --strict` 103 张、`check_art_source --strict` 36 原图/18 记录、`check_constitution`、验收场景）。**Boss 按用户 m01708 去点阵**（把 `bg_tools.shade()` 的 Bayer 4×4 抖动全部拆掉：中层墙脚改三段实砌亮带、远层暗夜与石地改整行色阶；纯橙族上限 0.4584 够不到 0.4645，故最底 11 px 保留 cream 火光档）；**未接入 `scenes/levels/*`**（关卡接视差属后续任务，见 handoff_rk020（2026-11-16 退役）§9）；**断旗下方补旗杆 + 破碎柱础**（用户 m00756/m00787 裁定：柱础 15 px 宽、顶缘 5..7 px，杆身 7 px，剥蚀缺口/斜裂纹/裂础/崩落碎石/苔藓，三套同参数，`bg_tools.flag_pole()`，与断旗同层同步滚动；L2 大旗布底 y=130 故杆仅 10 px，已目检可接受并登记）；**L1 已接入关卡**（2026-11-14，用户 m03026 批准推荐方案）：`scenes/levels/l1_graybox.tscn` 加 `Background` 节点（`scenes/backgrounds/parallax_bg.tscn`，`scene_key=l1_temple`，三层 0.2/0.5/0.8 由脚本 `_ready()` 建、`repeat_size=(320,0)`、`repeat_times=3`、父节点 `z_index=-10`），同时删掉 `graybox_level.gd` 里 3200×180 的 `Polygon2D` 背景（`_build_backdrop` 与 `COLOR_BACKDROP` 一并删除）；headless 跑 `scenes/levels/l1_graybox.tscn` → `[bg] layer=far/mid/near` + `[bg] ready scene_key=l1_temple layers=3`，exit 0；三点截图（x=320/1600/3000）无接缝、z 序正确；接入指南 `docs/background_integration.md`（三步接入 / 参数表 / 5 条硬约束 / 自检清单 / 已知坑 / 未接入关卡）。L2/Boss 仍无可用关卡场景（GDD §6.2 4200 px、§6.3 480 px），待关卡设计。**2026-11-14 采纳用户手改 5 张**（用户 m03491 裁定：五张全部采纳 / 铁链为有意删除 / 让生成器能匹配新 PNG）：L1 中层旗杆上段补 7 px（`49f0ac5c…`）、L2 远层在已有点位重上色 105 px 无增删（`48fc2696…`）、Boss 中层拱洞附近加 127/删 17/改色 13 px（`d7ceb4d2…`）、L2 近层与 Boss 近层铁链整段删除（`b7843057…` / `0acd9382…`，不透明顶缘 126→140、118→140）；改动未直接覆盖文件，而是登记进生成器（`tools/bg_gen/hand_edits.py` 像素补丁 + `DRAW_CHAINS=False` + `flag_pole(stub_rows=7)`），整链复跑后 5 张与用户导出 PNG 逐像素 `pixel_diff=0`；四条自检复跑全绿（`check_palette --strict` 103 张、`check_art_source --strict` 46 原图、`check_constitution`、验收场景 `summary scenes=3 bad=0`）

| RK-021 UI 素材：玩家血条 60×4 / Boss 血条 200×5（+阶段二）/ 8×8 字模 **6 张**（0 gen） | ✅ **已完成 + 用户验收通过（2026-11-14）** | `assets/ui/ui_player_hp_bar_{full,track}_60x4.png`（3/2 色）、`assets/ui/ui_boss_hp_bar_{full,track}_200x5.png` + `ui_boss_hp_bar_p2_full_200x5.png`（4/2/4 色）、`assets/fonts/ui_font_8x8_atlas_128x32.png`（128×32、16×4 格、64 字符、2 色）；**尺寸口径 = 边框计入**（60×4 内部 58×2、200×5 内部 198×3），放在 GDD 指定 (8,8)/(60,160) 后右缘 68/260，均不出屏；颜色全在 Endesga 32、alpha 仅 0/255、外轮廓 1 px `#181425` 闭合（`assets/ui`、`assets/fonts` 不在 `OUTLINE_EXEMPT_DIRS` 内）；字模 5×6 主体 + 1 px 描边 + 孔内填 `#181425`，ascent 8/descent 0/advance 8 等宽，字符集 `space A–Z 0–9 . , : ; ! ? ' " - + / % ( ) < > = * # & @ [ ] _ $ ~ \|`（无小写，界面统一大写）；**0 gen 全程序化**，生成器入库 `tools/ui_gen/build_ui.py`（确定性、自带色板/alpha/描边断言，`--check` 只断言不写盘）；加载器 `scripts/ui/ui_font_8x8.gd`（`class_name UIFont8x8`，优先读磁盘 PNG、导出包回落 `.ctex`）；6 个 `.import` 由 `out/rk018/mkimport.py` 生成（uid `1wu5td3wirg8k` / `3fwuafrmcx1vp` / `2mmaq1j5b6l9k` / `29r9c1y0apbnl` / `2zmiyubi2atjp` / `u2fn7aihqsb6`）；记录 `art_source/prompts/rk021_ui.md`、交接 handoff_rk021（2026-11-16 退役）；验收场景 `out/verify/accept_rk021.tscn` headless 实测 `summary bars=5 font_chars=64 verdict=ok`（8 行 check 全 ok，`bad=0 half=0 gap=0`）；三条自检 exit 0（`check_palette --strict` 109 张、`check_art_source --strict` 46 原图/19 记录、`check_constitution`）。**HUD 实现属 RK-037/RK-045**（用户 2026-11-14 裁定：先做美术资产，做接口是后面的任务）；用户验收通过（2026-11-14），存档 `9153248` |
| RK-059 场景道具 props 全套（15 个文件：props 9 + 瓦片 1 + FX 5，0 gen） | ✅ **已完成（S1–S7 全部通过；15 个文件入库，S7 总验收 `bad=0`）** | style-bible §1.3 补 10 行尺寸、§4.9/§4.10 定描边归属；`tools/mkimport.py`（.import 确定性生成器，哈希 `md5("res://"+rel)`、uid 由路径派生并全局去重、`--check` 不写盘）；`tools/prop_gen/build_props.py` 骨架（复用 `tools/pixelize.py` 的色板/读图/描边环，断言尺寸/帧数/色板/alpha/禁纯黑/白色连通 ≤4/描边闭合/用色上限/条带等宽，`--check` 只断言）；`assets/README.md` props 前缀改正 `props_`。**S2（2026-11-15）**：五件机关道具已入库 `assets/sprites/props/` —— `props_checkpoint_pillar_light_sheet_3f_16x40.png`（48×40，3 帧：暗/亮一档/亮两档）、`props_save_marker_8x16.png`、`props_stele_12x28.png`、`props_gate_closed_32x64.png`、`props_gate_open_32x64.png`（暖光锥 + 光斑）；全 6–8 色、alpha 仅 0/255、1 px `#181425` 闭合描边（按 §4.9）；5 个 `.import`（uid `08hehfkpwiu0c/0dyxuasnag8b9/09t5ghzxaxdm3/0r294floy5lby/0o4xk9vb23ybp`）；记录 `art_source/prompts/props_rk059_mechanisms.md`。**交付流程改两段式**（用户 2026-11-15 裁定）：生成 → `art_source/` 原始区 → 人工验收 → `assets/` 成品区；本批五张已按例外复制回 `art_source/sprites/props/20261115_proc_*_v1.png`，生成器 `build_props.py` 改为默认 `--stage` 写 art_source、`--promote` 才进 assets。**S3 灰盒接入（2026-11-15，commit `7cf4088`）**：`scripts/levels/graybox_level.gd` 把检查点柱 / SAVE 标记 / 石碑 / 终点门四类 `Polygon2D` 占位换成 props `Sprite2D`（`PROPS_CHECKPOINT/SAVE_MARKER/STELE/GATE_CLOSED/GATE_OPEN` 五个 preload、`centered=false`、帧底贴地），检查点柱用 `_build_checkpoint_frames()` 建 in-memory `SpriteFrames`（`off` 单帧 + `light` 3 帧 `CHECKPOINT_FPS=10`、不循环、停末帧 = 0.30s），激活时 `play("light")` 并打日志 `checkpoint_light id=… frames=3 fps=10 dur=0.30s`；`scenes/levels/l1_graybox.tscn` 挂 `art_skin`。**S4 Boss 场地三件（commit `6d2e998`）**：`props_boss_pillar_24x64.png`（uid `0xl9l506rcsjk`）、`props_rubble_platform_48x8.png`（uid `0urldtzcqnfix`）、`props_heal_fountain_24x24.png`（uid `05w1ak67njvei`）+ 3 个 `.import`，记录 `art_source/prompts/props_rk059_boss_arena.md`。**S5 残留 FX 5 件（commit `c057d18`）**：`fx_telegraph_mark_48x48.png`（uid `04nk7sm4su0f8`）、`fx_telegraph_mark_24x24.png`（`095mlylovy6na`）、`fx_shockwave_16x10.png`（`0nny9ak3g2bpu`）、`fx_stomp_crack_48x8.png`（`0n6of7grdt2eq`）、`fx_crown_shard_8x8.png`（`03xe04vg9rz9f`），记录 `art_source/prompts/fx_rk059_boss_attacks.md`。**S6 L2 机关两件（commit `ba12f39`）**：`props_slab_crumble_sheet_3f_16x8.png`（48×8、3 帧、7 色、uid `0e00ktutplxst`）、`temple_spikes_16x16.png`（4 色、uid `0xz51nu56vvl7`），记录 `art_source/prompts/props_rk059_l2_traps.md`。**S7 总验收（2026-11-15）**：`out/verify/accept_rk059_props.tscn` + `.gd` 覆盖 15 个文件，逐张断言条带尺寸 = 帧宽×帧数 × 帧高、alpha 仅 0/255、色 ⊆ Endesga 32、禁纯黑、用色上限（props 8 / 瓦片 4 / FX 4）、props 外轮廓全为 1 px `#181425`（§4.9，瓦片与 FX 按 §4.10/§4.5 免查）；`godot --headless --quit-after 20` 输出 15 行 `verdict=ok` + `[verify] summary files=15 props=9 tile=1 fx=5 bad=0 verdict=ok`，exit 0；截图 `out/rk059/shots/accept_rk059_props.png`（1× 贴地排布 + FX 独立基线）。**剩余（不属于 RK-059 资产范围）**：props/FX 接入 Boss 场地与 L2 场景（灰盒当前只接了 S2 五件） |

| RK-023 第 07 课初值校准 + 入库检查（12 问 / 命名正则 / prompts 记录） | ✅ **已完成（2026-11-15；机器项全通过，204 处人工签核已签收）** | **工具层（可复跑，全部入库）**：`tools/check_asset_names.py`（全 `assets/` 126 张命名 + 条带 n×fw==W + 尺寸后缀 + snake_case + 禁版本号/日期/final/copy + 目录前缀）、`tools/check_imports.py`（126 个 `.import` 的 ctex 哈希 = `md5("res://"+rel)`、source_file、uid 唯一、PNG 配对、`compress/mode=0`、`mipmaps/generate=false`，失败即 exit 1）、`tools/check_appendix_a.py`（附录 A 十二问：Q1/Q2/Q3/Q4/Q7/Q8/Q11/Q12 机器判、Q5/Q6/Q9/Q10 人工占位，`--md` 出逐图表、`--silhouette` 出 Q9 盲测图）、`tools/check_art_metrics.py`（附录 B 十二项，270 条结果；M2 按裁定改「石族 ≥70%」，A+B 仅作诊断）、`tools/run_checks.py`（7 项统一入口，`--fast` 跳过 art_metrics）、`tools/requirements.txt`（numpy / pillow）、`tools/recolor_tiles.py`（0 gen 派生冷色图集 + 冷色 TileSet，`--check` 只断言）、`tools/mkimport.py`；`tools/check_palette.py` 缺 numpy 时打印解释器提示并 exit 2（算法未改）。**`out/` 依赖已解除**：`out/rk018/audit_names.py`、`check_imports.py` 的能力被上面两个脚本吸收并加严（全目录 + 失败退出）。**资产与文档**：credits 补登 15 个此前未登记文件（9 背景 + 5 UI + 1 字模），Q12 覆盖 126/126（credits 106 + prompts 20）；L1 与 L2 统一到 temple 图集（新增冷色图集 2 张 + `temple_cold_tileset.tres`，Boss 关保留暖橙；`level_layout.gd` 加 `@export tile_palette`，未知值告警回退 warm）；`tests/tile_palette_test.gd`（`palette_cold/skin_uses_atlas/foundation_present/palette_warm/palette_unknown_fallback/tileset_cold` 六断言，`fails=0`）；`docs/tools.md`（解释器固定 + 脚本清单 + 命令 + CI 对应 + 故障表）；`docs/rk023_audit.md`（§1 M2 口径裁定 + §2 附录 A 十二问 + 逐图 126 行表 + 签核栏 + §3 附录 B 十二项 + §4 60 FPS + §5 未实现清单 + §6 复跑与新克隆实证）；`docs/evidence/rk023_l1_art_320x180.png`（入册截图，sha256 `6abec0cd…`）。**验收数据**：`run_checks.py` 7 项全 PASS exit 0（palette 126 张 bad=0、其中 52 张免描边；art_source 61 原图；appendix_a 126 张 0「否」）；**60 FPS**：`tests/art_full_test.gd` 窗口实测 `[perf] summary samples=33 fps_min=60 fps_max=60 fps_avg=60.0 goal=true frames=2108` + `[perf] PASS`；**新克隆实证**：616 个未忽略文件复制到 `out/verify/clone_check/` 后 `run_checks --fast` 7 项 exit 0（imports 提示 126 个 ctex 暂不存在属预期）；5 个 headless 回归全 exit 0（movement / l1_traversal / scene_contract / jump_height / anim_contract）。**未闭环**：204 处人工签核（Q5 59 / Q6 36 / Q9 36 / Q10 73，签核栏 `docs/rk023_audit.md` §2.3）、M10/M11 留 RK-022 二期、L2/Boss 关卡 60 FPS 待关卡建立后补测 |

复跑（2026-11-15，RK-023 起统一入口）：
```bash
py -3.12 tools/run_checks.py             # RK-023 起统一入口：全量（8 项静态 + runtime_probes；B 组起含 data_contract；附录 B 的 M2/M3 读 docs/evidence 入册截图）
# 注：--fast 已于 2026-11-15 删除（它跳过度量，CI 因此从未执行附录 B 阈值）
py -3.12 tools/check_palette.py --strict # 单项：调色板/alpha/描边（126 张，FX/瓦片/背景免描边）
py -3.12 tools/check_art_source.py --strict
py -3.12 tools/check_constitution.py

# 动画资源：改了 data/anim_table.tres 后先校验；需要重建 SpriteFrames 才写盘
godot --headless --path . scenes/tests/sprite_frames_build.tscn                    # 默认 dry-run：只校验，不写盘
RK_BUILD_WRITE=1 godot --headless --path . scenes/tests/sprite_frames_build.tscn   # 真写盘（保留 .tres 的 uid）
godot --headless --path . scenes/tests/anim_contract_test.tscn
```

> 入口推荐场景 `scenes/tests/sprite_frames_build.tscn`（默认 dry-run）；`--script tools/build_sprite_frames.gd`（extends SceneTree）在 2026-11-28 实测 4.7 下**不再卡住**（设备 3/3 exit 0），但它会**真写** `data/sprite_frames/*.tres`，所以仍不默认推荐。写盘模式失败即不落盘（exit 1、0 文件变更），且 `_save_keep_uid()` 会把 `gd_resource` 与每条 `ext_resource` 的 uid 写回，避免把 uid 洗掉。Windows PowerShell 写法：`$env:RK_BUILD_WRITE=1; godot ...`，跑完 `git status` 只应看到预期的 `.tres`。
三条均 exit 0（2026-11-12）。

RK-017 美术验收（2026-11-13，`out/` 不入库，本机跑）：
```bash
godot --headless --path . out/verify/accept_rk017.tscn --quit-after 6
# 期望：summary states=9 ok=9 missing=0 frames_total=26  out_of_box=0
```

RK-019 Boss 美术验收（2026-11-13，`out/` 不入库，本机跑）：
```bash
python out/rk019/export.py          # 重导出 12 条 PNG（确定性，md5 应与记录一致）
python out/rk019/gen_tres.py        # 重生成两个 SpriteFrames（已入库的 .tres 不必重跑）
python out/rk019/check_blade.py     # 剑视觉长度，期望 FULL-frame min >= 58 px
python out/rk019/facts.py           # 逐帧 bbox / 色数 / 半透明 / md5 实测表

# P1 16 帧（2026-11-14）
python out/rk019/export_p1.py       # 重导出 4 条 PNG（身体 2 + 剑层 2）
python out/rk019/p1_blade.py        # P1 剑长，phase_shift f7/f8 期望 >= 74 px
python out/rk019/check_boss_imports.py   # 期望 boss imports: 16/16 ok

godot --headless --path . out/verify/accept_rk019_boss.tscn --quit-after 6
# 期望：summary body=8 weapon=8 silhouette=5 bad=0（exit 0）
```

RK-020 背景复跑与验收（2026-11-14，`out/` 不入库，本机跑）：
```powershell
& "<python>" tools/bg_gen/bg_l1.py --preview     # 三套各自重出 PNG + 指标
& "<python>" tools/bg_gen/bg_l2.py --preview
& "<python>" tools/bg_gen/bg_boss.py --preview

godot --headless --path . out/verify/accept_rk020.tscn --quit-after 900
# 期望：三场景 9 层 ok、band_L/diff 如上、parallax 0.200/0.500/0.800、summary scenes=3 bad=0（exit 0）
```

人工验收（有窗，两条路）：
```text
1) 编辑器 F6 跑 out/verify/accept_rk019_boss.tscn（不依赖 .ctex，新 PNG 也能看）
   1-7/TAB 翻页 · ←/→ 换动画 · SPACE 播放暂停 · ↑/↓ 单帧 · A 自动逐套演示 · G 网格 · W 叠剑层 · P 截图 · ESC
   页1 单套动画 2× 播放（默认，顶部 8 chip；剑层自动叠加）/ 页2 P0 六套 1× / 页3 身体+剑层 2× 对齐 /
   页4 头冠+握柄 4× / 页5 五角色剪影 / 页6 phase_shift 8 帧 / 页7 death 8 帧
2) 编辑器打开 scenes/enemies/boss.tscn 按 F6（16 张 PNG 均已导入，实测 state=idle frames=4 fps=6 weapon=on）
   ←/→ 换 8 套动画 · SPACE 播放暂停 · ↑/↓ 单帧；日志 [anim_preview] state=... weapon=on|missing
   两个场景都要先点一下游戏窗口拿焦点，否则按键会被编辑器吃掉
```
```
> 新 PNG 的 `.godot/imported/*.ctex` 未生成时，验收脚本按 RK-018 口径走 `Image.load_from_file` 兜底并打 `tres=atlas_missing`；16 张现已全部导入，实测打印 `tres=atlas_ok`（真 `load()` 校验）。

> **验收结论（2026-11-14）**：用户确认「美术验收通过」。43 帧（P0 27 + P1 16）按原样入库验收、无返工；可选微调（刃根半宽 3.5→2.6，让握持更轻）未采纳，留作后续可选。资产提交 `36ab328`、规则文档与本文档更新提交 `9d6e5bb`。**Boss 美术侧至此收尾**；战斗实现（RK-041–044）属 M5，本轮未动。

### M1 验收明细（2026-11-09 复跑）

| 检查 | 命令 / 场景 | 结果 |
|---|---|---|
| 宪法自检 | `python tools/check_constitution.py` | **退出 0**，9 项全 PASS（§1/§3/§4×3/§5×2/§6/§8；§4 的第三项是 autoload 脚本必须注册进 `project.godot`） |
| RK-004 ~ RK-009 | `scenes/tests/movement_test.tscn` | `[test] result fails=0`：S01–S12 全 PASS（S03 apex=21 帧、S04 高度 58.74 px 在 56±3 内、S05 落地 vy=414.5、S08 coyote 0.083 s、S10 buffer 0.083 s、S12 `reason=airborne`），拐角修正 `corrected_x=95.0 direct_x=200.0` |
| RK-010 ~ RK-012 | `scenes/tests/l1_traversal_test.tscn` | `[test] L1 PASS frames=2364 x=3131.9 goal=true respawns=0 camera_violations=0`；区段 S0→S8 依次触发（场景共 13 段）、2 个检查点 1080/2200 激活、低穹顶段可走可跳；稳定后 FPS=60（启动首帧 41 为加载抖动） |
| RK-001 ~ RK-003 | `scenes/tests/scene_contract_test.tscn` | `fails=0`：viewport 320×180、窗口 1280×720、`canvas_items`+integer、纹理 Nearest；Input Map 6 动作（手柄 8 路）、`layer_names` 7 行；碰撞盒 8×14、身体 16×24、`layer=2 mask=1` |

> **2026-11-09 追加：手感参数外置 + 半步重力复跑**（`PlayerTuning` 资源 + `_physics_process` 重力拆两半帧）。`movement fails=0`，变化项：S04 height=**56.07**、S05 fall=**0.283s** vy=**402.3**、S06 dx=**57.02**；L1 `frames=2108 x=3132.9 goal=true respawns=0 camera_violations=0`；契约 `fails=0`；宪法 exit 0。上表 2364 帧、58.74 px、414.5 等为**改前历史记录，按原样保留不覆盖**；本行是新的复跑口径。

复跑命令（Godot 4.7.2，逐条串行执行）：

```bash
godot --headless --path . --quit-after 900 scenes/tests/movement_test.tscn
godot --headless --path . --quit-after 5000 scenes/tests/l1_traversal_test.tscn
godot --headless --path . --quit-after 600 scenes/tests/scene_contract_test.tscn
python tools/check_constitution.py
```

**已知遗留（不阻断 M1 完成）**：AUD-01（动画时长与判定时长口径）与 AUD-09（`dead`/`death` 命名）已在 M2 的 `SpriteFrames`（RK-022）阶段拍板，修法与检查见 **`docs/audit-2026-11-12.md`**（重建稿；原件 `docs/audit-2026-11-08.md` 已丢失且从未进入 git 历史，编号沿用）。
