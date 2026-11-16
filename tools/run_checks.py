#!/usr/bin/env python3
"""入库检查统一入口（ruin-knight）。

按顺序跑 RK-023 的全部机械检查，汇总成一张表。

    python tools/run_checks.py            # 全量（本地与 CI 跑同一套）
    python tools/run_checks.py --quiet    # 只输出汇总表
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


def unverified_lines(output: str) -> list[str]:
    """抽出子检查里以「未验证」开头的行（BLOCKED / 人工签核缺口）。"""
    return [line.strip() for line in output.splitlines() if line.strip().startswith(UNVERIFIED_PREFIX)]


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="run_checks.py", description="RK-023 入库检查统一入口（全量）")
    p.add_argument("--quiet", action="store_true", help="只输出汇总表与「未验证」行")
    # 2026-11-15 删除 --fast：它跳过度量（附录 B 阈值），CI 因此从未执行。保留参数只为给
    # 历史文档里的命令一个明确提示，而不是 argparse 的 unrecognized arguments。
    p.add_argument("--fast", action="store_true", help=argparse.SUPPRESS)
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    if args.fast:
        print(
            "[run_checks] --fast 已于 2026-11-15 删除：它跳过附录 B 度量，CI 因此从未执行阈值。"
            "请直接全量运行：py -3.12 tools/run_checks.py",
            file=sys.stderr,
        )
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

    # 「未验证」行先于汇总表打印，--quiet 也不省略：绿勾不等于验过。
    if unverified:
        print(f"未验证汇总（{len(unverified)} 条，已登记 docs/bugs.md，不影响退出码）：")
        for line in unverified:
            print(f"  {line}")
        print()

    width = max(len(name) for name, _, _, _ in CHECKS)
    print("=" * (width + 10))
    for name, status, code in rows:
        print(f"{name.ljust(width)}  {status}  exit={code}")
    print("=" * (width + 10))

    failed = [name for name, status, _ in rows if status == "FAIL"]
    broken = [name for name, status, _ in rows if status == "ENV"]
    skipped = [name for name, status, _ in rows if status == "SKIP"]
    if failed:
        print(f"FAIL: {len(failed)} 项未通过（{', '.join(failed)}）")
        return EXIT_FAIL
    if broken:
        print(f"ERROR: {len(broken)} 项无法判定（{', '.join(broken)}）：修环境或补素材后重跑")
        return EXIT_ARGS
    tail = f"，跳过 {len(skipped)} 项（{', '.join(skipped)}）" if skipped else ""
    extra = f"，未验证 {len(unverified)} 条已汇总" if unverified else ""
    print(f"PASS: {len(rows)} 项检查全部通过{tail}{extra}")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
