#!/usr/bin/env python3
"""场景日志违规扫描（H-03）：golden 只比指标，不比日志内容。

背景
----
compare_golden.py 逐键比 scene_metrics，exit 0 只证明数值没变；日志里仍可能出现
SCRIPT ERROR、非法状态迁移、物理回调内改状态等「指标看不出来」的错误。CI 的
collect_ci_logs.sh 已把 18 个场景的 stdout/stderr 落到 out/logs/*.log，
本脚本在 golden 比对之后扫这些日志，把这类错误变成门禁可判。

判据
----
命中以下任一子串即 FAIL（--allow-file 可逐行登记已知噪声，整行子串匹配）：
- SCRIPT ERROR
- state event=illegal_transition
- Function blocked during in/out signal
- ERROR:

用法
----
py -3.12 tools/scan_scene_logs.py [--logs-dir out/logs] [--allow-file tools/log_scan_allow.txt]
py -3.12 tools/scan_scene_logs.py --self-test
py -3.12 tools/scan_scene_logs.py --json

退出码：0=干净；1=有命中；2=日志目录缺失/为空或参数错误。
"""
from __future__ import annotations

import argparse
import json
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

DEFAULT_LOGS_DIR = "out/logs"
DEFAULT_ALLOW_FILE = "tools/log_scan_allow.txt"

PATTERNS: tuple[tuple[str, str], ...] = (
    ("script_error", "SCRIPT ERROR"),
    ("illegal_transition", "state event=illegal_transition"),
    ("signal_blocked", "Function blocked during in/out signal"),
    ("error_line", "ERROR:"),
)


def load_allow(path: Path) -> list[str]:
    if not path.is_file():
        return []
    out: list[str] = []
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line and not line.startswith("#"):
            out.append(line)
    return out


def scan_logs(logs_dir: Path, allow: list[str]) -> tuple[list[Path], list[dict[str, object]]]:
    files = sorted(logs_dir.glob("*.log"))
    findings: list[dict[str, object]] = []
    for path in files:
        text = path.read_text(encoding="utf-8", errors="replace")
        for number, line in enumerate(text.splitlines(), start=1):
            pattern = ""
            for name, needle in PATTERNS:
                if needle in line:
                    pattern = name
                    break
            if not pattern:
                continue
            if any(marker in line for marker in allow):
                continue
            findings.append({
                "file": path.name,
                "line": number,
                "pattern": pattern,
                "text": line.strip(),
            })
    return files, findings


def report(files: list[Path], findings: list[dict[str, object]], allow: list[str], as_json: bool, quiet: bool) -> int:
    if as_json:
        print(json.dumps({
            "logs": len(files),
            "findings": findings,
            "allow": len(allow),
            "ok": not findings,
        }, ensure_ascii=False, indent=2))
    else:
        if not quiet:
            for item in findings:
                print("[scan] match pattern=%s file=%s line=%s text=%s" % (
                    item["pattern"], item["file"], item["line"], item["text"]))
        print("[scan] logs=%d findings=%d allow=%d" % (len(files), len(findings), len(allow)))
    return EXIT_OK if not findings else EXIT_FAIL


def self_test() -> int:
    with tempfile.TemporaryDirectory(prefix="rk_log_scan_") as tmp:
        root = Path(tmp)
        logs = root / "logs"
        logs.mkdir()
        (logs / "clean.log").write_text(
            "Godot Engine v4.7.2\n[perf] summary samples=33 fps_min=60\n", encoding="utf-8")
        files, findings = scan_logs(logs, [])
        if len(files) != 1 or findings:
            print("[scan] self-test FAIL clean fixture")
            return EXIT_FAIL
        (logs / "bad.log").write_text(
            "SCRIPT ERROR: Invalid call.\nstate event=illegal_transition from=idle to=dead\n",
            encoding="utf-8")
        _, findings = scan_logs(logs, [])
        if len(findings) != 2:
            print("[scan] self-test FAIL bad fixture findings=%d" % len(findings))
            return EXIT_FAIL
        allow = root / "allow.txt"
        allow.write_text("SCRIPT ERROR: Invalid call.\n", encoding="utf-8")
        _, findings = scan_logs(logs, load_allow(allow))
        if len(findings) != 1:
            print("[scan] self-test FAIL allowlist findings=%d" % len(findings))
            return EXIT_FAIL
        repo_logs = Path(DEFAULT_LOGS_DIR)
        if repo_logs.is_dir() and any(repo_logs.glob("*.log")):
            _, real = scan_logs(repo_logs, load_allow(Path(DEFAULT_ALLOW_FILE)))
            if real:
                print("[scan] self-test FAIL real logs findings=%d" % len(real))
                return EXIT_FAIL
        print("[scan] self-test PASS (clean=0, injected=2, allow=1)")
        return EXIT_OK


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="扫描 out/logs 场景日志里的脚本/状态机/物理回调错误")
    parser.add_argument("--logs-dir", default=DEFAULT_LOGS_DIR, help="日志目录（默认 out/logs）")
    parser.add_argument("--allow-file", default=DEFAULT_ALLOW_FILE, help="已知噪声白名单（整行子串）")
    parser.add_argument("--json", action="store_true", help="机器可读输出")
    parser.add_argument("--quiet", action="store_true", help="只打汇总行")
    parser.add_argument("--self-test", action="store_true", help="跑 fixture 自检（不读真实仓库日志也可用）")
    args = parser.parse_args(argv)
    if args.self_test:
        return self_test()
    logs_dir = Path(args.logs_dir)
    if not logs_dir.is_dir():
        print("[scan] ENV logs_dir_missing path=%s" % logs_dir, file=sys.stderr)
        return EXIT_ARGS
    files = sorted(logs_dir.glob("*.log"))
    if not files:
        print("[scan] ENV logs_empty path=%s" % logs_dir, file=sys.stderr)
        return EXIT_ARGS
    allow = load_allow(Path(args.allow_file))
    files, findings = scan_logs(logs_dir, allow)
    return report(files, findings, allow, args.json, args.quiet)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
