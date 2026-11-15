#!/usr/bin/env python3
"""为 assets/ 下的 PNG 生成 / 校验 Godot 的 .import（ruin-knight · RK-059）。

口径（与 tools/check_imports.py 完全一致）
------------------------------------------
- ctex 文件名后缀 = md5("res://" + 素材相对路径)，即 Godot 的导入路径哈希；
- source_file = "res://" + 相对路径；
- uid 形如 "uid://" + 13 个 [0-9a-z]，由相对路径确定性派生（同一路径重复生成得到同一 uid），
  生成时与仓库里已有的 uid 去重，冲突则加盐重算；
- [params] 段从现有 .import 模板原样复制（compress/mode=0 Lossless、mipmaps/generate=false、
  process/fix_alpha_border=true），保证新素材与既有素材导入参数一致。

用法
----
    py -3.12 tools/mkimport.py            # 缺 .import 的 PNG 补一个；已存在的 .import 不动
    py -3.12 tools/mkimport.py --check    # 只校验不写盘（缺 .import 也算失败）
    py -3.12 tools/mkimport.py --list     # 只列出缺 .import 的 PNG

退出码: 0 = 全部齐全且合规; 1 = 有缺失 / 不合规; 2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path
from typing import Sequence

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIRNAME = "assets"
UID_ALPHABET = "0123456789abcdefghijklmnopqrstuvwxyz"
UID_LEN = 13
NL = chr(10)

# 模板优先用这张 FX（它是最早一批、参数块最干净的 .import），找不到就扫第一个合规的
TEMPLATE_PREFERRED = "assets/sprites/fx/fx_stone_bullet_6x6.png.import"

UID_RE = re.compile(r'uid="(uid://[^"]+)"')
CTEX_RE = re.compile(r'"res://(?P<dest>\.godot/imported/[^"]+?-([0-9a-f]{32})\.ctex)"')
SOURCE_RE = re.compile(r'source_file="([^"]+)"')
MODE_RE = re.compile(r"compress/mode=(\d+)")
MIPMAPS_RE = re.compile(r"mipmaps/generate=(true|false)")

EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2


class MkImportError(Exception):
    """参数或环境问题，抛出后由 main 转成退出码 2。"""


# ---------------------------------------------------------------------------
# 路径与哈希
# ---------------------------------------------------------------------------


def collect_pngs(root: Path) -> list[Path]:
    base = root / ASSETS_DIRNAME
    return sorted(p for p in base.rglob("*.png") if p.is_file()) if base.is_dir() else []


def rel_path(png: Path, root: Path) -> str:
    return png.relative_to(root).as_posix()


def ctex_hash(rel: str) -> str:
    """Godot 的导入目标哈希：md5("res://" + 相对路径)。"""
    return hashlib.md5(("res://" + rel).encode("utf-8")).hexdigest()


def derive_uid(rel: str, salt: int = 0) -> str:
    """由相对路径确定性派生 uid（62 bit -> base36，补零到 13 位）。"""
    digest = hashlib.sha256(f"ruin-knight:{salt}:{rel}".encode("utf-8")).digest()
    n = int.from_bytes(digest[:8], "big") >> 2
    chars: list[str] = []
    while n:
        n, rem = divmod(n, len(UID_ALPHABET))
        chars.append(UID_ALPHABET[rem])
    return "uid://" + "".join(reversed(chars)).rjust(UID_LEN, "0")


def known_uids(root: Path) -> dict[str, str]:
    """全仓库已有 uid -> 出处，用于生成时去重与校验。"""
    seen: dict[str, str] = {}
    for pattern in ("*.import", "*.uid", "*.tres", "*.tscn"):
        for f in root.rglob(pattern):
            if ".godot" in f.parts:
                continue
            try:
                text = f.read_text(encoding="utf-8")
            except (OSError, UnicodeDecodeError):
                continue
            for match in UID_RE.finditer(text):
                seen.setdefault(match.group(1), f.relative_to(root).as_posix())
    return seen


# ---------------------------------------------------------------------------
# 模板参数块
# ---------------------------------------------------------------------------


def read_params_block(template: Path) -> str:
    text = template.read_text(encoding="utf-8")
    idx = text.find("[params]")
    if idx < 0:
        raise MkImportError(f"模板缺少 [params] 段：{template}")
    block = text[idx + len("[params]"):].strip(NL)
    if "compress/mode=0" not in block or "mipmaps/generate=false" not in block:
        raise MkImportError(f"模板参数不合规（需 Lossless + 无 mipmap）：{template}")
    return block


def find_template(root: Path) -> Path:
    preferred = root / TEMPLATE_PREFERRED
    if preferred.is_file():
        return preferred
    for imp in sorted((root / ASSETS_DIRNAME).rglob("*.png.import")):
        try:
            read_params_block(imp)
        except MkImportError:
            continue
        return imp
    raise MkImportError("没有可用的 .import 模板（assets/ 里一个合规的 .import 都没有）")


# ---------------------------------------------------------------------------
# 生成
# ---------------------------------------------------------------------------


def render_import(png: Path, root: Path, uid: str, params: str) -> str:
    rel = rel_path(png, root)
    digest = ctex_hash(rel)
    dest = f"res://.godot/imported/{png.name}-{digest}.ctex"
    return NL.join(
        [
            "[remap]",
            "",
            'importer="texture"',
            'type="CompressedTexture2D"',
            f'uid="{uid}"',
            f'path="{dest}"',
            "metadata={",
            '"vram_texture": false',
            "}",
            "",
            "[deps]",
            "",
            f'source_file="res://{rel}"',
            f"dest_files=[{chr(34)}{dest}{chr(34)}]",
            "",
            "[params]",
            "",
            params.rstrip(NL),
            "",
        ]
    )


def pick_uid(rel: str, taken: dict[str, str]) -> str:
    salt = 0
    while True:
        candidate = derive_uid(rel, salt)
        if candidate not in taken:
            taken[candidate] = rel
            return candidate
        salt += 1


# ---------------------------------------------------------------------------
# 校验
# ---------------------------------------------------------------------------


def check_import(imp: Path, root: Path, seen_uids: dict[str, list[str]]) -> list[str]:
    rel = imp.relative_to(root).as_posix()[: -len(".import")]
    try:
        text = imp.read_text(encoding="utf-8")
    except OSError as exc:
        return [f"{rel}: 无法读取 .import（{exc}）"]
    problems: list[str] = []

    match = CTEX_RE.search(text)
    want = ctex_hash(rel)
    if match is None:
        problems.append(f"{rel}: 缺少 .godot/imported/...-<hash>.ctex 路径")
    elif match.group(2) != want:
        problems.append(f"{rel}: ctex 哈希不符（期望 {want}，实际 {match.group(2)}）")

    source = SOURCE_RE.search(text)
    if source is None:
        problems.append(f"{rel}: 缺少 source_file")
    elif source.group(1) != "res://" + rel:
        problems.append(f"{rel}: source_file 不符（{source.group(1)}）")

    uid = UID_RE.search(text)
    if uid is None:
        problems.append(f"{rel}: 缺少 uid")
    else:
        seen_uids.setdefault(uid.group(1), []).append(rel)

    mode = MODE_RE.search(text)
    if mode is None or mode.group(1) != "0":
        problems.append(f"{rel}: compress/mode 应为 0（Lossless）")
    mip = MIPMAPS_RE.search(text)
    if mip is None or mip.group(1) != "false":
        problems.append(f"{rel}: mipmaps/generate 应为 false")

    if not imp.with_suffix("").is_file():
        problems.append(f"{rel}: 同名 PNG 不存在（孤儿 .import）")
    return problems


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="mkimport.py",
        description="为 assets/ 下的 PNG 生成 / 校验 Godot .import（确定性、可复跑）",
    )
    p.add_argument("--root", default=str(ROOT), help="仓库根（默认脚本上一级）")
    p.add_argument("--check", action="store_true", help="只校验，不写盘（缺 .import 算失败）")
    p.add_argument("--list", action="store_true", help="只列出缺 .import 的 PNG")
    p.add_argument("--quiet", action="store_true", help="只输出汇总行")
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    root = Path(args.root).resolve()
    if not (root / ASSETS_DIRNAME).is_dir():
        print(f"[mkimport] 找不到素材目录：{root / ASSETS_DIRNAME}", file=sys.stderr)
        return EXIT_ARGS

    pngs = collect_pngs(root)
    if not pngs:
        print(f"[mkimport] {ASSETS_DIRNAME}/ 下没有 PNG", file=sys.stderr)
        return EXIT_ARGS

    missing = [p for p in pngs if not p.with_name(p.name + ".import").is_file()]

    if args.list:
        for p in missing:
            print(rel_path(p, root))
        print(f"[mkimport] png={len(pngs)} missing={len(missing)}")
        return EXIT_OK

    created: list[Path] = []
    if not args.check and missing:
        try:
            params = read_params_block(find_template(root))
        except MkImportError as exc:
            print(f"[mkimport] {exc}", file=sys.stderr)
            return EXIT_ARGS
        taken = known_uids(root)
        for png in missing:
            rel = rel_path(png, root)
            uid = pick_uid(rel, taken)
            imp = png.with_name(png.name + ".import")
            imp.write_text(render_import(png, root, uid, params), encoding="utf-8", newline=NL)
            created.append(imp)
            if not args.quiet:
                print(f"[mkimport] created {rel} uid={uid}")

    problems: list[str] = []
    seen_uids: dict[str, list[str]] = {}
    for imp in sorted((root / ASSETS_DIRNAME).rglob("*.png.import")):
        problems.extend(check_import(imp, root, seen_uids))
    for png in pngs:
        if not png.with_name(png.name + ".import").is_file():
            problems.append(f"{rel_path(png, root)}: 缺少 .import")
    for uid, files in sorted(seen_uids.items()):
        if len(files) > 1:
            problems.append(f"重复 uid {uid}：{', '.join(files)}")

    imports = sorted((root / ASSETS_DIRNAME).rglob("*.png.import"))
    for problem in problems:
        print(f"[mkimport] FAIL {problem}", file=sys.stderr)
    print(
        f"[mkimport] png={len(pngs)} import={len(imports)} "
        f"created={len(created)} missing={len(missing)} problems={len(problems)}"
    )
    return EXIT_OK if not problems else EXIT_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
