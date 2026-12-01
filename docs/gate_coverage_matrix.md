# gate_coverage_matrix.md — 门禁覆盖矩阵（21 S-04 / 33 §3.8 M3-C）

每格 = 判据 id（tools/ 下真实存在的脚本，可 grep 得到实体）或 NOT-COVERED 三段式（理由 / owner / 裁定阶段）。
M3 行（战斗参数 / anim_table / 场景 / 玩家行为）不得有未裁定 NOT-COVERED。
模板约定：不写「docs/路径:数字」（行号随编辑漂移），引用写函数名/章节名/表名。

| 被检对象 | 宪法与命名 | 数据契约 | golden 数值 | 场景覆盖 | 运行时行为 | 流程台账 | M3 准入 |
|---|---|---|---|---|---|---|---|
| M3 战斗参数 | `tools/check_constitution.py` | `tools/check_data_contract.py` | `tools/compare_golden.py` | `tools/check_coverage.py` | NOT-COVERED: 批 2 接入 runtime_probes 探针 / impl-process / 已裁定（2026-12-01） | `tools/check_open_items.py` | `tools/m3_entry_check.py` |
| M3 anim_table | `tools/check_constitution.py` | `tools/check_data_contract.py` | `tools/compare_golden.py` | NOT-COVERED: 不适用（数据由 sprite_frames_builder.gd 的 validate_table 覆盖） / impl-process / 已裁定（2026-12-01） | `tools/sprite_frames_builder.gd` | `tools/check_open_items.py` | `tools/m3_entry_check.py` |
| M3 场景 | `tools/check_constitution.py` | `tools/check_data_contract.py` | `tools/compare_golden.py` | `tools/check_coverage.py` | `tools/run_checks.py` | `tools/check_open_items.py` | `tools/m3_entry_check.py` |
| M3 玩家行为 | `tools/check_constitution.py` | `tools/check_data_contract.py` | `tools/compare_golden.py` | `tools/check_coverage.py` | `tools/run_checks.py` | `tools/check_open_items.py` | `tools/m3_entry_check.py` |
