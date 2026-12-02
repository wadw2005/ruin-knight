#!/usr/bin/env python3
"""tools/check_ci_baseline.py — CI golden 快照基线与本地基线一致性（33 §7.9 ①）。

背景
----
CI 的「golden 快照校验」步在 headless 环境重采 18 个场景，与
tests/golden/ci_scene_metrics.json 逐键比对（compare_golden.py --baseline）。
本地基线 tests/golden/scene_metrics.json 含 art_full_test（必须窗口跑才有意义的
帧率数据，headless 无 GPU），因此 CI 快照基线是本地基线的确定性子集：
删除 scenes/tests/art_full_test.tscn 一个场景。

本脚本守住这个子集关系，防止「本地基线重采了、ci 基线忘了同步导出」造成的
CI 假红 / 假绿：

判据（全部 fail-closed，任一违规 exit 1 并逐条点名）：
1. ci 键 ⊆ local 键（ci 多出的键在本地基线里不存在 = 违规）；
2. 同名键值逐键相等；
3. local − ci 恰等于 art_full 场景的键集合（少采 / 多采整个场景都违规）。

键口径 = compare_golden 的 "<scene>|<metric>"；值 = 基线 JSON 里该指标字符串值。
两基线任一读不到或 scenes 为空 → exit 2（环境错误，无法判定）。

用法
----
    py -3.12 tools/check_ci_baseline.py              # 校验真仓两基线
    py -3.12 tools/check_ci_baseline.py --self-test  # 故障注入自检（5 例）

退出码: 0 = 一致; 1 = 违规; 2 = 参数/环境错误。
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_LOCAL = Path("tests/golden/scene_metrics.json")
DEFAULT_CI = Path("tests/golden/ci_scene_metrics.json")
ART_FULL_SCENE = "scenes/tests/art_full_test.tscn"


def load_flat(path: Path) -> tuple[dict[str, str], str]:
    """读基线并拍平成 {scene|metric: value}。返回 (flat, 错误文本)。"""
    try:
        payload = json.loads(path.read_text(encoding="utf-8"))
    except OSError as exc:
        return {}, f"{path} 不可读：{exc}"
    except json.JSONDecodeError as exc:
        return {}, f"{path} 不是合法 JSON：{exc}"
    scenes = payload.get("scenes") if isinstance(payload, dict) else None
    if not isinstance(scenes, dict) or not scenes:
        return {}, f"{path} 缺 scenes 对象或为空"
    flat: dict[str, str] = {}
    for scene, info in scenes.items():
        if not isinstance(info, dict):
            return {}, f"{path} 场景 {scene} 的值不是对象"
        metrics = info.get("metrics")
        if not isinstance(metrics, dict):
            return {}, f"{path} 场景 {scene} 缺 metrics 对象"
        for metric, value in metrics.items():
            flat[f"{scene}|{metric}"] = str(value)
    return flat, ""


def check_files(local: Path, ci: Path) -> tuple[int, list[str], str]:
    """两基线一致性：返回 (exit_code, 违规列表, 结论文本)。"""
    local_flat, local_err = load_flat(local)
    ci_flat, ci_err = load_flat(ci)
    if local_err or ci_err:
        errors = [e for e in (local_err, ci_err) if e]
        return EXIT_ARGS, errors, ""
    violations: list[str] = []
    extra = sorted(set(ci_flat) - set(local_flat))
    for key in extra[:20]:
        violations.append(f"ci 基线多出的键（本地基线没有）：{key}")
    if len(extra) > 20:
        violations.append(f"（多出键共 {len(extra)} 个，仅列前 20）")
    for key in sorted(set(ci_flat) & set(local_flat)):
        if ci_flat[key] != local_flat[key]:
            violations.append(f"同名键值不等：{key} ci={ci_flat[key]} local={local_flat[key]}")
    art_keys = {k for k in local_flat if k.startswith(ART_FULL_SCENE + "|")}
    local_minus_ci = set(local_flat) - set(ci_flat)
    missing_non_art = sorted(local_minus_ci - art_keys)
    for key in missing_non_art[:20]:
        violations.append(f"ci 基线缺键（非 art_full 场景未采进 ci 基线）：{key}")
    if len(missing_non_art) > 20:
        violations.append(f"（缺键共 {len(missing_non_art)} 个，仅列前 20）")
    leaked_art = sorted(art_keys & set(ci_flat))
    for key in leaked_art[:20]:
        violations.append(f"ci 基线含 art_full 键（该场景应整场景排除）：{key}")
    if len(leaked_art) > 20:
        violations.append(f"（art_full 泄漏键共 {len(leaked_art)} 个，仅列前 20）")
    if violations:
        return EXIT_FAIL, violations, ""
    return (
        EXIT_OK,
        [],
        f"PASS: check_ci_baseline 本地 {len(local_flat)} 键 / ci {len(ci_flat)} 键 / "
        f"art_full 排除 {len(art_keys)} 键，ci ⊆ local 且 local−ci==art_full",
    )


def _scene(name: str, metrics: dict[str, str]) -> dict:
    return {"exit_code": 0, "metrics": metrics}


def run_self_test() -> int:
    """5 例故障注入（绿 / 多键 / 少键 / 值不等 / 非 art_full 多出），不读真仓。"""
    cases = [
        (
            "green_consistent",
            {
                "scenes/a.tscn": _scene("a", {"m1": "1", "m2": "2"}),
                "scenes/b.tscn": _scene("b", {"m3": "3"}),
                ART_FULL_SCENE: _scene("art", {"m4": "4"}),
            },
            None,
            EXIT_OK,
        ),
        (
            "ci_extra_key",
            {"scenes/a.tscn": _scene("a", {"m1": "1"})},
            {"scenes/a.tscn": _scene("a", {"m1": "1", "mX": "9"})},
            EXIT_FAIL,
        ),
        (
            "ci_missing_key",
            {"scenes/a.tscn": _scene("a", {"m1": "1", "m2": "2"})},
            {"scenes/a.tscn": _scene("a", {"m1": "1"})},
            EXIT_FAIL,
        ),
        (
            "value_mismatch",
            {"scenes/a.tscn": _scene("a", {"m1": "1"})},
            {"scenes/a.tscn": _scene("a", {"m1": "9"})},
            EXIT_FAIL,
        ),
        (
            "non_art_missing_scene",
            {
                "scenes/a.tscn": _scene("a", {"m1": "1"}),
                "scenes/b.tscn": _scene("b", {"m3": "3"}),
                ART_FULL_SCENE: _scene("art", {"m4": "4"}),
            },
            {"scenes/a.tscn": _scene("a", {"m1": "1"})},
            EXIT_FAIL,
        ),
    ]
    failures = 0
    tmp = tempfile.mkdtemp(prefix="ci_baseline_selftest_")
    try:
        for idx, (name, local_scenes, ci_scenes, expect) in enumerate(cases, start=1):
            local = Path(tmp) / f"local{idx}.json"
            ci = Path(tmp) / f"ci{idx}.json"
            local.write_text(
                json.dumps({"scenes": local_scenes}, ensure_ascii=False, indent=2) + "\n",
                encoding="utf-8",
            )
            if ci_scenes is None:
                ci.write_text(
                    json.dumps(
                        {"scenes": {s: v for s, v in local_scenes.items() if s != ART_FULL_SCENE}},
                        ensure_ascii=False,
                        indent=2,
                    )
                    + "\n",
                    encoding="utf-8",
                )
            else:
                ci.write_text(
                    json.dumps({"scenes": ci_scenes}, ensure_ascii=False, indent=2) + "\n",
                    encoding="utf-8",
                )
            exit_code, violations, summary = check_files(local, ci)
            ok = exit_code == expect
            if not ok:
                failures += 1
            print(
                f"[self-test] {'PASS' if ok else 'FAIL'} {name}: "
                f"exit={exit_code} expect={expect} violations={len(violations)}"
            )
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if failures:
        print(f"[self-test] FAIL: {len(cases) - failures}/{len(cases)} 例通过")
        return EXIT_FAIL
    print(f"[self-test] PASS: {len(cases)}/{len(cases)} 例通过")
    return EXIT_OK


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except (AttributeError, ValueError):
        pass
    parser = argparse.ArgumentParser(description="CI golden 快照基线与本地基线一致性")
    parser.add_argument(
        "--local", type=Path, default=DEFAULT_LOCAL, help="本地基线（默认 tests/golden/scene_metrics.json）"
    )
    parser.add_argument(
        "--ci", type=Path, default=DEFAULT_CI, help="CI 快照基线（默认 tests/golden/ci_scene_metrics.json）"
    )
    parser.add_argument("--self-test", action="store_true", help="故障注入自检（5 例 fixture，不读真仓）")
    parser.add_argument("--quiet", action="store_true", help="只打印结论")
    args = parser.parse_args()

    if args.self_test:
        return run_self_test()

    exit_code, violations, summary = check_files(args.local, args.ci)
    if exit_code == EXIT_ARGS:
        for err in violations:
            print(f"[check_ci_baseline] {err}", file=sys.stderr)
        return EXIT_ARGS
    if exit_code == EXIT_FAIL:
        for problem in violations:
            print(f"[FAIL] {problem}", file=sys.stderr)
        print(f"[check_ci_baseline] FAIL: {len(violations)} 处不一致（ci 基线需按本地基线重新导出）", file=sys.stderr)
        return EXIT_FAIL
    if not args.quiet:
        print(summary)
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
