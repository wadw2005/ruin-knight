# 现存 BUG 台账（RK-023 收口后）

> 用途：新对话接手时逐条检查、修复。本文只登记事实与证据；修复方案是建议不是命令，动手前按宪法 §7 先给计划。
> 初版 2026-11-15 22:50，基线 `5372ca8`。**2026-11-16 20:5x 压缩整理**：已修条目压成一行，详情逐字迁入 `docs/history/bugs-archive-2026-11-16.md`；**2026-11-29** 为压回非空行上限，把 §2.2 已修总表整表迁入 `docs/history/bugs-archive-2026-11-28.md`。逐批修订记录见两档案文件头与 git log。
> 编号约定：初版 `B-01..B-10` 保留为历史编号，现行统一 `BUG-001` 起；对照见 §2.3。
> **本文的写法（2026-11-16 立；2026-11-27 放宽上限）**：一行一条；已修不展开（进档案）；未修 ≤30 行；正文 ≤320 行（不含空行），超出先归档；新增机制必须登记 §9（阶段 + 寿命 + 淘汰条件）。

> 上限放宽依据（2026-11-27）：原「未修 ≤15 行 / 正文 ≤260 行」在批3 期间被顶破——补登 BUG-095/096/102/103/104 时实测未修 19 行、正文 273 非空行，且每批仍在产生衍生条目。
> 上限的作用是逼归档，不是逼人不登记，所以按实测留约 1.5 倍余量重设（≤30 行 / ≤320 行）。
> 超限处置不变：先把已修明细迁 `docs/history/`，再写新内容；**不许为凑行数把不同组的 BUG 并成一行**（那会让按组派生失效）。
> 上限的**唯一真源是本文件头**：计划稿、派生日志、复盘稿只许指向这里、不得复述具体数字（复述即第二真源，见 §1.2 根因②）；历史稿按 §5 Q6=A 只加勘误、不改正文。
> **证据路径口径（2026-11-29 立）**：本文里凡出现 `out/...`（批次报告、探针、日志）都是本机临时证据——`out/` 已 gitignore、不入库，新克隆读不到；在库证据是提交哈希 + 正文。复查按命令重跑，不按路径找文件；新写条目引用 `out/` 时必须标注「未入库」。

---

## 0. 开工必读

1. 规则权威：`.github/copilot-instructions.md`（唯一）与 `AGENTS.md`（索引）；规则类问题先读再答，不凭记忆。
2. 工具与解释器：脚本清单与护栏用法见 `docs/tools.md`；解释器固定 `py -3.12`（系统 `python` 3.15 无 numpy，`tools/check_palette.py` 打提示并 exit 2 属预期）。
3. Godot 4.7.2 mono：`C:/Users/zhangxian/Downloads/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64.exe`；headless 一律用 `godot_run_headless`，`project_path` **必须是绝对路径**（传 `.` 只打横幅后挂死），不要用 pwsh 直跑 Godot（signal 11）。
4. 工作方式：§1 基线 → §2.1 未修表 → §3 详情；§4 是**缺口不是 BUG**，别当 BUG 改。每条先写能红的探针再改；一批一存档，停下汇报并给 commit message，由用户提交（宪法 §7.6）。
5. 不越界：只改本 BUG 范围文件；不动 `assets/` 像素与 md5、不改 `docs/style-bible.md` 阈值；带日期历史稿按 `Q6=A` 只加勘误（见 §5 红线）。

---

## 1. 基线（修 BUG 时不得回退）

| 项目 | 当前值（2026-11-28 全仓审计复跑） | 复跑命令 |
|---|---|---|
| 统一自检 | 10 行 = 9 项 PASS + `runtime_probes` SKIP（C 组接入；B 组起含 `data_contract`；批 1 起含 `coverage`），**未验证 2 条（M10 BLOCKED、无 Godot 时 `runtime_probes`）**，exit 0 | `py -3.12 tools/run_checks.py` |
| 素材规模 | 126 PNG / 126 `.import` | `py -3.12 tools/check_imports.py` |
| 调色板 | bad=0，52 张免描边 | `py -3.12 tools/check_palette.py --strict --quiet` |
| 附录 A | 126 张 0「否」；Q12 126/126；**人工 204 处已签收**（`tools/human_signoff.txt`） | `py -3.12 tools/check_appendix_a.py --quiet` |
| 附录 B | WARN 0；M1–M9 PASS；**M10 BLOCKED**（运行时未接线）；**M11 PASS**（机器判据）；**M12 PASS**（读签核）；M2 石族 0.9531 / M3 E 0.0000 | `py -3.12 tools/check_art_metrics.py --quiet` |
| 60 FPS | `samples=33 fps_min=60 fps_max=61 fps_avg=60.0 goal=true frames=2108` | 窗口跑 `scenes/tests/art_full_test.tscn` |
| headless 回归 | 11 个旧回归 `scenes/tests/*.tscn` exit 0；`scenes/tests/` 现 20 个（11 旧回归 + `gut_runner` 白名单 + C 批 4 探针 + 2026-11-29 新增 `respawn_fallback_test` + `data_contract_runtime_test` + 2026-12-04 M3 批 6 新增 `combat_probe` + 2026-12-05 M3 批 7 新增 `m3_probe`；其中 7 个探针由 `runtime_probes` 跑，无 Godot 时 SKIP）；golden 采集 19 个场景（11 tests + 8 关卡/预览） | `godot_run_headless --scene <scene>` |
| 数值回归（golden） | **19 场景 / 559 个指标**与 `tests/golden/scene_metrics.json` 一致（2026-11-28 F 批重采 528 → 529，见下方 F 批注；E1 后重采绑定 `e6aa8f7`、指标数不变，见 `49859ff`；2026-11-29 修复轮重采 529 → 539，`f77d662`，采集 HEAD `a07ad9b`；M3 入口前重采 539 → 559，2026-12-04 实测 `py -3.12 tools/compare_golden.py --allow-stale` 输出「19 个场景 / 559 个指标」，基线 `captured_commit`=`11efe18`） | `py -3.12 tools/compare_golden.py` |

> 批1 起 `run_checks.py` **能看见** M2/M3 的真实结果（读入库截图 `docs/evidence/rk023_l1_art_320x180.png`），因此上表前 8 项 PASS 现在等于「度量也过」，唯一的不确定项被显式标成 M10 BLOCKED。
> D 组（2026-11-16，BUG-031..036）只改 `docs/` 与 `data/anim_table.tres` 的 note 字段，**上表数值全部未变**；护栏 `py -3.12 tools/check_doc_refs.py` 的扫描篇数与引用数由脚本自己打印（本文不复制这些数字，避免改一处就过期），**脚本 exit 0** 才算过。
> 终点体验批次（2026-11-16，BUG-080/081/082/084）只改 5 个脚本，`data/` 与 `assets/` 零改动；golden 基线由 504 → **507** 指标（新增 `level|-|respawns` 与 jump_height 的 `fall_frames`，都是本轮日志里本来就有、上一版因抖动没被判稳定的项）。
> B 组（2026-11-16，BUG-004/014..022/085）golden 基线 507 → **516** 指标，重采后先 FAIL 18 处、逐条确认全是本批**预期差异**后才 `--write`：`anim|-|scene_guards 2→3`（S5 给 `SCENE_GUARDS` 加了 `scenes/enemies/boss.tscn`）、`build_sprite_frames|mode=dry_run|files 6→8`（新增 boss/body + boss/weapon 两层）、以及 `scenes/tests/level_data_check.tscn` 的 16 条 `data|*|frames 1→0` / `data|*|idle_fps 1.0→0.0`（S2 把 `prop_def.gd` 的 `frames`/`idle_fps` 默认值清零，非 checkpoint 道具本就不该有动画帧，dump 只如实打印字段）。
> C 组运行时（2026-11-27，BUG-023..030/083/088/089，`6dfdd0e` / `a7b72a2`）与 F 批验收（`0b3c6c8` / `9b11c7a` / `df0e0b4`）让 golden 516 → **528**，三处来源：①`follow_camera` 缺省改 0（BUG-026）后 7 个场景的 `camera|room=3200x180|*` 28 键整组改名；②BUG-105 给 `checkpoint_keep` 加 `state=kept` 判别键后 2 个场景各多 3 键；③`movement_test` 的 6 个 `expect_*` 首次被判稳定。基线同时开始记录 `captured_commit` / `captured_dirty` / `captured_at`（BUG-104）：来源路径脏或快照过期即打印 `[stale]` 并 exit 2。
> F 批四条（2026-11-28，BUG-076/087/106/107，`a8b3404`）再把基线 528 → **529**：`camera|room=0x0|*` 28 键整组改名为实际房间尺寸（净 0），`perf|result=PASS|avg_target` 新增 1 键；F 批基线 `c3bc1de`（采集 HEAD `a8b3404`）。E1 收口后重采绑定 `e6aa8f7`、指标数仍 529（`49859ff`，`captured_dirty=[]`）。

---

## 2. BUG 总表

### 2.1 未修（2026-11-28 收口：0 行；口径：BLOCKED/未验证项不计入「未修」，见 §1 首表「未验证」注与 §4 G-06 行）

> 在库 BUG 全部修复：E2 `09a0b21` 关闭 BUG-042..052 剩余四项；组 7 `e381ec0` 关闭 096 / 102 / 103 / 108 / 114 / 115。
> 逐条状态看 §2.2，详情在 §3 对应小节；新增问题按 §3.9-1 先登记再动手。

| ID | P | 一句话（详情见 §3） | 组 |
|---|---|---|---|

### 2.2 已修（详情在档案，本节不展开）

> 原表（24 行已修条目）整表迁入 `docs/history/bugs-archive-2026-11-28.md` §2.2，行序不变、内容不改；本节只留指针以满足台账非空行上限。 2026-12-01 追加 BUG-116（M3-PREP 收口），详情见同档案 §2.2b。
> 2026-12-04 追加 BUG-117（M3-09 转正），转自:M3-09
> 2026-12-04 追加 BUG-118（M3-10 转正），转自:M3-10
> 2026-12-04 追加 BUG-119（M3-11 转正），转自:M3-11
> 2026-12-04 追加 BUG-120（M3-14 转正），转自:M3-14
> 2026-12-04 追加 BUG-121（M3-15 转正），转自:M3-15
> 2026-12-04 追加 BUG-122（M3-20 转正），转自:M3-20
> 2026-12-04 追加 BUG-123（480/539 转正），转自:480/539
> 2026-12-04 追加 BUG-124（M3-24 转正，批5隐藏BUG），转自:M3-24
> 2026-12-04 追加 BUG-125（M3-23 转正，攻击判定跟随朝向），转自:M3-23
> 2026-12-04 追加 BUG-126（M3-25 转正，批 6 审计 R1），转自:M3-25
> 2026-12-04 追加 BUG-127（M3-26 转正，A1 受击硬直），转自:M3-26
> 2026-12-05 追加 BUG-128（M3-31 转正，批 7 探针门禁/余量/终态），转自:M3-31
> 2026-12-05 追加 BUG-129（M3-33 转正，批 7 探针计数活口径），转自:M3-33
> 2026-12-05 追加 BUG-130（M3-34 转正，体积红线并入 --exit），转自:M3-34
> 2026-12-05 追加 BUG-131（M3-01 转正，传送/重生复位运动中间态），转自:M3-01
> 2026-12-05 追加 BUG-132（M3-03 转正，land 断言与战斗中间态复位），转自:M3-03
> 2026-12-05 追加 BUG-133（M3-04 转正，S10 观测值 0.080→0.067），转自:M3-04
> 2026-12-05 追加 BUG-134（M3-06 转正，插件预检 fail-closed），转自:M3-06
> 2026-12-05 追加 BUG-135（M3-07 转正，ci 快照 note 旧口径），转自:M3-07
> 2026-12-05 追加 BUG-136（M3-08 转正，战斗字段值断言），转自:M3-08
> 2026-12-05 追加 BUG-137（M3-35 转正，U 项超期判据误报），转自:M3-35
> 2026-12-05 追加 BUG-138（U-02 转正，M3 试玩签收，签收记录非缺陷），转自:U-02
> 2026-12-05 追加 BUG-139（M3-19 转正，M3 脚本 .uid 边车补齐），转自:M3-19
> 2026-12-05 追加 BUG-140（M3-22 转正，档案 §2.2f/g 回填，原 §2.2f 改名 §2.2h），转自:M3-22
> 2026-12-05 追加 BUG-141（M3-28 转正，三项测试缺口），转自:M3-28
> 2026-12-05 追加 BUG-142（M3-30 转正，docs 行号引用失效与复扫），转自:M3-30
> 2026-12-05 追加 BUG-143（M3-38 转正，复扫口径与计数统一为 4 文件 18 处），转自:M3-38
> 2026-12-05 追加 BUG-144（M3-39 转正，§10 解释器口径），转自:M3-39
> 2026-12-05 追加 BUG-144（M3-40 转正，E-04 键名），转自:M3-40
> 2026-12-05 追加 BUG-144（M3-41 转正，体积/盖章时点），转自:M3-41
> 2026-12-05 追加 BUG-144（M3-44 转正，H-06 日期口径），转自:M3-44
> 2026-12-05 追加 BUG-144（M3-45 转正，README 校验命令），转自:M3-45
> 2026-12-05 追加 BUG-144（M3-47 转正，500/559 文档口径），转自:M3-47
> 2026-12-05 追加 BUG-144（M3-48 转正，scan 文档同步），转自:M3-48
> 2026-12-05 追加 BUG-144（M3-49 转正，backlog 状态），转自:M3-49
> 2026-12-05 追加 BUG-144（M3-50 转正，out/ 未入库标注），转自:M3-50
> 2026-12-05 追加 BUG-144（M3-51 转正，出口记录 §5 带入清单），转自:M3-51
> 2026-12-05 追加 BUG-144（M3-52 转正，M3-29 行号），转自:M3-52
> 2026-12-05 追加 BUG-144（M3-53 转正，归档 README 行号时点），转自:M3-53
> 2026-12-05 追加 BUG-144（M3-54 转正，出口记录 §2 计数），转自:M3-54
> 2026-12-05 追加 BUG-144（M3-55 转正，H-06 生命周期），转自:M3-55
> 2026-12-05 追加 BUG-144（M3-56 转正，归档措辞与文件表），转自:M3-56
> 2026-12-06 追加 BUG-145（O-2 转正，J4 合并扫 ID+risk），转自:O-2
> 2026-12-06 追加 BUG-146（O-3 转正，--write 同提交重写不自指），转自:O-3
> 2026-12-06 追加 BUG-147（M3-57 转正，§4 断表后续块对 J1–J9 不可见），转自:M3-57
> 2026-12-06 追加 BUG-148（S2 转正，A8 收口重采与 B7 四条执行），转自:S2
> 2026-12-06 追加 BUG-149（N2 转正，RK-024/026/028 探针覆盖），转自:N2
> 2026-12-06 追加 BUG-150（G-03 转正，FPS 范围声明入出口记录），转自:G-03
> 2026-12-06 追加 BUG-151（F3 转正，stagger 退出未守 ai_enabled 已修），转自:F3
> 2026-12-06 追加 BUG-152（F1 转正，苔甲卫 windup 末段 1–2 段受击吞招=保持霸体只补口径，非行为缺陷），转自:F1
> 2026-12-06 追加 BUG-153（F2 转正，_update_facing 死区 0.5 文档化补口径），转自:F2
> 2026-12-06 追加 BUG-154（M4-UID 转正，tracked .gd 与 .gd.uid 配对防复发断言落地 run_checks），转自:M4-UID
> 2026-12-06 追加 BUG-155（M4-ACT 转正，weeping_idol_enemy.gd activate_ai() 幂等守卫；weeping_idol_probe WI_activate_idempotent + moss_crow_probe MC_activate_idempotent 复验），转自:M4-ACT
> 2026-12-06 追加 BUG-156（RK033-F1 转正，俯冲判定盒 STATE_STAGGER 入态未回收 + MC_stagger 假绿，已修 _clear_dive_hitbox() + dive_frames/hb_before/hb_cleared 三断言），转自:RK033-F1
> 2026-12-06 追加 BUG-157（RK033-F2 转正，探针 12 tag vs dev 文档 11，实现 12 tag 为准），转自:RK033-F2
> 2026-12-06 追加 BUG-158（RK033-F3 转正，MC_death 断言 hp==0 口径正确、文档 is_valid()==false 有误），转自:RK033-F3
> 2026-12-06 追加 BUG-159（RK033-F4 转正，批 3 体积 899>600 overage 报备 + C1/C2/C3 拆分提交），转自:RK033-F4
> 2026-12-06 追加 BUG-160（A1 转正，苔甲卫 8 态 AI 落地并复用 mossguard_stats.tres，不建第二套数值表），转自:A1
> 2026-12-06 追加 BUG-161（M3-17 转正，死亡触发二者择一写死：敌人 died.connect 单入口 / 玩家 take_hit 内 _enter_dead），转自:M3-17
> 2026-12-06 追加 BUG-162（M3-27 转正，knockback 语义定稿为仅自身受击击退，招式不击退玩家，未新增字段），转自:M3-27
> 2026-12-06 追加 BUG-163（M3-29 转正，mossguard_stats.tres 改值 0.12 + 补 recover 0.55 + 判定盒偏移 13px 按 GDD），转自:M3-29
> 2026-12-06 追加 BUG-164（M3-43 转正，M3-29 订正来源同关：保留 active 字段，改值并补 recover），转自:M3-43
> 2026-12-06 追加 BUG-165（M3-32 转正，探针公共基类不抽，两探针各自稳定 + 批 2/3 复评结论不变），转自:M3-32
> 2026-12-06 追加 BUG-166（M3-18 转正，玩家重生显式 _hurtbox.set_disabled(false) 落地 RK-034，敌人侧复用 set_disabled），转自:M3-18
> 2026-12-06 追加 BUG-167（RK031-VIS 转正，苔甲卫视觉四缺口方案 A 批 5A 落地：前摇 0.55 s 变色/锤头橙可弹反/3f@6+0.05 s 预警帧 hold/AnimatedSprite2D 挂点），转自:RK031-VIS
> 2026-12-06 追加 BUG-168（RK033-VIS 转正，苔鸦六态映射 + telegraph 0.40 s hold 承接落点虚影 + STAGGER 复用收翅，批 5A 落地），转自:RK033-VIS

> 2026-12-06 追加 BUG-169（RK031-VIS-RECOVER 转正，RECOVER 改 stagger frame0 零橙像素 + EV_MG_recover 判别化断言橙==0，批 5B 落地），转自:RK031-VIS-RECOVER
> 2026-12-06 追加 BUG-170（RK031-VIS-PROBE 转正，EV_MG_recover 复用 _count_orange 判别化消除假绿，批 5B 落地），转自:RK031-VIS-PROBE
> 2026-12-06 追加 BUG-171（RK031-VIS-DOC 转正，batch05A dev §5.7 回改注记 m02004 取代运行时染橙为烘焙橙静态断言，文档未入库），转自:RK031-VIS-DOC
> 2026-12-06 追加 BUG-172（RK033-GROUND 转正，_probe_ground 向下 raycast 层 1 命中/回退两路探针，批 5B 落地），转自:RK033-GROUND
> 2026-12-06 追加 BUG-173（RK034-VIS 转正，倒地淡出 death_fade_duration=0.70 入 player_tuning.tres + 重生 alpha 复位探针，批 5B 落地），转自:RK034-VIS
> 2026-12-07 追加 BUG-174（M4-CI-P4 转正，P4_hole_no_skin 恒假——现象=CI runtime_probes exit 1 / data_contract_runtime_test exit 1；根因=6A terrain 替换 TextureRect 皮肤口径、graybox_level.gd:306 旧 skin 路径不再执行两边 0；修复=t47 双路判据 terrain tiles 与旧 TextureRect 两路都过才 PASS；防复发=每批本地跑全部 17 个运行时场景（12 探针 + 5 回归）不只探针；证据=CI job 146660471065 + 本机复现），转自:M4-CI-P4
> 2026-12-07 追加 BUG-175（RK033-FLY-RULE 转正，飞行单位不参与物理碰撞 + L1 空域布置约束由批 6B l1_final_probe LF_s5_airspace 固化——S5 天窗 gap=64.0 mid=2000.0 ground=116.0 y=68.5 空域贯通、LF_enemy_count=9、LF_enemy_dormant 全休眠，exit 0 10/10；实体碰撞盒需求归 RK033-GROUND-L2），转自:RK033-FLY-RULE
> 2026-12-07 追加 BUG-176（RK036-F1 转正，6B dev doc 抽样 cell 写错 (120,9)；根因=手写样本误取 S5 台阶下方空域 source=-1；修复=t53 改 dev doc :116 为 (120,7)、:130 注明 S5 平台顶 y=116→local112→cy=7 且 (120,9) 是平台下方空域；防复发=文档样本与探针实测值逐字对拍；证据=t54 复审确认探针 :120 输出 (120,7)=0 与文档一致），转自:RK036-F1
> 2026-12-07 追加 BUG-177（RK036-F2 转正，LF_enemy_dormant 反向验证 R3；根因=t50 漏做 R3 且 t53 首测误改 l1_traversal 的 combat_enabled=false（错对象，traversal 不断言敌人休眠）致误判 R3 无法构造——属叙事错误非判别力缺失；修复=t54 复审按文档 §7 R3 正确执行——注释探针 tests/l1_final_probe.gd:47 的 combat_enabled=false（默认 true）——实测 LF_enemy_dormant ok=false detail=(combat=true woke=1) + summary fails=1 + exit1；防复发=反向验证先对文档、再对探针自身注入点执行；证据=t54 独立实跑红，恢复后 10/10 绿），转自:RK036-F2
> 2026-12-07 追加 BUG-178（RK036-F3 转正，l1_final_probe 缺 Player 假绿；根因=_ready 只判 level==null 未判 p==null，Player 缺失会 null 解引用、协程中断、永不 quit(1)（挂起至超时非干净红）；修复=t53 加 p 空守卫（p==null → LF_build ok=false detail=(player_missing) + summary fails=1 + quit(1)），_build 改 get_node_or_null 且不重复计数；防复发=探针节点获取统一 get_node_or_null + fail-closed 守卫；证据=缺 Player 无守卫时 exit0 + null SCRIPT ERROR=假绿，加守卫后 exit1；t54 复审 Player_MISSING 改名夹具 exit1 确认），转自:RK036-F3
> 2026-12-08 追加 BUG-179（8A-ATKFX 转正，玩家攻击 FX 层从未渲染已修——player.gd 运行时 AttackFx + 探针 M_attack_fx + R1 反向），转自:8A-ATKFX
> 2026-12-08 追加 BUG-180（8A-IDOLVIS 转正，泣石像四态/石弹/落点虚影不可见已修——_build_visual + stone_bullet _sprite + 探针 EV_WI_build/states/mark/bullet），转自:8A-IDOLVIS
> 2026-12-08 追加 BUG-181（8A-CROWDEAD 转正，苔鸦空中死亡卡半空已修——_tick_dead 下落落地隐藏 + MC_dead_fall），转自:8A-CROWDEAD
> 2026-12-08 追加 BUG-182（8A-PARRYCD 转正，弹反后立刻出手已修——apply_attack_cooldown + STAGGER 冻结冷却 + AI/M_parry_cooldown），转自:8A-PARRYCD
> 2026-12-08 追加 BUG-183（8A-PARRYFX 转正，弹反火花未接线已修——player.gd 运行时 ParryFx 2f@12 + M_parry_fx），转自:8A-PARRYFX
> 2026-12-08 追加 BUG-184（8A-FACING 转正，出招转向已修——只在 PATROL/ALERT/CHASE 更新朝向 + AI_facing_lock），转自:8A-FACING
> 2026-12-08 追加 BUG-185（8A-RECOVER 转正，recover 冗余 0.55→0.35 用户实玩裁定 + GUT 范围断言），转自:8A-RECOVER
> 2026-12-08 追加 BUG-186（8A-HOVER 转正，苔鸦 hover 48→64 用户实玩裁定 + GUT hover==64 精确断言），转自:8A-HOVER
> 2026-12-08 追加 BUG-187（8A-GUT 转正，GUT 锁死调参值改 6 字段范围断言），转自:8A-GUT
> 2026-12-08 追加 BUG-188（8A-HOVERREG 转正，hover 64+amplitude 8 使悬停峰值纵向 72 px 超 detect_range.y=64 回归——t74 改 detect_range.y 96 + MC_detect_vertical 判别化），转自:8A-HOVERREG
> 2026-12-08 追加 BUG-189（8A-PROBETAG 转正，MC_detect_vertical 第 15 tag 未登记 dev §6.1——本批收口补一行 12 tag 与实现一致），转自:8A-PROBETAG
> 2026-12-08 追加 BUG-190（8A-COMBO 转正，连段输入窗口过短已修——全时段缓存、M_combo_early 反向必红），转自:8A-COMBO
> 2026-12-08 追加 BUG-191（RK037-F1 转正，血条 FILL_MAX 双常量已修——删 FILL_MAX 宽度唯一 BAR_SIZE.x，反向 A1 改 width 打红 hud 5 tag），转自:RK037-F1
> 2026-12-08 追加 BUG-192（8A-COMBO-DEAD 转正，_attack_active_end 死 helper 已删——grep=0 保留 _attack_step_total，无运行时反向以编译+全绿为证），转自:8A-COMBO-DEAD
> 2026-12-08 追加 BUG-193（RK034-F1 转正，亡敌复位探针缺证已修——e1/e2 都 take_hit(999)+_e1_pre_hp，反向 A3 打红），转自:RK034-F1
> 2026-12-08 追加 BUG-194（RK034-F2 转正，reset_full 清判定盒假绿已修——e1 5.0s/e2 0.5s 盒+_e1_box_active_s 守卫，反向 A4 靠 e1_ok 打红），转自:RK034-F2
> 2026-12-08 追加 BUG-195（RK034-PROBE-TERMINAL 转正，终态取样顺序耦合已修——_c_death_terminal 显式 await+elapsed_ok，反向 A6 打红），转自:RK034-PROBE-TERMINAL
> 2026-12-08 追加 BUG-196（RK031-VIS-STAGGER 转正，RECOVER/STAGGER 同帧已修——RECOVER body=idle/weapon=stagger，EV_MG_recover 区分），转自:RK031-VIS-STAGGER
> 2026-12-08 追加 BUG-197（M4-S5-AIRSPACE 转正，LF_s5_airspace 硬编码苔鸦悬停期望 68.0 随 hover_height 48→64 后 CI runtime_probes 会红——改 .tres 派生 116.0-hover_height + cy<=60 判别，反向两条唯一红），转自:M4-S5-AIRSPACE

### 2.3 初版编号对照（2026-11-28 对账）

初版 B-01..B-10 只在 2026-11-15 的初版计划中使用；B-01..B-05 的现行号仍有效。
**B-06..B-10 不再映射到现行 BUG 号**：原映射占用的 BUG-036 已归 D 组（031..036），
BUG-037..040 在台账中没有独立记录。按「初版映射只作历史」处理，实际落地见下表：

| 初版 | 原映射 | 对账结论（2026-11-28） |
|---|---|---|
| B-01 | BUG-001 | 保留 |
| B-02 | BUG-002 | 保留 |
| B-03 | BUG-018 + BUG-041（文档组） | 保留 |
| B-04 | BUG-019（文档组） | 保留 |
| B-05 | BUG-003 | 保留 |
| B-06 | BUG-036（冲突） | BUG-036 已被 D 组占用；「仓库卫生组」由组 7 六条（BUG-096/102/103/108/114/115）与本轮卫生项承接，不另占号 |
| B-07 | BUG-037 | 原指 `scripts` 目录下的 `junk.gd`；本轮已删除该文件与其 `.uid`，不另占号 |
| B-08 | BUG-038 | 原指 `.uid` 缺失；实测 tracked `.uid` **37 个**（2026-11-29 复核：`git ls-files '*.uid'` = 37，与 37 个 `.gd` 一一配对；组 8 归档时写的 38 是删 `junk.gd` 前的数），删 `junk.gd` 后其孤儿 `.uid` 一并删除，当前不复现 |
| B-09 | BUG-039 | 原指 credits 指向 `out/`；已由 BUG-031 的 `docs/credits.md` §0 口径覆盖（`tools/` 可复跑 / `out/` 未入库），BUG-039 无独立记录 |
| B-10 | BUG-040 | 原指新克隆冷色图集未实测；本轮在 `git archive` 冷启动副本跑 `recolor_tiles.py --check --tileset`，2 个图集均 OK，结果见本轮交接报告（`out/` 未入库） |

---

**编号复用（2026-11-16 立）**：`BUG-087/089/090..094` 在 B 组两轮（已回档）与现行台账含义不同——引用旧编号必须带阶段（例「B 组第一轮 BUG-069」）。对照表见 `docs/derived_bugs.md` §5.1；`BUG-070` 与现行 `BUG-076` 是同一问题的两次登记。**2026-11-29 裁定：对照表保留并标为历史存档**——删表会让旧档案与历史稿里的 090..094 含义无处可查，收益只是少 8 行。

## 3. 逐条详情（未修展开；已修见档案）

### 3.1 A 组（门禁）：已修 → 档案 §3.1

BUG-001..003、005..013 全修，验收数字见档案（M2 石族 0.9531 / M3 E 0.0000、M11 PASS、M10 BLOCKED）。**BUG-004 已修**（`1b40afa`），见 §2.2。

### 3.3 批1 衍生（BUG-053..060 + 072..075）：已处理 → 档案 §3.3

053/059 经 git 复核为**初判纠错**（非缺陷）；其余为签核凭据、BLOCKED 状态、历史稿勘误、backlog 版本与 dry-run 命令、`--fast` 兼容、空集与双向配对、M12 证据路径。

### 3.4 B 组：数据契约（批2，已修 2026-11-16）→ 明细见 `docs/history/bugs-archive-2026-11-16.md` §3.11

> 验收口径：`py -3.12 tools/check_data_contract.py` → 判据 A/B 两行报告 + `PASS` + exit 0（数字只抄工具输出）。
> 判据 A = `scripts/resources/*.gd` 的 `@export` 默认值必须为空；判据 B = 标了 `## @required` 的字段必须真的写进 `.tres`（写 0 算填）。

### 3.4b B 组补证：判据自检与运行时探针（BUG-097 / 099 → 档案 §3.15；BUG-100 / 101 → §3.13 / §3.14）

> B-2a 的 7 例 fixture、B-2b 的 18 项断言与全部反向注入原文已迁 `docs/history/bugs-archive-2026-11-16.md` §3.15（本文件有非空行上限，明细不再留在这里）。


### 3.5 C 组：运行时（批3，2026-11-27 已修 → `6dfdd0e` / `a7b72a2`，验收见提交与本节；原文留档 `out/handoff/C-batch-report.md`，未入库）

> 11 条全部修完，红→绿原文与三类断言留档在 `out/handoff/C-batch-report.md`（未入库）；在库证据是 `6dfdd0e` / `a7b72a2` 与本节。逐条事实与根因见 `docs/derived_bugs.md` §3。
> **本节不保留修复前的行号**：C 组改动已让那些偏移失效，留旧行号就是「引用没跟」（§1.2 ① 的同型错误）。
> 修完后的关键行为：重生点按「(x − trigger_offset.x, floor_y)」初始化（设计如此，见 §5 红线）；回访区域重打 `zone_enter`；
> 回碰低号检查点不再静默（留 `checkpoint_keep` 行，见 §3.8 BUG-105）；相机缺省改 0、必须显式注入；
> overlay 退场当帧不再可访问；测试数值改读 `data/` 且物理帧内不 `free`；面板保存改写 `user://tuning/`（快照不入库）。


### 3.6 D 组（文档对账 BUG-031..036）：已修 → 档案 §3.6

### 3.6b D 组衍生（BUG-077..079 + 086）：已修 → 档案 §3.6b

### 3.7 E 组工具与组 7 卫生（E1 `335c6ba` / `e6aa8f7`、E2 `09a0b21`、组 7 `e381ec0` 均已落地；衍生 102/103/108/109/110..115 见下）

- `check_art_metrics.py` `max_white_block`：已把 `side` / `count` 分开累计（`side` = 全图最长白边、`count` = 最大面积块），M6 阈值仍 `count <= 4`；5×5 现行即 FAIL，真红点是 2×2 块 + 1×3 条旧报 `2px/4px`。已修 `335c6ba`。
- `sprite_frames_builder.gd`：`FPS_ALLOWED` 改为唯一来源（`check_art_metrics.py` 解析该 const，失败 fail-closed）；新增 `validate_table()` 统一做帧宽整除判据，坏表报 `width_not_divisible`；生成场景入口与 `--script` 入口同走它。已修 `335c6ba`。
- `build_sprite_frames.gd` / `build_sprite_frames_runner.gd`：`--script` 在 4.7 实测不卡（3/3 exit 0），但会真写 `data/sprite_frames/*.tres`；注释改为推荐场景入口（默认 dry-run），不删文件。已修 `335c6ba`。
- `recolor_tiles.py:37-43` `SLOT_MAP` 把 `0xE8B796` 与 `0xEAD4AA` 都映射到 `0xC0CBDC`（双槽塌一色）；`--check` 用 PIL 重编码比 md5（Pillow 版本敏感）。**已修 `09a0b21`**：双槽下沉为显式 `ALLOWED_COLLAPSES` 并 fail-closed（新碰撞即报错）；`--check` 改为解码磁盘 RGBA 比较 `size` + `tobytes`，Pillow 版本差异不再假红。
- `tools/bg_gen/compose_bg_mid.py` 的 `build()` 以已入库成品为底板再叠（非幂等；修前底板读取在 `:120`，现 `build()` 在 `:129-132`）；`hand_edits.py` 盲写像素无断言；`recover_ctex.py` 读 `.godot/imported` 且硬编码前缀 `20261114`（修前 `:54` 默认值、`:69-70` 前缀过滤；现已参数化）。**已修 `09a0b21`**：底板改由 `build_bg_mid.build()` 现算（幂等）并加 `--check`/`--reference`；`hand_edits` 写前跑 `validate_ops`（形状 HxWx4、坐标范围、`x0<=x1`、颜色 `#rrggbb`）；`recover_ctex` 加 `--godot-dir`/`--out`/`--prefix`（默认前缀保留旧行为）与 `--self-test`。
- `__pycache__` 残留已清（仅无源 pyc 才算红，清理后余 14 个均有源且在 `.gitignore`）；`graybox_dump.gd` 默认改 dry-run（`out=- ok=true mode=dry_run`，`write=true` 才落盘）；`level_data_check.gd` docstring 已改为「只 load + 报类型」，正确性靠 graybox 对拍与 traversal。已修 `335c6ba` / `e6aa8f7`。

#### BUG-102（衍生自 C 批，2026-11-27，已修 `e381ec0`）：`runtime_probes` 门禁在 CI 曾永不执行

**事实**：C 批把 4 个探针场景接入 `tools/run_checks.py` 的 `runtime_probes` 步骤，Godot 发现顺序为 `RK_GODOT` → PATH `godot`/`godot4`；找不到时打「未验证: runtime_probes …」并返回 SKIP/exit 0。本机实测 `runtime_probes SKIP exit=0`；`.github/workflows/constitution.yml` 只跑 `python tools/check_constitution.py`，无 Godot 安装步骤 → CI 上该步骤永远 SKIP，门禁「通过」与「探针真跑过」解耦。

**复现**：`py -3.12 tools/run_checks.py --quiet` → `runtime_probes  SKIP  exit=0` + `未验证: runtime_probes（未找到 Godot…）`；反向（**沙箱外 / 正常桌面环境**）：设 `RK_GODOT` 指向真实 Godot 后同一命令输出 `runtime_probes PASS`；DSH 沙箱内会误报 FAIL，见下条补充与 BUG-108。

**2026-11-28 审计补充**：在 DSH 文件沙箱内设 `RK_GODOT` 跑同一命令，`runtime_probes` 反而 `FAIL exit=1`——`c2a_probe.tscn` 的 089 在 `ResourceSaver.save` 处 `result=19`（stderr `ERROR: Cannot save file 'user://tuning/...'`），因为 py 子进程里的 Godot 写 `user://` 被沙箱拦；同一场景经 `godot_run_headless` 跑为 `ok=true`、exit 0。该差异已按衍生单八字段上报监管窗口，2026-11-28 发号 **BUG-108**（见下）；编号落地前，不把「设 `RK_GODOT` 必 PASS」当成本机验收口径。

**根因分类**：④ 判据只覆盖一部分（覆盖「本机没装」，未覆盖「CI 永远没装」）。

**修法（已落地 `e381ec0`）**：`run_checks.py` 增加 `--require-godot`（找不到 Godot 即 FAIL，供有引擎的开发机）与 `--skip-runtime`（显式跳过，输出「跳过 1 项」而不是「全部通过」）；CI 改用 `--skip-runtime` 并在 workflow 注释里声明「探针只在本机执行」，不再冒充全量通过。**当时验收**（2026-11-27，临时口径）：CI 命令 = `python tools/run_checks.py --skip-runtime`；`--self-test` 5/5 覆盖「缺引擎时 `--require-godot` 判 FAIL」与「默认 SKIP」两态。该临时口径已被下方 2026-11-30 收口段取代。

**2026-11-30 M3-PREP 收口（已裁决：CI 装 Godot）**：`.github/workflows/constitution.yml` 改为安装 Godot 4.7.2（官方 linux x86_64；下载 URL、版本、sha256 全部写死，`sha256sum -c` 复核后断言版本串 `^(Godot Engine )?v?4\.7\.2\.stable(\.|$)`；官方 linux 构建实际输出 `4.7.2.stable.official.ed1daf0fb`，不带「Godot Engine v」横幅，首跑因此误红，`fed66af` 已改为可选前缀），`actions/cache` 以「版本 + sha256」为 key；之后依次执行 `godot --headless --path . --import`（无 `.godot` 的新克隆必须先重建全局类缓存，否则 `addons/gut` 的 `class_name` 解析失败且 GUT 会假绿退出 0）、`python tools/run_checks.py --require-godot --quiet`、GUT headless CLI（`-s addons/gut/gut_cmdln.gd -gdir=res://tests/gut -gexit`，除退出码外还断言 `All tests passed` 与 `Passing Tests` ≥1）。

**探针**：红 = PATH 无 `godot`/`godot4` 且未设 `RK_GODOT` 时跑 `--require-godot` → `FAIL: 1 项未通过（runtime_probes）`，exit 1；绿 = 本机按 `docs/tools.md` §5 复制出 881 文件的新克隆（**无** `.godot`），在克隆目录里依次跑上述三条命令：`[clone] import exit=0`、`[clone] gut exit=0`（`1/1 passed`、`---- All tests passed! ----`）、`[clone] run_checks exit=0`（`PASS: 9 项检查全部通过，未验证 1 条已汇总`，其中 `runtime_probes PASS`；不再出现「跳过 1 项」）。真实 GitHub Actions 已验证（2026-11-30）：首跑 run [`46419978401`](https://github.com/wadw2005/ruin-knight/actions/runs/46419978401)（`30239f5`）在「安装 Godot」step 因版本断言误红（`--version` 实际输出 `4.7.2.stable.official.ed1daf0fb`），其后 import / 机械自检 / GUT 等全部 skipped；`fed66af` 修正断言后，run [`46422790091`](https://github.com/wadw2005/ruin-knight/actions/runs/46422790091)（`fed66af`）conclusion=success，10 个 workflow step 全 success（含 import、`--require-godot`、GUT 双断言；Actions 页面另显示 Set up job 等，共 11 个显示项）。日志下载接口需认证，此处依据 GitHub Actions API 的 run/step 结论。
**影响面**：仅 `tools/run_checks.py` 与 CI workflow；不影响 gameplay 与现有检查（该入口现输出 9 行 = 8 项静态 + 运行时探针）。

#### BUG-103（衍生自 C 批，2026-11-27，已修 `e381ec0`）：`check_constitution.py` 白名单曾放行 `player_tuning_<ts>.tres`

**事实**：BUG-089 已把 F1 面板保存目录固定为 `user://tuning/`，`res://data/` 不再产生新快照；但 `tools/check_constitution.py:47-49` 的例外表仍白名单放行 `data/player_tuning_<ts>.tres`，注释写「允许保留」，与 BUG-020/089「消除生成源」相反。文件已不再生成，例外条目失去对应 BUG 行，属残留判据。

**复现**：`git grep -n "player_tuning_" tools/check_constitution.py` → 命中 3 行；`py -3.12 tools/run_checks.py --quiet` 绿，说明该例外当前无人触发、也无报警。

**根因分类**：② 同一事实写多处 + ③ 注释与判据相反（例外表未绑定未修 BUG 行）。

**修法（已落地 `e381ec0`）**：删除 `TUNING_SAVE` 白名单；快照改由 snake_case 时间戳判据识别（`player_tuning_<ts>.tres` 不再无条件放行），`--self-test` 覆盖该分支。**验收**：`check_constitution.py --self-test` PASS（时间戳快照判红、普通文件不判红）；`git ls-files` 对 `data/player_tuning_*` 0 命中。

**影响面**：仅 `tools/check_constitution.py` 例外表；删除后若仓库残留旧快照，constitution 会立即红，可顺带清残留。

#### BUG-108（衍生自 C 批验收，2026-11-28 发号，已修 `e381ec0`）：沙箱内设 `RK_GODOT` 跑门禁时 `runtime_probes` 曾假红

**事实**：`tools/run_checks.py` 用 `subprocess` 起 Godot 跑 4 个探针场景；在 DSH 文件沙箱内设 `RK_GODOT` 指向真实 Godot 时，`scenes/tests/c2a_probe.tscn` 的 089 断言在 `ResourceSaver.save` 处拿到 `result=19`（stderr `ERROR: Cannot save file 'user://tuning/…'`）→ `[probe] check tag=089 ok=false` → `runtime_probes FAIL exit=1`。同一场景经 `godot_run_headless`（工具通道）跑为 `ok=true`、exit 0。根因不是探针代码，而是宿主沙箱拦了 py 子进程的 `user://` 写入。

**复现**：设 `RK_GODOT` 后 `py -3.12 tools/run_checks.py` → `FAIL: 1 项未通过（runtime_probes）` RC=1；对照 `godot_run_headless scenes/tests/c2a_probe.tscn` → exit 0。

**根因分类**：④ 判据只覆盖一部分（只区分「找不到 Godot → SKIP」与「跑完 → PASS/FAIL」，没有「找到但写 `user://` 被拦」这一态）+ ③ 文档与实测相反（上方 BUG-102 原有「设 `RK_GODOT` 即 PASS」的复现句，已限定为沙箱外）。完整八字段见 `docs/supervision_ledger.md` §2.2.5。

**修法（已落地 `e381ec0`）**：①`run_checks` 增加 `user_write_denied()` 预检，命中时打 `runtime_probes BLOCKED reason=user_write_denied` 并计入「未验证」，不把环境限制算成探针 FAIL；②缺 Godot 时只有 `--require-godot` 才判 FAIL，默认 SKIP 并打印可判别行；③文档侧沙箱内改走 `godot_*` 逐场景跑并贴 exit 0 原文（已随本条改）。

**影响面**：仅本地在 DSH 沙箱内按台账复跑门禁的人；不涉及 gameplay、资产、`data/*.tres`。CI 已装 Godot 并跑 `--require-godot`（2026-11-30，BUG-102 收口），`--skip-runtime` 只留给未装引擎的本地环境；两者口径独立。

#### BUG-109（仓库卫生，2026-11-28 发号并当日修）：`assets/sprites/boss/.gitkeep` 是旧路径空占位

**事实**：`assets/sprites/boss/.gitkeep`（0 B，已跟踪）是 Boss 目录迁到 `assets/sprites/enemies/boss/` 之前的占位；现行 Boss 素材在后者（`boss_idle_sheet_4f_64x64.png` 等 8 条身体条带，共 43 帧；目录 16 个文件 = 8 PNG + 8 `.import`）。

**授权**：删除属 `assets/` 写域（§5 红线），2026-11-28 用户明确回「109删除」后才执行；全程未动任何 PNG、`.import`、md5。

**修法（本笔）**：`git rm assets/sprites/boss/.gitkeep` 并删空目录；Boss 素材仍在 `assets/sprites/enemies/boss/`（8 条身体条带 / 43 帧 + 各自 `.import`，零改动）。

**影响面**：零运行时影响；仅仓库卫生，以及「同一实体两条路径」的观感风险。

#### BUG-110（F 批工具债，2026-11-28 发号，归 E1）：`--accept-disappeared` 缺场景维度

**事实**：`tools/compare_golden.py` 的 `--accept-disappeared <key>=<cause>` 只接收指标键；同名指标跨 7 个场景时只能对 4 个指标键各登记一条成因，输出里无法区分成因对应哪个场景；成因只 `print`，不写入基线 JSON。

**复现**：`py -3.12 tools/compare_golden.py --write --accept-disappeared '<metric>=<cause>'` → 同名指标跨场景共用一条成因；`parse_accept_disappeared()` 返回的字典只有 metric 键。

**根因分类**：④ 判据只覆盖一部分（只按指标键，不按场景）。

**建议修法（E1，已落地 `e6aa8f7`）**：accept 键支持场景限定（`<scene>` + `<metric>=<cause>`，竖线连接）并保留旧 `<metric>=<cause>`（仅单场景可用）；`--self-test` 加「同名指标跨两场景」2 例与「旧写法单场景」1 例（16 → 19）。**验收**：`--self-test` 19/19；真基线 529 未重采、比对一致。

**影响面**：仅 `tools/compare_golden.py` 的审计粒度与文档；不影响运行时（写这条时基线 529 指标，2026-11-29 修复轮重采后为 539）。

#### BUG-111（F 批工具债，2026-11-28 发号，归 E1）：二次 `--write` 把基线自身记入 `captured_dirty`

**事实**：修改 `tests/golden/scene_metrics.json` 后再次运行 `--write`，`capture_metadata()` 的 `dirty_paths()` 会把基线文件本身算作来源脏路径，写进 `captured_dirty`；因 `tests/golden/` 属允许来源，不会 `[stale]`/exit 2，但元数据留下「来源脏」假陈述。本批靠先恢复 HEAD 基线再单次 `--write` 规避，最终 `captured_dirty=[]`。

**复现**：改基线后直接 `py -3.12 tools/compare_golden.py --write` → `captured_dirty` 含 `tests/golden/scene_metrics.json`。

**根因分类**：① 改一处引用没跟（基线目标路径未从来源脏路径集合排除）。

**建议修法（E1，已落地 `e6aa8f7`）**：`capture_metadata(root, ignore=…)` 在算 `captured_dirty` 前排除基线目标路径；`--self-test` 加 `second_write_ignores_baseline`（两次 `--write` 均 `captured_dirty=[]`）；不改数值比对逻辑。**验收**：`--self-test` 19/19。

**影响面**：仅 `--write` 的元数据与可重复性；不影响数值比对与 gameplay。

#### BUG-112（E1 衍生，2026-11-28 发号，已修 `72dadea`）：FPS 允许集曾有运行时/合同测试副本

**事实（修前）**：E1 把 `tools/check_art_metrics.py` 的 M10 允许集改为解析 `tools/sprite_frames_builder.gd:16` 的 `const FPS_ALLOWED`，但当时全仓仍有字面量副本：`scripts/player/player.gd:143` 与 `tests/anim_contract_test.gd:16`。**已修（`72dadea`）**：允许集下沉 `scripts/shared/anim_consts.gd:8` 唯一源；`player.gd:150` 改 `AnimConsts.FPS_ALLOWED.has(snappedf(fps, 0.001))`，`tests/anim_contract_test.gd:90` 与 `tools/sprite_frames_builder.gd:94` 同源引用；`check_art_metrics.py` 增 `FPS_DEF_RE`/`FPS_LITERAL_RE` 与「换名复制」判据。

**复现**：修前 `git grep -n "4.0, 6.0, 8.0, 10.0, 12.0" -- scripts/ tests/` 命中 2 行；修后 `git grep -n --untracked '4.0, 6.0, 8.0, 10.0, 12.0' -- '*.gd' '*.py' '*.tres' '*.tscn'` 只命中 `scripts/shared/anim_consts.gd:8`。

**根因分类**：② 同一事实写多处（第二真源）+ ④ 判据只覆盖一部分（本批只收 tools/ 门禁侧）。

**修法（已落地，`72dadea`）**：A 案（共享值下沉）+ 门禁补强——`tools/check_art_metrics.py` 同时扫 `scripts/`/`tests/`/`tools/`/`autoload/`，发现第二处字面量即红；`--self-test` 7/7（含换名复制注入 6/7、fixture 缺文件不崩栈）。

**影响面**：`scripts/player/player.gd` 运行时帧率白名单、`tests/anim_contract_test.gd` 合同测试、以及后续任何改 FPS 允许集的批次；不涉及像素资产与 golden。八字段见 `docs/supervision_ledger.md` §2.2.8；证据 `out/handoff/E1-BUG-112-113-report.md`。

#### BUG-113（E1 衍生，2026-11-28 发号，已修 `72dadea`）：运行时武器条带宽缺整除判据

**事实（修前）**：`scripts/player/player.gd:121` 用条带宽整数除法推帧数、`:122` 只校验「算出的帧数 == `body_frames`」，没有 `strip_w % frame_w == 0` 判据。**已修（`72dadea`）**：`player.gd:124-127` 在除法前判余数，非 0 即 `push_error("[weapon] body_width_not_divisible step=… strip=… frame=…")`；`tests/anim_contract_test.gd:134` 加 `aud01_width_divisible` 合同断言。

**复现（修前/修后）**：修前 32/31 探针 exit 0、stderr 空（截断 1 恰等于 `body_frames` 1）；修后同一探针输出 3 条 `body_width_not_divisible`（probe_0/1/2，栈顶 `player.gd:125`）。当前武器 96/32、96/32、160/32 余数 0，不触发。

**根因分类**：② 同一判据写多处（builder 侧已修，运行时仍是整数截断）+ ④ 判据只覆盖一部分（合同测试只逐帧核单帧宽，不核条带宽整除）。

**修法（已落地，`72dadea`）**：A 案——运行时余数判据 + 合同测试同式断言（见上）；未新增合成坏数据的常驻负向用例（临时探针 `out/e1_audit/e1_probe.tscn` 未入库）。

**影响面**：`scripts/player/player.gd` 武器步校验；当前数据不触发，属潜伏；换条带/加帧（帧宽非 2 的幂或条带留边）即可能显形；不涉及资产与 golden。八字段见 `docs/supervision_ledger.md` §2.2.9。


#### BUG-114（工具债，2026-11-28 发号，组 7，已修 `e381ec0`）：golden 曾不查未提交工作树

**事实**：`tools/compare_golden.py:333-374` 的 `source_problems()` 只做三件事——字段齐全、`captured_dirty` 里的受监视路径、`git diff <captured_commit>..HEAD` 的受监视路径；`dirty_paths()`（`:278`）只在 `capture_metadata()`（`:301-330`）里用，即**只拒绝采集时已脏**。采集干净之后、提交之前改受监视文件，比对仍然 PASS。

**复现（E1 R1 实测原文）**：工作树 `M scripts/player/player.gd`、`M tests/anim_contract_test.gd`、`M tools/check_art_metrics.py`、`M tools/sprite_frames_builder.gd`、`?? scripts/shared/anim_consts.gd`（HEAD=`49859ff`，基线 `captured_commit=e6aa8f7`）→ `py -3.12 tools/compare_golden.py` 输出 `PASS: 19 个场景 / 529 个指标与基线一致（新增指标 0 个，未纳入基线）`，exit 0。证据 `out/handoff/derived/BUG-0NN-待编号-golden-worktree.md`；2026-11-28 监管窗口在 HEAD `25f1e4c` 复现：只改 `scripts/player/player.gd` 不提交 → `PASS: 19 个场景 / 529 个指标与基线一致`，exit 0；`git checkout` 还原后 `git status` 对该文件 0 命中。

**根因分类**：④ 判据只覆盖一部分——把「绑定源版本」实现成「绑定已提交历史」，漏掉「采集后、提交前」这一段工作树状态。

**修法（组 7）**：`source_problems()` 在历史 diff 检查之后加一次 `dirty_paths(root)`，用 `affects_output()` 过滤；非空即返回「自采集以来工作树有未提交的受监视改动：<路径>（共 N 个）」→ `[stale]` exit 2。`--self-test` 19 → 21（新增「脏工作树必 stale」「只脏 docs/ 不算」两例）；文件头说明（`:26` 附近）同步写清「历史 + 工作树」两处都查。**验收（`e381ec0`）**：`M scripts/player/player.gd` 不提交 → `[stale] … 自采集以来工作树有未提交的受监视改动` exit 2；只改 `docs/` → PASS；`--self-test` 21/21。

**影响面**：所有「改代码 → 先看 golden 是否仍 PASS → 再决定提交」的批次；不涉及资产像素与数值本身。**停损**：加判据后若「刚 `--write` 完立刻 stale」→ 说明基线自身被算进脏集合，停手核对（`tests/golden/` 已由 `affects_output()` 排除）。

#### BUG-115（工具债，2026-11-28 发号，组 7，已修 `e381ec0`）：`sprite_frames` 写盘分支重构后复测

**事实**：E1 `335c6ba` 把 `build()` 的写盘循环整体重排（`validate_table()` 先行、`frames_by_key` / `order` 改由它返回、`counts` 不再在 load 阶段累加），保存函数 `_overwrite()`（现 `:210`）与 `_save_keep_uid()`（现 `:141`）本身未改；`tools/build_sprite_frames_runner.gd:8` 在修复前自承「`--script` 的 `write=true` 2026-11-28 实测 ok=true files=8；**本场景的 `RK_BUILD_WRITE=1` 未单独实测**」（该注释已于 `e381ec0` 改为实测结论）。

**风险**：写盘分支若坏，会在「改了 `anim_table` 后重建 SpriteFrames」时半写或丢 uid；该分支平时不被回归覆盖（默认 dry-run）。

**修法（组 7，不写 `data/`）**：用 `out/` 临时目录复测**同一个** `build()` 写盘路径——① 把 `data/sprite_frames/` 的 8 个 `.tres` 复制到 `out/probe_frames/`，记 `uid=` 行数（当前 52）；② 探针脚本（`extends SceneTree`）调 `Builder.new().build(Builder.TABLE_PATH, "res://out/probe_frames/", true)` 两次；③ 断言两次都 `ok=true`、`files` 键数=8、第一次后 `uid=` 行数仍 52、第二次与第一次的 diff **只允许** `sub_resource` / `AtlasTexture_` 的随机 id 行（已知噪声，见 `tools/sprite_frames_builder.gd:9-11`）、`git status` 里 `data/` 0 命中；④ 清掉 `out/probe_frames/`。

**当时的判断（后已推翻）**：场景入口的 `RK_BUILD_WRITE=1` 分支曾判为不复测——它与 `--script` 的差量只有 `OS.get_environment("RK_BUILD_WRITE") == "1"`（`:16`）与两行日志；当时担心真跑要改受监视的 `data/*.tres` 并触发基线重采。2026-11-28 用户授权后改在 `out/probe_frames/` 实测两次（见验收），`data/` 用 `git restore` 复原、未触发重采。

**升级条件**：若第 ③ 步出现 `uid` 行数变化，或 diff 出现 `sub_resource` 之外的行 → 升级为 P2，停手报监管者。

**验收（`e381ec0`）**：`RK_BUILD_WRITE=1` 在 `out/probe_frames/` 真写两次——两次 `ok=true` / `files` 键 8 / `uid=` 行 52 不变；两次 diff 仅 `sub_resource` 行；恢复后 SHA256 与仓库一致；`git status` 的 `data/` 零命中。

### 3.8 F 组：测试判据（批3；BUG-076 / 087 / 106 / 107 已修 → `a8b3404`，基线 `c3bc1de`）

> BUG-104（golden 绑定源版本）与 BUG-105（`checkpoint_keep` 撞行标识）于 2026-11-27 修完，提号与验收见 §2.2；
> 细案留在 `docs/fix_strategy.md` §7.1.3 / §7.1.4。F 批剩余四条于 2026-11-28 修完，验收原文在
> `out/handoff/F-batch-report.md`（未入库）；golden 由 528 → **529**，采集 HEAD `a8b3404`；E1 后重采绑定
> `e6aa8f7`（见 `49859ff`，指标数不变）。

#### BUG-076 60FPS 判据抗抖动（P2，已修 `a8b3404`）

**事实**：`tests/art_full_test.gd` 原 `MIN_FPS=58` 取单次最小采样；同一提交三次 headless 实测 56 / 59 / 60，属采样抖动。**修法**：`MIN_FPS=56` + 新增 `MIN_AVG_FPS=59.5`，`ok = fps_min >= 56 and fps_avg >= 59.5 and goal`，结果行补 `avg_target=59.5`。**验收**：5 次 headless 均 `fps_min=60`；注入 84 ms 单帧 → `fps_min=56 / fps_avg=59.9` 新判据 PASS（旧判据 FAIL）；`Engine.max_fps=59` → `fps_avg=59.0` 新判据 FAIL（旧判据 PASS，证明不是放宽）；50 fps 两者均 FAIL。

#### BUG-087 `feel_test` 坑底实心块（P3，已修 `a8b3404`）

**事实**：`scripts/levels/feel_test.gd:49` 用 `_build_block(... GROUND_TOP + TILE ...)` 建实心坑底，玩家停在 y≈176 < `fall_limit=260`，重生分支不可达。**修法**：新增 `_build_pit_visual(x0, x1)`，只建 `Polygon2D`（`z_index=-1`，从 `GROUND_TOP` 画到 `layout.room_height`），不建 `StaticBody2D` / `CollisionShape2D`；`:49` 改调它。**验收**：坑中心 `pit_bodies=0`，玩家放到 y=200 后恰 1 行 `[level] respawn reason=fell x=24.0`；普通 headless 跑 `feel_test` 0 行 respawn（反向）；旧串 `git grep "pit.x, pit.y, GROUND_TOP + TILE"` 0 命中。

#### BUG-106 golden 行标识撞车与指标消失无成因（P2，已修 `a8b3404`）

**事实**：`tools/compare_golden.py:89-101` 的 `line_id()` 找不到非数值 key 时返回 `模块|-`；`--write` 不读旧基线，指标消失也能写。**修法**：`ALLOWED_UNTAGGED` 登记 20 个合法无字符串键指标；`--write` 对消失的稳定指标强制 `--accept-disappeared <key>=<cause>`，无成因 exit 2；`--self-test` 13 → 16 例。**验收**：16/16 PASS（BUG-110 扩到 19/19，BUG-114 后 21/21）；真基线 528 → 529；本次 28 条 `camera|room=0x0|*` 消失按 4 个指标键登记成因（覆盖 7 场景），场景粒度限制见 BUG-110。

#### BUG-107 相机 ready 日志在房间注入前打印 `room=0x0`（P3，已修 `a8b3404`）

**事实**：`scripts/camera/follow_camera.gd:38` 在 `_ready()` 打印 `[camera] ready ... room=0x0`；room 由父节点 `_ready()` 注入。**修法**：ready 日志移到 `_validate_room()` 的有效分支（`was_valid` 去重），缺尺寸仍只打一次 `room_missing`。**验收**：`l1_graybox` 输出 `room=3200x180`；19 个日志 `room=0x0` 0 命中；golden 28 条 `camera|room=0x0|*` 消失、28 条实际房间尺寸键新增，总数不变。

> F 批审计遗留 E2（`tests/art_full_test.gd:7` / `:18` 两行注释精度）已于 `7c23c4e` 修完（仅注释，`MIN_FPS=56` / `MIN_AVG_FPS=59.5` 不变）；F-D01 / F-D02 为 `--accept-disappeared` 场景粒度与二次 `--write` 元数据工具债，2026-11-28 发号 **BUG-110 / BUG-111**、归 E1，已于 `e6aa8f7` 修完（当时 `--self-test` 19/19；BUG-114 后 21/21）；八字段见 `docs/supervision_ledger.md` §2.2.6 / §2.2.7。


## 3.9 修复纪律（2026-11-16 立，修任何 BUG 前先读）

上一轮 A 组修完 13 条，又冒出 5 条尾巴（BUG-060/072/073/074/075）。它们**没有一条是运行时回归**，
全是「改了 A、忘了同步引用 A 的 B」。所以纪律围绕两件事：**先钉基准**、**改完自证**。

1. **先登记，再动手**。新发现一律先写进本文件（编号 + 复现命令 + 证据），不许边发现边顺手改。
2. **判是否阻断**。会挡住当前批次验收的才插队；否则并入下一批，不打断正在做的事。
3. **探针先红后绿**。每条 BUG 先写一个能复现的探针/命令（改前必须失败），改完同一探针必须通过；
   没有探针的条目不许改。
4. **改路径 / 删参数 / 改默认值 → 全仓 grep 旧写法**。这三类最容易留尾巴。
5. **两道护栏都要过**：
   - `py -3.12 tools/run_checks.py`（9 行 = 8 项静态 + `runtime_probes`，含阈值与数据契约）→ 必须 exit 0；
   - `py -3.12 tools/check_doc_refs.py`（脚本/参数/路径引用）→ 必须 exit 0；
   - 数值回归：重采日志后 `py -3.12 tools/compare_golden.py` → 必须与 `tests/golden/scene_metrics.json` 一致
     （19 场景 / 529 指标；2026-11-29 修复轮新增 `level_data_check` 10 个指标，重采后 539；采集流程见 `docs/tools.md` §2.4）。
6. **一批一存档点**。一批改动 → 汇报 + commit message → 用户提交；出问题整批 `git revert`，
   不带病继续修下一条。
7. **不顺手重构**。修 A 组不动 B 组文件；发现别的 BUG 只登记，不改。

护栏本身的三条约束：

- `tools/check_doc_refs.py` 的豁免必须写进 `tools/doc_refs_allow.txt` 并注明理由（历史稿 Q6=A 正文不改 /
  M3 才建 / 故障注入示例），不许为了变绿而改检查逻辑。
- golden 基线只在**全绿状态**下重建（先门禁 exit 0、再 19 个采集场景 exit 0），重建后必须复核 diff 无「意外新增指标」。
- 门禁项数以 `tools/run_checks.py` 为准（**8 项静态 + `runtime_probes` 一步**，脚本输出 9 行）；`check_doc_refs.py` 是 CI 第二步，**不计入项数**，
  历史记录（`docs/rk023_audit.md` 的「7 项 PASS」）不回改。

## 3.10 G 组（渲染与终点，BUG-080..085）

080（`PROP_Z=-1` 道具 z 序）、081（通关即锁 + `Settlement` 结算 + 掉出界兜底）、082（注释标签）、084（`[level] respawn`）已修，详情见档案 §3.10；BUG-083 已随 C 批 `6dfdd0e` 修好（见 §2.2）；G 组已清（BUG-087 随 F 批 `a8b3404` 修好，见 §2.2/§3.8）：

#### BUG-083 相机抖动期非整数像素（P3，已修 `6dfdd0e`）

已修（`6dfdd0e`）：`scripts/camera/follow_camera.gd:71` 改为 `global_position = (Vector2(_center_x, room_height * 0.5) + shake_offset).round()` —— 先加抖动偏移再取整，抖动期仍为整数像素；`tests/c2b_probe.gd` 用 `shake_offset=(0.5,0.5)` 断言最终位置为整数。原「等 M3 实装抖动时一起改」不再成立。

#### BUG-085 test_room / feel_test 重生分支不可达（P3，**两面均已修**）

`test_room` 的 pit（`Rect2(160,180,48,16)`）是实心块、`feel_test` 的坑底是 `GROUND_TOP + TILE` 实心块，玩家最远只到 y≈176/180，而两者 `fall_limit=300` → 重生分支永不执行（死代码 + `[level] respawn` 永不出现）。

**2026-11-16（B 组）**：`test_room` 已随 BUG-019 修好——pit 段改数据里的 `Rect2(160,148,48,152)`（坑底 300 = `fall_limit`，无碰撞、`z_index=-1`），探针把玩家放到 (180,140) 实测 `[level] respawn reason=fell x=24.0` → `(24.0,148.0)`。`feel_test` 的同一半在 F 批由 BUG-087 修好（`a8b3404`）：`_build_pit_visual()` 只画不建，重生分支已可达。

---

## 4. 缺口（不是 BUG，别顺手改）

| ID | 缺口 | 现状 | 标注 | 责任人 | 依据 | 时点 |
|---|---|---|---|---|---|---|
| G-01 | 敌人关卡场景 | `scenes/enemies/mossguard.tscn`、`boss.tscn` 是**预览场景**（`scripts/debug/anim_preview.gd`，position 160,150，scale 2），`weeping_idol` / `moss_crow` 无场景 | M3 内（F1 方案甲最小敌人桩） | 关卡轨 | F1 裁定记录（audit-B1 grep）；方案甲=backlog 增补敌人桩条目 | M3 敌人桩批次 |
| G-02 | L2 不可玩 | `scenes/levels/l2_temple.tscn` 只有 `TileMapLayer`（冷色 TileSet），无玩家/背景/脚本/终点 | M3 外 | 内容轨 | RK 表 M4 条目（L2 可玩判定） | M4 |
| G-03 | 60 FPS 只覆盖 L1 | 证据为 L1 全正式素材窗口实测；L2/Boss 无内容化压测 | M3 外 | 验证轨＋内容轨 | CI 不出现 art_full 采集；全关卡 FPS 随 M4（60FPS 判定按 H-06） | M4 |
| G-04 | ~~204 处人工签核无逐项签字~~ | **2026-11-15 已整体签收**（用户裁定 `Q5=A`），凭据 `tools/human_signoff.txt`，`docs/rk023_audit.md` §2.3 已填 | 已闭合 | — | 用户裁定 Q5=A 整体签收（凭据见现状列） | 2026-11-15 |
| G-05 | 无音频 | `assets/audio/{music,sfx}` 只有 `.gitkeep`；`AudioStreamPlayer*` 在 gameplay 代码 0 处（仅 `autoload/mcp_interaction_server.gd` 工具桥引用） | M3 外 | 内容轨 | RK 表 M5（音频资源入库＋播放）；M3 验收不得含音效 | M5 |
| G-06 | 苔鸦 telegraph 首帧多停 1 tick（M10） | `data/anim_table.tres` 已记 `frames=3 / fps=8.0 / note 首帧多停`；`scripts/` 无落点 → M10 现为 BLOCKED | M3 外 | 用户（U-01 已裁定） | U-01 裁定行命中裁定区且含「裁定」；M3-D3 按 BLOCKED 登记一致 | RK-033（RK-022 二期） |
| G-07 | 灰盒模式道具是纯色块 | `art_skin=false` 时 checkpoint/goal/stele 画 Polygon2D；`art_skin=true` 才贴图 | M3 外（设计如此） | — | 设计如此（art_skin=false 画 Polygon2D、true 贴图） | — |
| G-09 | ~~关卡数据 dump 不认 `hole`~~ **2026-11-29 已修** | `tools/level_data_check.gd` 的 segment 行补 `hole=%s`；几何判据与 `scripts/shared/level_geometry.gd` 共用；常驻探针 `tests/respawn_fallback_test.gd`。**覆盖面同时补强**：默认扫描 `res://data/levels/` 全部布局（`test_room_layout` 由此纳入，不再依赖 `paths` 枚举），新增关卡自动受检；目录内坏 `.tres` / 非布局资源判 `layout_load_failed` / `layout_wrong_type`（fail-closed） | 已闭合 | — | level_data_check fail-closed 双重复核 | 2026-11-29 |
| G-08 | 数据契约判据只覆盖「资源脚本」 | `check_data_contract.py` 判据 A 只扫 `scripts/resources/*.gd`；`feel_test.gd` 的 `GROUND_TOP=160`/`TILE`/8 个 `COLOR_*`（第 16–23 行）这类**关卡布局常量**仍写死在脚本里，不被判据覆盖 | M3 外（M4 前置） | Captain 初审＋用户签字 | G-08b 裁定书签字；不签默认选项 A | 批 5/M4 开工前 |


---

## 5. 已知裁定与红线（不要推翻）

**裁定（已定，不要重新讨论）**

1. 附录 B M2 判据是**石族占比 ≥70%**（`stone`），字面「A+B ≥70%」只作诊断 —— 见 `docs/style-bible.md` 附录 B 第 2 行括注与 `docs/rk023_audit.md` §1；实测石族 0.9531 / A+B 0.3230 / E 0.0000。
2. Q7（脚底贴帧底）对 `moss_crow` 强制 `na`（飞行敌人按 center 锚定），名单在 `tools/appendix_a_na.txt`。
3. L1/L2 用冷色图集、Boss 关保留暖橙：`scripts/resources/level_layout.gd` 的 `@export tile_palette`（缺省 `warm`）；冷色瓦片是 0 gen 派生的 `*_cold_*` 文件，**不覆盖暖色原件**。
4. L1 贴皮用 `AtlasTexture` 加 `TextureRect` 平铺（`skin_uses_atlas` 断言），不是 `TileMapLayer`；`scenes/levels/l2_temple.tscn` 的 `collision_visibility_mode = 0` 是修过「碰撞多边形盖住美术」的结果。
5. `docs/credits.md` §3 是历史裁定表，**不得整段删除或重排**（本会话曾误删 30 行，靠 `git checkout` 恢复）。
6. **`Q4=A`（2026-11-15）**：门禁遇「无法判定」新增 **BLOCKED** 状态——exit 0、CI 绿，但汇总首行必须强制打印「未验证 N 项」，并登记本台账；**U-01/M10 裁定（2026-12-01）**：M10（G-06 苔鸦 telegraph 首帧多停 1 tick）不阻塞 M3，随 RK-033（RK-022 二期）收口，M3 出口前复核一次。
7. **`Q5=A`（2026-11-15）**：204 处附录 A 人工项由用户**整体签收**，不再逐项签字。
8. **`Q6=A`（2026-11-15）**：带日期的历史稿（审计稿、已入库 prompts 记录）**只加勘误节，正文不动**。
9. **m00263 三条（2026-11-15）**：`player_tuning` 的 14 个数值写进 `.tres`；M2/M3 截图入库；Boss 补进 `anim_table`。
10. 检查点重生点 = `(x - trigger_offset.x, floor_y)`（左偏 24px）是**迁移自原字面量、行为未变的有意设计**（原 Graybox 交接稿 GX-06，2026-11-16 退役），不是 bug。

**红线**

- 不改 `assets/` 像素、不改 md5；发现不合规先列清单等用户裁定（宪法 §7 / §8）。
- 不改 `docs/style-bible.md` 的阈值与 12 问正文（可补注释）。
- gameplay 数值只来自 `data/*.tres`；脚本里不写魔数（宪法 §5）。
- 不手改 `.import`；新增 PNG 用 `py -3.12 tools/mkimport.py` 生成配对。
- 不 `git commit` / `push` / `reset`，除非用户明确要求。


---

## 6. 建议修复顺序

> 现序（模式2，用户 2026-11-16 批准）：**D 文档 ✅ → G 渲染/终点（插队已修）→ B 数据契约 → F 测试判据 → E 工具 → C 运行时**（风险递增，文档先对账以免按错口径改代码；运行时最后，每条先写复现）。

1. ~~**D 文档对账（BUG-031..036）**~~ ✅ 2026-11-16 已修，见 §3.6。
2. ~~**G 组渲染/终点体验（BUG-080/081/082/084）**~~ ✅ 2026-11-16 已修，见 §3.10（用户裁定 BUG-081 走方案1「通关即锁 + 结算」）；**BUG-083 已随 C 批 `6dfdd0e` 修好（见 §2.2）**，**BUG-085 并入第 3 步的 B 组**（与 BUG-019 同改 `test_room`；`feel_test` 半拆 BUG-087，已随 F 批 `a8b3404` 修好）。
3. ~~**B 组数据契约 + BUG-004 宪法判据**~~ ✅ **2026-11-16 已修，见 §3.4**（`test_room` 的坑随之改真坑，BUG-085 的 `feel_test` 一半拆为 BUG-087，后由 F 批 `a8b3404` 修好）。原计划：先给 `player_tuning.tres` 落 14 个值（用户已裁定），再清 `prop_def`/`level_segment`/`level_zone` 默认值、补 `l1_layout` 6 个 debug 色、把 Boss 43 帧补进 `anim_table`（同时扩 `anim_contract_test` 的 `KNOWN_LAYERS`/`SCENE_GUARDS`）、重写 `test_room` 读 layout、删 `player_tuning_2026-11-09-*.tres`；**最后**加「数值只来自 data/*.tres」判据，保证提交点全绿。
4. ~~**F 测试判据（BUG-076 / 087 / 104 / 105 / 106 / 107）**~~ ✅ 2026-11-28 全部修完（104/105 `0b3c6c8` / `9b11c7a` / `df0e0b4`；076/087/106/107 `a8b3404`，基线 `c3bc1de`，528 → 529）。判据口径的权威是 `tests/art_full_test.gd` 的 docstring 与 `docs/rk023_audit.md` §7，**不是** `docs/verify_scene.md`（该文件无 FPS 内容）。
5. ~~**E 工具（BUG-042..052）**~~ ✅ 2026-11-28 全部收口：E1 已收口 `max_white_block` 语义、`sprite_frames_builder` 帧数整除、两入口口径、`__pycache__` 残留、graybox 默认 dry-run、`level_data_check` docstring；E2 `09a0b21` 关闭剩余四项（`recolor_tiles` 双槽 + 编码无关 `--check`、生成器幂等/断言、`recover_ctex` 参数化）。BUG-095 / 110 / 111 已随 E1 `e6aa8f7` 修完；BUG-112 / 113（E1 衍生）已修 `72dadea`：`anim_consts.gd:8` 单一源、`player.gd:150`、`player.gd:124-127`、`tests/anim_contract_test.gd:134`。BUG-096 / 102 / 103 / 108 / 114 / 115 已随组 7 `e381ec0` 修完。
6. ~~**C 组运行时（BUG-023..030 / 083 / 088 / 089）**~~ ✅ 2026-11-27 已修（`6dfdd0e` / `a7b72a2`），见 §3.5；顺序原为 BUG-023 重生点 → 024 F1 崩溃 → 025 朝向 → 026 相机缺省 → 027 区域退出 → 029 检查点顺序 → 028/030。
7. 每批之后跑 `py -3.12 tools/run_checks.py`（要求 exit 0 + 未验证项已登记）+ `tools/check_doc_refs.py` + `tools/compare_golden.py` + 11 个旧回归 + 7 个探针（有 Godot 时；无 Godot 时 `runtime_probes` SKIP 并计入「未验证」）+ 必要实机确认；回填本台账后**停下汇报并给 commit message**，由用户提交。


---

## 7. 一键复跑清单

```powershell
# 统一自检（全量，含附录 B；M2/M3 读 docs/evidence 入册截图，缺图即 FAIL）
py -3.12 tools/run_checks.py

# 护栏（与 run_checks 同跑）
py -3.12 tools/check_doc_refs.py                       # 文档引用：脚本/参数/路径
py -3.12 tools/compare_golden.py                       # 数值回归（先按 docs/tools.md §2.4 采集 out/logs）

# 单项
py -3.12 tools/check_constitution.py
py -3.12 tools/check_data_contract.py
py -3.12 tools/check_data_contract.py --self-test     # 判据自检（7 例 fixture，不扫真仓）

# 运行时契约（B 组三个探针，需 Godot；exit 0，stderr 恰 1 行预期 ERROR）
godot --headless --path . scenes/tests/data_contract_runtime_test.tscn
py -3.12 tools/check_asset_names.py
py -3.12 tools/check_imports.py
py -3.12 tools/check_palette.py --strict --quiet
py -3.12 tools/check_art_source.py --strict --quiet
py -3.12 tools/check_appendix_a.py --quiet
py -3.12 tools/check_appendix_a.py --md out/appendix_a_table.md
py -3.12 tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png

# sprite_frames 只读校验（默认 dry-run；要写盘才加 RK_BUILD_WRITE=1）
#   godot_run_headless --scene scenes/tests/sprite_frames_build.tscn

# 60 FPS（需窗口）
#   godot_run_project --scene scenes/tests/art_full_test.tscn
# 期望：[perf] summary samples=33 fps_min=60 fps_avg=60.0 goal=true frames=2108
# 期望：[perf] result=PASS fps_min=60 target=56 avg_target=59.5
#   （两层判据：单次 >=56、均值 >=59.5；稳态掉帧仍红）

# L1 实机通关（需窗口，走 godot_run_project + eval）
#   把玩家传到 x=3150 → 期望 [level] goal_settled respawns=0、控制锁住、出现 TEMPLE CLEARED 结算
#   再把玩家丢到 (600,400) → 期望回到 (3150,148)，[level] settle_guard x=3150，respawn_count 不涨

# 11 个旧回归（feel_test 必须 --quit-after 120；C 批 4 探针 + respawn_fallback_test / combat_probe / m3_probe
# 共 7 个探针由 runtime_probes 跑，另复跑 movement/jump_height/l1_traversal/data_contract_runtime/level_data_check）
#   scenes/tests/{movement,l1_traversal,scene_contract,jump_height,anim_contract,
#                 level_data_check,tile_palette,graybox_dump,sprite_frames_build,
#                 art_full,feel_test}.tscn
```


---

## 8. 交接备注

- 批1 修完的是**门禁可信度**：门禁说「过」现在意味着「真的量过」；无法判定的项显式记为 BLOCKED 并汇总打印，不再悄悄变绿。
- `docs/rk023_audit.md` 正文保持原样，偏差集中在其 §7 勘误表（E1–E5）；读旧稿时先看那节。
- 批2 会改动 `data/*.tres` 的数值落点，**任何依赖脚本默认值的行为都会变**（尤其 `player_tuning` 的 14 个字段）：改完必须重跑 headless 回归并与本文 §1 基线逐项对齐。
- 2026-11-16 终点体验批次（§3.10）引入了**统一的控制锁** `player.gd` 的 `lock_control()`：M3 做死亡/结算/过场时一律走它，不要在 `player.gd` 里另开 `_dead`/`_game_over` 门闩，否则两套锁互相打架；通关后的兜底 `_keep_in_arena()` 只对 `_goal_reached` 生效，别把它当成全局防坠。
- `Settlement` 是运行时 `CanvasLayer`（`SETTLE_LAYER=10`），不在场景文件里；要在编辑器里看它，得实机通关或临时 eval 调 `_play_settlement()`。
- D 组修完后的**读文档顺序**：`docs/tools.md` §2 三段（门禁 11 / 工作流 8 / 美术生成器 16 个，共 35 个全登记，不再凭记忆猜脚本）+ §2.4 护栏用法；`docs/credits.md` §0 口径（`tools/` 已入库可复跑 vs `out/` 未入库不可复跑）+ §3 带日期复核记录不回改；历史稿看 `docs/audit-2026-11-12.md` 的勘误 E1/E2 与 `docs/rk023_audit.md` §7 E1–E5。
- 资产像素本身没有已知坏图（126 张全过附录 A 机器项）；E1 收口后剩余问题集中在 `recolor_tiles` 双槽、`bg_gen` 幂等/断言/硬编码（E）、仓库卫生（对话 7）；BUG-112/113 已修（`72dadea`），B/C/F 已收口。
- 若新对话修复了本文任一条，请同步更新对应行（加「已修 + 提交号 + 日期」），避免台账再次变成假话。

## 9. 机制登记（寿命表，2026-11-16 立）

> **规矩**：修 BUG 期间新加的任何机制（门禁、护栏、数据文件、台账小节、运行时能力）必须在此登记一行——写清「修哪个阶段加的」「打算用多久」「什么条件下该删或复查」。寿命只有三种取值：`永久` / `阶段:<组名>`（该组收尾时复查） / `临时:<删除条件>`。
> 到了复查点不复查、或寿命已尽仍在跑，按新 BUG 登记进 §2.1。

| 机制 | 引入阶段 | 用途 | 寿命 | 复查 / 淘汰条件 |
|---|---|---|---|---|
| `tools/run_checks.py` | A 组 | 统一自检入口（9 项静态 + `runtime_probes`，B 组起含 `data_contract`，批 1 起含 `coverage`）+ 三态 + 汇总首行「未验证 N 条」 | 永久 | `CHECKS` 项数上限 10（运行时探针是独立的第 10 步，不占该名额），超了先合并再新增；`tools/check_coverage.py`（批 1，永久：目录枚举断言 scenes 场景 ∈ golden∪runtime∪白名单）、`tools/stamp_logs.py`（批 1，永久：out/logs manifest v2 盖章，compare_golden provenance 前置）、`tools/check_open_items.py`（批 2，永久：open_items 四判据 fail-closed＋gate_trust 证伪日期解析）、`tools/batch_exit_check.py`（批 2，永久：S-03 六判据＋M3-F 三绿）、`tools/check_gate_coverage.py`（批 2，永久：覆盖矩阵 M3 行） |
| `runtime_probes`（`tools/run_checks.py` 内的探针步骤） | C 组 | 用 Godot 跑 7 个探针场景（`respawn_fallback_test` + `c1` / `c2a` / `c2b` / `c2c_probe` + 2026-12-04 M3 批 6 新增 `combat_probe` + 2026-12-05 M3 批 7 新增 `m3_probe`）+ 5 个回归场景（`movement` / `jump_height` / `l1_traversal` / `data_contract_runtime` / `level_data_check`）；找不到 Godot 时 SKIP 并计入「未验证」汇总 | 永久 | 正常桌面环境有 Godot 时必须 PASS（沙箱内 `user://` 不可写的例外见 §3.7 审计补充）；CI 已装 Godot 4.7.2 并跑 `--require-godot`（2026-11-30，BUG-102 收口；装前先 `--import` 重建类缓存）；未装引擎的本地环境用 `--skip-runtime` 显式跳过并打印「跳过 1 项」 |
| `tests/gut_runner.gd` + `scenes/tests/gut_runner.tscn` | M3-PREP | 本机 headless 跑 `addons/gut` 用例：加载 `res://addons/gut/gut.gd`、`add_directory("res://tests/gut")`，退出码 = 失败数（pass=0 也判非 0），输出 `[gut] pass=N fail=M` | 永久 | GUT 升级时先跑本 runner 验接口（`end_run` 信号 + `get_pass_count`/`get_fail_count`）；GUT 停用或换测试框架时删除；`tools/m3_entry_check.py`（批 2，阶段:M3：M3 收口后复查保留作 M4 前置或淘汰） |
| CI 的 Godot 安装 step（`.github/workflows/constitution.yml`） | M3-PREP | CI 真跑 `runtime_probes` 与 GUT：写死版本/URL/sha256 + 缓存 + `--import` + 版本串断言（回显实际值后按正则匹配 `4.7.2.stable`，允许可选的 `Godot Engine v` 前缀；官方 linux 无该横幅） | 永久 | 引擎 minor 变更时同步 `GODOT_VERSION`、`GODOT_ZIP_URL`、`GODOT_ZIP_SHA256` 三处并重采 sha256；GUT 类缓存机制变化时复查 `--import` step |
| `tools/check_data_contract.py` | B 组 | 数据契约判据 A（`scripts/resources/*.gd` 的 `@export` 默认值必须为空）+ 判据 B（`## @required` 字段必须写进 `.tres`）；`--self-test` 7 例 fixture 防「恒绿 / 恒红」（B 组补证 B-2a；S6 = 注释句子里出现 `@required` 不算标记，BUG-101） | 永久 | 新增资源脚本必须带 `## @required`；换判定口径要先改注释与白名单；必填标记只认行首 `## @required` |
| `tools/data_contract_allow.txt` | B 组 | 判据 A 的枚举哨兵豁免（`none`/`body`/`feet`/`ground`/`warm` 共 5 条，未命中即 FAIL） | 永久 | 枚举默认值变更时同步，只许减不许滥加 |
| `tests/data_contract_runtime_test.gd` + `scenes/tests/data_contract_runtime_test.tscn` | B 组补证 B-2b | 四个运行时探针固化（P1 检查点 light fps 守护 / P2 `test_room` 真坑重生 / P3 `anim_table`→SpriteFrames parity / P4 `hole` 段在两个建造器里都无碰撞不换皮），18 项断言 + 四类反向注入；不采入 golden | 永久 | 新增运行时不变式先加探针再改行为；产物层数变化同步 `EXPECTED_LAYERS`；共享值语义变更同步 P4 |
| `scripts/shared/level_geometry.gd` | 2026-11-29（CAND-2-03 / CAND-3-01） | 关卡几何唯一判据：玩家包围盒、`can_stand`、重生/终点落点回退；运行时与 `tools/level_data_check.gd` 共用同一份，不各写一套 | 永久 | 玩家碰撞盒或贴地容差变更时必须同步常量（`respawn_fallback_test` 的 4 条 `player_*_sync` 会红）；新增落点必须走 `resolve_respawn` |
| `scripts/resources/level_segment.gd` 的 `hole` 字段 | B 组衍生（BUG-100） | 与 `kind` 正交的物理语义：`hole = true` 的段不建碰撞、不换皮，只画深色竖井；两个建造器共用同一解释 | 永久 | 新增段消费方必须读 `hole` 而不是猜 `kind`；坑色 `debug_pit` 只在布局含 `hole` 段时必填；消费者登记表见 `docs/case_bug100_shared_value.md` 附录（§11.3 实例） |
| 资源脚本的 `## @required` + `missing_fields()` | B 组 | 「默认值留空 + 字段必填」的机器可读契约，运行时缺字段即 `push_error` | 永久 | 新增 `@export` 必须同标 `## @required` 或写清为什么不标 |
| `tools/check_constitution.py` | A 组 | 宪法机械判据（9 项，含 autoload 注册；扫描含 `tools/`） | 永久 | 宪法改节时同步 |
| `tools/check_art_metrics.py` | A 组 | 附录 B 初值度量（M2/M3 缺图即 FAIL、M10 BLOCKED、M11/M12 真判据） | 永久 | 阈值只改 style-bible，不改本脚本常量 |
| `tools/check_appendix_a.py` | A 组 | 附录 A 机器项 + 人工项按 `human_signoff.txt` 对账 | 永久 | 签核改逐项时换实现 |
| `tools/check_palette.py` | A 组 | 调色板与描边（52 张免描边） | 永久 | 色板文件变更时复查 |
| `tools/check_asset_names.py` | A 组 | 资产命名与尺寸 | 永久 | 命名规则变更时同步 |
| `tools/check_imports.py` | A 组 | PNG↔`.import` 双向配对 | 永久 | 导入流程变更时复查 |
| `tools/check_art_source.py` | A 组 | prompts 六问开工卡 | 永久 | 开工卡六问变更时同步 |
| `tools/human_signoff.txt` | A 组 | 204 处人工签核的机器凭据（`M12 36` + Q5 59 / Q6 36 / Q9 36 / Q10 73） | 永久 | 签核制度变更时重写 |
| `tools/appendix_a_na.txt` | A 组 | Q7 na 名单（`moss_crow`） | 永久 | 名单变更时同步 |
| BLOCKED 状态 + 「未验证 N 项」汇总行 | A 组 | 区分「没量过」与「量过没过」（`Q4=A`） | 永久 | — |
| `tools/check_doc_refs.py` + `tools/doc_refs_allow.txt` | 护栏（`1ae03a6`） | 文档引用：脚本/参数/路径/表格结构/机制登记；每条豁免当轮必须命中（反向判据，BUG-095） | 永久 | 豁免超 40 条或出现误报时复查 |
| `tools/check_doc_refs.py` 判据 8（正文草稿标记，2026-11-28 增） | 监管（队长自身失误复盘） | `docs/*.md` 正文出现 `-del-` / `-tmp-` / `-wip-` / `BUG-0N…` / `TODO` / `FIXME` / `TBD` / `XXX` 即 FAIL；fenced 块与反引号 span 内不计；`--self-test` 5 例（正文命中必红 / 反引号引述不算 / fenced 不算 / 过期豁免必红 / 真实仓零红） | 永久 | 引述这些词一律放进反引号或 fenced；真实仓误报先改写法，确需放行再扩 allow（当前 0 条） |
| `tests/golden/scene_metrics.json` + `tools/compare_golden.py` | 护栏（`1ae03a6`） | 19 场景 / 559 指标数值回归（2026-11-29 修复轮重采 529→539，M3 入口前 539→559；2026-12-01 BUG-116 后 tests/gut/ 豁免，不重采）；基线带 `captured_commit`，受监视路径有改动即 `[stale]` exit 2（tests/gut/ 豁免，BUG-116；其余仍按 BUG-104）；无字符串键指标走 `ALLOWED_UNTAGGED`，稳定指标消失必须 `--accept-disappeared`（BUG-106），支持场景限定键（BUG-110）；二次 `--write` 不把基线自身算来源脏（BUG-111） | 永久 | 场景增删或受监视路径改动后在全绿状态 `--write` 重建；基线必须单独一笔提交；比对还须查**工作树**，受监视文件未提交改动即 `[stale]`（BUG-114，已修 `e381ec0`）；CI 侧同批接入 `tools/collect_ci_logs.sh`（headless 重采 18 场景写 v1 manifest）与 `tools/check_ci_baseline.py`（ci 基线 ⊆ 本地基线、逐键相等、local−ci==art_full，33 §7.9 ①） |
| `tools/scan_scene_logs.py` | M3 总体审查（2026-12-05） | CI golden 步在 `compare_golden.py` 之后扫 `out/logs/*.log`（含 stdout/stderr 段）：`SCRIPT ERROR`、`state event=illegal_transition`、`Function blocked during in/out signal`、`ERROR:`；白名单 `tools/log_scan_allow.txt` 只登记已确认无害且留原文的噪声 | 永久 | 若 `run_checks.py` 的 runtime_probes 已覆盖同等日志或 CI 改为统一日志扫描，则删除本工具；白名单新增一条必须同时给出日志原文与无害理由，禁止用空泛子串放过整类错误 |
| `docs/evidence/rk023_l1_art_320x180.png` 等入册证据 | A 组 | M2/M3/M12 读的入库件（不读被忽略的 `out/`） | 永久 | 换图须重拍并记 sha256 |
| `docs/history/bugs-archive-*.md` | 压缩（本批） | 已修 BUG 详情归档 | 永久（只追加） | 每批新建一个日期文件 |
| `player.gd` 的 `lock_control()` + `Settlement` 结算层 | G 组 | 通关即锁与结算（M3 死亡/过场复用） | 永久 | M3 接入死亡/过场时复核，不要另开 `_dead` 门闩 |
| `graybox_level.gd` 的 `PROP_Z=-1` | G 组 | 道具/检查点/终点门压在玩家之下（玩家 `z_index=0`，三类道具 `z_index=-1`） | 阶段:M4 | 2026-11-30 实测：柱正下方（脚底 156）/ 柱中重叠（脚底 140）/ 柱正上方（脚底 124）与门前站位（脚底 148）四处玩家均完整可见、无遮挡，设计意图成立；y-sort 整体切换放到 M4 关卡美术批，M3 新增敌人另立 z 规则；引入 `y_sort_enabled` 或换渲染方案时淘汰 |
| 本台账 §3.6 修复纪律 + §9 寿命表 | 护栏 / 压缩 | 防「改 A 忘同步 B」与台账膨胀 | 永久 | 纪律条目超 10 条时合并同类 |
| `docs/history/handoff_retired_2026-11-16.md` + 交接稿退役策略 | 压缩（本批） | 把「交付即过期」的开工交接稿移出活文档面（13 篇 / 2444 行），只留批次 / 行数 / 去向；原文用 `git show <退役前提交>:<原路径>` 取回 | 永久 | 新交接稿交付后同批登记并退役；索引只写去向，不复制会过期的数字口径；2026-12-01 退役 handoff_m3_prep.md（M3-PREP） |
| `docs/derived_bugs.md` | 压缩（本批） | 修复期派生 / 暴露 / 误判 BUG 总账：阶段 + 事实 + 根因 + 预防 + 密度 | 永久（只追加） | 新批次按 §0 一览加一行；历史阶段小节不改；台账 §2.1 仍是状态权威；候选台账（docs/supervision_ledger.md §5，2026-12-01 批 0 立，D-10）：寿命=永久；归档条件=候选全部 ∈ 已修/已闭合/记录不动作 且连续 2 轮审计无新增 |
| `docs/fix_plan_b_group.md` / `docs/fix_plan_all_bugs.md` | 计划（本批） | 逐组施工计划 + 对话切分（字段映射表、验收口径、红线引用） | `临时:各组落地后转存档` | **2026-11-28 已到复查点**：组 1–7 已落地，`docs/fix_plan_b_group.md` 已标方案存档；组 8 收尾完成后把 `docs/fix_plan_all_bugs.md` 移入 `docs/history/`；**2026-11-29 复核改判：留在原位**——`docs/fix_strategy.md` 有 15 处以「§3 对应行」引用它，移档会让活文档引用同时失效，收益只是少一篇活文档；组 8 状态已在 §3 第 8 行回填；**2026-11-29 加注：已在该文件头补「方案存档 8/8 ✅」banner 与「勿据本文开工」，仍留原位** |
| 编号复用约定（§2.3 一句 + 派生总账 §5.1 对照表） | 压缩（本批） | 防「087/089/090..094」在回档前后含义混淆；引用旧编号必须带阶段 | 永久 | 2026-11-28 触发条件已满足（最高号 ≥095）：可删 `docs/derived_bugs.md` §5.1 对照表、只留「不得复活已丢弃编号」一句；删表须同改 `docs/bugs.md` §2.3 的指针，不删不算违规；**2026-11-29 裁定：保留为历史存档**（删表会让旧档案里的 090..094 无处可查，理由见 `docs/derived_bugs.md` §5.1 注） |
| 已修小节的「正向 / 反向 / 引用」三行断言（`docs/history/bugs-archive-*.md` + `docs/bugs.md` §3.4b） | B 组补证 B-2c | 每个已修批次在档案小节里贴一条可复跑的正向、一条必红的反向、一条引用落点，复跑时逐条对照 | 永久 | 新增已修批次必须三行齐全；缺行视为回填未完成（`fix_strategy` H1）；「引用」行只写落点、**禁写死行号与命中数**（它们随每次编辑漂移，复核一律跑 `git grep`） |
