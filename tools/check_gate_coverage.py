#!/usr/bin/env python3
"""tools/check_gate_coverage.py — 覆盖矩阵 M3 行机器判据（21 S-04 / 33 §3.8 M3-C）。

判据：
  G1 每格非空：任何行任何列空白 → exit 1（M3 行空白＝验收注入红）。
  G2 判据 id 可 grep：非 NOT-COVERED 格必须含 ≥1 个 tools/xxx.py|gd 且文件真实存在（假 id → exit 1）。
  G3 NOT-COVERED 格式：必须「NOT-COVERED: 理由 / owner / 裁定阶段」；M3 行（首列含「M3」）
     的裁定阶段必须非空且不含「未裁定」（未裁定 → exit 1）。
模板约定（写入矩阵时遵守）：不写「docs/路径:数字」（行号随编辑漂移），引用写函数名/章节名/表名。

用法：
  py -3.12 tools/check_gate_coverage.py --json
  py -3.12 tools/check_gate_coverage.py --self-test
退出码：0 = 通过；1 = 红；2 = 参数/结构错误。
"""
from __future__ import annotations

import argparse
import json
import re
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

REPO_ROOT = Path(__file__).resolve().parents[1]
RE_SCRIPT = re.compile(r"tools/[A-Za-z0-9_./-]+\.(?:py|gd)")


def split_row(line: str) -> list[str] | None:
    text = line.strip()
    if not text.startswith("|"):
        return None
    return [c.strip() for c in text.strip("|").split("|")]


def table_blocks(lines: list[str]) -> list[tuple[list[str], list[list[str]]]]:
    blocks: list[tuple[list[str], list[list[str]]]] = []
    i = 0
    while i < len(lines):
        if not lines[i].strip().startswith("|"):
            i += 1
            continue
        buf: list[list[str]] = []
        while i < len(lines) and lines[i].strip().startswith("|"):
            cells = split_row(lines[i])
            if cells is not None:
                buf.append(cells)
            i += 1
        rows = [c for c in buf if not all(re.fullmatch(r":?-{3,}:?", cell) for cell in c)]
        if rows:
            blocks.append((rows[0], rows[1:]))
    return blocks


def check(root: Path) -> dict:
    matrix = root / "docs" / "gate_coverage_matrix.md"
    if not matrix.exists():
        raise RuntimeError("docs/gate_coverage_matrix.md 不存在")
    text = matrix.read_text(encoding="utf-8")
    blocks = table_blocks(text.splitlines())
    problems: list[str] = []
    checked_rows = 0
    m3_rows = 0
    for header, data in blocks:
        width = len(header)
        for cells in data:
            checked_rows += 1
            first = cells[0] if cells else ""
            is_m3 = "M3" in first
            if is_m3:
                m3_rows += 1
            if len(cells) != width:
                problems.append(f"列数不一致：{first or '?'}（{len(cells)} != {width}）")
                continue
            for col, cell in enumerate(cells):
                if col == 0:
                    continue
                if not cell.strip():
                    problems.append(f"空白格：{first} / {header[col]}")
                    continue
                if cell.startswith("NOT-COVERED"):
                    parts = [p.strip() for p in cell.split(":")[1].split("/")]
                    parts = [p for p in parts if p]
                    if len(parts) < 2:
                        problems.append(f"NOT-COVERED 缺段：{first} / {header[col]}（需 理由/owner 至少两段）")
                        continue
                    if is_m3 and (len(parts) < 3 or "未裁定" in parts[2]):
                        problems.append(f"M3 行未裁定 NOT-COVERED：{first} / {header[col]}")
                    continue
                if not RE_SCRIPT.search(cell):
                    problems.append(f"格无脚本判据 id：{first} / {header[col]}（需 tools/xxx.py|gd）")
                    continue
                for m in RE_SCRIPT.finditer(cell):
                    if not (root / m.group(0)).exists():
                        problems.append(f"假判据 id：{m.group(0)}（{first} / {header[col]}）")
    if checked_rows == 0:
        problems.append("矩阵无数据行")
    if m3_rows == 0:
        problems.append("矩阵缺 M3 行")
    ok = not problems
    return {
        "script": "check_gate_coverage",
        "ok": ok,
        "rows_checked": checked_rows,
        "m3_rows": m3_rows,
        "problems": problems,
        "exit_code": EXIT_OK if ok else EXIT_FAIL,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="覆盖矩阵 M3 行机器判据（21 S-04）")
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
        print(f"[check_gate_coverage] 结构/环境错误：{exc}", file=sys.stderr)
        if args.json:
            print(json.dumps({"script": "check_gate_coverage", "ok": False, "error": str(exc), "exit_code": EXIT_ARGS}, ensure_ascii=False))
        return EXIT_ARGS

    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    elif not args.quiet:
        for p in result["problems"]:
            print("[FAIL] " + p)
        print("check_gate_coverage：" + ("通过" if result["ok"] else "有红（fail-closed）"))
    return result["exit_code"]


# ---------------------------------------------------------------- self-test

GREEN_MATRIX = """| 被检对象 | 维度 A | 维度 B | 维度 C |
|---|---|---|---|
| M3 战斗参数 | tools/check_fake_a.py | NOT-COVERED: 不适用 / repair-tech / 已裁定（2026-12-01） | tools/check_fake_b.py |
| M3 anim_table | tools/check_fake_a.py | tools/check_fake_b.py | tools/check_fake_b.py |
| 普通对象 | tools/check_fake_a.py | NOT-COVERED: 理由 / owner | tools/check_fake_b.py |
"""


def self_test() -> int:
    cases: list[tuple[str, str, int]] = [
        ("全绿", GREEN_MATRIX, 0),
        ("M3 行空白注入", GREEN_MATRIX.replace("| M3 战斗参数 | tools/check_fake_a.py |", "| M3 战斗参数 |  |", 1), 1),
        ("假判据 id", GREEN_MATRIX.replace("tools/check_fake_b.py", "tools/ghost_x.py", 1), 1),
        ("M3 行未裁定 NOT-COVERED", GREEN_MATRIX.replace("已裁定（2026-12-01）", "未裁定", 1), 1),
        ("非 M3 行两段 NOT-COVERED 绿", GREEN_MATRIX, 0),
        ("缺 M3 行", GREEN_MATRIX.replace("| M3 战斗参数 | tools/check_fake_a.py | NOT-COVERED: 不适用 / repair-tech / 已裁定（2026-12-01） | tools/check_fake_b.py |\n", "", 1).replace("| M3 anim_table | tools/check_fake_a.py | tools/check_fake_b.py | tools/check_fake_b.py |\n", "", 1), 1),
        ("列数不一致", GREEN_MATRIX.replace("| 普通对象 | tools/check_fake_a.py | NOT-COVERED: 理由 / owner | tools/check_fake_b.py |", "| 普通对象 | tools/check_fake_a.py |", 1), 1),
        ("无脚本 id 格", GREEN_MATRIX.replace("| M3 战斗参数 | tools/check_fake_a.py |", "| M3 战斗参数 | 人工检查 |", 1), 1),
    ]
    passed = 0
    for name, matrix, want_exit in cases:
        with tempfile.TemporaryDirectory(prefix="cgc_st_") as td:
            root = Path(td)
            (root / "docs").mkdir(parents=True)
            (root / "docs" / "gate_coverage_matrix.md").write_text(matrix, encoding="utf-8")
            (root / "tools").mkdir(parents=True)
            for stub in ("check_fake_a.py", "check_fake_b.py"):
                (root / "tools" / stub).write_text("# stub\n", encoding="utf-8")
            result = check(root)
            got = result["exit_code"]
            ok = got == want_exit
            if ok:
                passed += 1
                print(f"PASS case {name}: exit {got}")
            else:
                print(f"[FAIL] case {name}: want exit {want_exit}, got {got}")
                for p in result["problems"]:
                    print("   " + p)
    total = len(cases)
    print(f"check_gate_coverage self-test: {passed}/{total}")
    return EXIT_OK if passed == total else EXIT_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
