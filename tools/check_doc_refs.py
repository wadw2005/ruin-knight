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
   或「脚本 --参数」三种写法），历史稿不改但必须留痕。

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
SKIP_DIRS = {"__pycache__", ".godot", "out"}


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
