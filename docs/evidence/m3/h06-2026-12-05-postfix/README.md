# H-06 60 FPS 修复批次后复跑（HEAD b916feb + 未提交改动，2026-12-05）

本目录是 2026-12-05 在修复批次工作树上重跑 H-06 的原始证据。它不是 clean HEAD 证据；clean b916feb 的两轮证据在 ../h06-2026-12-05/。

## 运行条件

- 代码基线：HEAD b916febf1ea7802d366bfdccff7d6b962433136a（origin/main），工作树含未提交改动，未 commit、未 push。
- 工作树改动（tracked）：.github/workflows/constitution.yml、docs/GDD.md、docs/bugs.md、docs/m3_exit_record.md、docs/open_items.md、docs/tools.md、scripts/components/hurtbox.gd、scripts/player/player.gd、tests/gut/test_combat_components.gd、tests/m3_probe.gd。
- 工作树改动（untracked）：docs/evidence/m3/、tools/log_scan_allow.txt、tools/scan_scene_logs.py。
- 场景：scenes/tests/art_full_test.tscn，经 DSH godot_* 工具以窗口模式运行（非 headless 命令行）。
- 引擎：Godot 4.7.2.stable.mono；OpenGL Compatibility 3.3；NVIDIA GeForce RTX 4070 Laptop GPU。
- 窗口 1280x720；viewport 320x180；stretch canvas_items/integer；vsync=1；run/max_fps=60；physics 60 Hz。
- 运行期插件把 autoload/mcp_interaction_server.gd 升级为插件版本，取证后已 git checkout 还原；HEAD 未变，tracked autoload 与 HEAD 一致。

## 结果

| run | 结束时间（Asia/Shanghai） | samples | fps_min | fps_max | fps_avg | wall_avg | frames | result |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-12-05 19:36:48 | 33 | 59 | 60 | 60.0 | 60.1 | 2108 | PASS |
| 2 | 2026-12-05 19:37:50 | 33 | 59 | 60 | 60.0 | 60.2 | 2108 | PASS |

- 判据来自 tests/art_full_test.gd：MIN_FPS=56、MIN_AVG_FPS=59.5；两轮均达标。
- 两轮合计 66 个采样点、62 s（run 1 结束 19:36:48 → run 2 结束 19:37:50），满足不短于 60 s 的口径；未挑选、未覆盖。

## 文件与校验

- h06-2026-12-05-postfix-run1.log、h06-2026-12-05-postfix-run2.log：完整原始日志，含 [perf] 逐秒采样与 summary。
- meta.json：机器可读的运行条件与结果。
- SHA256SUMS：除自身外本目录文件的 SHA-256；`cd docs/evidence/m3/h06-2026-12-05-postfix && sha256sum -c SHA256SUMS` 校验。

## 边界

- 本批证明「修复批次工作树」在 2026-12-05 19:36–19:37 的两轮结果，不证明 clean b916feb 的 19:21–19:22 数据，也不证明 03:12 旧数据。
- 因未 commit，本批不等于最终交付 HEAD；M3-46 保留 open：最终提交后若 HEAD 再变，需复跑或在 E-03 明写证据对应的未提交树边界。
- 旧 03:12 原始日志仍缺失，不重建（M3-42）。