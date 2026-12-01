#!/usr/bin/env python3
"""场景覆盖完整性检查（ruin-knight，V-07 / V-12，33 §7.6 MF-06）。

目录枚举 scenes/**/*.tscn（**不是** git ls-files——未 tracked 的新场景同样受检）：

  断言 1：每个场景 ∈ golden 基线 ∪ run_checks 运行时清单 ∪ 白名单（仅 gut_runner.tscn）；
  断言 2：每个 *_probe.tscn 必须已接进 tools/run_checks.py 的 RUNTIME_PROBE_SCENES
         （单向包含：探针名必须进运行时清单，V-12）。

golden 清单来源 = tests/golden/scene_metrics.json 的 scenes 键；运行时清单单一来源 =
tools/run_checks.py（RUNTIME_PROBE_SCENES / RUNTIME_REGRESSION_SCENES，导入复用不各写一套）。

退出码: 0 = 全部覆盖; 1 = 有未覆盖场景（缺口逐条 [FAIL]）; 2 = 环境错误（scenes/ 为空、
golden 不可读——空集不算通过）。
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "golden" / "scene_metrics.json"
WHITELIST: frozenset[str] = frozenset({"scenes/tests/gut_runner.tscn"})
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2

# 运行时场景清单的单一来源是 run_checks.py（同目录 import，与探针步骤共用同一份名单）。
from run_checks import RUNTIME_PROBE_SCENES, RUNTIME_REGRESSION_SCENES


def golden_scenes() -> list[str]:
    """golden 基线的场景清单（scene_metrics.json 的 scenes 键）；读不到返回空列表。"""
    try:
        data = json.loads(GOLDEN.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    scenes = data.get("scenes") if isinstance(data, dict) else None
    if not isinstance(scenes, dict):
        return []
    return sorted(scenes)


def scene_paths() -> list[str]:
    """scenes/ 下全部 .tscn（相对 ROOT 的 posix 路径；目录枚举，未 tracked 也进清单）。"""
    base = ROOT / "scenes"
    if not base.is_dir():
        return []
    return sorted(
        p.relative_to(ROOT).as_posix()
        for p in base.rglob("*.tscn")
        if p.is_file()
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="场景覆盖完整性检查（V-07/V-12）：目录枚举断言",
        add_help=False,
    )
    parser.add_argument("--quiet", action="store_true", help="只打印 PASS/FAIL 行，静默统计行")
    args = parser.parse_args(argv)
    scenes = scene_paths()
    if not scenes:
        print("[check_coverage] scenes/**/*.tscn 为空：空集不算通过（补场景或确认目录）", file=sys.stderr)
        return EXIT_ARGS
    golden = golden_scenes()
    if not golden:
        print("[check_coverage] 读不到 golden 场景清单（tests/golden/scene_metrics.json）", file=sys.stderr)
        return EXIT_ARGS
    golden_set = set(golden)
    runtime = set(RUNTIME_PROBE_SCENES) | set(RUNTIME_REGRESSION_SCENES)
    uncovered = [s for s in scenes if s not in golden_set and s not in runtime and s not in WHITELIST]
    unlisted_probes = [s for s in scenes if s.endswith("_probe.tscn") and s not in set(RUNTIME_PROBE_SCENES)]
    total = len(scenes)
    if not args.quiet:
        print(
            f"[check_coverage] scenes={total} golden={len(golden_set)} "
            f"runtime={len(runtime)} whitelist={len(WHITELIST)}"
        )
    problems = 0
    if uncovered:
        problems += len(uncovered)
        print(f"[FAIL] {len(uncovered)} 个场景不在 golden∪runtime∪白名单：")
        for s in uncovered:
            print(f"  [FAIL] {s}")
    if unlisted_probes:
        problems += len(unlisted_probes)
        print(f"[FAIL] {len(unlisted_probes)} 个探针场景未接进 run_checks 的 RUNTIME_PROBE_SCENES：")
        for s in unlisted_probes:
            print(f"  [FAIL] {s}")
    if problems:
        return EXIT_FAIL
    print(
        f"PASS: check_coverage {total}/{total} 场景全部覆盖"
        f"（golden {len(golden_set)} + runtime {len(runtime)} + 白名单 {len(WHITELIST)}）"
    )
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
