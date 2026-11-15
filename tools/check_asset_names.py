#!/usr/bin/env python3
"""assets/ 成品命名检查（ruin-knight）。

规则来源
--------
- docs/style-bible.md §7.3：全小写 ASCII snake_case；必带 _{w}x{h}；动画条带
  _sheet_{n}f_；禁止版本号 / 日期 / 作者 / final / v2 / copy。
- docs/style-bible.md §7.2 命名公式：
    动画条带 {subject}_{state}_sheet_{n}f_{w}x{h}.png
    单帧     {subject}_{variant}_{w}x{h}.png
    瓦片     {region}_{material}_{variant}_{w}x{h}.png
    FX       fx_...
    武器     weapon_...
- docs/style-bible.md 附录 A 第 11 问「文件名符合第 7 节正则」。

与旧 out/rk018/audit_names.py 的差异：扫描 assets/ 全部目录（含 backgrounds /
ui / fonts），任何不合规都返回 1（旧脚本恒返回 0，不能当门禁）。

用法:
    python tools/check_asset_names.py             # 扫 assets/
    python tools/check_asset_names.py --json
    python tools/check_asset_names.py --root <dir>  # 自测 / 新克隆验证

退出码: 0 = 全部合规; 1 = 有不合规; 2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import json
import re
import struct
import sys
from pathlib import Path
from typing import Sequence

ROOT = Path(__file__).resolve().parent.parent
ASSETS = "assets"
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2

SHEET = re.compile(r"^(?P<base>.+)_sheet_(?P<n>\d+)f_(?P<w>\d+)x(?P<h>\d+)$")
SINGLE = re.compile(r"^(?P<base>.+)_(?P<w>\d+)x(?P<h>\d+)$")
SNAKE = re.compile(r"^[a-z0-9]+(_[a-z0-9]+)*$")
# §7.3 禁用词（旧脚本同口径）
FORBID: tuple[tuple[str, str], ...] = (
    (r"v\d+$", "版本号"),
    (r"(^|_)final(_|$)", "final"),
    (r"(^|_)copy(_|$)", "copy"),
    (r"(^|_)\d{8}(_|$)", "日期"),
)


def png_size(path: Path) -> tuple[int, int]:
    """只读 PNG 头拿宽高，不依赖 Pillow。"""
    with path.open("rb") as fh:
        head = fh.read(24)
    if len(head) < 24 or head[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("不是有效 PNG")
    width, height = struct.unpack(">II", head[16:24])
    return int(width), int(height)


def expected_prefix(rel: Path) -> str | None:
    """按目录约定返回必需前缀；未约定的目录返回 None。"""
    parts = rel.parts
    if len(parts) < 2 or parts[0] != ASSETS:
        return None
    kind = parts[1]
    if kind == "sprites" and len(parts) >= 4:
        subject = parts[2]
        if subject == "enemies":
            return parts[3] + "_"
        return subject + "_"            # fx_ / weapon_ / player_
    if kind == "tiles" and len(parts) >= 4:
        return parts[2] + "_"           # assets/tiles/temple/ -> temple_
    if kind == "backgrounds":
        return "bg_"
    if kind in ("ui", "fonts"):
        return "ui_"
    return None


def check_one(path: Path, root: Path) -> list[str]:
    """返回问题列表；空列表表示合规。"""
    problems: list[str] = []
    rel = path.relative_to(root)
    stem = path.stem

    try:
        width, height = png_size(path)
    except (OSError, ValueError) as exc:
        return [f"无法读取尺寸: {exc}"]

    if not SNAKE.fullmatch(stem):
        problems.append("非 snake_case（含大写/连字符/非法字符）")
    for pattern, label in FORBID:
        if re.search(pattern, stem):
            problems.append(f"禁用词: {label}")

    sheet = SHEET.match(stem)
    if sheet:
        n, w, h = int(sheet["n"]), int(sheet["w"]), int(sheet["h"])
        if n <= 0:
            problems.append(f"帧数非法: {n}")
        if n * w != width:
            problems.append(f"总宽不符: {n}×{w}={n * w}，实际 {width}")
        if w <= 0 or width // n != w:
            problems.append(f"帧宽不符: 名 {w}，实际 {width // n if n > 0 else width}")
        if h != height:
            problems.append(f"帧高不符: 名 {h}，实际 {height}")
    else:
        single = SINGLE.match(stem)
        if not single:
            problems.append("缺 _宽x高 后缀（条带为 _sheet_<n>f_<w>x<h>）")
        elif (int(single["w"]), int(single["h"])) != (width, height):
            problems.append(
                f"尺寸不符: 名 {single['w']}x{single['h']}，实际 {width}x{height}"
            )

    prefix = expected_prefix(rel)
    if prefix and not stem.startswith(prefix):
        problems.append(f"缺 {prefix} 前缀")

    return problems


def collect(assets: Path) -> list[Path]:
    if not assets.is_dir():
        return []
    return sorted(p for p in assets.rglob("*") if p.is_file() and p.suffix.lower() == ".png")


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="check_asset_names.py",
        description="检查 assets/ 下 PNG 的命名、尺寸后缀与目录前缀",
    )
    p.add_argument("--root", default=str(ROOT), help="仓库根（默认脚本上一级）")
    p.add_argument("--json", action="store_true", help="输出 JSON")
    p.add_argument("--quiet", action="store_true", help="只报失败项与汇总")
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    root = Path(args.root).resolve()
    assets = root / ASSETS
    if not assets.is_dir():
        print(f"[check_asset_names] 找不到素材目录：{assets}", file=sys.stderr)
        return EXIT_ARGS

    files = collect(assets)
    if not files:
        print(f"[check_asset_names] {assets} 下没有 PNG（空集不算通过）", file=sys.stderr)
        return EXIT_ARGS
    results = []
    for path in files:
        problems = check_one(path, root)
        results.append(
            {
                "file": path.relative_to(root).as_posix(),
                "ok": not problems,
                "problems": problems,
            }
        )
    failed = [r for r in results if not r["ok"]]

    if args.json:
        print(
            json.dumps(
                {"checked": len(results), "failed": len(failed), "results": results},
                ensure_ascii=False,
                indent=2,
            )
        )
        return EXIT_OK if not failed else EXIT_FAIL

    if not args.quiet:
        print(f"检查命名: {len(results)} 张 PNG（{ASSETS}/ 全目录）")
        for r in results:
            if not r["ok"]:
                print(f"[FAIL] {r['file']}")
                for problem in r["problems"]:
                    print(f"       {problem}")

    if failed:
        print(f"FAIL: {len(failed)}/{len(results)} 张命名不合规")
        return EXIT_FAIL

    print(f"PASS: {len(results)} 张命名全部合规（style-bible §7.3 / 附录 A 第 11 问）")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
