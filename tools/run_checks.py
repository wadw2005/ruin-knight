#!/usr/bin/env python3
"""入库检查统一入口（ruin-knight）。

按顺序跑 RK-023 的全部机械检查，汇总成一张表。

    python tools/run_checks.py            # 全量（本地；有 Godot 时含运行时探针）
    python tools/run_checks.py --quiet    # 只输出汇总表
    python tools/run_checks.py --require-godot  # 无 Godot 判 FAIL（有 Godot 的 CI / 开发机）
    python tools/run_checks.py --skip-runtime   # 显式跳过运行时探针（无 Godot 的 CI）
    python tools/run_checks.py --self-test      # 故障注入：BUG-102/108 的判定分支
    python tools/run_checks.py --fast     # 已删除：打印说明并 exit 2（给历史命令一个明确提示）

子检查的输出里以「未验证」开头的行会被汇总到表格之前，即使 --quiet 也打印：
那些是 BLOCKED（本环境无法判定）与人工签核缺口，退出码不受影响，但必须登记 docs/bugs.md。

退出码: 0 = 全绿（可能有 BLOCKED/WARN，已计入「未验证」行）;
        1 = 有检查 FAIL;
        2 = 环境错误（某个检查无法完成判定，例如缺少脚本、素材目录为空）。
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Sequence

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2

# 子检查退出码 → 状态。EXIT_ARGS(2) 是「环境错误」，不能与 FAIL 混为一谈：
# 它说明这次判定根本没做成，需要修环境或补素材，而不是素材不合规。
STATUS_BY_CODE = {0: "PASS", 1: "FAIL", 2: "ENV"}

# (名称, 脚本, 参数, 是否允许缺失)
CHECKS: tuple[tuple[str, str, tuple[str, ...], bool], ...] = (
    ("constitution", "check_constitution.py", (), False),
    ("data_contract", "check_data_contract.py", ("--quiet",), False),
    ("asset_names", "check_asset_names.py", (), False),
    ("imports", "check_imports.py", (), False),
    ("palette", "check_palette.py", ("--strict", "--quiet"), False),
    ("art_source", "check_art_source.py", ("--strict", "--quiet"), False),
    ("appendix_a", "check_appendix_a.py", ("--quiet",), False),
    ("art_metrics", "check_art_metrics.py", ("--quiet",), False),
)

UNVERIFIED_PREFIX = "未验证"

# 运行时探针（C 批，缺陷单 D1）：headless 跑 tests 的探针场景与回归场景。
# 探针靠退出码与「[probe] summary fails=0」判定；回归场景要求退出码 0。
# Godot 发现顺序：环境变量 RK_GODOT → PATH 上的 godot / godot4；找不到时打「未验证」行
# 并保持退出码 0（BLOCKED）。本地 DSH 沙箱会拦截 Godot 的 user:// 写入，探针必须由
# godot_* 工具启动，不能在这里子进程拉起；CI / 有 Godot 的开发机由本步骤真跑。
RUNTIME_PROBE_SCENES: tuple[str, ...] = (
    "scenes/tests/respawn_fallback_test.tscn",
    "scenes/tests/c1_probe.tscn",
    "scenes/tests/c2a_probe.tscn",
    "scenes/tests/c2b_probe.tscn",
    "scenes/tests/c2c_probe.tscn",
)
RUNTIME_REGRESSION_SCENES: tuple[str, ...] = (
    "scenes/tests/movement_test.tscn",
    "scenes/tests/jump_height_test.tscn",
    "scenes/tests/l1_traversal_test.tscn",
    "scenes/tests/data_contract_runtime_test.tscn",
    # C-02 静态几何门禁：level_data_check 校验 spawn/segment/zone/trigger/goal 落点，
    # 不接进这里就只在人工采集 golden 时才跑，等于「有判据没门禁」。
    "scenes/tests/level_data_check.tscn",
)
RUNTIME_TIMEOUT_S = 180

# 2026-11-28 BUG-108：Godot 已启动但 user:// 写入被宿主沙箱拦截时的特征。
# 这不是探针失败（同一场景用 godot_* 工具跑 exit 0），必须降级为 BLOCKED/未验证。
USER_WRITE_DENIED_MARKERS: tuple[str, ...] = (
    "Cannot save file 'user://",
    'Cannot save file "user://',
    "Cannot open file 'user://",
    'Cannot open file "user://',
)


def run_check(name: str, script: str, args: tuple[str, ...], allow_missing: bool) -> tuple[str, int, str]:
    """跑一个检查，返回 (状态, 退出码, 输出)。"""
    path = TOOLS / script
    if not path.is_file():
        if allow_missing:
            return "SKIP", 0, f"未实现：tools/{script}（步骤 2 交付）"
        return "FAIL", 1, f"缺少脚本：tools/{script}"
    # 子进程统一 UTF-8 输出，避免 Windows 控制台默认编码把中文打成乱码
    env = os.environ.copy()
    env["PYTHONIOENCODING"] = "utf-8"
    env["PYTHONUTF8"] = "1"
    proc = subprocess.run(
        [sys.executable, str(path), *args],
        cwd=str(ROOT),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    status = STATUS_BY_CODE.get(proc.returncode, "FAIL")
    return status, proc.returncode, (proc.stdout or "").rstrip()


def find_godot() -> str:
    """按 RK_GODOT → PATH 顺序找 Godot；找不到返回空串（BLOCKED，不当作 FAIL）。"""
    candidates: list[str] = []
    env_path = os.environ.get("RK_GODOT", "")
    if env_path:
        candidates.append(env_path)
    for name in ("godot", "godot4"):
        found = shutil.which(name)
        if found:
            candidates.append(found)
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            return candidate
    return ""


def user_write_denied(output: str) -> bool:
    """Godot 已启动但 user:// 被宿主拦截（BUG-108）：环境限制，不是探针失败。"""
    return any(marker in output for marker in USER_WRITE_DENIED_MARKERS)


def run_runtime_probes(require_godot: bool = False) -> tuple[str, int, str]:
    """headless 跑探针与回归场景；输出沿用子检查的 PASS/FAIL 行格式。

    没有 Godot 时默认 SKIP（本地沙箱可改用 godot_* 工具）；--require-godot 时
    改为 FAIL，供有 Godot 的 CI / 开发机使用（BUG-102）。Godot 能启动但 user://
    被拦截的失败归为 BLOCKED，不计探针 FAIL（BUG-108）。
    """
    godot = find_godot()
    if not godot:
        if require_godot:
            return "FAIL", 1, (
                "FAIL: runtime_probes（--require-godot：未找到 Godot；"
                "设 RK_GODOT 或把 godot 加入 PATH 后重跑）"
            )
        return "SKIP", 0, (
            "未验证: runtime_probes（未找到 Godot：设 RK_GODOT 或把 godot 加入 PATH；"
            "本地沙箱请用 godot_* 工具跑同一批场景）"
        )
    failures: list[str] = []
    blocked: list[str] = []
    scenes = [(scene, True) for scene in RUNTIME_PROBE_SCENES]
    scenes += [(scene, False) for scene in RUNTIME_REGRESSION_SCENES]
    for scene, expect_probe in scenes:
        cmd = [godot, "--headless", "--path", str(ROOT), "--scene", scene]
        try:
            proc = subprocess.run(
                cmd,
                cwd=str(ROOT),
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=RUNTIME_TIMEOUT_S,
            )
        except subprocess.TimeoutExpired:
            failures.append(f"{scene} TIMEOUT>{RUNTIME_TIMEOUT_S}s")
            continue
        output = proc.stdout or ""
        if proc.returncode != 0:
            tail = [line for line in output.splitlines() if line.strip()][-3:]
            item = f"{scene} exit={proc.returncode} tail={' | '.join(tail)}"
            if user_write_denied(output):
                blocked.append(item)
            else:
                failures.append(item)
        elif expect_probe and "[probe] summary fails=0" not in output:
            failures.append(f"{scene} 缺少 '[probe] summary fails=0'")
    total = len(scenes)
    if failures:
        lines = ["FAIL: runtime_probes"] + ["FAIL " + item for item in failures]
        if blocked:
            lines.append(f"BLOCKED: {len(blocked)} 个场景 user:// 写入被拦截（环境限制，不计探针 FAIL）")
        return "FAIL", 1, "\n".join(lines)
    if blocked:
        detail = "\n".join("BLOCKED " + item for item in blocked)
        return "BLOCKED", 0, (
            "未验证: runtime_probes BLOCKED reason=user_write_denied "
            f"scenes={len(blocked)}/{total}；Godot 已启动但 user:// 写入被宿主拦截，"
            "这是环境限制不是探针失败；沙箱内请用 godot_* 工具跑同一批场景\n" + detail
        )
    return "PASS", 0, f"PASS: runtime_probes {total} 个场景全部通过"


def run_self_test() -> int:
    """BUG-102/108 故障注入：user:// 拦截归 BLOCKED，--require-godot 缺 Godot 判 FAIL。"""
    results: list[tuple[str, bool, str]] = []

    def check(name: str, ok: bool, detail: str) -> None:
        results.append((name, ok, detail))

    single = "ERROR: Cannot save file 'user://tuning/x.tres'\n[probe] check tag=089 ok=false\n"
    double = 'ERROR: Cannot save file "user://tuning/x.tres"\n'
    check("user_write_denied_single", user_write_denied(single), "单引号 user:// 必须识别")
    check("user_write_denied_double", user_write_denied(double), "双引号 user:// 必须识别")
    check("user_write_denied_benign", not user_write_denied("ERROR: something else"), "普通错误不得误判")
    original = globals()["find_godot"]
    try:
        globals()["find_godot"] = lambda: ""
        status, code, output = run_runtime_probes(require_godot=True)
        check(
            "require_godot_missing_fails",
            status == "FAIL" and code == 1 and "未找到 Godot" in output,
            f"status={status} code={code} output={output.splitlines()[0] if output else ''}",
        )
        status, code, output = run_runtime_probes(require_godot=False)
        check(
            "missing_godot_skips",
            status == "SKIP" and code == 0,
            f"status={status} code={code}",
        )
    finally:
        globals()["find_godot"] = original
    for name, ok, detail in results:
        print(f"[self-test] case={name} ok={'true' if ok else 'false'} detail={detail}")
    failed = [name for name, ok, _ in results if not ok]
    print(f"[self-test] {'PASS: %d/%d' % (len(results) - len(failed), len(results)) if not failed else 'FAIL: ' + ', '.join(failed)}")
    return 0 if not failed else 1


def unverified_lines(output: str) -> list[str]:
    """抽出子检查里以「未验证」开头的行（BLOCKED / 人工签核缺口）。"""
    return [line.strip() for line in output.splitlines() if line.strip().startswith(UNVERIFIED_PREFIX)]


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="run_checks.py", description="RK-023 入库检查统一入口（全量）")
    p.add_argument("--quiet", action="store_true", help="只输出汇总表与「未验证」行")
    p.add_argument(
        "--require-godot",
        action="store_true",
        help="运行时探针必须有 Godot；找不到判 FAIL（默认 SKIP，供无 Godot 的本地沙箱）",
    )
    p.add_argument(
        "--skip-runtime",
        action="store_true",
        help="显式跳过 runtime_probes；输出「未验证」与「跳过 1 项」，不得写成全量通过",
    )
    # 2026-11-15 删除 --fast：它跳过度量（附录 B 阈值），CI 因此从未执行。保留参数只为给
    # 历史文档里的命令一个明确提示，而不是 argparse 的 unrecognized arguments。
    p.add_argument("--fast", action="store_true", help=argparse.SUPPRESS)
    return p


def main(argv: Sequence[str] | None = None) -> int:
    raw = list(argv) if argv is not None else sys.argv[1:]
    if "--self-test" in raw:
        return run_self_test()
    args = build_parser().parse_args(raw)
    if args.fast:
        print(
            "[run_checks] --fast 已于 2026-11-15 删除：它跳过附录 B 度量，CI 因此从未执行阈值。"
            "请直接全量运行：py -3.12 tools/run_checks.py",
            file=sys.stderr,
        )
        return EXIT_ARGS
    if args.require_godot and args.skip_runtime:
        print("[run_checks] --require-godot 与 --skip-runtime 互斥", file=sys.stderr)
        return EXIT_ARGS
    if not TOOLS.is_dir():
        print(f"[run_checks] 找不到 tools/：{TOOLS}", file=sys.stderr)
        return EXIT_ARGS

    rows: list[tuple[str, str, int]] = []
    unverified: list[str] = []
    for name, script, check_args, allow_missing in CHECKS:
        status, code, output = run_check(name, script, check_args, allow_missing)
        rows.append((name, status, code))
        unverified.extend(unverified_lines(output))
        if not args.quiet:
            print(f"== {name} ==")
            if output:
                print(output)
            print()

    if args.skip_runtime:
        probe_status, probe_code, probe_output = (
            "SKIP",
            0,
            "未验证: runtime_probes（--skip-runtime：本环境显式跳过运行时探针；"
            "没有 Godot 的 CI 必须用这个口径，不得写成全量通过）",
        )
    else:
        probe_status, probe_code, probe_output = run_runtime_probes(require_godot=args.require_godot)
    rows.append(("runtime_probes", probe_status, probe_code))
    unverified.extend(unverified_lines(probe_output))
    if not args.quiet:
        print("== runtime_probes ==")
        print(probe_output)
        print()

    # 「未验证」行先于汇总表打印，--quiet 也不省略：绿勾不等于验过。
    if unverified:
        print(f"未验证汇总（{len(unverified)} 条，已登记 docs/bugs.md，不影响退出码）：")
        for line in unverified:
            print(f"  {line}")
        print()

    width = max(len(name) for name, _, _ in rows)
    print("=" * (width + 10))
    for name, status, code in rows:
        print(f"{name.ljust(width)}  {status}  exit={code}")
    print("=" * (width + 10))

    failed = [name for name, status, _ in rows if status == "FAIL"]
    broken = [name for name, status, _ in rows if status == "ENV"]
    skipped = [name for name, status, _ in rows if status == "SKIP"]
    blocked = [name for name, status, _ in rows if status == "BLOCKED"]
    extra = f"，未验证 {len(unverified)} 条已汇总" if unverified else ""
    if failed:
        print(f"FAIL: {len(failed)} 项未通过（{', '.join(failed)}）")
        return EXIT_FAIL
    if broken:
        print(f"ERROR: {len(broken)} 项无法判定（{', '.join(broken)}）：修环境或补素材后重跑")
        return EXIT_ARGS
    if blocked:
        print(f"BLOCKED: {len(blocked)} 项无法判定（{', '.join(blocked)}）{extra}")
        return EXIT_OK
    if skipped:
        print(f"PASS: {len(rows) - len(skipped)} 项检查通过；跳过 {len(skipped)} 项（{', '.join(skipped)}）{extra}")
        return EXIT_OK
    print(f"PASS: {len(rows)} 项检查全部通过{extra}")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
