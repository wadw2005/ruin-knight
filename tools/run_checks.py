#!/usr/bin/env python3
"""入库检查统一入口（ruin-knight）。

按顺序跑 RK-023 的全部机械检查，汇总成一张表；任何一项失败整体返回 1。
CI 跑的是 --fast（跳过最慢的素材度量）；本地提交前建议跑全量。

    python tools/run_checks.py --fast     # constitution / 命名 / 导入 / 色板 / art_source
    python tools/run_checks.py            # 再额外跑附录 A 与初值度量

退出码: 0 = 全部通过（SKIP 不算失败）; 1 = 有检查失败; 2 = 环境错误。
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

# (名称, 脚本, 参数, 是否允许缺失)
CHECKS: tuple[tuple[str, str, tuple[str, ...], bool], ...] = (
    ("constitution", "check_constitution.py", (), False),
    ("asset_names", "check_asset_names.py", (), False),
    ("imports", "check_imports.py", (), False),
    ("palette", "check_palette.py", ("--strict", "--quiet"), False),
    ("art_source", "check_art_source.py", ("--strict", "--quiet"), False),
    ("appendix_a", "check_appendix_a.py", ("--quiet",), False),
    ("art_metrics", "check_art_metrics.py", ("--quiet",), False),
)
FAST_SKIP = {"art_metrics"}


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
    status = "PASS" if proc.returncode == 0 else "FAIL"
    return status, proc.returncode, (proc.stdout or "").rstrip()


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="run_checks.py", description="RK-023 入库检查统一入口")
    p.add_argument("--fast", action="store_true", help="跳过最慢的素材度量（art_metrics）")
    p.add_argument("--quiet", action="store_true", help="只输出汇总表")
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    if not TOOLS.is_dir():
        print(f"[run_checks] 找不到 tools/：{TOOLS}", file=sys.stderr)
        return EXIT_ARGS

    rows: list[tuple[str, str, int]] = []
    for name, script, check_args, allow_missing in CHECKS:
        if args.fast and name in FAST_SKIP:
            rows.append((name, "SKIP", 0))
            if not args.quiet:
                print(f"== {name} ==\nSKIP: --fast 跳过")
            continue
        status, code, output = run_check(name, script, check_args, allow_missing)
        rows.append((name, status, code))
        if not args.quiet:
            print(f"== {name} ==")
            if output:
                print(output)
            print()

    width = max(len(name) for name, _, _, _ in CHECKS)
    print("=" * (width + 10))
    for name, status, code in rows:
        print(f"{name.ljust(width)}  {status}  exit={code}")
    print("=" * (width + 10))

    failed = [name for name, status, _ in rows if status == "FAIL"]
    skipped = [name for name, status, _ in rows if status == "SKIP"]
    if failed:
        print(f"FAIL: {len(failed)} 项未通过（{', '.join(failed)}）")
        return EXIT_FAIL
    tail = f"，跳过 {len(skipped)} 项（{', '.join(skipped)}）" if skipped else ""
    print(f"PASS: {len(rows)} 项检查全部通过{tail}")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
