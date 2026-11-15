#!/usr/bin/env python3
"""素材合规检查：Endesga 32 色板 / alpha 二值 / 1 px 外轮廓 / 非空。

对应 docs/backlog.md RK-013 的验收口径「bad=0」，以及 docs/style-bible.md
§2.1（单色板）、§2.2（alpha 只有 0/255）、§4.1（1 px #181425 闭合外轮廓）。

用法：
    python tools/check_palette.py                     # 默认查 assets/
    python tools/check_palette.py assets/sprites/player
    python tools/check_palette.py a.png b.png --json
    python tools/check_palette.py --strict            # 轮廓缺口也算失败（豁免目录除外）

描边豁免（只豁免 #181425 轮廓环，色板与 alpha 仍照常检查，--strict 也不算失败）：
  - assets/sprites/fx/  —— style-bible §4.5「特效：无描边」
  - assets/tiles/       —— style-bible §4.3「地形瓦片无描边」，四周不得出现 #181425
实体（角色 / 怪物 / Boss / 武器）没有豁免。

退出码：0 全部通过；1 有失败项；2 参数或环境错误。
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Sequence

try:
    import numpy as np
except ImportError:  # 环境问题：给出一句能照做的话，而不是裸 ModuleNotFoundError
    print(
        "[check_palette] 缺少 numpy：请用 py -3.12 运行，"
        "或 pip install -r tools/requirements.txt",
        file=sys.stderr,
    )
    raise SystemExit(2) from None

sys.path.insert(0, str(Path(__file__).resolve().parent))

from pixelize import (  # noqa: E402  （同目录脚本，先加 sys.path 再导入）
    ROOT,
    default_palette_path,
    load_palette,
    load_rgba,
    silhouette_ring,
)

OUTLINE_HEX = "#181425"
IMAGE_SUFFIXES = {".png"}
# style-bible §4.5 特效无描边 / §4.3 地形瓦片无描边 / §4.4 视差背景无描边：
# 这些目录下的 PNG 免 1 px #181425 轮廓环检查。
OUTLINE_EXEMPT_DIRS = ("assets/sprites/fx", "assets/tiles", "assets/backgrounds")
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2


def collect(paths: Sequence[Path], recursive: bool = True) -> list[Path]:
    """展开目录，返回要检查的 PNG 列表（排序稳定）。"""
    found: list[Path] = []
    for p in paths:
        if p.is_dir():
            it = p.rglob("*") if recursive else p.glob("*")
            found.extend(sorted(q for q in it if q.suffix.lower() in IMAGE_SUFFIXES))
        elif p.is_file() and p.suffix.lower() in IMAGE_SUFFIXES:
            found.append(p)
    return found


def is_outline_exempt(path: Path) -> bool:
    """FX 目录（§4.5）与瓦片目录（§4.3）不要求 #181425 外轮廓，返回是否豁免。"""
    try:
        rel = path.resolve().relative_to(ROOT).as_posix()
    except ValueError:  # 不在项目内（例如外部临时文件）→ 不豁免
        rel = path.as_posix()
    return any(rel == d or rel.startswith(d + "/") for d in OUTLINE_EXEMPT_DIRS)


def check_one(
    path: Path,
    palette: np.ndarray,
    outline: tuple[int, int, int],
    require_outline: bool = True,
) -> dict:
    """检查单张图，返回统计与失败项列表。"""
    img = load_rgba(path)
    alpha = img[:, :, 3]
    opaque = alpha == 255
    rgba = img[opaque]

    pal_set = {tuple(int(v) for v in c) for c in palette.tolist()}
    bad = [tuple(int(v) for v in px) for px in rgba[:, :3].tolist()]
    bad_count = sum(1 for px in bad if px not in pal_set)
    semi = int(((alpha > 0) & (alpha < 255)).sum())

    ring = silhouette_ring(alpha > 0)
    target = np.array(outline, dtype=np.uint8)
    gaps = int((img[:, :, :3][ring] != target).any(axis=1).sum()) if ring.any() else 0

    failures: list[str] = []
    warnings: list[str] = []
    if not opaque.any():
        failures.append("整张图全透明")
    if bad_count:
        failures.append(f"色板外颜色 {bad_count} px")
    if semi:
        failures.append(f"半透明像素 {semi} px")
    if gaps and require_outline:
        warnings.append(f"外轮廓缺口 {gaps} px")

    unique = len(np.unique(rgba[:, :3], axis=0)) if rgba.size else 0
    return {
        "file": str(path),
        "size": [int(img.shape[1]), int(img.shape[0])],
        "colors": int(unique),
        "palette_bad": bad_count,
        "semi_alpha": semi,
        "outline_gaps": gaps,
        "outline_exempt": not require_outline,
        "failures": failures,
        "warnings": warnings,
    }


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="check_palette.py",
        description="检查素材是否符合 Endesga 32 / alpha 0-255 / 1 px #181425 外轮廓",
    )
    p.add_argument(
        "paths",
        nargs="*",
        help=f"图片或目录（默认 {ROOT / 'assets'}）",
    )
    p.add_argument("--palette", default=str(default_palette_path()), help="色板文件")
    p.add_argument("--strict", action="store_true", help="外轮廓缺口也算失败（描边豁免目录除外）")
    p.add_argument("--json", action="store_true", help="输出 JSON")
    p.add_argument("--quiet", action="store_true", help="只报失败项与汇总")
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)

    try:
        palette = load_palette(Path(args.palette))
    except Exception as exc:  # 色板读不到就是环境问题
        print(f"[check_palette] 色板读取失败：{exc}", file=sys.stderr)
        return EXIT_ARGS

    outline = tuple(int(OUTLINE_HEX[i : i + 2], 16) for i in (1, 3, 5))
    roots = [Path(p) for p in args.paths] or [ROOT / "assets"]
    files = collect(roots)

    if not files:
        if args.json:
            print(json.dumps({"files": [], "checked": 0, "failed": 0}, ensure_ascii=False))
        else:
            print(f"[check_palette] 没有找到 PNG：{', '.join(str(r) for r in roots)}")
        return EXIT_OK

    results = [
        check_one(f, palette, outline, require_outline=not is_outline_exempt(f))
        for f in files
    ]
    exempt = [r for r in results if r["outline_exempt"]]
    failed = [
        r
        for r in results
        if r["failures"] or (args.strict and r["warnings"])
    ]

    if args.json:
        print(
            json.dumps(
                {
                    "checked": len(results),
                    "failed": len(failed),
                    "results": results,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return EXIT_OK if not failed else EXIT_FAIL

    if not args.quiet:
        print(f"检查素材: {len(results)} 张（描边色 {OUTLINE_HEX}）")
        if exempt:
            print(
                f"描边豁免: {len(exempt)} 张（§4.5 特效 / §4.3 地形瓦片无描边，"
                f"目录 {', '.join(OUTLINE_EXEMPT_DIRS)}）"
            )
        print("-" * 60)
        for r in results:
            if r["failures"] or r["warnings"]:
                bits = r["failures"] + r["warnings"]
                print(f"[{'FAIL' if r['failures'] else 'WARN'}] {r['file']}")
                for b in bits:
                    print(f"       {b}")
            elif not (args.strict and r["warnings"]):
                note = "（免描边）" if r["outline_exempt"] else ""
                print(
                    f"[PASS] {r['file']}  {r['size'][0]}x{r['size'][1]} "
                    f"{r['colors']} 色{note}"
                )
        print("-" * 60)

    if failed:
        for r in failed:
            print(f"[FAIL] {r['file']}：" + "；".join(r["failures"] + r["warnings"]))
        print(f"FAIL: {len(failed)}/{len(results)} 张不合规")
        return EXIT_FAIL

    tail = f"，其中 {len(exempt)} 张免描边（FX / 瓦片 / 背景）" if exempt else ""
    print(f"PASS: {len(results)} 张全部合规（bad=0，alpha 只有 0/255{tail}）")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
