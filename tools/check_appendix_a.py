#!/usr/bin/env python3
"""附录 A 十二问机器项检查（ruin-knight）。

规则来源
--------
- docs/style-bible.md:499-514（附录 A 单张图十二问，"12 个「是」才允许入库"）。
- docs/style-bible.md §7.3（第 11 问的命名正则，复用 tools/check_asset_names.py）。
- docs/credits.md §1 / art_source/prompts/（第 12 问来源记录）。

分工
----
机器可判（有明确像素/文件证据）：
    Q1 尺寸与帧宽帧高对        -> check_asset_names 的尺寸分支
    Q2 只用 Endesga 32         -> check_palette.check_one().palette_bad
    Q3 alpha 只有 0/255        -> check_palette.check_one().semi_alpha
    Q4 外轮廓 1px #181425 闭合 -> check_palette.check_one().outline_gaps（FX/瓦片/背景按 §4 豁免）
    Q7 脚底贴帧底、同一行      -> 逐帧最低不透明行 == h-1（仅落地角色；飞行敌人 N/A）
    Q8 条带等宽、无间隔        -> 总宽 % 帧数 == 0
    Q11 文件名符合第 7 节      -> check_asset_names.check_one()
    Q12 来源已记录            -> docs/credits.md §1 表格（支持 * 与 {a,b} 通配）或 prompts 记录
人工签核（不过机器，输出 human，不判否）：
    Q5 高光左上/暗部右下；Q6 无地面投影；Q9 剪影 2 秒可辨；Q10 危险/蓄力/可收集颜色正确。
    Q9 用 --silhouette 出填黑并排图（3 种尺寸），交人工盲测签字。

用法:
    python tools/check_appendix_a.py
    python tools/check_appendix_a.py --json
    python tools/check_appendix_a.py --md out/appendix_a_table.md
    python tools/check_appendix_a.py --silhouette docs/evidence/appendix_a_silhouettes.png

退出码: 0 = 机器项无「否」; 1 = 有机器项不通过; 2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
from pathlib import Path
from typing import Sequence

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_asset_names import (  # noqa: E402
    SHEET,
    SINGLE,
    check_one as names_check_one,
    collect,
    png_size,
)
from check_palette import check_one as palette_check_one, is_outline_exempt  # noqa: E402
from pixelize import PixelizeError, default_palette_path, load_palette, load_rgba  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2
SIGN_OFF_FILE = "tools/human_signoff.txt"
NA_FILE = "tools/appendix_a_na.txt"
OUTLINE = (0x18, 0x14, 0x25)
CREDITS_CHAR = "是"
CREDITS_PENDING = "否"

# 各目录适用的问项（"human" 交人工，True 机器判，False 不适用）
QUESTIONS = tuple(range(1, 13))


def kind_of(rel: Path) -> str:
    parts = rel.parts
    if len(parts) >= 3 and parts[0] == "assets":
        if parts[1] == "sprites":
            if parts[2] == "enemies" or parts[2] == "player":
                return "character"
            if parts[2] == "weapon":
                return "weapon"
            if parts[2] == "fx":
                return "fx"
        if parts[1] == "tiles":
            return "tile"
        if parts[1] == "backgrounds":
            return "background"
        if parts[1] == "ui":
            return "ui"
        if parts[1] == "fonts":
            return "font"
    return "other"


def flip_enemy(rel: Path) -> bool:
    return rel.parts[:3] == ("assets", "sprites", "enemies")


def applicable(kind: str, q: int) -> str:
    """返回 "machine" / "human" / "na"。"""
    if q in (1, 2, 3, 11, 12):
        return "machine"
    if q == 4:
        return "na" if kind in ("fx", "tile", "background") else "machine"
    if q == 7:
        return "machine" if kind == "character" else "na"
    if q == 8:
        return "machine" if kind in ("character", "weapon", "fx") else "na"
    if kind == "character":
        return "human" if q in (5, 6, 9, 10) else "na"
    if kind == "weapon":
        return "human" if q in (5, 10) else "na"
    if kind == "fx":
        return "human" if q == 10 else "na"
    return "na"


def parse_na(root: Path) -> list[tuple[int, str, str]]:
    """读 tools/appendix_a_na.txt：每行 `<问题号> <路径通配> <理由>`。

    把「不适用」的裁定从脚本硬编码挪到数据文件，新增飞行单位/特殊主体不再改代码。
    """
    path = root / NA_FILE
    rules: list[tuple[int, str, str]] = []
    if not path.is_file():
        return rules
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 2)
        if len(parts) < 3 or not parts[0].startswith("Q") or not parts[0][1:].isdigit():
            continue
        rules.append((int(parts[0][1:]), parts[1], parts[2]))
    return rules


def na_reason(rules: list[tuple[int, str, str]], rel: Path, q: int) -> str:
    """命中裁定表则返回理由，未命中返回空串。"""
    rel_posix = rel.as_posix()
    for rule_q, pattern, reason in rules:
        if rule_q == q and fnmatch.fnmatch(rel_posix, pattern):
            return reason
    return ""


def read_signoffs(root: Path) -> dict[str, dict[str, str]]:
    """读 tools/human_signoff.txt：`键 | 日期 | 已签数量 | 说明`。"""
    path = root / SIGN_OFF_FILE
    out: dict[str, dict[str, str]] = {}
    if not path.is_file():
        return out
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = [part.strip() for part in line.split("|")]
        if len(parts) < 3:
            continue
        count = parts[2] if len(parts) >= 4 and parts[2].isdigit() else ""
        note = parts[3] if len(parts) >= 4 and parts[2].isdigit() else parts[2]
        out[parts[0]] = {"date": parts[1], "count": count, "note": note}
    return out


def expand_braces(pattern: str) -> list[str]:
    """展开 {a,b} 与 {0000..1111}，返回若干通配字符串。"""
    start = pattern.find("{")
    if start < 0:
        return [pattern]
    depth, end = 0, -1
    for i in range(start, len(pattern)):
        if pattern[i] == "{":
            depth += 1
        elif pattern[i] == "}":
            depth -= 1
            if depth == 0:
                end = i
                break
    if end < 0:
        return [pattern]
    head, body, tail = pattern[:start], pattern[start + 1 : end], pattern[end + 1 :]
    options: list[str] = []
    if ".." in body and "," not in body:
        lo, hi = body.split("..", 1)
        if lo.isdigit() and hi.isdigit():
            width = len(lo) if lo.startswith("0") else 0
            options = [str(i).zfill(width) for i in range(int(lo), int(hi) + 1)]
    if not options:
        options = body.split(",")
    out: list[str] = []
    for option in options:
        out.extend(expand_braces(head + option + tail))
    return out


def credits_patterns(credits: Path) -> list[str]:
    """从 docs/credits.md §1 表格第一列提取路径/通配模式。"""
    if not credits.is_file():
        return []
    patterns: list[str] = []
    in_table = False
    for line in credits.read_text(encoding="utf-8").splitlines():
        if line.startswith("## 2."):
            break
        if line.startswith("## 1."):
            in_table = True
            continue
        if not in_table or not line.strip().startswith("|"):
            continue
        first = line.strip().strip("|").split("|")[0].strip()
        cells = re.findall(r"`([^`]+)`", first) or [first]
        for cell in cells:
            cell = cell.strip()
            if not cell.startswith("assets/"):
                continue
            patterns.extend(expand_braces(cell))
    return patterns


class Sources:
    def __init__(self, root: Path) -> None:
        self.patterns = credits_patterns(root / "docs" / "credits.md")
        prompt_dir = root / "art_source" / "prompts"
        self.prompts_text = ""
        if prompt_dir.is_dir():
            self.prompts_text = "\n".join(
                p.read_text(encoding="utf-8", errors="ignore")
                for p in sorted(prompt_dir.glob("*.md"))
            )

    def is_recorded(self, rel: Path) -> tuple[bool, str]:
        posix = rel.as_posix()
        for pattern in self.patterns:
            if fnmatch.fnmatch(posix, pattern):
                return True, f"credits: {pattern}"
        name = rel.name
        if name in self.prompts_text or rel.stem in self.prompts_text:
            return True, "art_source/prompts"
        return False, "credits §1 与 prompts 均无记录"


def frame_bottoms(img, frame_w: int, frames: int) -> list[int]:
    rows: list[int] = []
    for i in range(frames):
        cell = img[:, i * frame_w : (i + 1) * frame_w, 3] > 0
        ys = cell.any(axis=1)
        idx = ys.nonzero()[0]
        rows.append(int(idx.max()) if idx.size else -1)
    return rows


def evaluate(
    path: Path,
    root: Path,
    palette,
    sources: Sources,
    na_rules: list[tuple[int, str, str]] | None = None,
) -> dict:
    rel = path.relative_to(root)
    kind = kind_of(rel)
    stem = path.stem
    width, height = png_size(path)
    stats = palette_check_one(path, palette, OUTLINE, require_outline=not is_outline_exempt(path))
    img = load_rgba(path)

    answers: dict[int, str] = {}
    notes: dict[int, str] = {}

    # Q1 尺寸与帧宽高对
    sheet = SHEET.match(stem)
    single = SINGLE.match(stem)
    ok_q1 = False
    if sheet:
        n, fw, fh = int(sheet["n"]), int(sheet["w"]), int(sheet["h"])
        ok_q1 = n > 0 and n * fw == width and fh == height
        notes[1] = f"{frames_to_text(n, fw, fh, width, height)}"
    elif single:
        ok_q1 = (int(single["w"]), int(single["h"])) == (width, height)
        notes[1] = f"单图 {width}x{height}，名 {single['w']}x{single['h']}"
    else:
        notes[1] = "文件名无尺寸后缀"
    answers[1] = "yes" if ok_q1 else "no"

    answers[2] = "yes" if stats["palette_bad"] == 0 else "no"
    if stats["palette_bad"]:
        notes[2] = f"色板外 {stats['palette_bad']} px"
    answers[3] = "yes" if stats["semi_alpha"] == 0 else "no"
    if stats["semi_alpha"]:
        notes[3] = f"半透明 {stats['semi_alpha']} px"

    if applicable(kind, 4) == "na":
        answers[4] = "na"
        notes[4] = "§4 豁免（FX/瓦片/背景）"
    else:
        answers[4] = "yes" if stats["outline_gaps"] == 0 else "no"
        if stats["outline_gaps"]:
            notes[4] = f"外轮廓缺口 {stats['outline_gaps']} px"

    forced_na = na_reason(na_rules or [], rel, 7)
    if forced_na:
        answers[7] = "na"
        notes[7] = forced_na
    elif applicable(kind, 7) == "machine":
        frames = int(sheet["n"]) if sheet else 1
        fw = width // frames if frames else width
        bottoms = frame_bottoms(img, fw, frames)
        bad = [b for b in bottoms if b != height - 1]
        answers[7] = "yes" if not bad else "no"
        notes[7] = f"底行 {sorted(set(bottoms))}，帧高 {height}"
    else:
        answers[7] = "na"

    if applicable(kind, 8) == "machine":
        if sheet:
            frames = int(sheet["n"])
            answers[8] = "yes" if frames > 0 and width % frames == 0 else "no"
            notes[8] = f"{width}px / {frames}f = {width // frames if frames else 0}px 每帧"
        else:
            answers[8] = "na"
            notes[8] = "单图，无条带"
    else:
        answers[8] = "na"

    problems = names_check_one(path, root)
    answers[11] = "yes" if not problems else "no"
    if problems:
        notes[11] = "；".join(problems)

    recorded, why = sources.is_recorded(rel)
    answers[12] = "yes" if recorded else "no"
    notes[12] = why

    for q in (5, 6, 9, 10):
        answers[q] = "human" if applicable(kind, q) == "human" else "na"

    return {
        "file": rel.as_posix(),
        "kind": kind,
        "size": [width, height],
        "colors": stats["colors"],
        "answers": {str(q): answers[q] for q in QUESTIONS},
        "notes": {str(q): notes[q] for q in sorted(notes)},
    }


def frames_to_text(n: int, fw: int, fh: int, width: int, height: int) -> str:
    return f"{n}f x {fw}x{fh} -> {width}x{height}"


def silhouette_sheet(root: Path, out_path: Path) -> str:
    """Q9 盲测素材：5 个角色待机帧填黑，按 3 档尺寸并排。"""
    from PIL import Image

    picks = [
        ("player", "assets/sprites/player/player_idle_sheet_4f_32x32.png"),
        ("mossguard", "assets/sprites/enemies/mossguard/mossguard_idle_sheet_4f_32x32.png"),
        ("weeping_idol", "assets/sprites/enemies/weeping_idol/weeping_idol_idle_sheet_2f_32x32.png"),
        ("moss_crow", "assets/sprites/enemies/moss_crow/moss_crow_hover_sheet_4f_32x32.png"),
        ("boss", "assets/sprites/enemies/boss/boss_idle_sheet_4f_64x64.png"),
    ]
    scale = 6
    cols = len(picks)
    frames_by_pick = []
    for _name, rel in picks:
        src = Image.open(root / rel).convert("RGBA")
        width, height = src.size
        match = re.search(r"_sheet_(\d+)f_", rel)
        frames = int(match.group(1)) if match else 1
        frame = src.crop((0, 0, width // frames, height))
        black = Image.new("RGBA", frame.size, (0, 0, 0, 0))
        black.putalpha(frame.split()[3])
        frames_by_pick.append(black)
    cell = max(f.width for f in frames_by_pick) * scale + 24
    sheet = Image.new("RGBA", (cols * cell, 3 * cell), (0x3A, 0x44, 0x66, 255))
    for index, black in enumerate(frames_by_pick):
        big = black.resize((black.width * scale, black.height * scale), Image.NEAREST)
        for row, factor in enumerate((1, 2, 3)):
            view = big
            if factor > 1:
                # 模拟远看：最近邻缩小 factor 倍再放大回去，像素格不变模糊
                small = big.resize(
                    (max(1, big.width // factor), max(1, big.height // factor)),
                    Image.NEAREST,
                )
                view = small.resize(big.size, Image.NEAREST)
            sheet.alpha_composite(view, (index * cell + 8, row * cell + 8))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    return str(out_path)


def markdown_table(results: list[dict]) -> str:
    header = "| 文件 | 类别 | " + " | ".join(f"Q{q}" for q in QUESTIONS) + " |"
    sep = "| --- | --- | " + " | ".join("---" for _ in QUESTIONS) + " |"
    lines = [header, sep]
    for r in results:
        cells = []
        for q in QUESTIONS:
            value = r["answers"][str(q)]
            cells.append({"yes": "是", "no": "**否**", "na": "—", "human": "人工"}[value])
        lines.append(f"| `{r['file']}` | {r['kind']} | " + " | ".join(cells) + " |")
    return "\n".join(lines) + "\n"


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="check_appendix_a.py",
        description="附录 A 十二问：机器项判定 + 人工签核项占位",
    )
    p.add_argument("--root", default=str(ROOT), help="仓库根（默认脚本上一级）")
    p.add_argument("--json", action="store_true", help="输出 JSON")
    p.add_argument("--quiet", action="store_true", help="只报不通过项与汇总")
    p.add_argument("--md", default="", help="把逐图十二问表写成 markdown")
    p.add_argument("--silhouette", default="", help="输出 Q9 盲测用的填黑并排图")
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    root = Path(args.root).resolve()
    assets = root / "assets"
    if not assets.is_dir():
        print(f"[check_appendix_a] 找不到素材目录：{assets}", file=sys.stderr)
        return EXIT_ARGS

    try:
        palette = load_palette(default_palette_path())
    except (OSError, ValueError, PixelizeError) as exc:
        print(f"[check_appendix_a] 无法加载色板：{exc}", file=sys.stderr)
        return EXIT_ARGS

    sources = Sources(root)
    files = collect(assets)
    if not files:
        print(f"[check_appendix_a] {assets} 下没有 PNG：空集不算通过", file=sys.stderr)
        return EXIT_ARGS
    na_rules = parse_na(root)
    results = [evaluate(path, root, palette, sources, na_rules) for path in files]

    machine_fail = [
        r for r in results
        if any(v == "no" for v in r["answers"].values())
    ]
    by_question: dict[int, int] = {}
    for r in results:
        for q in QUESTIONS:
            if r["answers"][str(q)] == "no":
                by_question[q] = by_question.get(q, 0) + 1

    # 人工项按「问题号」计数，再与 tools/human_signoff.txt 的已签数量对账：
    # 签核当时的条目数被冻结，素材增加后新增条目自动重新变成待签，旧签核不被放大。
    signs = read_signoffs(root)
    human_by_q: dict[int, int] = {}
    for r in results:
        for q in (5, 6, 9, 10):
            if r["answers"][str(q)] == "human":
                human_by_q[q] = human_by_q.get(q, 0) + 1
    human_total = sum(human_by_q.values())
    human_left = 0
    unsigned: list[str] = []
    for q in (5, 6, 9, 10):
        current = human_by_q.get(q, 0)
        signed = signs.get(f"Q{q}")
        done = int(signed["count"]) if signed and signed["count"] else 0
        if done < current:
            human_left += current - done
            unsigned.append(f"Q{q} {current - done} 处")
    pending_line = ""
    if human_left:
        pending_line = (
            f"未验证 {len(unsigned)} 类人工项：{'、'.join(unsigned)}"
            f"（合计 {human_left} 处待签，签收后写入 {SIGN_OFF_FILE}）"
        )

    if args.md:
        out = Path(args.md)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(markdown_table(results), encoding="utf-8")
        print(f"[check_appendix_a] 十二问表 -> {out}")

    if args.silhouette:
        path = silhouette_sheet(root, Path(args.silhouette))
        print(f"[check_appendix_a] Q9 盲测图 -> {path}")

    if args.json:
        print(
            json.dumps(
                {
                    "checked": len(results),
                    "machine_failed": len(machine_fail),
                    "by_question": by_question,
                    "human_total": human_total,
                    "human_left": human_left,
                    "sign_offs": signs,
                    "results": results,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return EXIT_OK if not machine_fail else EXIT_FAIL

    # 汇总首行强制打印「未验证」（用户裁定 Q4=A），quiet 模式同样打印
    if pending_line:
        print(pending_line)

    if not args.quiet:
        print(f"检查附录 A（十二问）：{len(results)} 张资产")
        for r in results:
            if r["answers"]["12"] == "no":
                print(f"[FAIL Q12] {r['file']}：{r['notes'].get('12', '')}")
        for r in results:
            for q in QUESTIONS:
                if r["answers"][str(q)] == "no" and q != 12:
                    print(f"[FAIL Q{q}] {r['file']}：{r['notes'].get(str(q), '')}")

    if machine_fail:
        detail = "，".join(f"Q{q} {by_question[q]} 张" for q in sorted(by_question))
        print(f"FAIL: {len(machine_fail)}/{len(results)} 张有机器项不通过（{detail}）")
        return EXIT_FAIL
    q12_recorded = sum(1 for r in results if r["answers"]["12"] == "yes")
    if human_left:
        human_tail = f"人工签核 {human_left}/{human_total} 处待签（Q5/Q6/Q9/Q10）"
    else:
        dates = "、".join(
            f"Q{q} {signs[f'Q{q}']['date']}" for q in (5, 6, 9, 10) if f"Q{q}" in signs
        )
        human_tail = f"人工签核 {human_total}/{human_total} 处已签收（{dates}，见 {SIGN_OFF_FILE}）"
    print(
        f"PASS: {len(results)} 张机器项无「否」"
        f"（Q12 来源已记录 {q12_recorded}/{len(results)}）；{human_tail}"
    )
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
