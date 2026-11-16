#!/usr/bin/env python3
"""文档引用自检（ruin-knight）：docs/ 里写的「脚本 + 参数 + 路径」是否还成立。

为什么需要
----------
A 组修复后出现过几条「文档尾巴」：删掉的 CLI 参数仍写在文档里、改过的证据图
路径仍指旧目录、生成器改成 dry-run 后文档仍教人直接写盘。这些不是代码 BUG，
但会让下一个人照文档做出错误动作。本脚本把这类问题变成门禁可判。

检查项
------
1. docs/ 下出现的 tools/xxx.py|gd 必须存在；
2. 脚本引用之后、同一命令片段内的 --flag 必须是该脚本源码里真实出现的参数
   （argparse 的 add_argument 与 sys.argv 的 "in sys.argv" 两种写法都认）；
3. 反引号包住的仓库路径（docs/ assets/ data/ scenes/ scripts/ tests/ tools/
   autoload/ 开头、带扩展名、不含通配与占位符）必须存在；
4. tools/doc_refs_allow.txt 逐行登记豁免（整行匹配路径、或「文档 :: 引用」、
   或「脚本 --参数」三种写法），历史稿不改但必须留痕；
5. 表格结构：同一张表每行的未转义竖线数与表头一致，且单元格内的反引号必须成对
   （历史 BUG-077 / BUG-086 就是裸竖线把一行切成多列）；
6. 反向登记：tools/ 下每个 .py/.gd 必须在 docs/tools.md 出现（防新增脚本漏登记，
   历史 BUG-032 一次漏登记 22 个）；
7. 寿命登记：每个门禁脚本（check_*.py / run_checks.py / compare_golden.py）
   必须在 docs/bugs.md §9 机制登记表里出现（没有寿命的机制不许长期留在 CI）。

退出码: 0 = 全部成立; 1 = 有失效引用; 2 = 参数或环境错误（docs/ 为空等）。
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

BT = chr(96)
FENCE = BT * 3
SCRIPT_RE = re.compile(r"tools/[\w/]+\.(?:py|gd)")
FLAG_RE = re.compile(r"--[a-z][a-z0-9-]*")
ARG_DEF_RE = re.compile(r"add_argument\(\s*[\"'](--[a-z][a-z0-9-]*)")
ARG_LITERAL_RE = re.compile(r"[\"'](--[a-z][a-z0-9-]*)[\"']")
SEGMENT_END = re.compile("[|;&" + BT + "\n]")
PATH_RE = re.compile(
    r"(?<![\w/])((?:docs|assets|data|scenes|scripts|tests|tools|autoload)/[\w./-]+\.[A-Za-z0-9]+)"
)
CODE_SPAN_RE = re.compile(BT + "([^" + BT + "\n]+)" + BT)
BAD_PATH_CHARS = ("*", "{", "}", "<", ">", "%", "...", "|")
ALLOW_FILE = "tools/doc_refs_allow.txt"
TOOLS_DOC = "docs/tools.md"
LEDGER = "docs/bugs.md"
LIFESPAN_HEADING = "## 9. 机制登记"
SKIP_DIRS = {"__pycache__", ".godot", "out"}
COL_SPLIT_RE = re.compile(r"(?<!\\)\|")
SEP_CELL_RE = re.compile(r"^:?-{2,}:?$")


def parse_flags(script: Path) -> set[str] | None:
    """.py 静态解析参数；.gd 返回 None（不校验参数）。"""
    if script.suffix != ".py":
        return None
    try:
        text = script.read_text(encoding="utf-8")
    except OSError:
        return None
    return set(ARG_DEF_RE.findall(text)) | set(ARG_LITERAL_RE.findall(text)) | {"--help"}


def read_allow(root: Path) -> set[str]:
    path = root / ALLOW_FILE
    if not path.is_file():
        return set()
    out: set[str] = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            out.add(line)
    return out


def is_allowed(allow: set[str], rel_md: str, ref: str, flag: str | None = None) -> bool:
    if flag:
        return f"{rel_md} :: {ref} {flag}" in allow or f"{ref} {flag}" in allow
    return f"{rel_md} :: {ref}" in allow or ref in allow


def split_cells(row: str) -> list[str]:
    """按未转义竖线切单元格（去掉首尾空段）。"""
    body = row.strip()
    cells = COL_SPLIT_RE.split(body)
    if cells and not cells[0].strip():
        cells = cells[1:]
    if len(cells) > 1 and not cells[-1].strip():
        cells = cells[:-1]
    return cells


def check_tables(text: str) -> list[str]:
    """表格列数一致性 + 单元格内反引号成对。返回形如「第 N 行：…」的说明。"""
    bad: list[str] = []
    in_fence = False
    expect = 0
    for idx, raw in enumerate(text.splitlines(), start=1):
        line = raw.strip()
        if line.startswith(FENCE):
            in_fence = not in_fence
            expect = 0
            continue
        if in_fence or not line.startswith("|"):
            expect = 0
            continue
        cells = split_cells(line)
        if not cells:
            continue
        if expect == 0:
            expect = len(cells)
            continue
        if all(SEP_CELL_RE.match(c.strip()) for c in cells if c.strip()):
            continue
        if len(cells) != expect:
            bad.append(f"第 {idx} 行：表格列数 {len(cells)} != 表头 {expect}")
            continue
        unbalanced = [c for c in cells if c.count(BT) % 2 == 1]
        if unbalanced:
            bad.append(f"第 {idx} 行：单元格内反引号不成对（裸竖线会被当列分隔符）")
    return bad


def check_registration(root: Path, tools_doc: str, ledger: str) -> list[str]:
    """tools/ 脚本必须在 docs/tools.md 登记；门禁脚本必须在台账 §9 寿命表登记。"""
    bad: list[str] = []
    tools_dir = root / "tools"
    if not tools_dir.is_dir():
        return [f"找不到 {tools_dir}"]
    scripts = sorted(
        p for p in tools_dir.rglob("*") if p.suffix in {".py", ".gd"} and not SKIP_DIRS & set(p.parts)
    )
    if not scripts:
        return ["tools/ 下没有脚本（空集不算通过）"]
    lifespan = ""
    if LIFESPAN_HEADING in ledger:
        lifespan = ledger[ledger.index(LIFESPAN_HEADING):]
    for script in scripts:
        rel = script.relative_to(root).as_posix()
        if rel not in tools_doc:
            bad.append(f"{rel} 未在 {TOOLS_DOC} 登记（新增脚本必须登记）")
        if (script.name.startswith("check_") or script.name in {"run_checks.py", "compare_golden.py"}):
            if rel not in lifespan:
                bad.append(f"{rel} 未在 {LEDGER} §9 寿命表登记（写清引入阶段与寿命）")
    return bad


def main() -> int:
    parser = argparse.ArgumentParser(description="文档引用自检")
    parser.add_argument("--root", type=Path, default=Path("."), help="仓库根（默认当前目录）")
    parser.add_argument("--quiet", action="store_true", help="只打印结论")
    parser.add_argument("--json", action="store_true", help="输出 JSON")
    args = parser.parse_args()
    root: Path = args.root.resolve()
    docs = root / "docs"
    if not docs.is_dir():
        print(f"[check_doc_refs] 找不到 {docs}（空集不算通过）", file=sys.stderr)
        return EXIT_ARGS
    md_files = sorted(p for p in docs.rglob("*.md") if not SKIP_DIRS & set(p.parts))
    if not md_files:
        print("[check_doc_refs] docs/ 下没有 .md（空集不算通过）", file=sys.stderr)
        return EXIT_ARGS

    allow = read_allow(root)
    problems: list[str] = []
    seen: set[str] = set()
    checked_scripts = 0
    checked_flags = 0
    checked_paths = 0

    def report(msg: str) -> None:
        if msg not in seen:
            seen.add(msg)
            problems.append(msg)

    for md in md_files:
        rel_md = md.relative_to(root).as_posix()
        text = md.read_text(encoding="utf-8", errors="replace")

        for match in SCRIPT_RE.finditer(text):
            ref = match.group(0)
            script = root / ref
            checked_scripts += 1
            if not script.is_file():
                if not is_allowed(allow, rel_md, ref):
                    report(f"{rel_md}: 引用了不存在的脚本 {ref}")
                continue
            known = parse_flags(script)
            if known is None:
                continue
            tail = text[match.end(): match.end() + 240]
            cut = SEGMENT_END.search(tail)
            segment = tail[: cut.start()] if cut else tail
            for flag in FLAG_RE.findall(segment):
                if flag in known:
                    continue
                checked_flags += 1
                if not is_allowed(allow, rel_md, ref, flag):
                    report(f"{rel_md}: {Path(ref).name} 不认参数 {flag}（脚本里没有这个参数）")

        for span in CODE_SPAN_RE.findall(text):
            candidate = span.strip()
            if any(ch in candidate for ch in BAD_PATH_CHARS):
                continue
            found = PATH_RE.search(candidate)
            if not found:
                continue
            ref = found.group(1)
            checked_paths += 1
            if is_allowed(allow, rel_md, ref):
                continue
            if not (root / ref).exists():
                report(f"{rel_md}: 引用了不存在的路径 {ref}")

        for msg in check_tables(text):
            report(f"{rel_md}: {msg}")

    tools_doc = ""
    ledger = ""
    tools_doc_path = root / TOOLS_DOC
    ledger_path = root / LEDGER
    if tools_doc_path.is_file():
        tools_doc = tools_doc_path.read_text(encoding="utf-8", errors="replace")
    if ledger_path.is_file():
        ledger = ledger_path.read_text(encoding="utf-8", errors="replace")
    for msg in check_registration(root, tools_doc, ledger):
        report(msg)

    if args.json:
        print(
            json.dumps(
                {
                    "docs": len(md_files),
                    "scripts": checked_scripts,
                    "flags": checked_flags,
                    "paths": checked_paths,
                    "problems": problems,
                    "allow": sorted(allow),
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return EXIT_FAIL if problems else EXIT_OK

    for p in problems:
        print(f"[FAIL] {p}")
    if problems:
        print(
            f"FAIL: {len(problems)} 处失效引用（脚本 {checked_scripts} / 参数 {checked_flags} / 路径 {checked_paths}，豁免 {len(allow)} 条）"
        )
        print(f"      确属历史稿不改的，逐行写进 {ALLOW_FILE} 留痕。")
        return EXIT_FAIL
    if not args.quiet:
        print(
            f"PASS: {len(md_files)} 篇文档的脚本 {checked_scripts} / 参数 {checked_flags} / 路径 {checked_paths} 全部成立"
            f"（豁免 {len(allow)} 条，见 {ALLOW_FILE}）"
        )
    else:
        print(f"PASS: doc_refs {len(md_files)} 篇")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
