#!/usr/bin/env python3
"""tools/m3_entry_check.py — M3 准入聚合器（33 §3.8 八判据，7 blocker）。

判据与裁定来源（自身不二次判定：子脚本 exit code 即该判据裁定，只读其 --json 数据域）：
  M3-A 台账判据      ← tools/check_open_items.py --json（exit code 即裁定，blocker）
  M3-B 全量审计行    ← 上述 JSON 的 audit_rounds 数据域（聚合器按固定口径判定，blocker）：
                        tracked 文档里 audit-round 行 ≥2 轮、每轮含「新增发现=0」、≥1 轮含「非作者轨」、
                        每轮行内贴「命令」与「输出」原文；数据域缺失或来源脚本失败 → fail-closed
  M3-C 覆盖矩阵      ← tools/check_gate_coverage.py --json（exit code 即裁定，blocker）
  M3-D 证伪日期      ← 上述 JSON 的 stale_trust 数据域（非 blocker：stale 报 warn，需 gate_trust 写风险声明）
  M3-E backlog       ← git grep 四刀杀苔甲卫（0 命中）＋试玩签收（≥1）＋重采（≥1），docs/backlog.md（blocker）
  M3-F 三绿          ← tools/batch_exit_check.py --json --exit（exit code 即裁定，blocker）
  M3-G U 项裁定      ← check_open_items --json 的 u_rulings 数据域（U-01/02/03 全 ruled，blocker）
  M3-H CAND-1-01     ← check_open_items --json 的 cand_1_01 数据域（in_open_items＋ledger 已闭合＋m3_impact，blocker）

子脚本 stdout 谎报 PASS 不采信（只读 exit code 与 JSON 数据域）。任一 blocker 未过 → exit 1，
输出诚实「未通过清单」；当前 HEAD 不得虚绿。

用法：
  py -3.12 tools/m3_entry_check.py --json
  py -3.12 tools/m3_entry_check.py --self-test
退出码：0 = 7 blocker 全过；1 = 有未通过 blocker（诚实红）；2 = 参数/环境错误。
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

REPO_ROOT = Path(__file__).resolve().parents[1]


def run_script(root: Path, name: str, extra: list[str] | None = None) -> tuple[int, dict]:
    proc = subprocess.run(
        [sys.executable, str(root / "tools" / name), "--json", "--root", str(root), *(extra or [])],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
        env={**os.environ, "PYTHONIOENCODING": "utf-8"},
    )
    data: dict = {}
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError:
        data = {"_unparsable": True}
    return proc.returncode, data


def git_grep_count(root: Path, pattern: str, path: str) -> int:
    proc = subprocess.run(
        ["git", "-C", str(root), "grep", "-c", pattern, "--", path],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    if proc.returncode not in (0, 1):
        return -1
    total = 0
    for line in proc.stdout.splitlines():
        if ":" in line:
            try:
                total += int(line.rsplit(":", 1)[1])
            except ValueError:
                pass
    return total


def check(root: Path) -> dict:
    oi_rc, oi = run_script(root, "check_open_items.py")
    gc_rc, gc = run_script(root, "check_gate_coverage.py")
    be_rc, be = run_script(root, "batch_exit_check.py", ["--exit"])

    verdicts: list[dict] = []

    def add(cid: str, blocker: bool, verdict: str, detail: str):
        verdicts.append({"id": cid, "blocker": blocker, "verdict": verdict, "detail": detail})

    # M3-A
    add("M3-A", True, "pass" if oi_rc == 0 else "fail", f"check_open_items exit {oi_rc}（exit code 即裁定）")

    # M3-B（audit_rounds 数据域，固定口径）
    if oi_rc != 0:
        add("M3-B", True, "fail", "check_open_items 失败，audit_rounds 数据域不可信 → fail-closed")
    else:
        rounds = oi.get("audit_rounds", {}).get("rows", [])
        b_problems: list[str] = []
        texts = [r.get("text", "") for r in rounds]
        if len(rounds) < 2:
            b_problems.append(f"tracked audit-round 行 {len(rounds)} 条 < 2")
        if not all("新增发现=0" in t for t in texts):
            b_problems.append("存在 audit-round 行不含「新增发现=0」")
        if not any("非作者轨" in t for t in texts):
            b_problems.append("无一轮含「非作者轨」")
        for i, t in enumerate(texts, 1):
            if "命令" not in t or "输出" not in t:
                b_problems.append(f"第 {i} 行未贴「命令」/「输出」原文")
                break
        add("M3-B", True, "fail" if b_problems else "pass", "；".join(b_problems) if b_problems else f"{len(rounds)} 轮审计行符合口径")

    # M3-C
    add("M3-C", True, "pass" if gc_rc == 0 else "fail", f"check_gate_coverage exit {gc_rc}（exit code 即裁定）")

    # M3-D（非 blocker）
    stale = oi.get("stale_trust", []) if oi_rc == 0 else None
    if stale is None:
        add("M3-D", False, "warn", "check_open_items 失败，stale_trust 数据域不可信")
    elif stale:
        add("M3-D", False, "warn", f"[stale-trust] {len(stale)} 条：需 gate_trust 风险声明＋open_items P2")
    else:
        add("M3-D", False, "pass", "证伪日期均 ≤30 天")

    # M3-E
    e_problems: list[str] = []
    guard = git_grep_count(root, "四刀杀苔甲卫", "docs/backlog.md")
    trial = git_grep_count(root, "试玩签收", "docs/backlog.md")
    resample = git_grep_count(root, "重采", "docs/backlog.md")
    if guard == -1:
        e_problems.append("docs/backlog.md 不可 git grep")
    else:
        if guard != 0:
            e_problems.append(f"四刀杀苔甲卫 {guard} 命中（需 0）")
        if trial < 1:
            e_problems.append(f"试玩签收 {trial} 命中（需 ≥1）")
        if resample < 1:
            e_problems.append(f"重采 {resample} 命中（需 ≥1）")
    add("M3-E", True, "fail" if e_problems else "pass", "；".join(e_problems) if e_problems else f"卫 {guard}/签收 {trial}/重采 {resample}")

    # M3-F
    add("M3-F", True, "pass" if be_rc == 0 else "fail", f"batch_exit_check --exit exit {be_rc}（exit code 即裁定）")

    # M3-G
    if oi_rc != 0:
        add("M3-G", True, "fail", "check_open_items 失败，u_rulings 数据域不可信 → fail-closed")
    else:
        rulings = oi.get("u_rulings", {})
        g_bad = [uid for uid in ("U-01", "U-02", "U-03") if not rulings.get(uid, {}).get("ruled")]
        add("M3-G", True, "fail" if g_bad else "pass", "U-01/02/03 均有裁定行（0 条缺失）" if not g_bad else f"缺裁定行：{','.join(g_bad)}")

    # M3-H
    if oi_rc != 0:
        add("M3-H", True, "fail", "check_open_items 失败，cand_1_01 数据域不可信 → fail-closed")
    else:
        cand = oi.get("cand_1_01", {})
        h_bad = []
        if not cand.get("in_open_items"):
            h_bad.append("CAND-1-01 不在 open_items")
        if cand.get("ledger_state") != "已闭合":
            h_bad.append(f"ledger 状态 {cand.get('ledger_state') or '无'} 非已闭合")
        if not cand.get("m3_impact"):
            h_bad.append("未写明对 M3 影响")
        add("M3-H", True, "fail" if h_bad else "pass", "；".join(h_bad) if h_bad else "处置行 已闭合＋M3 影响已写明")

    failed_blockers = [v["id"] for v in verdicts if v["blocker"] and v["verdict"] == "fail"]
    ok = not failed_blockers
    return {
        "script": "m3_entry_check",
        "ok": ok,
        "未通过清单": failed_blockers,
        "blockers_failed": failed_blockers,
        "criteria": verdicts,
        "exit_code": EXIT_OK if ok else EXIT_FAIL,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="M3 准入聚合器（33 §3.8）")
    parser.add_argument("--json", action="store_true", help="输出 JSON")
    parser.add_argument("--quiet", action="store_true", help="只输出错误")
    parser.add_argument("--self-test", action="store_true", help="运行注入自检")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="仓库根（默认脚本上两级）")
    args = parser.parse_args(argv)

    if args.self_test:
        return self_test()

    try:
        result = check(args.root)
    except (OSError, RuntimeError) as exc:
        print(f"[m3_entry_check] 结构/环境错误：{exc}", file=sys.stderr)
        if args.json:
            print(json.dumps({"script": "m3_entry_check", "ok": False, "error": str(exc), "exit_code": EXIT_ARGS}, ensure_ascii=True))
        return EXIT_ARGS

    if args.json:
        print(json.dumps(result, ensure_ascii=True, indent=2))
    elif not args.quiet:
        for v in result["criteria"]:
            print(("PASS " if v["verdict"] == "pass" else ("WARN " if v["verdict"] == "warn" else "[FAIL] ")) + v["id"] + "：" + v["detail"])
        print("m3_entry_check：" + ("7 blocker 全过" if result["ok"] else f"未通过清单 {result['未通过清单']}（诚实红，不得虚绿）"))
    return result["exit_code"]


# ---------------------------------------------------------------- self-test

STUB_OI = '''import json, os, sys
mode = os.environ.get("M3E_OI", "pass")
extra = os.environ.get("M3E_OI_EXTRA", "")
base_rows = [
    {"file": "docs/supervision_ledger.md", "line": 1, "text": "audit-round 1：命令 py -3.12 tools/check_constitution.py，输出 exit 0，新增发现=0，非作者轨"},
    {"file": "docs/supervision_ledger.md", "line": 2, "text": "audit-round 2：命令 py -3.12 tools/check_data_contract.py，输出 exit 0，新增发现=0"},
]
rows = []
if extra == "audit0":
    rows = []
elif extra == "nonauthor":
    rows = [dict(r, text=r["text"].replace("非作者轨", "作者轨")) for r in base_rows]
else:
    rows = base_rows
data = {
    "script": "check_open_items", "ok": mode != "fail", "exit_code": 0 if mode != "fail" else 1,
    "audit_rounds": {"count": len(rows), "rows": rows},
    "u_rulings": {"U-01": {"ruled": True}, "U-02": {"ruled": True}, "U-03": {"ruled": True}},
    "cand_1_01": {"in_open_items": True, "ledger_state": "已闭合", "m3_impact": True},
    "stale_trust": [{"row": "x"}] if extra == "stale" else [],
    "excused": {"count": 0, "valid": True, "problems": []},
}
print(json.dumps(data, ensure_ascii=False))
sys.exit(0 if mode != "fail" else 1)
'''

STUB_GC = '''import json, os, sys
mode = os.environ.get("M3E_GC", "pass")
print(json.dumps({"script": "check_gate_coverage", "ok": mode != "fail", "exit_code": 0 if mode != "fail" else 1}))
sys.exit(0 if mode != "fail" else 1)
'''

STUB_BE = '''import json, os, sys
mode = os.environ.get("M3E_BE", "pass")
print(json.dumps({"script": "batch_exit_check", "mode": "exit", "ok": mode != "fail", "exit_code": 0 if mode != "fail" else 1}))
sys.exit(0 if mode != "fail" else 1)
'''

BACKLOG_GREEN = """M3 退出标准：…用户试玩签收一次…重采授权点…\n"""


def make_fixture(root: Path) -> None:
    subprocess.run(["git", "init", "-q", "-b", "main", str(root)], check=True, capture_output=True)
    subprocess.run(["git", "-C", str(root), "config", "user.email", "t@t"], check=True, capture_output=True)
    subprocess.run(["git", "-C", str(root), "config", "user.name", "t"], check=True, capture_output=True)
    (root / "tools").mkdir()
    (root / "docs").mkdir()
    (root / "tools" / "check_open_items.py").write_text(STUB_OI, encoding="utf-8")
    (root / "tools" / "check_gate_coverage.py").write_text(STUB_GC, encoding="utf-8")
    (root / "tools" / "batch_exit_check.py").write_text(STUB_BE, encoding="utf-8")
    (root / "docs" / "backlog.md").write_text(BACKLOG_GREEN, encoding="utf-8")
    subprocess.run(["git", "-C", str(root), "add", "-A"], check=True, capture_output=True)
    subprocess.run(["git", "-C", str(root), "commit", "-qm", "base"], check=True, capture_output=True)


def run_st_case(root: Path, env: dict[str, str]) -> int:
    import os
    saved = {}
    for k, v in env.items():
        saved[k] = os.environ.get(k)
        os.environ[k] = v
    try:
        proc = subprocess.run(
            [sys.executable, str(REPO_ROOT / "tools" / "m3_entry_check.py"), "--json", "--root", str(root)],
            capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        return proc.returncode
    finally:
        for k, v in saved.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v


def self_test() -> int:
    cases: list[tuple[str, dict[str, str], int]] = [
        ("全绿", {}, 0),
        ("OI exit 1 → A/B/G/H 红", {"M3E_OI": "fail"}, 1),
        ("OI 谎报 stdout 但 exit 1 仍红", {"M3E_OI": "fail", "M3E_OI_EXTRA": "audit0"}, 1),
        ("audit 0 条 → B 红", {"M3E_OI_EXTRA": "audit0"}, 1),
        ("audit 缺非作者轨 → B 红", {"M3E_OI_EXTRA": "nonauthor"}, 1),
        ("GC exit 1 → C 红", {"M3E_GC": "fail"}, 1),
        ("backlog 卫命中 → E 红", {"M3E_OI_EXTRA": "guard"}, 1),
        ("BE exit 1 → F 红", {"M3E_BE": "fail"}, 1),
        ("D stale warn 不影响 exit", {"M3E_OI_EXTRA": "stale"}, 0),
    ]
    passed = 0
    for name, env, want_exit in cases:
        with tempfile.TemporaryDirectory(prefix="m3ec_st_") as td:
            root = Path(td)
            make_fixture(root)
            if env.get("M3E_OI_EXTRA") == "guard":
                (root / "docs" / "backlog.md").write_text(BACKLOG_GREEN + "原「四刀杀苔甲卫」移 M4 首课\n", encoding="utf-8")
                subprocess.run(["git", "-C", str(root), "add", "-A"], capture_output=True)
                subprocess.run(["git", "-C", str(root), "commit", "-qm", "guard"], capture_output=True)
            got = run_st_case(root, env)
            ok = got == want_exit
            if ok:
                passed += 1
                print(f"PASS case {name}: exit {got}")
            else:
                print(f"[FAIL] case {name}: want exit {want_exit}, got {got}")
    total = len(cases)
    print(f"m3_entry_check self-test: {passed}/{total}")
    return EXIT_OK if passed == total else EXIT_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
