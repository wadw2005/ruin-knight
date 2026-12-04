# gate_trust.md — 门禁信任表（33 §8 防复发 #8 / 21 S-05）

每行 = 一个判据的最近一次证伪实验（故意注入变红）。判据证伪日期 >30 天 → 自动标 [stale-trust]
并由 `tools/check_open_items.py`（J7）上报进 open_items 一条 P2；超期不自动降级。

| 判据 | 验什么对象 | 最近证伪实验（命令＋日期＋变红摘要） | CI 执行 | SKIP 条件 | 失效风险 |
|---|---|---|---|---|---|
| `tools/check_constitution.py` | §1/§3–§6/§8 宪法结构 | `py -3.12 tools/check_constitution.py`（2026-12-01；注入 §6 禁用写法变红） | 是（constitution.yml 机械自检） | 无 | 宪法改节未同步扫描 |
| `tools/check_data_contract.py` | data/*.tres 与 scripts/resources 数据契约 | `py -3.12 tools/check_data_contract.py --self-test`（2026-12-01；S1 非空默认值红） | 是（run_checks 自动） | 无 | 白名单滥加 |
| `tools/check_doc_refs.py` | docs 引用与脚本登记 | `py -3.12 tools/check_doc_refs.py --quiet`（2026-12-01；幽灵脚本红） | 是（constitution.yml 文档引用自检） | 无 | 登记遗漏未被反向判据覆盖 |
| `tools/check_coverage.py` | scenes 目录枚举覆盖 | `py -3.12 tools/check_coverage.py`（2026-12-01；孤儿场景红） | 是（run_checks 自动） | 无 | 白名单膨胀 |
| `tools/run_checks.py` | 9 项自动检查 + runtime_probes 汇总（探针判定 = exit 0 + summary 行 + 违规标记扫描） | `py -3.12 tools/run_checks.py --skip-runtime`（2026-12-01；未登记 BLOCKED 红） | 是（constitution.yml） | 无 Godot 时 --skip-runtime | 子检查退出码被吞 |
| `tools/compare_golden.py` | 19 场景 559 指标回归 | `py -3.12 tools/compare_golden.py --self-test`（2026-12-01；26/26 注入红） | 是（--self-test） | 缺日志/基线时 exit 2 | 基线随采随改失去锚 |
| `tools/stamp_logs.py` | out/logs manifest v2 盖章 | `py -3.12 tools/stamp_logs.py`（2026-12-01；脏树拒盖 exit 2） | 否（批出口手跑） | 无日志时 exit 2 | 盖章后日志被改 |
| `tools/check_open_items.py` | open_items 判据 J1–J9 fail-closed | `py -3.12 tools/check_open_items.py --self-test`（2026-12-05；24 例，J9 四类注入红；新增「已裁定无期」「closed」两例放行，既有两红例未放宽） | 否（批出口/M3 准入手跑） | 无 | 台账结构漂移 |
| `tools/batch_exit_check.py` | S-03 六判据 + M3-F 三绿（三绿含①体积） | `py -3.12 tools/batch_exit_check.py --self-test`（2026-12-05；`--exit` 450 行无报备红 / 450 行有报备绿 / 650 行 HALTED，19/19） | 否（批出口手跑） | 无 | ②③ 派生集口径漂移；`--exit` 体积默认只查 `HEAD~1..HEAD`，批出口须显式 `--base` 才覆盖整批 |
| `tools/check_gate_coverage.py` | 覆盖矩阵 M3 行 | `py -3.12 tools/check_gate_coverage.py --self-test`（2026-12-02；M3 行空白红） | 否（M3 准入手跑） | 无 | NOT-COVERED 格式退化 |
| `tools/m3_entry_check.py` | M3 准入八判据聚合 | `py -3.12 tools/m3_entry_check.py --self-test`（2026-12-02；子脚本 exit 1 聚合红） | 否（M3 准入手跑） | 无 | 子脚本 stdout 谎报 |
