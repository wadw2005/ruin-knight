#!/usr/bin/env python3
"""项目宪法机械检查（ruin-knight）。

用法:
    python tools/check_constitution.py            # 检查整个项目
    python tools/check_constitution.py --quiet    # 只输出结论行

退出码: 0 = 全部通过; 1 = 有违反项。
对应 .github/copilot-instructions.md 的 §3 §4 §5 §6 §7 §8。
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONSTITUTION = ROOT / ".github" / "copilot-instructions.md"

# §6 Godot 3 -> 4 禁用写法（正则, 说明）
BANNED_PATTERNS: list[tuple[str, str]] = [
    (r"\bKinematicBody2D\b", "KinematicBody2D -> CharacterBody2D"),
    (r"\bKinematicBody3D\b", "KinematicBody3D -> CharacterBody3D"),
    (r"move_and_slide\(\s*[^)]*,", "move_and_slide 不得传参，先设 velocity"),
    (r"^\s*export\s+var\b", "export var -> @export var"),
    (r"^\s*onready\s+var\b", "onready var -> @onready var"),
    (r"\byield\s*\(", "yield(...) -> await ..."),
    (r"\.connect\(\s*[\"']", "connect(\"sig\", ...) -> sig.connect(callable)"),
    (r"\bemit_signal\s*\(", "emit_signal -> sig.emit()"),
    (r"\binstance\s*\(\s*\)", "instance() -> instantiate()"),
    (r"\bTileMap\b", "TileMap -> TileMapLayer"),
    (r"\brand_range\s*\(", "rand_range -> randf_range / randi_range"),
    (r"\bParallaxBackground\b", "ParallaxBackground -> Parallax2D"),
    (r"\bSpatial\b", "Spatial -> Node3D"),
    (r"\bPoolStringArray\b", "PoolStringArray -> PackedStringArray"),
    (r"\bPoolVector2Array\b", "PoolVector2Array -> PackedVector2Array"),
    (r"\bPoolIntArray\b", "PoolIntArray -> PackedInt32Array"),
    (r"\bOS\.get_ticks_usec\s*\(", "OS.get_ticks_usec -> Time.get_ticks_usec"),
    (r"\bget_node\(\s*[\"']\s*/root/", "get_node(\"/root/...\") 请用 get_tree().current_scene"),
]

# §5 GDScript 规范：必须带类型标注
UNTYPED_VAR = re.compile(r"^(?P<indent>\s*)var\s+(?P<name>[A-Za-z_]\w*)\s*=(?!=)")
ALLOWED_UNTYPED = {"_unused"}

SNAKE_CASE = re.compile(r"^[a-z][a-z0-9_]*\.(gd|tscn|tres|py|md)$")
# §4 例外：调参面板「保存」按时间戳另存的实验存档（scripts/ui/tuning_panel.gd 生成），
# 属于可回溯的手感测试用例，允许保留在 data/ 下。
TUNING_SAVE = re.compile(r"^player_tuning_\d{4}-\d{2}-\d{2}-\d{2}-\d{2}-\d{2}\.tres$")

# 检查范围
SCAN_DIRS = ["scripts", "scenes", "data", "tests"]
SCAN_SUFFIXES = {".gd", ".tscn", ".tres"}
# §8 禁止事项：这些路径不应出现被 Git 跟踪的文件（只做存在性提示）
FORBIDDEN_PATHS = [".godot"]


class Report:
    def __init__(self) -> None:
        self.problems: list[str] = []
        self.checks: list[tuple[str, bool, str]] = []

    def check(self, name: str, ok: bool, detail: str = "") -> None:
        self.checks.append((name, ok, detail))
        if not ok:
            self.problems.append(f"{name}: {detail}")

    def add(self, detail: str) -> None:
        self.problems.append(detail)


def iter_files() -> list[Path]:
    files: list[Path] = []
    for d in SCAN_DIRS:
        base = ROOT / d
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if p.is_file() and p.suffix in SCAN_SUFFIXES:
                files.append(p)
    return files


def strip_gd_comments(text: str) -> str:
    out: list[str] = []
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("#"):
            out.append("")
            continue
        out.append(line)
    return "\n".join(out)


def check_banned_patterns(rep: Report, files: list[Path]) -> None:
    hits: list[str] = []
    for p in files:
        if p.suffix != ".gd":
            continue
        rel = p.relative_to(ROOT).as_posix()
        for i, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            line = raw.split("#", 1)[0] if "#" in raw and '"' not in raw.split("#", 1)[0] else raw
            if line.strip().startswith("#"):
                continue
            for pattern, why in BANNED_PATTERNS:
                if re.search(pattern, line):
                    hits.append(f"{rel}:{i}: {why}  ->  {raw.strip()[:80]}")
    rep.check("§6 Godot 3 禁用写法", not hits, "; ".join(hits[:10]))


def check_typed_vars(rep: Report, files: list[Path]) -> None:
    hits: list[str] = []
    for p in files:
        if p.suffix != ".gd":
            continue
        rel = p.relative_to(ROOT).as_posix()
        for i, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            code = raw.split("#", 1)[0]
            if not code.strip():
                continue
            if "\"" in code or "'" in code:
                pass
            m = UNTYPED_VAR.match(code)
            if not m:
                continue
            name = m.group("name")
            value = code.split("=", 1)[1].strip()
            if name in ALLOWED_UNTYPED or value.startswith(("load(", "preload(", "await ")):
                continue
            hits.append(f"{rel}:{i}: var {name} = (缺少类型标注: Type = )")
    rep.check("§5 全部类型标注", not hits, "; ".join(hits[:10]))


def check_snake_case(rep: Report) -> None:
    hits: list[str] = []
    for d in ["scripts", "scenes", "data", "tests"]:
        base = ROOT / d
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if not p.is_file() or p.suffix not in SCAN_SUFFIXES:
                continue
            if SNAKE_CASE.match(p.name) or TUNING_SAVE.match(p.name):
                continue
            hits.append(p.relative_to(ROOT).as_posix())
    rep.check("§4 目录/文件 snake_case", not hits, "; ".join(hits[:10]))


def check_directory_layout(rep: Report) -> None:
    allowed = {"scenes", "scripts", "assets", "data", "tests", "docs"}
    missing = [d for d in allowed if not (ROOT / d).is_dir()]
    rep.check("§4 目录约定(六个目录存在)", not missing, "; ".join(missing))


def check_log_format(rep: Report, files: list[Path]) -> None:
    hits: list[str] = []
    ok_format = re.compile(r"\[\s*[^\]]*\s*\]")
    for p in files:
        if p.suffix != ".gd":
            continue
        rel = p.relative_to(ROOT).as_posix()
        for i, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if not re.search(r"\bprint(_rich|_raw|_debug)?\s*\(", raw):
                continue
            if re.search(r"\bprint_debug\s*\(", raw) or re.search(r"\bprinterr\s*\(", raw):
                continue
            if not ok_format.search(raw):
                hits.append(f"{rel}:{i}: 缺少 [模块] 前缀 -> {raw.strip()[:80]}")
    rep.check("§5 日志 [模块] 事件 key=value", not hits, "; ".join(hits[:10]))


def check_project_settings(rep: Report) -> None:
    pg = ROOT / "project.godot"
    if not pg.exists():
        rep.check("§3 项目设置", False, "project.godot 不存在")
        return
    text = pg.read_text(encoding="utf-8", errors="replace")
    problems: list[str] = []
    w = re.search(r"window/size/viewport_width\s*=\s*(\d+)", text)
    h = re.search(r"window/size/viewport_height\s*=\s*(\d+)", text)
    if w is None or w.group(1) != "320":
        problems.append("viewport_width 应为 320")
    if h is None or h.group(1) != "180":
        problems.append("viewport_height 应为 180")
    m = re.search(r"^textures/canvas_textures/default_texture_filter\s*=\s*(\d+)\s*$", text, re.M)
    if m is None or m.group(1) not in ("0", "1"):
        problems.append("建议设置 default_texture_filter=0(最近邻)/1，保持像素清晰")
    rep.check("§3 基础分辨率 320x180", not problems, "; ".join(problems))


def check_godot_dir_ignored(rep: Report) -> None:
    gi = ROOT / ".gitignore"
    ok = gi.exists() and any(
        line.strip().rstrip("/") == ".godot" for line in gi.read_text(encoding="utf-8").splitlines()
    )
    rep.check("§8 .godot/ 被忽略", ok, ".gitignore 未忽略 .godot/")


def check_constitution_sections(rep: Report) -> None:
    if not CONSTITUTION.exists():
        rep.check("§1 宪法存在", False, str(CONSTITUTION))
        return
    text = CONSTITUTION.read_text(encoding="utf-8")
    heads = re.findall(r"^## (\d+)\. (.+)$", text, re.M)
    expected = {"1": "规则来源", "7": "工作流程", "8": "禁止事项"}
    problems: list[str] = []
    if len(heads) < 8:
        problems.append(f"仅检测到 {len(heads)} 个大节，应 >= 8")
    for num, name in expected.items():
        if (num, name) not in heads:
            problems.append(f"缺少 ## {num}. {name}")
    rep.check("§1 宪法结构完整", not problems, "; ".join(problems))


def main() -> int:
    quiet = "--quiet" in sys.argv
    rep = Report()

    check_constitution_sections(rep)
    check_directory_layout(rep)
    files = iter_files()
    check_banned_patterns(rep, files)
    check_typed_vars(rep, files)
    check_snake_case(rep)
    check_log_format(rep, files)
    check_project_settings(rep)
    check_godot_dir_ignored(rep)

    if not quiet:
        print(f"宪法检查: {CONSTITUTION.relative_to(ROOT)}")
        print(f"扫描文件: {len(files)} 个")
        print("-" * 60)
        for name, ok, detail in rep.checks:
            print(f"[{'PASS' if ok else 'FAIL'}] {name}")
            if not ok and detail:
                print(f"       {detail}")
        print("-" * 60)

    if rep.problems:
        print(f"FAIL: {len(rep.problems)} 项未通过")
        for p in rep.problems:
            print(f"  - {p}")
        return 1
    print("PASS: 全部宪法检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
