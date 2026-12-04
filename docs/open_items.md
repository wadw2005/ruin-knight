# open_items.md — 未处置项单账（唯一入口）

> 本文件是未处置项（未决问题、残留义务、后做登记）的唯一入口（P-02 落地，MF-01，out/team-m1m2-review/33_master_fix_plan_v2.md §7.1）。
> 批 0 首版（2026-12-01）：收录 2026-12-01 六问裁定（A0–A6）后的全部未处置项、带入 M3 行与后做登记行。
> 对账基准＝tracked 台账附件（docs/supervision_ledger.md §5 的 11 号清单）；候选台账唯一落点＝docs/supervision_ledger.md §5，不依赖 out/ 未入库证据。

## 1. 五状态枚举

| 状态 | 含义 |
|---|---|
| open | 已登记、未开工 |
| in_progress | 进行中 |
| blocked | 被外部条件阻塞（如等 RK-033 收口） |
| wontfix | 裁定不修 |
| closed | 已关闭（含已裁定、已闭合、记录不动作） |

已裁定项的历史裁定见 docs/supervision_ledger.md §3；候选处置见 docs/supervision_ledger.md §5。

## 2. batch 行字段

| ID | 状态 | batch | owner | opened_at | deadline | audit_link | risk |
|---|---|---|---|---|---|---|---|

字段说明：
- ID：唯一编号；U-xx 为用户裁定项，其余沿用 33 终版方案条目号（out/team-m1m2-review/33_master_fix_plan_v2.md）。
- 状态：仅允许 §1 五状态之一。
- batch：所属批次（批 0–5 或里程碑 M3–M6）；「无」表示未排批。
- owner：责任人角色（repair-tech=技术轨、impl-docs=文档轨、impl-process=进程轨、Captain=监管窗口；用户=需用户动作）。
- opened_at / deadline：U 行（U-01/U-02/U-03）与带入 M3 行必填（F-13）；其他行尽量填，未定写「未定」。
- audit_link：裁定/登记出处（tracked 文档的章节/条目锚，如「bugs.md Q4=A 裁定行」「ledger §3 CAND-1-01 行」；禁写行号，行号锚随行漂移）；out/ 路径仅为出处索引。
- risk：风险或残留义务一句话。

已转正为 BUG 编号的项须与 docs/bugs.md BUG 行双向引用（批 2 机器校验，MF-04）：closed 行的 batch 列写 `BUG-NNN`，bugs.md 该 BUG 行写「转自:<ID>」；反向——bugs.md 每条「转自:<ID>」必须指向本表 closed 行。

## 3. excused 段（MF-04 excused_paths）

批次准入清单之外、经 Captain 批准的例外路径，逐行登记：路径＋理由＋批准人（Captain）。上限 5 条；超上限或未复核＝越界（S-12 逐条复核，首次=批 1.5）。

| 路径 | 理由 | 批准人 |
|---|---|---|

当前 0 条。

## 4. 未处置项表

本表即 tracked 记录；audit_link 中的 out/ 路径仅为出处索引，对账以本表与 docs/supervision_ledger.md 为基准。

| ID | 状态 | batch | owner | opened_at | deadline | audit_link | risk |
|---|---|---|---|---|---|---|---|
| U-01 | blocked | 无（随 RK-033，RK-022 二期） | repair-tech | 2026-12-01 | RK-033 收口时点（具体日期随 RK-033 计划落地） | ledger §3 U-01 裁定行；bugs.md M10 行、Q4=A 行裁定尾注 | M10（G-06 苔鸦 telegraph 首帧多停 1 tick）不阻塞 M3；M3 出口前复核一次；保持 BLOCKED 登记 |
| U-02 | closed | M3（出口）/BUG-138 | 用户＋Captain | 2026-12-01 | M3 出口前（2026-12-05 已签收） | ledger §3 U-02 裁定行 | 试玩签收一次，2026-12-05 已签收（用户口述，未复核）：日期 2026-12-05；版本/HEAD 260ad5a；场景 res://scenes/levels/l1_graybox.tscn；内容 完整通关（出生点→检查点 1、2→终点门→TEMPLE CLEARED 结算）；结论 通过、无阻塞问题；签字人 用户。覆盖范围＝移动/单向平台/检查点/坠落重生/终点结算；关卡无敌人，受击/死亡/战斗命中不在本次覆盖。转正 BUG-138。 |
| U-03 | open | M6（计划） | impl-process | 2026-12-01 | M6 计划落地前 | ledger §3 U-03 裁定行 | M3 无导出需求已裁定（A4）；残留义务＝export 落地排 M6 前、平台清单在 M6 计划写死（见 C6 行） |
| A1 | open | M3 | repair-tech＋impl-docs | 2026-12-01 | M3 出口前 | ledger §3 A1 裁定行 | 方案甲最小敌人桩 5 子项（无 AI 状态机）；数值全部来自 data/enemies/mossguard_stats.tres（max_hp=40、sweep_damage=18、sweep_windup=0.55、shockwave_damage=20、stone_damage=12、sweep_kind=horizontal、hurtbox_size=16×22、hurt_stun=0.12、knockback=40）；脚本禁硬编码；覆盖 G-01；M4 苔甲卫 AI 复用同一 .tres |
| M3-01 | closed | BUG-131 | repair-tech | 2026-12-03 | 批 7 修（2026-12-05） | 宪法 §7.7；out/exec-m1m2-fix/M3-batch01-dev.md §6.2 | 传送/重生不清跳跃中间态（_is_jumping/_jump_used/_land_timer 残留）→ 重生点按跳判 airborne（S11 首跑失败）；已按裁定回档 _was_on_floor 一行补丁，重修为 reset_motion_state() 由 6 处传送点调用；批 7 修核对代码在树（scripts/player/player.gd:591 reset_motion_state 定义；生产调用点 4 处：graybox_level.gd:147/:175、feel_test.gd:69、test_room.gd:54）后转正 BUG-131；A8 收口复核 |
| M3-02 | open | 批 1 | 用户＋Captain | 2026-12-03 | 批 9 收口复核 | 宪法 §7.7；out/exec-m1m2-fix/M3-batch01-recollect.md §6 F1 | godot_run_project 首次窗口采集时把 tracked 的 autoload/mcp_interaction_server.gd 以「stale」名义覆盖成插件 vendored 版（27 增/27 删，print_debug→print 与类型标注差异，无业务逻辑改动）→ 批 1 工作树混入无关改动。**处置（用户 m01020 裁定）：复原**，不改 fork、不单独提交；已 `git restore --source=HEAD` 复原，check_constitution 回 PASS、run_checks 9 PASS。固化为批出口第 0 步（docs/backlog.md:101 S0），并由 `tools/run_checks.py` preflight + `tools/batch_exit_check.py` ⓪ 判据机械拦截；文档写 docs/backlog.md:101 与 out/exec-m1m2-fix/M3-batch01-recollect.md §6 F1。残留义务＝DSH 升级后复验插件是否仍无条件覆盖（若改为版本标记可简化门禁），故本行保持 open 至批 9 收口复核 |
| M3-03 | closed | BUG-132 | repair-tech | 2026-12-03 | 批 7 修（2026-12-05） | 宪法 §7.7；out/exec-m1m2-fix/M3-batch01-dev.md §6.2 | 批 1 复查 #1/#3/#4：land 零断言（已补 movement_test L01/L02）、reset_motion_state 不清战斗中间态（已清 _combat_state/_attack_index/_attack_elapsed/_combo_buffered/_block_hold/_block_walk_logged）、落地帧攻击先于 land 使 last_state 与实际行为不一致（_post_move 仅在 _combat_state=none 时进 land） |
| M3-04 | closed | BUG-133 | impl-docs | 2026-12-03 | 批 7 修（2026-12-05） | docs/specs/player-movement.md S10；out/logs/tests__movement_test.log | 复查 #2：S10 观测值 0.080 与实测 0.067 漂移（elapsed 必为 1/60 网格值，0.080 不可达）；已改 spec/backlog 为 0.067，并在 GDD 补缓冲路径脚注 |
| M3-05 | open | 批 1 | 用户＋Captain | 2026-12-03 | 批 9 收口复核 | 复查 #5；git show 11efe18 | commit 11efe18 把宪法 §7.7（缺陷处置四条）与批 1 实现混在同一存档；已入库且未 push，按不改史处置，仅登记；后续每批 commit 只放本批主题，规则改动单独 commit |
| M3-06 | closed | BUG-134 | repair-tech | 2026-12-03 | 批 7 修（2026-12-05） | 复查 #6；tools/run_checks.py preflight_plugin_managed；tools/batch_exit_check.py plugin_managed_dirty | 预检在 git 缺失/退出码非 0/1 时放行（fail-open），正是无法证明 autoload 未被覆盖的场合；已改为 fail-closed（找不到 git 或无法判定 → FAIL） |
| M3-07 | closed | BUG-135 | impl-docs | 2026-12-03 | 批 7 修（2026-12-05） | tests/golden/ci_scene_metrics.json note；tools/check_ci_baseline.py | 复查 #7：ci 快照 note 仍写「批 5 收口重采后重导出」，实际是 M3 批 1 重采（500 键）后重导出；已更新 note |
| M3-08 | closed | BUG-136 | repair-tech | 2026-12-03 | 批 7 修（2026-12-05） | 复查 #8；tests/gut/test_data_contract.gd | 复查 #8：批 1 新增 10 个战斗字段中仅 parry_window 有值断言；已补 max_hp/hurt_invuln/hurt_stun/block_damage_mult/block_hitstun/block_knockback/parry_window/parry_recover/parry_stagger/land_duration 全量值断言 |
| M3-09 | closed | BUG-117 | repair-tech | 2026-12-03 | 批 2 修 | 宪法 §7.7；out/exec-m1m2-fix/M3-batch02-dev.md §6.1；out/scratch/c04_probe.gd | 批 2 hurt 与批 1 land 交叠：hurt 期间落地走 _post_move 落地沿 → last_state 由 hurt 被改写成 land。**批 2 修已处置**：_post_move 落地沿加 `_hurt_timer <= 0.0` 门，hurt 期间不消费缓冲、不设 _land_timer、不打 enter state=land；take_hit 同时清 _buffer_timer。批 4 迁移表仍须把 hurt/dead 的落地规则写死并加非法迁移用例 |
| M3-10 | closed | BUG-118 | repair-tech | 2026-12-04 | 批 3 开工前 | 2026-12-04 衍生审计；out/exec-m1m2-fix/M3-batch02-dev.md §10.5；scripts/components/health_component.gd | HealthComponent.max_hp() 返回 _ready 时缓存的 _max_hp；运行期替换 stats 不更新。**批 3 前已修**：新增 `set_stats(new_stats: Resource) -> bool`，无效 stats 返回 false 并保留旧状态；成功切换时 clamp hp、清掉超过新 `hurt_invuln` 的旧无敌；GUT 覆盖 max/hp clamp、旧无敌清理与无效回退。 |
| M3-11 | closed | BUG-119 | repair-tech | 2026-12-04 | 批 3 开工前 | 2026-12-04 衍生审计；out/exec-m1m2-fix/M3-batch02-dev.md §10.5；scripts/components/hurtbox.gd | Hurtbox 先 register_hit(target) 再 target.take_hit()：目标无敌/已死时该次挥击已记为命中，同一 active 窗口内无敌结束也不会再命中。**批 3 前已修**：Hitbox.can_hit 预检，Hurtbox 在 `take_hit` 返回 true 后才 `register_hit`；Player.take_hit 改返回 bool；GUT 覆盖拒伤重试与 hit_landed 仅真实命中。 |
| M3-12 | wontfix | 批 5 | repair-tech | 2026-12-04 | 不修（用户裁定 2026-12-04） | 2026-12-04 衍生审计；out/exec-m1m2-fix/M3-batch02-dev.md §10.5 | player_tuning.missing_fields() 对 hurtbox_offset 不做零值判据：运行期手工构造缺 offset 的 tuning 不报缺；.tres 键存在由 check_data_contract 判据 B 保证；(0,0) 是合法偏移，保持可表达。 |
| M3-13 | open | 批 9 | repair-tech | 2026-12-04 | M3 出口前 | 2026-12-04 衍生审计；tests/golden/scene_metrics.json | take_hit 打印 [player] combat event=hurt damage=… hp=… kind=… 带数字键；M3-20 又新增 event=lethal damage=… 行；批 5 再新增 [player] combat event=hit damage=… 与 [mossguard] combat event=hurt damage=… hp=… kind=… 两行（批 5 R4 起 damage 打实际扣血值），约束相同。若未来 golden 场景被击中并重采会新增指标，需 --accept-new。当前 19 场景无命中，combat_probe 不进 golden。 |
| M3-14 | closed | BUG-120 | repair-tech | 2026-12-04 | 批 4 开工前 | 2026-12-04 衍生审计；out/exec-m1m2-fix/M3-batch04-dev.md §5.2 | HealthComponent.apply_damage() 对致命伤返回完整 actual（如 1000）而非实际扣除量。**批 4 已修**：返回实际扣血量 min(actual,_hp)，damaged.amount 同步；GUT 覆盖致命伤返回值。 |
| M3-15 | closed | BUG-121 | repair-tech | 2026-12-04 | 批 4 开工前 | 2026-12-04 衍生审计；out/exec-m1m2-fix/M3-batch04-dev.md §5.2 | HealthComponent.heal() 在 _hp == 0 时仍可回血。**批 4 已修**：heal 在 _hp<=0 时拒绝；死亡后不可治疗，M4 重生走满血初始化。 |
| M3-16 | open | M4 | repair-tech＋impl-docs | 2026-12-04 | M4 计划落地前 | 批 4 修；scripts/player/player.gd STATE_TRANSITIONS；docs/GDD.md §3.2 | GDD §3.2 状态迁移表未列空中攻击（jump_rise/jump_fall → attack_1）。批 4 按 M3 现状把两条边写进迁移表，否则跳起攻击会被 guard 判非法迁移；是否允许空攻、是否补空中攻击动画留 M4 定稿，定稿时同步改 GDD 表。 |
| M3-17 | open | M4 | repair-tech | 2026-12-04 | M4 敌人 AI 开工前 | 批 4 修；scripts/components/health_component.gd died 信号；scripts/player/player.gd _enter_dead | HealthComponent.died 信号全仓无监听者（只有 GUT 计数），玩家死亡实际靠 take_hit 内 `if current_hp()<=0: _enter_dead()` 直接触发。M4 接敌人 AI 时必须二者择一并写死（接 died 或统一返回值），否则组件与实体会出现两套死亡触发。 |
| M3-18 | open | M4 | repair-tech | 2026-12-04 | M4 敌人死亡开工前 | 批 4 修；scripts/components/hurtbox.gd；scripts/player/player.gd take_hit | 玩家死后 Hurtbox 仍挂在物理层并继续进回调（take_hit 对 dead 返回 false，故不扣血、不记账，行为无害）。M4 敌人死亡需要「死亡即禁用本实体受击/攻击盒」的机制，届时统一在 Hurtbox/Hitbox 加 disabled 开关，不要各自判 _dead。 |
| M3-19 | open | M3（收口） | repair-tech | 2026-12-04 | 批 9 收口复核 | 批 6 修实测（2026-12-04）：文件系统扫描 + `git ls-files` 对照 | M3 期间五个脚本缺 .uid 边车：tests/m3_probe.gd、tests/gut/test_player_state_machine.gd、scripts/enemies/mossguard_enemy.gd、tests/combat_probe.gd、tests/gut/test_mossguard_enemy.gd（另 `tools/` 下 5 个 .gd 也缺，属历史既有、非 M3 引入，不在本行范围）。headless 运行不产 .uid，仓库既有 137 个 tracked uid 是编辑器打开时生成（scripts/shared/combat_consts.gd 已有 tracked uid，旧描述把它误列为缺失）。处置：不手搓 uid，用编辑器打开一次工程或批 9 收口统一补齐；当前无门禁依赖。 |
| M3-20 | closed | BUG-122 | repair-tech | 2026-12-04 | 批 4 修 | 2026-12-04 批 4 修复查；scripts/player/player.gd _print_lethal；out/scratch/batch4_regress.gd | 致死支路在打 hurt/block_hit 日志之前就 return true：死亡当次只剩 state/combat event=dead 两条纯字符串行，没有伤害数值与来源，试玩无法回溯被杀原因。**批 4 修已处置**：take_hit 与 _resolve_block_hit 的 current_hp<=0 分支先打 `[player] combat event=lethal damage=… kind=… source=… guard=none 或 block` 再进 dead；死亡主日志保持纯字符串。headless 探针两条致死用例实测输出 lethal 行（damage=30 guard=block、damage=8 guard=none），GUT 46/215 全绿。 |
| M3-21 | wontfix | 批 4 修 | repair-tech | 2026-12-04 | 不修（用户裁定 2026-12-04） | 2026-12-04 批 4 修复查；scripts/player/player.gd _post_move；scripts/player/player.gd reset_motion_state | 玩家在 drop_through 期间死亡时 _dropping 不复位，碰撞层 8（单向平台）mask 保持关闭。**用户裁定不修**：敌人不会从平台下方穿上来，敌人下平台方式只有从两侧走下，且本次（M4）可能不实现敌人下平台；M3 无致死源，该窗口不可达。若 M4 改变敌人下平台方式，重开此条。 |
| M3-22 | open | M3（收口） | repair-tech＋impl-docs | 2026-12-04 | 批 9 收口复核 | docs/bugs.md:64-65；docs/history/bugs-archive-2026-11-28.md；out/exec-m1m2-fix/M3-batch04-dev.md §11.6 | BUG-120（M3-14）/BUG-121（M3-15）在 docs/bugs.md §2.2 有指针行、docs/open_items.md 有 closed 行与编号，但 docs/history/bugs-archive-2026-11-28.md 缺 §2.2g/§2.2h 详情段（现象/修法/测试/提交只在批 4 报告与代码注释里）。2026-12-04 用户裁定本批不做回填，登记留批 9 统一补。门禁不依赖此条：check_open_items 的 J9 只校验 §4.1 归档行的 commit sha，不校验 bugs.md 指针与档案小节的双向对应。回填时须先把现 §2.2f（BUG-122）改名 §2.2h，再按编号升序插 BUG-120 为 §2.2f、BUG-121 为 §2.2g。 |
| M3-23 | closed | BUG-125 | repair-tech | 2026-12-04 | 批 6（2026-12-04） | 2026-12-04 批 5 复查；scripts/player/player.gd hitbox_offset_for；out/exec-m1m2-fix/M3-batch06-dev.md §11.7 | 挥击中途按反向键会翻精灵但不翻判定：_handle_horizontal 在攻击/弹反锁移动之前就更新 _facing_left，而攻击 Hitbox 的 offset 在 _start_attack 固化。**批 6 处置（用户裁定 2026-12-04「攻击时判定跟随朝向」）**：抽 `static hitbox_offset_for(offset: Vector2i, facing_left: bool) -> Vector2` 纯函数，_start_attack 与 _update_attack_hitbox 共用（后者每帧跟随）→ 翻精灵当帧判定框镜像，不留错位判定。用例：GUT `test_attack_hitbox_offset_follows_facing`（偏移取自 .tres 第 2 段）+ combat_probe `C01F`（offset_x 9.0→-9.0）；同时补 `C01L` 朝左三段 8/9/18 用例。 |
| M3-24 | closed | BUG-124 | repair-tech | 2026-12-04 | 批 6（2026-12-04） | 2026-12-04 批 6 探针实跑；scripts/player/player.gd _close_attack_hitbox；out/exec-m1m2-fix/M3-batch06-dev.md §11 | **批 5 隐藏 BUG**（只能在批 6 敌人攻击打玩家时触发，批 5 无敌方招式、不可观测）：玩家在 area_entered 回调栈内被击中时，take_hit → _close_attack_hitbox() 直接给 monitorable / CollisionShape2D.disabled 赋值，触发引擎 ERROR「Function blocked during in/out signal」「Can't change this state while flushing queries」，关刀被丢弃 → 幽灵判定残留。修法（批 6 第一步）：_close_attack_hitbox 改为只置 _hitbox_close_pending 标记；新增 _apply_pending_hitbox_close() 在 _physics_process 顶层落盘（monitorable=false + shape.disabled=true）；_start_attack 清残留排队；GUT 中断测试改为落盘后断言。combat_probe C01–C16 实测 exit 0、fails=0、flush ERROR 清零。 |
| M3-25 | closed | BUG-126 | repair-tech | 2026-12-04 | 批 6（2026-12-04） | 2026-12-04 批 6 审计 R1；scripts/enemies/mossguard_enemy.gd _can_attack；tests/gut/test_mossguard_enemy.gd | 苔甲卫被打到 0 血后仍能出招（三招守卫只判 `_health == null or stats == null`）：scratch 实测 mg_hp=0 后 sweep 仍把玩家 100→82、判定框 2 个。M3 无 AI 不可达，但 C14 后敌人只剩 5 HP。**批 6 修已处置**：抽出 `_can_attack()`，条件含 `_health.current_hp() > 0`；GUT 先清硬直再断言三招返 null 且 `_live_hitboxes` 为空。 |
| M3-26 | closed | BUG-127 | repair-tech | 2026-12-04 | 批 6（2026-12-04） | 2026-12-04 批 6 审计 R4（A1 子项）；data/enemies/mossguard_stats.tres:24；scripts/enemies/mossguard_enemy.gd take_hit | A1 契约的「普通受击硬直 0.12 s」有字段无消费者：`hurt_stun` 落进 .tres，但 `take_hit` 不写 `_stagger_remaining`、三招守卫也不看它（实测受击后 stagger_remaining=0.000）→ A1 五子项之一未兑现。**批 6 修已处置（用户裁定 2026-12-04「硬直走 M3」）**：`take_hit` 扣血后 `_stagger_remaining = maxf(_stagger_remaining, stats.hurt_stun)`（不覆盖弹反 1.10 s），`_can_attack()` 加 `_stagger_remaining <= 0.0`；GUT 覆盖硬直内三招 null、差 0.01 s 仍不出、出窗恢复、弹反硬直不被缩短。 |
| M3-27 | open | M4 | repair-tech | 2026-12-04 | M4 敌人 AI 开工前 | 2026-12-04 批 6 审计 R4 后半/R5；scripts/enemies/mossguard_enemy.gd _spawn_hitbox | 两项：① A1 的「击退 40 px/s」在 M3 物理上无法生效——敌人是 `Node2D`，无物理体、无位移代码，`knockback` 只落数据；② `_spawn_hitbox` 把 `stats.knockback`（语义=敌人自身受击击退）当攻击击退施加给玩家，GDD 无「敌人招式击退玩家」数值。M4 敌人实体化时一并定稿；当前不新增字段（加字段会打红 test_data_contract.gd 的 `FIELDS == 21`，且 GDD 无数值依据，宪法 §8）。 |
| M3-28 | open | M3（收口） | repair-tech | 2026-12-04 | 批 9 收口复核 | 2026-12-04 批 6 审计 R2/R6；tests/combat_probe.gd C04；tests/gut/test_combat_components.gd | 三项测试缺口，**批 6 修已补、等收口复核**：① 无敌时长全仓无断言（原 GUT 只测 `_physics_process(1.0)` 后结束，0.5–0.9 s 的 bug 都能过）→ 改读 .tres `hurt_invuln`，分两步断言：`inv-0.01` 仍无敌，再 `+0.02`（净 `inv+0.01`）出窗；② C04 原只覆盖 0.167 s，与 RK-026 的「0.50 s 内不重复扣血」不符 → 改为从 .tres 派生 55%/80% 两个窗内采样点，先断言判定框生成再断言血量不变，出窗后扣到 64；③ 无「打断后重出刀仍命中」用例 → 新增 GUT 断言形状重开、`_hit_ids` 清零、`monitorable` 由 active 窗打开。另 C02 的窗口负例经核验不可达（attack_1 全长 0.30 s < 窗口上界 0.34 s），已撤。 |
| M3-29 | open | M4 | repair-tech＋impl-docs | 2026-12-04 | M4 敌人调优前 | 2026-12-04 批 6 审计 R3/R7；docs/GDD.md:223/:235/:236；data/enemies/mossguard_stats.tres:10-13 | 权威值不一致：GDD:223 判定 0.12 s（.tres 无判定字段）、:236 判定盒偏移 13 px（.tres 用 (0,-10)）、:235 后摇 0.55 s（.tres 无 recover 字段，当前 sweep 是 spawn 即 active）。M3 不改 .tres（会牵动探针命中几何），M4 调优时按 GDD 重采。文案口径（报告 :37/:63/:90/:196、test_data_contract.gd:54 分类注释）已在批 6 修修正。 |
| M3-30 | open | M3（收口） | impl-docs | 2026-12-04 | 批 9 收口复核 | 2026-12-04 批 6 修衍生审计；docs/supervision_ledger.md 2026-12-01 U-01 行；docs/open_items.md §2 字段说明（audit_link 禁写行号） | 批 6 修在 docs/bugs.md §2.2 指针行追加 BUG-126/127 两行，使 supervision_ledger.md 里 2026-12-01 的历史引用「bugs.md:331」失效：该处原为「## 4. 缺口」，现移到下一节标题之后，:331 变成分隔线。历史稿按规范不回改；残留义务＝收口时把同类 `bugs.md:<行号>` 引用改为锚点式（「§4 缺口（不是 BUG）」）并复扫 docs 内同类行号引用。 |
| M3-31 | closed | BUG-128 | repair-tech | 2026-12-05 | 批 7（2026-12-05） | 2026-12-05 批 7 探针审计 F1/F2/F3/F7/F9/F12；tests/m3_probe.gd；tests/combat_probe.gd；tools/run_checks.py；out/exec-m1m2-fix/M3-batch07-dev.md | 探针缺口五组：① m3_probe 弹反/格挡采样点裸写 0.10/0.16（实测命中当帧 _block_elapsed=0.1333/0.1833，距 0.15 窗界仅 1 帧，改 tuning 即假红）→ 采样点从 player_tuning.tres 派生并断言命中后余量 ≥2 帧（实测 5.00 帧）；② 无 60 Hz 断言 → 新增 ENV_tps；③ dead 终态只断 state/hp，输入与再次受击无运行时断言 → M_dead 补输入冻结与 take_hit 拒绝；④ combat_probe 同源裸值 0.10/0.16/97 → 同步派生；⑤ 门禁只认退出码与 summary 行，stderr 的 illegal_transition/SCRIPT ERROR 不进判定（out/scratch/gate_blind.tscn 实测 exit 0 假绿）→ run_checks 加违规标记扫描 + 2 条 self-test。**批 7 修已处置**：探针一旦出现非法迁移或脚本错误将转红。 |
| M3-32 | open | M3（收口）/M4 | repair-tech | 2026-12-05 | M3 收口复核 | 2026-12-05 批 7 探针审计 F11；tests/m3_probe.gd；tests/combat_probe.gd | 两个探针复制约 50 行同名 helper（_build_floor/_reset_arena/_press/_wait_until/_block_and_wait），批 7 修 E 未抽公共探针基类（拟建文件尚未创建，故不在此写仓库路径；避免与功能修复混批）。另：产品侧 state_violations 计数器未采纳，当前以门禁违规标记扫描代替。残留义务＝收口/M4 时评估抽基类，或若需「日志被关也要守状态机」再补计数器；当前无门禁依赖。 |
| M3-33 | closed | BUG-129 | impl-docs | 2026-12-05 | 批 7 出口前 | 2026-12-05 批 7 修执行自审（§7.7 违规顺手修）；docs/bugs.md:36/:387/:430/:459；docs/tools.md:138 | 探针计数类「活口径」在批 7 新增 `m3_probe` 后未同步：bugs.md:36（scenes/tests 19→20、探针 6→7）、:387（流程步仍写「4 个 C 批探针」）、:430（采集清单注释同）、:459（6→7 探针清单）、tools.md:138（不采集清单缺 `m3_probe`）。**批 7 修已处置（2026-12-05）**：先撤回 3 处违规顺手改并登记本行，再经用户批准并入本批一次核完 5 处活口径；历史时点行未改（bugs.md:141/:170/:407、derived_bugs.md:203、fix_plan_all_bugs.md:73、supervision_ledger.md:44/:76/:84/:89）。 |
| M3-34 | closed | BUG-130 | repair-tech | 2026-12-05 | 批 7 修（2026-12-05） | 2026-12-05 批 7 修衍生审计（用户 m04382 三点遗留问题之一）；tools/batch_exit_check.py 体积判据；out/exec-m1m2-fix/M3-batch07-dev.md | 体积红线未机械执行：① 只在 check_batch 里判定（>600 HALTED、>400 需 overage 报备），而 --exit 只跑 ⓪+G1/G2/G3，修窗口提交后从不校验体积；批 6 探针 3a69d43 428 行、批 7 修 8cee342 618 行均超 400 且无报备。**批 7 修已处置（2026-12-05）**：抽 `volume_check()` 并入 `--exit`（默认 HEAD~1..HEAD，`--base` 可查整批；400–600 需显式 `--manifest` 的 overage 报备，>600 HALTED；git 失败 fail-closed），self-test 16→19。本笔 618 不追溯：门禁修复前的历史超额只登记；拆笔后 tests/m3_probe.gd 431 行仍需 overage。 |
| M3-35 | closed | BUG-137 | repair-tech | 2026-12-05 | 批 7 修（2026-12-05） | 2026-12-05 批 7 修衍生审计（用户 m04400 两点遗留问题之一，六角度复查当场发现）；tools/check_open_items.py J5；docs/supervision_ledger.md:236 红线 | J5 U 项超期判据误报：① closed 行仍参与超期判定（终止态被报「超期、不自动降级」）；② deadline 不可解析且 audit_link 含「裁定」的行仍套 opened_at+7 天兜底，使 U-01/U-02/U-03 在 2026-12-09 集体误红（仿真输出见 out/scratch/j5_future.py，修复前 exit 1），会卡 docs/fix_strategy.md 判据⑨。**批 7 修已处置（2026-12-05）**：closed 行不计；不可解析且有裁定即跳过；纯日期过期仍红；self-test 22→24（新增两例，既有两红例未放宽）。 |
| 480/539 | closed | BUG-123 | repair-tech＋用户 | 2026-12-01 | 批 5（2026-12-04） | ledger §3 480/539 裁定行 | 双口径：CI 基线 480 键（批 1 落地）、本地 539、art_full 59 只本地窗口采集、差异清单入档；批 5 处置（用户裁定转正，2026-12-04）：check_ci_baseline 实跑 PASS「本地 559 键 / ci 500 键 / art_full 排除 59 键，ci ⊆ local 且 local−ci==art_full」，旧「480/539」口径已被批 1 重采取代，转正 BUG-123。 |
| CAND-1-01 | open | 批 0/M3（收口）/M6 | impl-process＋Captain | 2026-12-01 | M6 导出前 | ledger §3 CAND-1-01 裁定行、§5 CAND-1-01 行 | A6 接受风险＋C3 登记义务＋V-05 豁免注释；S1：M3 内新增桥命令必须登记（批 0 基线清单、M3 收口断言）；监听非 127.0.0.1 或导出含桥即回滚；裁定已闭合（ledger §5 CAND-1-01 行＝已闭合）；本行跟踪残留义务（C3 登记义务至 M6 导出前） |

| H-06 | open | 批 5（M3 头 3 天） | repair-tech | 2026-12-01 | M3 出口前 | 33 §10.2 H-06 行 | 60FPS 窗口实测＝M3 出口判据（不在窗口关闭签字集）：fps_min≥56 且 fps_avg≥59.5；样本数、帧数、采集 HEAD 一并记录；未完成按已登记缺项带入 M3 收口清单（用户批准）；实测结果：out/exec-m1m2-fix/h06-60fps.md（2026-12-03 两轮各 33 采样，fps_min=60、fps_avg=60.0、PASS），正式判据留 M3 出口复核 |
| S2 | open | 批 0/M3（收口） | impl-docs＋用户 | 2026-12-01 | M3 收口（B7） | 33 §5.7 S2 行 | M3 玩法提交会把 golden 打 stale：B7 四条（期间容忍 stale、--allow-stale 只许排查、收口重采授权点、重采后 new_metrics=0 复跑）；批 0 把策略写进 M3 计划 |
| G-03 | open | M3/M4 之后 | repair-tech | 2026-12-01 | M3 出口前（范围声明） | 33 §6.3；bugs.md G-03 行 | FPS 范围声明＝M3 计划内容；全关卡 FPS 补测＝M4 之后 |
| N2 | open | M3 | repair-tech | 2026-12-01 | M3 出口前 | 33 §5.7 N 映射行 | RK-024/RK-026/RK-028 战斗项（M3 工作本身，随 M3 计划） |
| G-08b | open | 批 5（裁定书）/M4（落地） | repair-tech | 2026-12-01 | M4 开工前 | 33 §6.4 G-08b 行、§5.7 N7 映射行、§9.2 A9 行；裁定书=out/exec-m1m2-fix/g08b-decision.md | feel_test.gd 布局/表现常量数据化落地（N7）；本窗口只出归属裁定书（t10 附录，Captain＋用户签字），不阻塞 M3 |
| D-14 | open | 批 5 | impl-docs | 2026-12-01 | M4 开工前 | 33 §6.4、§9.1 批 5 行 | HUD 配方移植 |
| C6 | open | M6 | impl-process | 2026-12-01 | M6 计划落地前 | 33 §6.4；ledger §3 U-03 裁定行 | export 落地（U-03 残留义务的落点）；导出包必须排除桥 |
| G-02 | open | M4/M5 | repair-tech | 2026-12-01 | M4/M5 计划落地前 | 33 §6.4；bugs.md G-02 行 | L2 可玩性（M3 验收不得含） |
| G-05 | open | M5 | repair-tech | 2026-12-01 | M5 计划落地前 | 33 §6.4；bugs.md G-05 行 | 音频（M3 验收不得含音效） |
| D-11 | open | 批 3（提案） | repair-tech | 2026-12-01 | M3 后（监管窗口定；P2 不阻塞 M3） | 33 §6.4、§9.1 批 3 行 | check_doc_consistency 进 CI 的提案 |
| V-09 | wontfix | 批 3（登记） | 验证轨 | 2026-12-01 | 批 3 出口前 | 33 §5.6 V-09 行、§6.5 V-09 行；tools.md §2.4（批 3 落地） | addons//tests/gut 豁免过宽（medium-low）；第三方 vendored，保持并登记，不做改判 |
| O-2 | open | 批 4（可带入 M3） | impl-process | 2026-12-02 | M3 准入预检前 | S-12 批 4 第二轮 O-2（out/audit-2026-12-01/batch-4-audit.md §9） | check_open_items J4 按 risk 文本判 P 级：P 级只写在 ID 列时判据不可见（审计建议 P 级项在 risk 列显式标注；本行登记，P3） |
| O-3 | open | 批 4（可带入 M3） | repair-tech | 2026-12-02 | 下次 --write 前 | S-12 批 4 第二轮 O-3（out/audit-2026-12-01/batch-4-audit.md §9） | compare_golden --write 二次执行会覆盖 previous_captured_commit（t62 已手工改回、入库值复核正确）；下次 --write 前修复（本行登记，P3） |

#### 4.1 已闭合清单（2026-12-02 批 4 收口＋2026-12-03 M3 前置收口，证据化归档）

以下 15 行原为 §4 未处置行：修复均已落地并经非作者轨复验（批 4 收口 12 行：S-12 批 4 第二轮；2026-12-03 M3 前置收口 3 行：V-02/V-04/V-06，CI run 46901372176 与批 5 重采证据），按 Captain 收口裁定闭合归档（状态=closed，§1 五状态之一）。本组为审计发现修复项、未转正 BUG 编号，依 MF-04 转正双向约定（closed 行须带 BUG 编号）置于主表之外；逐行证据见 out/exec-m1m2-fix/b4-t67-handoff.md。

| ID | 状态 | batch | owner | opened_at | deadline | audit_link | risk |
|---|---|---|---|---|---|---|---|
| V-01 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-01 行；S-12 批 1.5 A 类＝out/audit-2026-12-01/batch-1-audit.md | 新增指标/新场景静默 exit 0 假绿（实锤）。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/compare_golden.py fail-closed）＋self-test 26/26 exit 0＋批 4 收口 compare --json exit 0（new_metrics=0） |
| V-03 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-03 行；S-12 批 1.5 B/C 类＝out/audit-2026-12-01/batch-1-audit.md | 日志无 provenance＋--write 可洗回归（实锤）。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/stamp_logs.py manifest v2）＋批 4 收口 stamp_logs exit 0（collected_commit=HEAD、sha256 可复算） |
| V-05 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-05 行；S-12 批 1.5 H 类＝out/audit-2026-12-01/batch-1-audit.md | autoload/ 不进宪法扫描，违规脚本静默漏检。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/check_constitution.py SCAN_DIRS 含 autoload）＋check_constitution exit 0（9 项 PASS、91 文件） |
| V-07 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-07 行；S-12 批 1.5 E 类＝out/audit-2026-12-01/batch-1-audit.md | 无场景覆盖完整性检查，新场景漏登记不报缺。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/check_coverage.py 新增）＋真仓 26/26 exit 0（golden 19＋runtime 10＋白名单 1） |
| V-08 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-08 行；S-12 批 1.5 B/H 类＝out/audit-2026-12-01/batch-1-audit.md | --allow-stale 仅人读标记（low）；UNRELIABLE_RESULT 前缀 grep 红绿对＋CI 禁用。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/compare_golden.py --allow-stale 输出 UNRELIABLE_RESULT 前缀）＋workflow 无 --allow-stale（git grep 0 命中）＋t62 反证工件已披露 |
| V-10 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-10 行；S-12 批 1.5 G 类＝out/audit-2026-12-01/batch-1-audit.md | 本地/CI GUT 入口分叉（low）；CI 改 godot --headless gut_runner.tscn＋断言同步。已闭合（2026-12-02）；证据：commit 1f2cf90（workflow GUT 入口 headless gut_runner.tscn＋单一计数断言）＋GUT 实跑 exit 0 |
| V-11 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-11 行；S-12 批 1.5 F 类＝out/audit-2026-12-01/batch-1-audit.md | SKIP/BLOCKED exit 0，未验证行假绿（绿≠验证过）。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/run_checks.py --require-verified）＋复跑 exit 0（9 PASS＋未验证 2 条 BLOCKED 登记） |
| V-12 | closed | 批 1 | 验证轨（repair-tech） | 2026-12-01 | 批 1 出口前 | 33 §5.6 V-12 行；S-12 批 1.5 E 类＝out/audit-2026-12-01/batch-1-audit.md | 运行时场景清单硬编码（medium-low）；单向包含断言红绿对。已闭合（2026-12-02）；证据：commit 1f2cf90（tools/stamp_logs.py 清单随采集＋tools/check_coverage.py 单向包含）＋check_coverage 26/26 exit 0 |
| S12-P0 | closed | 批 1 | repair-tech | 2026-12-02 | 批 1 修复收口前 | S-12 批 1.5 审计 §9 S12-P0；ledger S-12 指针行 | CI GUT step 旧断言 grep [gut] fail=0 永不匹配 runner 输出 → CI 恒红。已闭合（2026-12-02）；证据：commit 8871302（workflow GUT step 改单一计数断言）＋S-12 批 4 第二轮复跑 GUT [gut] pass=1 fail=0 exit 0＋py re 假绿反例注入拒绝 |
| S12-P2a | closed | 批 1 | repair-tech | 2026-12-02 | 批 1 修复收口前 | S-12 批 1.5 审计 §9 S12-P2a；ledger S-12 指针行 | CI run_checks 未挂 --require-verified → V-11 在 CI 不生效。已闭合（2026-12-02）；证据：commit 8871302（workflow 挂 --require-verified）＋S-12 批 4 第二轮行级复验 exit 0 |
| S12-P2b | closed | 批 1 | repair-tech | 2026-12-02 | 批 1 修复收口前 | S-12 批 1.5 审计 §9 S12-P2b；ledger S-12 指针行 | run_checks.py 令牌子串匹配假绿（登记 M10 时「M100」误命中，F-5 实证）。已闭合（2026-12-02）；证据：commit 8871302（tools/run_checks.py 边界匹配）＋self-test 9/9 exit 0（含 M100 前缀碰撞用例）＋worktree M100 注入 exit 1 |
| S12-P3 | closed | 批 3 | impl-docs | 2026-12-02 | 批 3 出口前 | S-12 批 1.5 审计 §9 S12-P3；ledger S-12 指针行；t44 O-2 | workflow 注释「8 项静态…9 行」陈旧。已闭合（2026-12-02）；证据：commit 54998a6（workflow 注释更新）＋S-12 批 4 第二轮行级复验 |
| V-02 | closed | 批 5 | repair-tech＋用户 | 2026-12-01 | 批 5 出口前 | 33 §6.3 V-02 行；S-12 批 4 第二轮 | CI golden-lite＋CI 基线 500 键与本地 559 逐键相等（CI=本地−art_full 59）。已闭合（2026-12-03）；证据：commit f75f90e（CI run 46901372176 golden step success；check_ci_baseline 559/500/59 exit 0） |
| V-04 | closed | 批 5 | repair-tech | 2026-12-01 | 批 5 出口前 | 33 §6.3 V-04 行；S-12 批 4 第二轮 | 补指标：每场景至少 2 个 test 类指标＋compare 0 diff。已闭合（2026-12-03）；证据：commit 8330764（19 场景/559 指标、每场景≥2；compare --json checked=559、diffs=[]、new_metrics=0） |
| V-06 | closed | 批 5 | repair-tech | 2026-12-01 | 批 5 出口前 | 33 §6.3 V-06 行；S-12 批 4 第二轮 | GUT 至少 10 例＋CI 断言收紧。已闭合（2026-12-03）；证据：commit ae48ec9（GUT 35 例 pass≥10 fail=0；workflow GUT 断言 pass=[1-9][0-9]+） |
