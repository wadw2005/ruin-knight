#!/usr/bin/env python3
"""art_source/ 原图命名与 AI 生成记录检查（ruin-knight）。

用法:
    python tools/check_art_source.py              # 检查整个 art_source/
    python tools/check_art_source.py --quiet      # 只输出结论行
    python tools/check_art_source.py --strict     # WARN 也计入失败
    python tools/check_art_source.py --root <dir> # 换一个仓库根（自测/CI 用）

退出码: 0 = 通过; 1 = 有违反项（--strict 时 WARN 也算）。

规则来源:
    - art_source/README.md「原始图命名」
      <日期>_<工具>_<对象>_<动作>_v<版本>.png
    - docs/style-bible.md §7.2（成品命名，本脚本不查 assets/）
    - docs/style-bible.md §10.1（AI 生成记录字段）
"""
from __future__ import annotations

import re
import sys
from datetime import date, datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ART = "art_source"
PROMPTS = "prompts"

# <日期>_<工具>_<对象>_<动作>_v<版本>.png
# 日期 8 位；工具为单段小写字母数字；对象/动作允许下划线；版本 v + 数字。
NAME_RE = re.compile(r"^(?P<date>\d{8})_(?P<tool>[a-z][a-z0-9]*)_(?P<middle>[a-z][a-z0-9_]*)_v(?P<ver>\d+)$")
ACTION_RE = re.compile(r"^[a-z][a-z0-9_]*$")
# 允许直接落在 art_source/ 根上的概念图；其余必须进 subject 目录。
LOOSE_OBJECTS = {"concept", "ref"}

# docs/style-bible.md §10.1 / art_source/prompts/_template.md 的必填字段
REQUIRED_FIELDS = [
    "入库文件名",
    "生成日期",
    "工具 / 模型 / 版本",
    "种子",
    "提示词",
    "人工实质修改说明",
]
# 模板里尚未填写的痕迹
PLACEHOLDER_MARKS = ("（例", "（YYYY", "（完整提示词", "（改了什么", "（填")


class Report:
    def __init__(self) -> None:
        self.problems: list[str] = []
        self.warnings: list[str] = []
        self.checks: list[tuple[str, bool, str]] = []

    def check(self, name: str, ok: bool, detail: str = "") -> None:
        self.checks.append((name, ok, detail))
        if not ok:
            self.problems.append(f"{name}: {detail}")

    def warn(self, detail: str) -> None:
        self.warnings.append(detail)


def iter_raw_images(root: Path) -> list[Path]:
    base = root / ART
    if not base.exists():
        return []
    return [
        p
        for p in sorted(base.rglob("*.png"))
        if PROMPTS not in p.relative_to(base).parts
    ]


def check_names(rep: Report, root: Path, images: list[Path]) -> None:
    hits: list[str] = []
    today = date.today()
    for p in images:
        rel = p.relative_to(root).as_posix()
        parent = p.parent.name
        m = NAME_RE.match(p.stem)
        if not m:
            hits.append(f"{rel}: 不符合 <日期>_<工具>_<对象>_<动作>_v<版本>.png")
            continue

        raw = m.group("date")
        try:
            day = datetime.strptime(raw, "%Y%m%d").date()
        except ValueError:
            hits.append(f"{rel}: 日期 {raw} 不是合法日历日")
            continue
        if day > today + timedelta(days=1):
            rep.warn(f"{rel}: 日期 {raw} 在未来，检查是否写错")

        middle = m.group("middle")
        if middle.startswith(parent + "_"):
            obj, action = parent, middle[len(parent) + 1 :]
        else:
            obj, _, action = middle.partition("_")
        if not action:
            hits.append(f"{rel}: 缺 <动作> 段")
            continue
        if not ACTION_RE.match(action):
            hits.append(f"{rel}: <动作> '{action}' 必须是小写 snake_case")
        if parent == ART:
            if obj not in LOOSE_OBJECTS:
                hits.append(f"{rel}: 放在 art_source/ 根上，<对象> 只能是 {sorted(LOOSE_OBJECTS)}；请移进 subject 目录")
        elif obj != parent:
            hits.append(f"{rel}: <对象> '{obj}' 与所在目录 '{parent}' 不一致")

    rep.check("原图命名与所在目录", not hits, "; ".join(hits[:10]))


def parse_record(text: str) -> dict[str, str]:
    """抽出 `- 字段：值` 形式的值；没有冒号的值返回空串。"""
    out: dict[str, str] = {}
    for field in REQUIRED_FIELDS:
        m = re.search(rf"^[ \t]*[-*][ \t]*{re.escape(field)}[ \t]*[：:](.*)$", text, re.M)
        out[field] = m.group(1).strip() if m else ""
    return out


def check_records(rep: Report, root: Path) -> list[str]:
    """返回所有记录正文，供引用检查使用。"""
    base = root / ART / PROMPTS
    if not base.exists():
        rep.check("AI 生成记录字段", True, "")
        return []

    bodies: list[str] = []
    hits: list[str] = []
    for p in sorted(base.glob("*.md")):
        if p.name in {"_template.md", "README.md"}:
            continue
        # utf-8-sig：记事本/PowerShell 写出的文件可能带 BOM，会破坏首行的 ^ 锚点
        text = p.read_text(encoding="utf-8-sig", errors="replace")
        bodies.append(text)
        rel = p.relative_to(root).as_posix()
        values = parse_record(text)

        missing = [f for f in REQUIRED_FIELDS if f not in text]
        if missing:
            hits.append(f"{rel}: 缺字段 {missing}")
            continue

        for field in REQUIRED_FIELDS:
            value = values.get(field, "")
            if field == "提示词":
                # 提示词允许写成下面的 ```text 代码块
                has_block = "```" in text
                if not value and not has_block:
                    hits.append(f"{rel}: 字段「{field}」为空")
                continue
            if not value or any(mark in value for mark in PLACEHOLDER_MARKS):
                hits.append(f"{rel}: 字段「{field}」为空或仍是模板占位")

    rep.check("AI 生成记录字段", not hits, "; ".join(hits[:10]))
    return bodies


def check_referenced(rep: Report, root: Path, images: list[Path], bodies: list[str]) -> None:
    """每张原图应至少被一份 prompts 记录提到（文件名写进正文即可）。"""
    if not images:
        return
    blob = "\n".join(bodies)
    orphans = [
        p.relative_to(root).as_posix() for p in images if p.stem not in blob
    ]
    if orphans:
        detail = f"{len(orphans)} 张原图未被任何 prompts/*.md 引用（例 {orphans[0]}；把原图文件名写进记录正文即可）"
        rep.warn("原图未登记: " + detail)


def main() -> int:
    quiet = "--quiet" in sys.argv
    strict = "--strict" in sys.argv
    root = ROOT
    if "--root" in sys.argv:
        idx = sys.argv.index("--root")
        if idx + 1 >= len(sys.argv):
            print("--root 需要一个目录参数")
            return 1
        root = Path(sys.argv[idx + 1]).resolve()

    rep = Report()
    if not (root / ART).is_dir():
        print(f"FAIL: 找不到 {ART}/（root={root}）")
        return 1

    images = iter_raw_images(root)
    check_names(rep, root, images)
    bodies = check_records(rep, root)
    check_referenced(rep, root, images, bodies)

    if not quiet:
        print(f"原图检查: {ART}/（root={root}）")
        print(f"扫描原图: {len(images)} 张")
        print("-" * 60)
        for name, ok, detail in rep.checks:
            print(f"[{'PASS' if ok else 'FAIL'}] {name}")
            if not ok and detail:
                print(f"       {detail}")
        for w in rep.warnings:
            print(f"[WARN] {w}")
        print("-" * 60)

    failed = bool(rep.problems) or (strict and bool(rep.warnings))
    if failed:
        print(f"FAIL: {len(rep.problems)} 项未通过" + (f"，{len(rep.warnings)} 项 WARN" if rep.warnings else ""))
        for p in rep.problems:
            print(f"  - {p}")
        return 1
    print(f"PASS: 原图命名与记录检查通过（{len(images)} 张原图）")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
