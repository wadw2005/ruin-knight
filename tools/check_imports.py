#!/usr/bin/env python3
"""assets/ 下 .import 与 PNG 的配对检查（ruin-knight）。

检查项
------
1. ctex 文件名里的哈希 = md5("res://" + 素材相对路径)，即 Godot 的导入路径哈希；
2. source_file 必须等于 "res://" + 素材相对路径；
3. uid 必须存在，且全局不重复；
4. 配对必须双向 —— 每条 .import 必须有同名 PNG（.import 不能是孤儿），
   且**每个 PNG 必须有同名 .import**（2026-11-16 修：此前只查单向，新 PNG 漏配
   .import 会静默通过，Godot 首次导入时才补、门禁看不到）；
5. 导入参数必须是 compress/mode=0（Lossless）与 mipmaps/generate=false
   （assets/README.md §4 像素素材导入口径）。

.godot/imported 下的 ctex 目标不存在只做提示：.godot/ 不入库，新克隆第一次用
编辑器打开时会自动重新导入。旧 out/rk018/check_imports.py 只覆盖 29 个 .import
且恒返回 0；本脚本覆盖 assets/ 全部 .import，不合规返回 1。

用法:
    python tools/check_imports.py
    python tools/check_imports.py --json
    python tools/check_imports.py --root <dir>

退出码: 0 = 全部合规; 1 = 有不合规; 2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Sequence

ROOT = Path(__file__).resolve().parent.parent
ASSETS = "assets"
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2

CTEX_RE = re.compile(r'"res://(?P<dest>\.godot/imported/[^"]+?-([0-9a-f]{32})\.ctex)"')
UID_RE = re.compile(r'uid="(uid://[^"]+)"')
SOURCE_RE = re.compile(r'source_file="([^"]+)"')
COMPRESS_MODE_RE = re.compile(r"compress/mode=(\d+)")
MIPMAPS_RE = re.compile(r"mipmaps/generate=(true|false)")


def check_one(imp: Path, root: Path, seen_uids: dict[str, list[str]]) -> dict:
    """检查单个 .import，返回 file/problems/warnings。"""
    problems: list[str] = []
    warnings: list[str] = []
    rel = imp.relative_to(root).as_posix()[: -len(".import")]
    try:
        text = imp.read_text(encoding="utf-8")
    except OSError as exc:
        return {"file": rel, "ok": False, "problems": [f"无法读取: {exc}"], "warnings": []}

    want = hashlib.md5(("res://" + rel).encode("utf-8")).hexdigest()
    ctex = CTEX_RE.search(text)
    got = ctex.group(2) if ctex else None
    if got is None:
        problems.append("缺少 .godot/imported/...-<hash>.ctex 路径")
    elif got != want:
        problems.append(f"ctex 哈希不符: 期望 {want}，实际 {got}")

    source = SOURCE_RE.search(text)
    if source is None:
        problems.append("缺少 source_file")
    elif source.group(1) != "res://" + rel:
        problems.append(f"source_file 不符: {source.group(1)}")

    uid = UID_RE.search(text)
    if uid is None:
        problems.append("缺少 uid")
    else:
        seen_uids.setdefault(uid.group(1), []).append(rel)

    if not imp.with_suffix("").is_file():
        problems.append("同名 PNG 不存在")

    mode = COMPRESS_MODE_RE.search(text)
    if mode is None:
        problems.append("缺少 compress/mode")
    elif mode.group(1) != "0":
        problems.append(f"compress/mode={mode.group(1)}（应为 0 Lossless）")

    mipmaps = MIPMAPS_RE.search(text)
    if mipmaps is None:
        problems.append("缺少 mipmaps/generate")
    elif mipmaps.group(1) != "false":
        problems.append("mipmaps/generate=true（像素素材应为 false）")

    if ctex is not None and not (root / ctex.group("dest")).exists():
        warnings.append("ctex 目标不存在（.godot 不入库，属正常）")

    return {
        "file": rel,
        "ok": not problems,
        "problems": problems,
        "warnings": warnings,
    }


def collect(root: Path) -> list[Path]:
    assets = root / ASSETS
    if not assets.is_dir():
        return []
    return sorted(assets.rglob("*.png.import"))


def collect_pngs(root: Path) -> list[Path]:
    """assets/ 下全部 PNG；用来补上「PNG → .import」这个方向。"""
    assets = root / ASSETS
    if not assets.is_dir():
        return []
    return sorted(assets.rglob("*.png"))


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="check_imports.py",
        description="检查 assets/ 下 .import 与 PNG 的配对、哈希、uid 与导入参数",
    )
    p.add_argument("--root", default=str(ROOT), help="仓库根（默认脚本上一级）")
    p.add_argument("--json", action="store_true", help="输出 JSON")
    p.add_argument("--quiet", action="store_true", help="只报失败项与汇总")
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    root = Path(args.root).resolve()
    if not (root / ASSETS).is_dir():
        print(f"[check_imports] 找不到素材目录：{root / ASSETS}", file=sys.stderr)
        return EXIT_ARGS

    imports = collect(root)
    pngs = collect_pngs(root)
    if not imports or not pngs:
        print(f"[check_imports] {root / ASSETS} 下没有 .import 或没有 PNG（空集不算通过）", file=sys.stderr)
        return EXIT_ARGS

    seen_uids: dict[str, list[str]] = {}
    warnings: list[str] = []
    results = []
    for imp in imports:
        result = check_one(imp, root, seen_uids)
        warnings.extend(result["warnings"])
        results.append(result)

    missing_import = [p for p in pngs if not p.with_suffix(p.suffix + ".import").is_file()]
    for png in missing_import:
        rel = png.relative_to(root).as_posix()
        results.append(
            {
                "file": rel,
                "ok": False,
                "problems": ["缺少同名 .import（用 tools/mkimport.py 生成，勿手写）"],
                "warnings": [],
            }
        )

    duplicates = {uid: files for uid, files in seen_uids.items() if len(files) > 1}
    if duplicates:
        detail = "；".join(f"{uid}: {', '.join(files)}" for uid, files in duplicates.items())
        results.append(
            {"file": "(global)", "ok": False, "problems": [f"重复 uid: {detail}"], "warnings": []}
        )

    failed = [r for r in results if not r["ok"]]
    checked = len(imports)
    if args.json:
        print(
            json.dumps(
                {
                    "checked": checked,
                    "pngs": len(pngs),
                    "missing_import": [p.relative_to(root).as_posix() for p in missing_import],
                    "failed": len(failed),
                    "dest_missing": len(warnings),
                    "duplicate_uids": duplicates,
                    "results": results,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return EXIT_OK if not failed else EXIT_FAIL

    if not args.quiet:
        print(f"检查导入: {checked} 个 .import / {len(pngs)} 个 PNG（{ASSETS}/ 全目录，双向配对）")
        for r in results:
            if not r["ok"]:
                print(f"[FAIL] {r['file']}")
                for problem in r["problems"]:
                    print(f"       {problem}")

    if warnings and not args.quiet:
        print(f"提示: {len(warnings)} 个 ctex 目标暂不存在（首次用编辑器打开会自动导入）")

    if failed:
        tail = f"（其中 {len(missing_import)} 个 PNG 缺 .import）" if missing_import else ""
        print(f"FAIL: {len(failed)} 项导入不合规{tail}")
        return EXIT_FAIL

    print(
        f"PASS: {checked} 个 .import 与 {len(pngs)} 个 PNG 双向配对合规（哈希 / source_file / uid / 参数）"
    )
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
