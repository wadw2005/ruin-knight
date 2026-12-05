# H-06 60 FPS 重基线（HEAD b916feb，2026-12-05）

本目录是 2026-12-05 在最终 HEAD 上重跑 H-06 的原始证据。旧的 2026-12-05 03:12:54 / 03:13:37 两轮日志已被 godot.log 覆盖，未重建，也不以本批冒充旧批。

## 运行条件

- 代码基线：HEAD b916febf1ea7802d366bfdccff7d6b962433136a（origin/main）。
- 工作树：仅 M docs/open_items.md（tracked，文档改动）；无代码、.tres、golden 改动。
- 场景：scenes/tests/art_full_test.tscn，经 DSH godot_* 工具以窗口模式运行（非 headless 命令行）。
- 引擎：Godot 4.7.2.stable.mono；OpenGL Compatibility 3.3；NVIDIA GeForce RTX 4070 Laptop GPU。
- 窗口 1280x720；viewport 320x180；stretch canvas_items/integer；vsync=1；run/max_fps=60；physics 60 Hz。
- 运行期插件把 autoload/mcp_interaction_server.gd 升级为插件版本，取证后已 git checkout 还原；HEAD 未变，tracked autoload 与 HEAD 一致。

## 结果

| run | 结束时间（Asia/Shanghai） | samples | fps_min | fps_max | fps_avg | wall_avg | frames | result |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-12-05 19:21:33 | 33 | 58 | 61 | 59.9 | 60.2 | 2108 | PASS |
| 2 | 2026-12-05 19:22:40（19:22:03 开始） | 33 | 60 | 61 | 60.0 | 60.2 | 2108 | PASS |

- 判据来自 tests/art_full_test.gd：MIN_FPS=56、MIN_AVG_FPS=59.5；两轮均达标。
- 两轮合计 66 个采样点、约 67 s（run 1 结束 19:21:33 → run 2 结束 19:22:40），满足不短于 60 s 的口径；两轮之间有 30 s 准备间隔，非连续采样。
- run 1 曾有单秒 58 帧的低点，仍高于 56 的下限；未挑选、未覆盖。

## 文件与校验

- h06-2026-12-05-run1.log、h06-2026-12-05-run2.log：完整原始日志，含 [perf] 逐秒采样与 summary。
- meta.json：机器可读的运行条件与结果。
- SHA256SUMS：除自身外本目录文件的 SHA-256；`cd docs/evidence/m3/h06-2026-12-05 && sha256sum -c SHA256SUMS` 校验。

## 边界

- 本批只证明 HEAD b916feb、且工作树仅 `M docs/open_items.md` 的干净基线在 2026-12-05 19:21–19:22 的重跑结果，不证明 2026-12-05 03:12 的旧数据，也不覆盖随后加入的 H-08/H-09 等未提交改动。
- 旧批原始日志仍缺失；E-03 已改为 re-baselined，并保留该缺失声明（M3-42）。
- 修复批次后的工作树复跑见 ../h06-2026-12-05-postfix/README.md（HEAD 仍 b916feb，工作树含未提交的 H-08/H-09 等改动）。
