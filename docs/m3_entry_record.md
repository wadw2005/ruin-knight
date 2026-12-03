# M3 准入记录（修复窗口关闭）— 2026-12-03

- HEAD = origin/main = 1d173b0e909a108c447302421da581bde3f56ce2；工作树干净（git status --porcelain 0 行）。
- 结论：机器判据 M-01..M-08 全绿；人工签字 H-01..H-05、H-07、H-08 齐；§10.4 七条达成 → 「修复窗口已关闭」，M3 可开。H-03 试玩签收与 H-06 60FPS 按裁定留 M3 出口。
- 证据基准全部 tracked；本文件与条目中的 out/ 路径只作补充（不参与引用校验）。

## 1. 机器判据（M-01..M-08）

| # | 判据 | 本轮实测（HEAD 1d173b0） | 结果 |
|---|---|---|---|
| M-01 | 运行时门禁 | CI run #4（1d173b0，3m41s）10 步全 success，含「机械自检（…＋运行时探针）」；GUT step 为「[gut] pass≥10 单一计数断言」。本地等价：19 场景 godot_run_headless 全 exit 0；run_checks --skip-runtime 9 项 PASS＋runtime_probes SKIP＋未验证 2 行（M10 已登记、skip-runtime 自身） | PASS |
| M-02 | 静态门禁与计数 | check_doc_refs 28 篇 exit 0；check_constitution 9/9 PASS；check_art_metrics WARN 0/BLOCKED 1（M10）；check_coverage 26/26 exit 0；run_checks 静态 9 项 PASS；tools.md 门禁计数=42（护栏 17=9+1+3+4）；bugs.md 478 行/非空 320 | PASS |
| M-03 | golden 全口径 | compare_golden --json exit 0：checked=559、diffs=[]、new_metrics=0、stale=[]、unreliable=false；manifest v2 collected_commit=1d173b0==HEAD，sha256 校验通过；baseline captured_commit=b2ba923 为 HEAD 祖先；本轮签署未用 --allow-stale | PASS |
| M-04 | 注入红绿对＋自检 | compare --self-test PASS 26/26；四脚本 self-test exit 0（15/16/8/9）；6 组注入红绿对证据见批 1/2/3 双审报告与 S-12 批 1.5 报告（GUT、--require-verified、V-11 边界等） | PASS |
| M-05 | CI 10 步全 success | CI run #4（commit 1d173b0，3m41s）全部步骤 success：setup/checkout/python、依赖、Godot 4.7.2 校验安装、脚本缓存、机械自检 55s、GUT、golden 快照校验 2m23s、文档引用、门禁自检、Post/收尾；证据=用户截图（commit 1d173b0 已 push；run id 未随截图提供，待补 Actions URL） | PASS |
| M-06 | 文档增量与抽样 | git diff --unified=0 1537eea..HEAD -- docs 的 + 行零命中（M3D6_HITS=0）；bugs 478/320、§2.1 未修 0 行、§4 缺口 9 行；compare 19 场景/559 指标；check_palette 126 张 bad=0 | PASS |
| M-07 | 台账机器判据 | check_open_items J1–J9 全 PASS（状态枚举/closed 唯一/risk/待分诊 0/U 3 条/候选 11/证伪日期/excused/归档证据 sha）；check_gate_coverage exit 0；候选台账 11 与 tracked 附件双向相等 | PASS |
| M-08 | 批出口证据 | batch_exit_check --exit exit 0（含 ⑥ 提交前后对账）；S-12 两次指针行（ledger §3 两次审计指针行）：批 1.5 sha256=7099eca6…（全文）、批 4 sha256=2872586a…（§1–§9 口径，复算命令见报告 §10），两轮均非作者轨、问题数=0 | PASS |

## 2. 人工签字（H-01..H-05、H-07、H-08；H-06 单列）

| # | 内容 | 签字/依据 | 状态 |
|---|---|---|---|
| H-01 | F1 裁定（方案甲）落地 | 用户 A0「批准执行」；ledger §3 A1 行（0.55 更正注） | 签 |
| H-02 | U-01：M10 不阻塞 M3 | ledger §3 U-01 行＋bugs.md §5 裁定区行尾 | 签 |
| H-03 | U-02：试玩签收（M3 出口执行） | ledger §3 U-02 行；试玩签收留 M3 出口 | 签（执行留 M3） |
| H-04 | U-03：M3 无导出需求 | ledger §3 U-03 行 | 签 |
| H-05 | 480/539 口径＋art_full 采集 | A5 双口径；ci 基线 500 键与本地 559 逐键一致（check_ci_baseline PASS） | 签 |
| H-06 | 60FPS（M3 出口判据，不参与窗口签字） | 两轮各 33 采样 fps_min=60/fps_avg=60.0 PASS | 签（复核留 M3 出口） |
| H-07 | M1/M2 完成度陈述＋G 项三列标注 | backlog 里程碑表（M1/M2 状态）；D-01 已合入；G 项三列已补（本批，责任人＋依据＋时点） | 签（Captain） |
| H-08 | 窗口关闭七条判定＋文档轨＋S-12 两次签收 | 本文件 §3；ledger 两次审计指针行；D-11 提案/D-14 等后做行有 owner 期限 | 签（Captain） |

## 3. §10.4 七条判定

1. 单账清零：check_open_items exit 0；六问裁定行（A0/A1/U-01/U-02/U-03/480-539/CAND-1-01）均在 ledger §3 或 bugs.md §5，含「裁定」。
2. 覆盖无空白：check_gate_coverage exit 0（矩阵 M3 行无未裁定 NOT-COVERED）；check_coverage 26/26。
3. 门禁证据链：M-01..M-05 全绿；M-03 在 HEAD 1d173b0 签署（new_metrics=0＋logs 绑 HEAD＋baseline 绑祖先）；M-04 六组红绿对交付。
4. 批出口闭环：各批出口文档齐；batch_exit_check exit 0；S-12 两次（批 1.5 预演＋批 4 正式）sha 可复算。
5. 两轮零新发现：批 3 出口预检＋批 4 正式；两轮问题数=0；新增条目按分级（P3 观察有 owner 期限）。
6. 文档轨闭合：D-01..D-16 每条 ∈ {已闭合（验证命令＋输出）, 后做（owner＋期限＋触发）}；文档轨关闭定义=达成；未闭合清单：D-11（M3 后，监管窗口裁定）、D-14（M4 开工前）。
7. 准入签字：M-01..M-08 全绿＋H-01..H-05、H-07、H-08 全签；本条写入本记录（HEAD、命令、输出、日期、签字人）。

## 4. 带入项（不阻塞 M3 开工）

- H-03 用户试玩签收：M3 出口执行。
- H-06 60FPS 正式判据：M3 出口前复核（fps_min≥56 且 fps_avg≥59.5）。
- G-08b 裁定书：M4 开工前落地（N7 数据化）；G-02 L2、G-05 音效不属 M3 验收。
- M10（G-06 苔鸦 telegraph 首帧多停 1 tick）：随 RK-033 收口，M3 出口前复核。

## 5. 证据索引

- CI run #4 截图：用户提供（commit 1d173b0，3m41s，全绿；run id 待补 Actions URL）。
- 重采：out/logs/（19 场景）、out/exec-m1m2-fix/m3-recollect-codes.json、m3-cmp.json、m3-entry.json。
- S-12：out/audit-2026-12-01/batch-1-audit.md、batch-4-audit.md（ledger 两次审计指针行）。
- 双审：out/exec-m1m2-fix/reviews/（b1…b5、m3-pre-drop-fix-dyn/sta 等 30+ 份）。
- 交接/出口：out/exec-m1m2-fix/batch-*-exit.md、b*-handoff.md。
